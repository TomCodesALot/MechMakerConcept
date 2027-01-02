/// @description obj_BattleManager Create Event
// Grand-Scale Turn-Based Isometric Tactical Combat Arena
// Strictly implements docs/17_grand_scale_isometric_combat_system.md & docs/05_tactical_combat.md

show_debug_message("[obj_BattleManager] Initializing Grand-Scale Isometric Battle System...");

// 1. Bootstrap Persistent Managers if directly testing rm_combat
if (!instance_exists(obj_GameManager)) instance_create_depth(0, 0, 0, obj_GameManager);
if (!instance_exists(obj_FactionManager)) instance_create_depth(0, 0, 0, obj_FactionManager);
if (!instance_exists(obj_BlueprintManager)) instance_create_depth(0, 0, 0, obj_BlueprintManager);
if (!instance_exists(obj_NemesisManager)) instance_create_depth(0, 0, 0, obj_NemesisManager);
if (!instance_exists(obj_AudioManager)) instance_create_depth(0, 0, 0, obj_AudioManager);
if (!instance_exists(obj_DebugManager)) instance_create_depth(0, 0, -9999, obj_DebugManager);

// Start Front Mission 90s Mecha Combat BGM
scr_audio_play_location_bgm("combat");

// Modal & UI State Flags
show_settings_modal = false;
show_help_modal = false;
clash_prompt_enabled = false;
settings_active_tab = 0;
settings_crt_scanlines = false;
settings_screen_shake = true;
battle_save_modal_mode = "";
battle_save_slot_cache = [];
battle_menu_toast = "";
battle_menu_toast_timer = 0;

refresh_battle_save_slots = function() {
    battle_save_slot_cache = [
        scr_save_get_slot_meta("pmc_autosave.json"),
        scr_save_get_slot_meta("pmc_save_slot_1.json"),
        scr_save_get_slot_meta("pmc_save_slot_2.json"),
        scr_save_get_slot_meta("pmc_save_slot_3.json")
    ];
};

cleanup_battle_before_room_exit = function() {
    if (variable_instance_exists(id, "battle_cinematic") && is_struct(battle_cinematic)) {
        battle_cinematic.active = false;
        battle_cinematic.projectiles = [];
        battle_cinematic.particles = [];
        battle_cinematic.casings = [];
        battle_cinematic.popups = [];
        battle_cinematic.impact_rings = [];
        battle_cinematic.entry_dust_puffs = [];
        battle_cinematic.entry_afterimages = [];
    }
    if (variable_instance_exists(id, "srw_cutin") && is_struct(srw_cutin)) {
        srw_cutin.active = false;
        srw_cutin.is_dual = false;
    }
    if (variable_instance_exists(id, "battle_forecast") && is_struct(battle_forecast)) {
        battle_forecast.active = false;
    }
    if (variable_instance_exists(id, "clash_prompt") && is_struct(clash_prompt)) {
        clash_prompt.active = false;
    }
    if (variable_global_exists("combat_intercom") && is_struct(global.combat_intercom)) {
        global.combat_intercom.active = false;
        global.combat_intercom.directives = undefined;
    }
    if (variable_instance_exists(id, "projectiles")) projectiles = [];
    if (variable_instance_exists(id, "combat_fx")) combat_fx = [];
    if (variable_instance_exists(id, "ciws_flak_fx")) ciws_flak_fx = [];
    if (scr_vn_is_active()) scr_vn_close();
    scr_audio_duck_bgm(1.0, 1);
};

// Super Robot Taisen (SRW) Style Combat Cut-In Flash Engine (Stage 2)
srw_cutin = {
    active: false,
    timer: 0,
    max_timer: 78,
    pilot_name: "",
    callsign: "",
    perk_tag: "",
    shout: "",
    char_ref: undefined,
    cutin_spr: -1,
    accent_col: make_color_rgb(255, 215, 70),
    livery_col: make_color_rgb(255, 215, 70),
    is_allied: true,
    is_dual: false,
    partner_name: "",
    partner_callsign: "",
    partner_char_ref: undefined,
    partner_cutin_spr: -1,
    partner_shout: ""
};

resolve_srw_cutin_sprite = function(_char_ref, _pname = "") {
    if (is_struct(_char_ref) && (variable_struct_get(_char_ref, "pilot_is_player") ?? false)) return -1;
    var _cid_low = "";
    var _pname_low = string_lower(string(_pname));
    var _pspr_low = "";
    if (is_struct(_char_ref)) {
        _cid_low = string_lower(string(variable_struct_get(_char_ref, "character_id") ?? (variable_struct_get(_char_ref, "id") ?? "")));
        if (_pname_low == "") _pname_low = string_lower(string(variable_struct_get(_char_ref, "name") ?? ""));
        var _p_cand = variable_struct_get(_char_ref, "portrait_sprite") ?? variable_struct_get(_char_ref, "portrait");
        if (is_string(_p_cand)) _pspr_low = string_lower(_p_cand);
        else if (is_numeric(_p_cand) && sprite_exists(_p_cand)) _pspr_low = string_lower(sprite_get_name(_p_cand));
    } else if (is_string(_char_ref)) {
        _cid_low = string_lower(_char_ref);
    }
    if (_cid_low == "player_commander" || _pname_low == "commander" || _pname_low == "acting pilot") return -1;

    var _key_blob = _cid_low + " " + _pname_low + " " + _pspr_low;
    var _slug = "";
    if (string_pos("briggs", _key_blob) > 0) _slug = "briggs";
    else if (string_pos("cassian", _key_blob) > 0 || string_pos("vane", _key_blob) > 0) _slug = "cassian";
    else if (string_pos("cole", _key_blob) > 0) _slug = "cole";
    else if (string_pos("cruz", _key_blob) > 0 || string_pos("rosalind", _key_blob) > 0) _slug = "cruz";
    else if (string_pos("elysium", _key_blob) > 0) _slug = "elysium";
    else if (string_pos("jackal", _key_blob) > 0 || string_pos("jax", _key_blob) > 0) _slug = "jackal";
    else if (string_pos("takahashi-chen", _key_blob) > 0 || string_pos("nomad_jin", _key_blob) > 0 || _pname_low == "jin" || string_pos("jin ", _key_blob) > 0) _slug = "jin";
    else if (string_pos("kuroda", _key_blob) > 0) _slug = "kuroda";
    else if (string_pos("nadia", _key_blob) > 0 || string_pos("ortiz", _key_blob) > 0) _slug = "nadia";
    else if (string_pos("node0", _key_blob) > 0 || string_pos("node 0", _key_blob) > 0 || string_pos("ares primus", _key_blob) > 0) _slug = "node0";
    else if (string_pos("null07", _key_blob) > 0 || string_pos("null-07", _key_blob) > 0 || string_pos("null_07", _key_blob) > 0 || string_pos("operative ren", _key_blob) > 0) _slug = "null07";
    else if (string_pos("renzo", _key_blob) > 0 || string_pos("renzo takahashi", _key_blob) > 0) _slug = "renzo";
    else if (string_pos("sorren", _key_blob) > 0 || string_pos("ghost of sol", _key_blob) > 0) _slug = "sorren";
    else if (string_pos("torval", _key_blob) > 0 || string_pos("wreckage", _key_blob) > 0) _slug = "torval";
    else if (string_pos("deborah", _key_blob) > 0 || string_pos("terran_vance", _key_blob) > 0 || string_pos("iron matron", _key_blob) > 0 || (string_pos("vance", _key_blob) > 0 && string_pos("jackal", _key_blob) == 0)) _slug = "vance";
    else if (string_pos("zhao", _key_blob) > 0 || string_pos("helmut", _key_blob) > 0) _slug = "zhao";

    if (_slug != "") {
        var _cut_spr = asset_get_index("spr_cutin_" + _slug);
        if (_cut_spr != -1 && sprite_exists(_cut_spr)) return _cut_spr;
    }
    if (string_pos("spr_portrait_", _pspr_low) > 0) {
        var _pslug_spr = asset_get_index(string_replace(_pspr_low, "spr_portrait_", "spr_cutin_"));
        if (_pslug_spr != -1 && sprite_exists(_pslug_spr)) return _pslug_spr;
    }
    return -1;
};

trigger_srw_cutin = function(_unit, _reason_tag = "ACE CUT-IN", _shout = "", _append_perk = true) {
    if (!is_struct(_unit)) return;
    if (srw_cutin.active && srw_cutin.timer > 35) return; // Don't spam-override active flash
    var _is_al = (variable_struct_get(_unit, "team") == "ALLIED");
    var _pname = variable_struct_get(_unit, "pilot_name") ?? "Ace Pilot";
    var _csign = variable_struct_get(_unit, "callsign") ?? "VANGUARD";
    var _perk  = variable_struct_get(_unit, "pilot_ace_perk") ?? "";
    var _is_plr = (variable_struct_get(_unit, "pilot_is_player") ?? false);
    var _cmdr_port = (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && is_numeric(obj_GameManager.player_commander.portrait_asset) && obj_GameManager.player_commander.portrait_asset != noone && sprite_exists(obj_GameManager.player_commander.portrait_asset)) ? obj_GameManager.player_commander.portrait_asset : spr_portrait_commander_silhouette;
    var _cref  = _is_plr
        ? { pilot_is_player: true, portrait: ((variable_struct_exists(_unit, "portrait") && is_numeric(_unit.portrait) && _unit.portrait != noone && sprite_exists(_unit.portrait)) ? _unit.portrait : _cmdr_port), name: _pname }
        : (variable_struct_get(_unit, "pilot_struct") ?? (variable_struct_get(_unit, "character_id") ?? _pname));

    // Fix 2: Silent Protagonist -- suppress spoken cut-in dialogue strictly for pilot_is_player == true
    if (_is_plr) {
        _shout = "";
    } else if (_shout == "") {
        if (_is_al) {
            _shout = choose("Target locked - full output! Here I come!", "I won't miss this shot - firing!", "All systems green! Breakthrough!", "Watch closely - this is an Ace's precision!");
        } else {
            _shout = choose("Foolish mercenary! You're in my sights!", "Let me show you the gap in our skill!", "Don't underestimate a seasoned Ace!", "Target acquired - ending this now!");
        }
    }

    var _def_col = _is_al ? make_color_rgb(255, 220, 75) : make_color_rgb(255, 80, 75);
    var _ace_cid = variable_struct_get(_unit, "ace_character_id") ?? (variable_struct_get(_unit, "character_id") ?? "");
    var _liv_col = (_ace_cid != "") ? scr_ace_get_livery_color(_ace_cid) : c_white;
    if (_liv_col == c_white) _liv_col = _def_col;

    srw_cutin.active = true;
    srw_cutin.is_dual = false;
    srw_cutin.timer = srw_cutin.max_timer;
    srw_cutin.pilot_name = _pname;
    srw_cutin.callsign = _csign;
    srw_cutin.perk_tag = (_append_perk && _perk != "") ? (_reason_tag + " // " + _perk) : _reason_tag;
    srw_cutin.shout = _shout;
    srw_cutin.char_ref = _cref;
    srw_cutin.cutin_spr = resolve_srw_cutin_sprite(_cref, _pname);
    srw_cutin.partner_name = "";
    srw_cutin.partner_callsign = "";
    srw_cutin.partner_char_ref = undefined;
    srw_cutin.partner_cutin_spr = -1;
    srw_cutin.partner_shout = "";
    srw_cutin.is_allied = _is_al;
    srw_cutin.accent_col = _def_col;
    srw_cutin.livery_col = _liv_col;
    scr_audio_play_cutin(_is_al);
};

trigger_dual_srw_cutin = function(_atk, _wing, _reason_tag = "", _shout_a = "", _shout_b = "") {
    if (!is_struct(_atk) || !is_struct(_wing)) return;
    if (_reason_tag == "") _reason_tag = "TWIN COMBO // SYNCHRONIZED STRIKE";
    var _is_plr_a = (variable_struct_get(_atk, "pilot_is_player") ?? false);
    var _is_plr_b = (variable_struct_get(_wing, "pilot_is_player") ?? false);
    var _pname_a = variable_struct_get(_atk, "pilot_name") ?? "Lead Pilot";
    var _csign_a = variable_struct_get(_atk, "callsign") ?? "VANGUARD";
    var _cmdr_port_d = (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && is_numeric(obj_GameManager.player_commander.portrait_asset) && obj_GameManager.player_commander.portrait_asset != noone && sprite_exists(obj_GameManager.player_commander.portrait_asset)) ? obj_GameManager.player_commander.portrait_asset : spr_portrait_commander_silhouette;
    var _cref_a  = _is_plr_a
        ? { pilot_is_player: true, portrait: ((variable_struct_exists(_atk, "portrait") && is_numeric(_atk.portrait) && _atk.portrait != noone && sprite_exists(_atk.portrait)) ? _atk.portrait : _cmdr_port_d), name: _pname_a }
        : (variable_struct_get(_atk, "pilot_struct") ?? (variable_struct_get(_atk, "character_id") ?? _pname_a));
    var _pname_b = variable_struct_get(_wing, "pilot_name") ?? "Wingman";
    var _csign_b = variable_struct_get(_wing, "callsign") ?? "WINGMAN";
    var _cref_b  = _is_plr_b
        ? { pilot_is_player: true, portrait: ((variable_struct_exists(_wing, "portrait") && is_numeric(_wing.portrait) && _wing.portrait != noone && sprite_exists(_wing.portrait)) ? _wing.portrait : _cmdr_port_d), name: _pname_b }
        : (variable_struct_get(_wing, "pilot_struct") ?? (variable_struct_get(_wing, "character_id") ?? _pname_b));

    if (_is_plr_a) _shout_a = "";
    else if (_shout_a == "") _shout_a = "Synchronized firing solution locked - firing together!";
    if (_is_plr_b) _shout_b = "";
    else if (_shout_b == "") _shout_b = "Right on your wing - full output!";

    var _ace_cid_d = variable_struct_get(_atk, "ace_character_id") ?? (variable_struct_get(_atk, "character_id") ?? "");
    var _liv_col_d = (_ace_cid_d != "") ? scr_ace_get_livery_color(_ace_cid_d) : c_white;
    if (_liv_col_d == c_white) _liv_col_d = make_color_rgb(255, 220, 75);

    srw_cutin.active = true;
    srw_cutin.is_dual = true;
    srw_cutin.timer = srw_cutin.max_timer;
    srw_cutin.pilot_name = _pname_a;
    srw_cutin.callsign = _csign_a;
    srw_cutin.perk_tag = _reason_tag;
    srw_cutin.shout = _shout_a;
    srw_cutin.char_ref = _cref_a;
    srw_cutin.cutin_spr = resolve_srw_cutin_sprite(_cref_a, _pname_a);
    srw_cutin.partner_name = _pname_b;
    srw_cutin.partner_callsign = _csign_b;
    srw_cutin.partner_char_ref = _cref_b;
    srw_cutin.partner_cutin_spr = resolve_srw_cutin_sprite(_cref_b, _pname_b);
    srw_cutin.partner_shout = _shout_b;
    srw_cutin.is_allied = true;
    srw_cutin.accent_col = make_color_rgb(255, 220, 75);
    srw_cutin.livery_col = _liv_col_d;

    scr_audio_duck_bgm(0.35, 60);
    scr_audio_play_sfx(snd_discovery_fanfare, 0.95, 0.03);
    scr_audio_play_sfx(snd_mech_boost, 0.70, 0.05);
};

draw_srw_cutin_banner = function() {
    if (!variable_instance_exists(id, "srw_cutin") || !srw_cutin.active) return;
    if (show_settings_modal) return;
    if (variable_instance_exists(id, "battle_forecast") && battle_forecast.active) return;
    if (variable_instance_exists(id, "clash_prompt") && clash_prompt.active) return;

    var _gw = display_get_gui_width();
    var _ci_t = srw_cutin.timer;
    var _ci_max = max(1, srw_cutin.max_timer);
    var _ci_elapsed = _ci_max - _ci_t;
    var _slide = min(1.0, _ci_elapsed / 10.0);
    var _alpha = (_ci_t < 14) ? (_ci_t / 14.0) : 1.0;

    var _band_h = 128;
    var _band_y = 148;
    var _off_x = floor((1.0 - _slide) * (srw_cutin.is_allied ? -420 : 420));
    var _liv_col = variable_struct_exists(srw_cutin, "livery_col") ? srw_cutin.livery_col : srw_cutin.accent_col;

    draw_set_alpha(0.92 * _alpha);
    draw_set_color(make_color_rgb(10, 14, 24));
    draw_rectangle(0, _band_y, _gw, _band_y + _band_h, false);

    draw_set_alpha(0.36 * _alpha);
    draw_set_color(_liv_col);
    var _sl_shift = (current_time * 0.9) mod 180;
    for (var sl = 0; sl < 9; sl++) {
        var _ly = _band_y + 8 + sl * 14;
        var _lx = ((sl * 213 + floor(_sl_shift)) mod (_gw + 240)) - 240;
        draw_rectangle(_lx, _ly, _lx + 190 + (sl mod 3) * 70, _ly + 2, false);
    }

    draw_set_alpha(1.0 * _alpha);
    draw_set_color(_liv_col);
    draw_rectangle(0, _band_y, _gw, _band_y + 3, false);
    draw_rectangle(0, _band_y + _band_h - 3, _gw, _band_y + _band_h, false);

    var _cut_a = variable_struct_exists(srw_cutin, "cutin_spr") ? srw_cutin.cutin_spr : -1;
    var _has_cut_a = (is_numeric(_cut_a) && _cut_a != -1 && sprite_exists(_cut_a));

    if (variable_struct_exists(srw_cutin, "is_dual") && srw_cutin.is_dual) {
        var _cut_b = variable_struct_exists(srw_cutin, "partner_cutin_spr") ? srw_cutin.partner_cutin_spr : -1;
        var _has_cut_b = (is_numeric(_cut_b) && _cut_b != -1 && sprite_exists(_cut_b));
        var _py = _band_y + 8;

        if (_has_cut_a) {
            var _bx_l = 16 + _off_x;
            draw_sprite_ext(_cut_a, 0, _bx_l, _band_y, 1.0, 1.0, 0, c_white, _alpha);
            draw_set_color(_liv_col);
            draw_rectangle(_bx_l, _band_y, _bx_l + 5, _band_y + _band_h, false);
        } else {
            var _px_l = 64 + _off_x;
            scr_draw_composite_portrait(srw_cutin.char_ref, _px_l, _py, 112, true, "stoic");
            draw_set_color(_liv_col);
            draw_rectangle(_px_l - 6, _py, _px_l - 1, _py + 112, false);
        }

        if (_has_cut_b) {
            var _bx_r = (_gw - 400) - _off_x;
            draw_sprite_ext(_cut_b, 0, _bx_r, _band_y, 1.0, 1.0, 0, c_white, _alpha);
            draw_set_color(_liv_col);
            draw_rectangle(_bx_r + 379, _band_y, _bx_r + 384, _band_y + _band_h, false);
        } else {
            var _px_r = (_gw - 176) - _off_x;
            scr_draw_composite_portrait(srw_cutin.partner_char_ref, _px_r, _py, 112, true, "stoic");
            draw_set_color(_liv_col);
            draw_rectangle(_px_r + 113, _py, _px_r + 118, _py + 112, false);
        }
        draw_set_alpha(_alpha);

        var _cx_mid = floor(_gw * 0.5);
        var _cw_max = (_has_cut_a || _has_cut_b) ? max(220, _gw - 820) : max(240, _gw - 420);
        draw_set_halign(fa_center);
        draw_set_color(_liv_col);
        var _dtag_str = "* " + string_upper(srw_cutin.perk_tag) + " *";
        var _dtag_sc = min(0.92, _cw_max / max(1, string_width(_dtag_str)));
        draw_text_transformed(_cx_mid, _band_y + 10, _dtag_str, _dtag_sc, _dtag_sc, 0);

        draw_set_color(c_white);
        var _dnm_str = string_upper(srw_cutin.pilot_name) + " [" + string_upper(srw_cutin.callsign) + "]  x  " + string_upper(srw_cutin.partner_name) + " [" + string_upper(srw_cutin.partner_callsign) + "]";
        var _dnm_sc = min(1.04, _cw_max / max(1, string_width(_dnm_str)));
        draw_text_transformed(_cx_mid, _band_y + 38, _dnm_str, _dnm_sc, _dnm_sc, 0);

        if (srw_cutin.shout != "") {
            draw_set_color(make_color_rgb(210, 235, 255));
            var _sh_a = "\"" + srw_cutin.shout + "\"";
            var _sha_sc = min(0.84, _cw_max / max(1, string_width(_sh_a)));
            draw_text_transformed(_cx_mid, _band_y + 72, _sh_a, _sha_sc, _sha_sc, 0);
        }
        if (srw_cutin.partner_shout != "") {
            draw_set_color(make_color_rgb(255, 225, 130));
            var _sh_b = "\"" + srw_cutin.partner_shout + "\"";
            var _shb_sc = min(0.84, _cw_max / max(1, string_width(_sh_b)));
            draw_text_transformed(_cx_mid, _band_y + ((srw_cutin.shout != "") ? 96 : 78), _sh_b, _shb_sc, _shb_sc, 0);
        }
        draw_set_halign(fa_left);
        draw_set_alpha(1.0);
    } else {
        var _tx = 64;
        var _tw_max = _gw - 260;
        if (_has_cut_a) {
            var _bx_s = (srw_cutin.is_allied ? 24 : (_gw - 408)) + _off_x;
            draw_sprite_ext(_cut_a, 0, _bx_s, _band_y, 1.0, 1.0, 0, c_white, _alpha);
            draw_set_color(_liv_col);
            draw_rectangle(srw_cutin.is_allied ? _bx_s : (_bx_s + 378), _band_y, srw_cutin.is_allied ? (_bx_s + 6) : (_bx_s + 384), _band_y + _band_h, false);
            _tx = (srw_cutin.is_allied ? (_bx_s + 404) : 36) + _off_x;
            _tw_max = max(240, _gw - 468);
        } else {
            var _px = (srw_cutin.is_allied ? 64 : (_gw - 176)) + _off_x;
            var _py = _band_y + 8;
            scr_draw_composite_portrait(srw_cutin.char_ref, _px, _py, 112, true, srw_cutin.is_allied ? "stoic" : "enraged");
            draw_set_color(_liv_col);
            draw_rectangle(_px - 6, _py, _px - 1, _py + 112, false);
            _tx = (srw_cutin.is_allied ? (_px + 132) : 64) + _off_x;
            _tw_max = _gw - 260;
        }
        draw_set_alpha(_alpha);

        draw_set_color(_liv_col);
        var _tag_str = "* " + string_upper(srw_cutin.perk_tag) + " *";
        var _tag_sc = min(0.92, _tw_max / max(1, string_width(_tag_str)));
        draw_text_transformed(_tx, _band_y + 14, _tag_str, _tag_sc, _tag_sc, 0);

        draw_set_color(c_white);
        var _nm_str = string_upper(srw_cutin.pilot_name) + "  [" + string_upper(srw_cutin.callsign) + "]";
        var _nm_sc = min(1.22, _tw_max / max(1, string_width(_nm_str)));
        draw_text_transformed(_tx, _band_y + 42, _nm_str, _nm_sc, _nm_sc, 0);

        if (srw_cutin.shout != "") {
            draw_set_color(make_color_rgb(210, 235, 255));
            var _sh_str = "\"" + srw_cutin.shout + "\"";
            var _sh_sc = min(0.95, _tw_max / max(1, string_width(_sh_str)));
            draw_text_transformed(_tx, _band_y + 84, _sh_str, _sh_sc, _sh_sc, 0);
        }
        draw_set_alpha(1.0);
    }
};

// Lock logical GUI canvas to 1366x768 (matching obj_HQTerminal) so 1280x720 / 1080p / resized windows scale with zero edge clipping!
display_set_gui_size(1366, 768);
last_win_w = -1;
last_win_h = -1;

// Module 3: Faction AI Doctrines & 3-Phase Apex Crisis Boss State
boss_phase = 1;
enemy_ai_doctrine = "SWARM";
enemy_ai_doctrine_label = "SYNDICATE SWARM";
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) {
    var _doc_raw = string_lower(string(variable_struct_get(obj_GameManager.active_combat_context, "controlling_faction") ?? (variable_struct_get(obj_GameManager.active_combat_context, "faction") ?? "faction_c")));
    if (string_pos("terran", _doc_raw) > 0 || _doc_raw == "faction_a") { enemy_ai_doctrine = "PHALANX"; enemy_ai_doctrine_label = "TERRAN PHALANX"; }
    else if (string_pos("colony", _doc_raw) > 0 || _doc_raw == "faction_b") { enemy_ai_doctrine = "FLANKER"; enemy_ai_doctrine_label = "COLONY FLANKERS"; }
    else if (string_pos("zaibatsu", _doc_raw) > 0 || _doc_raw == "faction_d") { enemy_ai_doctrine = "SNIPER"; enemy_ai_doctrine_label = "ZAIBATSU SNIPERS"; }
    else { enemy_ai_doctrine = "SWARM"; enemy_ai_doctrine_label = "SYNDICATE SWARM"; }
}
if (instance_exists(obj_GameManager) && ((variable_instance_exists(obj_GameManager, "active_crisis_boss_sortie") && obj_GameManager.active_crisis_boss_sortie) || (variable_instance_exists(obj_GameManager, "launch_crisis_boss_sortie") && obj_GameManager.launch_crisis_boss_sortie))) {
    enemy_ai_doctrine = "APEX";
    enemy_ai_doctrine_label = "OMEGA ARCHEO BOSS";
}

// Early Tactical Combat Log Initialization (used during unit/theater setup below)
combat_log = [
    "GRAND-SCALE ISOMETRIC COMBAT INITIALIZED // SECTOR 4 MINING CLAIM",
    ">> THEATER ESCALATION: " + (instance_exists(obj_GameManager) ? obj_GameManager.timeline_era_name : "Early War") + " (Era " + (instance_exists(obj_GameManager) ? string(obj_GameManager.timeline_era) : "1") + ")",
    ">> TACTICAL COMMAND: Arrow Keys/Drag to Pan, Wheel to Zoom, TAB to cycle units, [F] to rotate perspective!"
];

add_log = function(_msg) {
    array_push(combat_log, _msg);
    if (array_length(combat_log) > 8) {
        array_delete(combat_log, 0, 1);
    }
};

// 2. Combat State Machine Enums & Variables
enum COMBAT_STATE {
    PLAYER_PHASE,
    MOVE_MODE,
    TARGET_MODE,
    WEAPON_PICKER,
    BATTLE_FORECAST,
    CLASH_PROMPT,
    ATTACK_EXECUTION,
    AI_PHASE,
    AUTO_SIM,
    VICTORY_AAR,
    DEFEAT_AAR,
    NEMESIS_INCURSION,
    DEPLOYMENT_DECK,
    EW_PING_MODE
}

clash_prompt = {
    active: false,
    attacker: undefined,
    defender: undefined,
    weapon: undefined,
    dist: 1,
    atk_stack: [],
    stance: "VOLLEY"
};

auto_counter_enabled = true;
weapon_override_mode = "AUTO"; // "AUTO" | "RANGED" | "MELEE" | "SPECIAL"
move_undo_batch_counter = 0;
weapon_picker_hover = -1;
battle_forecast = {
    active: false,
    is_enemy_phase: false,
    attacker: undefined,
    defender: undefined,
    weapon: undefined,
    dist: 1,
    atk_stack: undefined,
    counter_options: [],
    counter_sel_idx: -1,
    reaction_mode: "COUNTER",
    just_opened: false
};

state = COMBAT_STATE.PLAYER_PHASE;
state_timer = 0;
turn_number = 1;
screen_shake = 0.0;
auto_combat_enabled = false;
auto_combat_timer = 0;
auto_sim_step_count = 0;
victory_trauma_checked = false;
aar_rewards_applied = false;
combat_tactics_open = false; // UI Redesign Pass 3: Progressive disclosure for Split/Reorg/Orbital/Auto
spirit_tray_open = false;    // SRW Spirit Command Tray ([K] SKILL)
// Wave 2 Pass K: Squadron Formations, Wingman Support Defense & Carrier Overwatch
active_squad_formation = "NONE"; // "NONE" | "SPEARHEAD_WEDGE" | "AEGIS_PHALANX" | "SKIRMISH_ECW"
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_squad_formation")) {
    active_squad_formation = obj_GameManager.active_squad_formation;
}
carrier_overwatch_turns = 0;
support_guard_vfx = { active: false, timer: 0, max_timer: 45, gc: 0, gr: 0, tc: 0, tr: 0 };
ciws_flak_fx = [];
// USN-X Hephaestus Orbital Fire Support State (Online when Flagship is <= 1 hop from battle sector!)
orbital_support_in_range = false;
orbital_charges_left = 0;
orbital_fx = { active: false, c: 0, r: 0, timer: 0, max_timer: 54 };
if (instance_exists(obj_GameManager)) {
    obj_GameManager.ensure_flagship_nav_fields();
    var _ob_ctx = variable_instance_exists(obj_GameManager, "active_combat_context") ? obj_GameManager.active_combat_context : undefined;
    var _ob_sid = (is_struct(_ob_ctx) && variable_struct_exists(_ob_ctx, "sector_id")) ? _ob_ctx.sector_id : "";
    var _ob_hops = (_ob_sid != "") ? obj_GameManager.get_hephaestus_hop_dist(_ob_sid) : 0;
    var _is_board = (is_struct(_ob_ctx) && string_pos("HEPHAESTUS", string_upper(_ob_ctx[$ "sector_name"] ?? "")) > 0);
    if (_ob_hops <= 1 || _is_board || obj_GameManager.tutorial_step <= 4) {
        orbital_support_in_range = true;
        var _wt = (variable_struct_exists(obj_GameManager.flagship, "upgrades") && variable_struct_exists(obj_GameManager.flagship.upgrades, "weapons_tier")) ? obj_GameManager.flagship.upgrades.weapons_tier : 1;
        orbital_charges_left = (_wt >= 3) ? 2 : 1;
    }
}
selected_combat_stance = "VOLLEY"; // Gihren's Greed Combat Stance (VOLLEY / CHARGE / DEFEND)
twin_attack_armed = false;
twin_ui_hovered = false;
trial_max_single_hit = 0;          // Tracks peak allied hit damage during Military Adoption Trials
trial_bark_ricochet = false;       // One-shot Shocked Observer barks during Live Trials
trial_bark_speed = false;
trial_bark_kill = false;
queued_attack_orders = [];         // Gihren's Greed Simultaneous Order Queue (executed on End Turn!)
executing_queued_orders = false;

/// @function resolve_unit_pilot_portrait(_pname_raw, _u)
/// @description Resolves the canonical spr_portrait_* asset for a combat unit or pilot name without hijacking non-player titles (A-157).
resolve_unit_pilot_portrait = function(_pname_raw, _u = undefined) {
    var _pname = string(_pname_raw ?? "");
    var _cmdr_port_res = (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && is_numeric(obj_GameManager.player_commander.portrait_asset) && obj_GameManager.player_commander.portrait_asset != noone && sprite_exists(obj_GameManager.player_commander.portrait_asset)) ? obj_GameManager.player_commander.portrait_asset : spr_portrait_commander_silhouette;
    var _is_plr_u = (is_struct(_u) && (variable_struct_get(_u, "pilot_is_player") ?? false));
    if (_is_plr_u) {
        return ((variable_struct_exists(_u, "portrait") && is_numeric(_u.portrait) && _u.portrait != noone && sprite_exists(_u.portrait)) ? _u.portrait : _cmdr_port_res);
    }
    if (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && _pname == obj_GameManager.player_commander.name && (!is_struct(_u) || _is_plr_u)) {
        return _cmdr_port_res;
    }

    if (is_struct(_u)) {
        if (variable_struct_exists(_u, "portrait") && is_numeric(_u.portrait) && _u.portrait != noone && sprite_exists(_u.portrait)) {
            return _u.portrait;
        }
        if (variable_struct_exists(_u, "portrait_asset")) {
            if (is_numeric(_u.portrait_asset) && _u.portrait_asset != noone && sprite_exists(_u.portrait_asset)) return _u.portrait_asset;
            if (is_string(_u.portrait_asset) && _u.portrait_asset != "") {
                var _upa_spr = asset_get_index(_u.portrait_asset);
                if (_upa_spr != -1 && sprite_exists(_upa_spr)) return _upa_spr;
            }
        }
        var _up_st = variable_struct_get(_u, "pilot_struct");
        if (is_struct(_up_st)) {
            if (variable_struct_exists(_up_st, "portrait") && is_numeric(_up_st.portrait) && _up_st.portrait != noone && sprite_exists(_up_st.portrait)) return _up_st.portrait;
            if (variable_struct_exists(_up_st, "portrait_asset")) {
                if (is_numeric(_up_st.portrait_asset) && _up_st.portrait_asset != noone && sprite_exists(_up_st.portrait_asset)) return _up_st.portrait_asset;
                if (is_string(_up_st.portrait_asset) && _up_st.portrait_asset != "") {
                    var _ups_spr = asset_get_index(_up_st.portrait_asset);
                    if (_ups_spr != -1 && sprite_exists(_ups_spr)) return _ups_spr;
                }
            }
        }
        var _ucid = string(variable_struct_get(_u, "character_id") ?? (variable_struct_get(_u, "pilot_id") ?? ""));
        if (_ucid != "" && instance_exists(obj_NemesisManager)) {
            var _uch = obj_NemesisManager.get_character(_ucid);
            if (is_struct(_uch)) {
                var _uch_spr = scr_nemesis_resolve_portrait_sprite(_uch, false);
                if (is_numeric(_uch_spr) && _uch_spr != noone && _uch_spr != -1 && sprite_exists(_uch_spr)) return _uch_spr;
            }
        }
    }

    if (string_pos("Marcus Vance", _pname) > 0 || (is_struct(_u) && ((_u[$ "character_id"] ?? "") == "pilot_terran_vance_starter" || (_u[$ "pilot_id"] ?? "") == "pilot_terran_vance_starter"))) return spr_portrait_commander_male;
    if (string_pos("Rostova", _pname) > 0 || (is_struct(_u) && ((_u[$ "character_id"] ?? "") == "pilot_terran_rostova" || (_u[$ "pilot_id"] ?? "") == "pilot_terran_rostova"))) return spr_portrait_commander_female;
    if (string_pos("Torval", _pname) > 0) return spr_portrait_torval;
    if (string_pos("Kuroda", _pname) > 0) return spr_portrait_kuroda;
    if (string_pos("Elysium", _pname) > 0) return spr_portrait_elysium;
    if (string_pos("Briggs", _pname) > 0) return spr_portrait_briggs;
    if (string_pos("Zhao", _pname) > 0) return spr_portrait_zhao;
    if (string_pos("Jackal", _pname) > 0 || string_pos("Jax", _pname) > 0) return spr_portrait_jackal;
    if (string_pos("Jinbo", _pname) > 0) return spr_portrait_null07;
    if (string_pos("Jin", _pname) > 0) return spr_portrait_jin;
    if (string_pos("Cole", _pname) > 0) return spr_portrait_cole;
    if (string_pos("Nadia", _pname) > 0) return spr_portrait_nadia;
    if (string_pos("Deborah Vance", _pname) > 0 || (is_struct(_u) && (_u[$ "character_id"] ?? "") == "char_terran_vance")) return spr_portrait_vance;
    if (string_pos("Vance", _pname) > 0) return spr_portrait_vance;
    if (string_pos("Cruz", _pname) > 0) return spr_portrait_cruz;
    if (string_pos("Cassian", _pname) > 0) return spr_portrait_cassian;
    if (string_pos("Renzo", _pname) > 0) return spr_portrait_renzo;
    if (string_pos("Sorren", _pname) > 0) return spr_portrait_sorren;
    if (string_pos("Null-07", _pname) > 0 || string_pos("NULL", _pname) > 0) return spr_portrait_null07;
    if (string_pos("Hephaestus", _pname) > 0 || (is_struct(_u) && (string_pos("hephaestus", string_lower(string(_u[$ "id"] ?? ""))) > 0 || string_pos("hephaestus", string_lower(string(_u[$ "mech_type"] ?? ""))) > 0))) return spr_portrait_hephaestus_os;

    if (!is_struct(_u) || _is_plr_u) {
        if (string_pos("Commander", _pname) > 0 || string_pos("Captain", _pname) > 0 || string_pos("Operator", _pname) > 0 || string_pos("Shadow", _pname) > 0 || string_pos("Player", _pname) > 0 || string_pos("Acting Pilot", _pname) > 0 || string_pos("Scrapper", _pname) > 0) return _cmdr_port_res;
    }

    if (is_struct(_u)) {
        var _fb_ref = variable_struct_get(_u, "pilot_struct");
        if (!is_struct(_fb_ref)) {
            var _fb_cid = string(variable_struct_get(_u, "character_id") ?? (variable_struct_get(_u, "pilot_id") ?? ""));
            if (_fb_cid != "") _fb_ref = _fb_cid;
        }
        if (!is_undefined(_fb_ref)) {
            return scr_nemesis_resolve_portrait_sprite(_fb_ref, false);
        }
    }
    return spr_portrait_commander_male;
};

queue_attack_order = function(_atk, _def, _wpn, _stance) {
    if (is_undefined(_atk) || is_undefined(_def) || is_undefined(_wpn)) return false;
    // Replace any existing queued order for this attacker so player can freely adjust plans
    for (var qi = array_length(queued_attack_orders) - 1; qi >= 0; qi--) {
        if (queued_attack_orders[qi].attacker == _atk) {
            array_delete(queued_attack_orders, qi, 1);
        }
    }
    var _dist = calculate_distance(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
    var _stk = get_stack_at_tile(_atk.grid_c, _atk.grid_r, _atk.team);
    array_push(queued_attack_orders, {
        attacker: _atk,
        defender: _def,
        weapon: _wpn,
        dist: _dist,
        atk_stack: _stk,
        stance: _stance
    });
    scr_audio_play_ui("confirm");
    add_log("[ORDER QUEUED] " + _atk.callsign + " locked onto " + _def.callsign + " [" + _stance + "] - Press [SPACE] to EXECUTE!");
    return true;
};

pop_and_execute_next_order = function() {
    while (array_length(queued_attack_orders) > 0) {
        var _ord = queued_attack_orders[0];
        array_delete(queued_attack_orders, 0, 1);
        if (is_undefined(_ord.attacker) || is_undefined(_ord.defender)) continue;
        if (_ord.attacker.is_destroyed || _ord.defender.is_destroyed) continue;
        var _cur_dist = calculate_distance(_ord.attacker.grid_c, _ord.attacker.grid_r, _ord.defender.grid_c, _ord.defender.grid_r);
        var _cur_stk = get_stack_at_tile(_ord.attacker.grid_c, _ord.attacker.grid_r, _ord.attacker.team);
        if (array_length(_cur_stk) == 1) {
            if (_ord.attacker[$ "has_acted"] ?? false) continue;
            var _chk_ord = can_unit_use_weapon(_ord.attacker, _ord.weapon, _cur_dist, _ord.defender, false);
            if (!_chk_ord.ok) continue;
        }

        open_clash_prompt(_ord.attacker, _ord.defender, _ord.weapon, _cur_dist, _cur_stk);
        resolve_clash_prompt(_ord.stance);
        return true;
    }
    // All queued allied orders finished -> transition seamlessly to Enemy AI Phase!
    executing_queued_orders = false;
    add_log("[EXECUTION COMPLETE] Allied orders resolved - Enemy battlegroup responding!");
    state = COMBAT_STATE.AI_PHASE;
    ai_action_timer = 0;
    ai_unit_index = 0;
    return false;
};

begin_turn_execution = function() {
    if (array_length(queued_attack_orders) > 0) {
        executing_queued_orders = true;
        add_log("[EXECUTE TURN] Executing " + string(array_length(queued_attack_orders)) + " queued combat order(s)!");
        pop_and_execute_next_order();
    } else {
        executing_queued_orders = false;
        add_log("[TURN END] Initiative passed to hostile battlegroup.");
        state = COMBAT_STATE.AI_PHASE;
        ai_action_timer = 0;
        ai_unit_index = 0;
    }
};
ai_action_timer = 0;
ai_unit_index = 0;
captured_pows = []; // Battlefield captured enemy pilot escape pods (Doc 51)

// 2b. Nemesis Drop-Pod Atmospheric Ambush Incursion (Document 19, Phase 4)
nemesis_incursion_checked = false;
nemesis_incursion_active = false;
nemesis_incursion_turn = irandom_range(3, 4);
nemesis_incursion_state = 0; // 0=Warning Siren, 1=Atmospheric Descent Streak, 2=Impact Detonation & Shockwave, 3=Comms Intercom Bark, 4=Complete
nemesis_incursion_timer = 0;

incursion_data = {
    nemesis_id: "",
    nemesis_name: "",
    callsign: "",
    faction_id: "faction_syndicate",
    preferred_chassis: "HYE-03",
    portrait_asset: spr_portrait_cruz,
    bark_dialogue: "",
    target_unit_id: "ALLIED_0",
    target_c: 10,
    target_r: 10,
    pod_altitude: 650.0,
    impact_fx_played: false
};

// Milestone 55: Mid-Battle Tactical Radio Incursion & Interactive Directives
mid_battle_incursion_triggered = false;
mid_battle_incursion_turn = 3;

trigger_mid_battle_tactical_incursion = function() {
    if (mid_battle_incursion_triggered) return;
    mid_battle_incursion_triggered = true;
    
    var _mgr = id;
    var _dirs = [
        {
            text: "1. [ORBITAL BARRAGE: 35 DMG]",
            action: method({ mgr: _mgr }, function() {
                mgr.screen_shake = 16.0;
                mgr.add_log("[TACTICAL DIRECTIVE] Flagship Orbital Kinetic Barrage struck grid! 35 AoE Damage delivered!");
                for (var u = 0; u < array_length(mgr.units); u++) {
                    if (mgr.units[u].team == "HOSTILE" && !mgr.units[u].is_destroyed) {
                        mgr.units[u].components.torso.cur = max(0, mgr.units[u].components.torso.cur - 35);
                        if (variable_struct_exists(mgr.units[u], "hp")) mgr.units[u].hp = mgr.units[u].components.torso.cur;
                        if (mgr.units[u].components.torso.cur <= 0) {
                            mgr.trigger_unit_destruction_fx(mgr.units[u]);
                            mgr.check_combat_resolution();
                        }
                        break;
                    }
                }
            })
        },
        {
            text: "2. [FOCUS TELEMETRY: +15% ACC]",
            action: method({ mgr: _mgr }, function() {
                mgr.add_log("[TACTICAL DIRECTIVE] Squadron Synchronized Target Lock! +15% Accuracy & +25 EN to all units!");
                for (var u = 0; u < array_length(mgr.units); u++) {
                    if (mgr.units[u].team == "ALLIED" && !mgr.units[u].is_destroyed) {
                        mgr.units[u].accuracy += 15;
                        var _umax_en = mgr.units[u][$ "max_en"] ?? 160;
                        mgr.units[u].en = min(_umax_en, (mgr.units[u][$ "en"] ?? _umax_en) + 25);
                    }
                }
            })
        },
        {
            text: "3. [NEURO-JAM: -20% ENEMY EVA]",
            action: method({ mgr: _mgr }, function() {
                mgr.add_log("[TACTICAL DIRECTIVE] Electronic Jamming Shunt broadcast! Hostile Evasion reduced by -20%!");
                for (var u = 0; u < array_length(mgr.units); u++) {
                    if (mgr.units[u].team == "HOSTILE") {
                        mgr.units[u].evasion = max(0, mgr.units[u].evasion - 20);
                    }
                }
            })
        }
    ];
    
    scr_vn_trigger_combat_intercom(
        "HEPHAESTUS OS",
        noone,
        "Hostile heavy strike wings are saturating comms channels. USN-X Hephaestus fire-control is online. Select immediate combat directive.",
        9999,
        make_color_rgb(255, 180, 40),
        _dirs
    );
};

evaluate_nemesis_incursion = function() {
    // Hard-block Nemesis / Ace incursions during the opening tutorial / boarding battle (A-082 / A-121)
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) {
        if ((variable_struct_get(obj_GameManager.active_combat_context, "is_prologue") == true) || (variable_struct_get(obj_GameManager.active_combat_context, "is_boarding_defense") == true)) {
            nemesis_incursion_checked = true;
            return false;
        }
    }
    // Carrier Aegis Point-Defense Research Hook (tech_ship_aegis_pd)
    var _aegis_def = scr_research_get_bonus("ship_ambush_def");
    if (_aegis_def > 0 && random(1.0) < (_aegis_def * 2.0)) {
        add_log("[CARRIER AEGIS CIWS] 40mm Flak intercepted hostile drop-pod in upper orbit! Ambush aborted.");
        return false;
    }

    var _candidate = undefined;
    var _nem_mgr = instance_exists(obj_NemesisManager) ? obj_NemesisManager : undefined;

    if (!is_undefined(_nem_mgr) && array_length(_nem_mgr.active_nemeses) > 0) {
        var _list = _nem_mgr.active_nemeses;
        var _gm_inst = instance_exists(obj_GameManager) ? obj_GameManager : undefined;
        for (var _ni = 0; _ni < array_length(_list); _ni++) {
            var _pick_entry = _list[_ni];
            var _sp_id = variable_struct_get(_pick_entry, "sponsor_corp") ?? "";
            if (_sp_id != "" && !is_undefined(_gm_inst) && variable_struct_exists(_gm_inst.rival_corporations, _sp_id)) {
                var _sp_rc = variable_struct_get(_gm_inst.rival_corporations, _sp_id);
                if (is_struct(_sp_rc) && ((variable_struct_get(_sp_rc, "player_equity_pct") ?? 0) >= 55.0 || (_sp_rc.is_acquired ?? false))) {
                    continue;
                }
            }
            _candidate = _nem_mgr.get_character(_pick_entry.pilot_id);
            if (!is_undefined(_candidate)) break;
        }
    }

    if (is_undefined(_candidate)) {
        if (!is_undefined(_nem_mgr)) {
            _candidate = _nem_mgr.get_character("pilot_syndicate_jackal");
            if (is_undefined(_candidate)) _candidate = _nem_mgr.get_character("pilot_zaibatsu_null07");
        }
    }

    if (is_undefined(_candidate)) {
        _candidate = {
            id: "pilot_syndicate_jackal",
            name: "Jax 'Jackal' Vance",
            callsign: "JACKAL",
            faction_id: "faction_syndicate",
            preferred_chassis: "HYE-03",
            role: "Reaver Pirate Ace",
            morale: 90,
            combat_trauma_mode: "berserker_rage"
        };
    }

    // Determine target landing zone: offset 3-5 tiles from player flagship
    var _cmd_c = 10;
    var _cmd_r = 10;
    for (var u = 0; u < array_length(units); u++) {
        if (units[u].team == "ALLIED" && !units[u].is_destroyed) {
            _cmd_c = units[u].grid_c;
            _cmd_r = units[u].grid_r;
            break;
        }
    }

    var _offset_c = irandom_range(3, 5) * (choose(-1, 1));
    var _offset_r = irandom_range(3, 5) * (choose(-1, 1));
    var _land_c = clamp(_cmd_c + _offset_c, 2, grid_cols - 3);
    var _land_r = clamp(_cmd_r + _offset_r, 2, grid_rows - 3);

    incursion_data.nemesis_id = _candidate.id;
    incursion_data.nemesis_name = _candidate.name;
    incursion_data.callsign = _candidate.callsign;
    incursion_data.faction_id = _candidate[$ "current_faction_id"] ?? _candidate.faction_id;
    incursion_data.preferred_chassis = _candidate[$ "preferred_chassis"] ?? "HYE-03";
    incursion_data.target_c = _land_c;
    incursion_data.target_r = _land_r;
    incursion_data.pod_altitude = 650.0;
    incursion_data.impact_fx_played = false;

    // Resolve portrait asset via candidate record / nemesis resolver before faction fallback (A-159)
    var _port = spr_portrait_cruz;
    var _cand_nm = string(_candidate[$ "name"] ?? (_candidate[$ "callsign"] ?? ""));
    var _cand_port = scr_nemesis_resolve_portrait_sprite(_candidate, false);
    var _used_cand_port = (is_numeric(_cand_port) && _cand_port != noone && _cand_port != -1 && sprite_exists(_cand_port));
    if (_used_cand_port && (_cand_port != spr_portrait_cole || string_pos("cole", string_lower(_cand_nm)) > 0)) {
        _port = _cand_port;
    } else if (variable_instance_exists(id, "resolve_unit_pilot_portrait")) {
        var _u_port = resolve_unit_pilot_portrait(_cand_nm, _candidate);
        if (is_numeric(_u_port) && _u_port != noone && _u_port != -1 && sprite_exists(_u_port) && _u_port != spr_portrait_commander_male) {
            _port = _u_port;
        } else if (_used_cand_port) {
            _port = _cand_port;
        }
    } else if (_used_cand_port) {
        _port = _cand_port;
    }
    incursion_data.portrait_asset = _port;

    // Contextual dialogue bark
    var _trauma = _candidate[$ "combat_trauma_mode"] ?? "";
    if (_trauma == "berserker_rage") {
        incursion_data.bark_dialogue = "You took what was mine! I don't care about Earth's treaty - your squad dies in this trench!";
    } else if (_trauma == "suicidal_charge") {
        incursion_data.bark_dialogue = "I locked my reactor override before atmospheric re-entry. We both burn together!";
    } else {
        incursion_data.bark_dialogue = "Mercenary! You thought that fusion flare took me out? I've tracked your telemetry down to this crater!";
    }

    nemesis_incursion_active = true;
    add_log("[RADAR SIREN] HIGH-VELOCITY RE-ENTRY DETECTED: Capsule impact at Grid (" + string(_land_c) + ", " + string(_land_r) + ")!");
    return true;
};

// 3. Multi-Map System: Earth & Space Theaters with Dynamic Elevation & Terrain (24 Maps)
current_map_id = 0;

map_definitions = [
    {
        id: 0,
        name: "SECTOR 4 MINING OUTPOST",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Terraced excavation quarry with haulage roads, rock shelves, and heavy machinery.",
        bg_col: make_color_rgb(18, 14, 12),
        grid_col_base: make_color_rgb(34, 28, 22),
        grid_col_elev1: make_color_rgb(52, 44, 34),
        grid_col_elev2: make_color_rgb(72, 62, 48),
        cliff_col_se: make_color_rgb(26, 20, 16),
        cliff_col_sw: make_color_rgb(16, 12, 10),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // GRAVITY: 1.0G // EARTH QUARRY]"
    },
    {
        id: 1,
        name: "NEO-VERONA COASTAL RUINS",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Sunken highway overpasses, deep seawater canals, and concrete seawall redoubts.",
        bg_col: make_color_rgb(8, 18, 26),
        grid_col_base: make_color_rgb(14, 38, 52),
        grid_col_elev1: make_color_rgb(28, 54, 66),
        grid_col_elev2: make_color_rgb(46, 76, 88),
        cliff_col_se: make_color_rgb(10, 26, 36),
        cliff_col_sw: make_color_rgb(6, 16, 22),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // COASTAL SEAWALL // WATER CANALS]"
    },
    {
        id: 2,
        name: "VOLCANIC CALDERA RIDGE",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Molten slag channels, obsidian basalt plateaus, and sulfur geothermal vents.",
        bg_col: make_color_rgb(24, 10, 8),
        grid_col_base: make_color_rgb(42, 22, 18),
        grid_col_elev1: make_color_rgb(64, 32, 24),
        grid_col_elev2: make_color_rgb(88, 45, 30),
        cliff_col_se: make_color_rgb(32, 14, 10),
        cliff_col_sw: make_color_rgb(18, 8, 6),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // MOLTEN SLAG RUNOFF // BASALT RIDGE]"
    },
    {
        id: 3,
        name: "GLACIAL CREVASSE PASS",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Frozen tundra ice, bottomless glacial chasms, and slippery pack-ice bridges.",
        bg_col: make_color_rgb(12, 20, 28),
        grid_col_base: make_color_rgb(28, 48, 65),
        grid_col_elev1: make_color_rgb(45, 72, 95),
        grid_col_elev2: make_color_rgb(70, 105, 135),
        cliff_col_se: make_color_rgb(20, 35, 48),
        cliff_col_sw: make_color_rgb(12, 22, 32),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // SUB-ZERO BLIZZARD // GLACIAL CREVASSE]"
    },
    {
        id: 4,
        name: "VERDANT JUNGLE DELTA",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Winding tropical river basins, submerged mangrove mud, and karst limestone bluffs.",
        bg_col: make_color_rgb(10, 18, 12),
        grid_col_base: make_color_rgb(22, 42, 24),
        grid_col_elev1: make_color_rgb(36, 62, 38),
        grid_col_elev2: make_color_rgb(52, 85, 54),
        cliff_col_se: make_color_rgb(16, 30, 18),
        cliff_col_sw: make_color_rgb(10, 18, 12),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // TROPICAL CANOPY // RIVER DELTA]"
    },
    {
        id: 5,
        name: "SAHARA DUNE REFINERY",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Crushed sandstone flats, heavy industrial oil pipelines, and elevated extraction derricks.",
        bg_col: make_color_rgb(24, 18, 10),
        grid_col_base: make_color_rgb(50, 38, 22),
        grid_col_elev1: make_color_rgb(75, 58, 35),
        grid_col_elev2: make_color_rgb(105, 82, 50),
        cliff_col_se: make_color_rgb(38, 28, 16),
        cliff_col_sw: make_color_rgb(22, 16, 10),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // SANDSTORM HAZE // PIPELINE CORRIDOR]"
    },
    {
        id: 6,
        name: "MEGA-CITY SECTOR 9 GRID",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Urban skyscraper foundations, wide concrete avenues, and collapsed overpass debris.",
        bg_col: make_color_rgb(14, 16, 20),
        grid_col_base: make_color_rgb(30, 35, 44),
        grid_col_elev1: make_color_rgb(48, 55, 68),
        grid_col_elev2: make_color_rgb(70, 80, 98),
        cliff_col_se: make_color_rgb(22, 26, 34),
        cliff_col_sw: make_color_rgb(14, 16, 22),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // HIGH-RISE DOWNTOWN // METROPOLITAN GRID]"
    },
    {
        id: 7,
        name: "SUBTERRANEAN MAGMA VAULT",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Underground crust geothermal facility with glowing slag rivers and titanium bridges.",
        bg_col: make_color_rgb(20, 8, 6),
        grid_col_base: make_color_rgb(38, 18, 14),
        grid_col_elev1: make_color_rgb(58, 28, 22),
        grid_col_elev2: make_color_rgb(82, 40, 30),
        cliff_col_se: make_color_rgb(28, 12, 10),
        cliff_col_sw: make_color_rgb(16, 8, 6),
        ambient_tag: "[SUB-CRUST CHAMBER // GEOTHERMAL DRILL // MAGMA TRENCH]"
    },
    {
        id: 8,
        name: "ABANDONED SPACEPORT TERMINAL",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Blast-scored aerospace tarmac runways, ferrocrete hangars, and gantry rail systems.",
        bg_col: make_color_rgb(16, 18, 22),
        grid_col_base: make_color_rgb(32, 38, 48),
        grid_col_elev1: make_color_rgb(50, 58, 72),
        grid_col_elev2: make_color_rgb(72, 84, 102),
        cliff_col_se: make_color_rgb(24, 28, 36),
        cliff_col_sw: make_color_rgb(14, 16, 22),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // AEROSPACE TARMAC // BLAST DEFLECTORS]"
    },
    {
        id: 9,
        name: "IRRADIATED SALT FLATS",
        theater: "EARTH",
        category: "EARTH",
        gravity: 1.0,
        desc: "Corrosive white alkali salt crust, brine drainage pools, and sunken trench bunkers.",
        bg_col: make_color_rgb(22, 20, 24),
        grid_col_base: make_color_rgb(46, 44, 52),
        grid_col_elev1: make_color_rgb(68, 66, 78),
        grid_col_elev2: make_color_rgb(94, 92, 108),
        cliff_col_se: make_color_rgb(34, 32, 40),
        cliff_col_sw: make_color_rgb(20, 18, 24),
        ambient_tag: "[ATMOSPHERE: 1.0 ATM // CORROSIVE ALKALI // BRINE CANAL]"
    },
    {
        id: 10,
        name: "HELIOS-7 ORBITAL ARRAY",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.0,
        desc: "Deep space truss catwalks, vacuum chasms, and glowing solar collector spires.",
        bg_col: make_color_rgb(4, 6, 14),
        grid_col_base: make_color_rgb(6, 10, 18),
        grid_col_elev1: make_color_rgb(22, 38, 62),
        grid_col_elev2: make_color_rgb(38, 66, 105),
        cliff_col_se: make_color_rgb(14, 22, 36),
        cliff_col_sw: make_color_rgb(8, 12, 20),
        ambient_tag: "[VACUUM ZERO-G // SPACE VERNIES REQUIRED // SOLAR SPIRE]"
    },
    {
        id: 11,
        name: "ASTEROID SYNDICATE FORTRESS",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.15,
        desc: "Hollow lunar asteroid with molten slag drainage trenches and heavy mining drills.",
        bg_col: make_color_rgb(14, 8, 8),
        grid_col_base: make_color_rgb(32, 16, 14),
        grid_col_elev1: make_color_rgb(46, 28, 24),
        grid_col_elev2: make_color_rgb(68, 42, 32),
        cliff_col_se: make_color_rgb(22, 12, 10),
        cliff_col_sw: make_color_rgb(12, 8, 6),
        ambient_tag: "[VACUUM LOW-G 0.15G // MOLTEN SLAG RUNOFF // REBAR BUNKER]"
    },
    {
        id: 12,
        name: "COLONY CYLINDER SHELL",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.9,
        desc: "Centrifugal curved interior hull grid, artificial waterways, and maglev rails.",
        bg_col: make_color_rgb(10, 14, 20),
        grid_col_base: make_color_rgb(24, 34, 46),
        grid_col_elev1: make_color_rgb(40, 56, 75),
        grid_col_elev2: make_color_rgb(60, 82, 108),
        cliff_col_se: make_color_rgb(18, 26, 36),
        cliff_col_sw: make_color_rgb(10, 16, 22),
        ambient_tag: "[CENTRIFUGAL 0.90G // COLONY INTERIOR // ARTIFICIAL WATERWAY]"
    },
    {
        id: 13,
        name: "LUNAR REGOLITH CRATER",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.16,
        desc: "Low-G 0.16G fine basalt dust crater, boulder scree, and subterranean hab airlocks.",
        bg_col: make_color_rgb(8, 8, 12),
        grid_col_base: make_color_rgb(24, 24, 32),
        grid_col_elev1: make_color_rgb(42, 42, 54),
        grid_col_elev2: make_color_rgb(64, 64, 80),
        cliff_col_se: make_color_rgb(18, 18, 24),
        cliff_col_sw: make_color_rgb(10, 10, 14),
        ambient_tag: "[VACUUM LOW-G 0.16G // LUNAR DUST // REGOLITH SCREE]"
    },
    {
        id: 14,
        name: "DERELICT FLEET GRAVEYARD",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.0,
        desc: "Scattered battleship hulks, sheared armor plate bridges, and cosmic void rifts.",
        bg_col: make_color_rgb(6, 6, 12),
        grid_col_base: make_color_rgb(16, 18, 28),
        grid_col_elev1: make_color_rgb(32, 36, 52),
        grid_col_elev2: make_color_rgb(52, 58, 82),
        cliff_col_se: make_color_rgb(20, 22, 34),
        cliff_col_sw: make_color_rgb(10, 12, 20),
        ambient_tag: "[VACUUM ZERO-G // WARSHIP HULL GRAVEYARD // VOID RIFTS]"
    },
    {
        id: 15,
        name: "SPACE ELEVATOR RING TERMINAL",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.0,
        desc: "Geostationary circular platform, vertical tether vacuum shaft, and docking berths.",
        bg_col: make_color_rgb(6, 10, 16),
        grid_col_base: make_color_rgb(20, 30, 44),
        grid_col_elev1: make_color_rgb(36, 52, 74),
        grid_col_elev2: make_color_rgb(58, 80, 112),
        cliff_col_se: make_color_rgb(22, 32, 48),
        cliff_col_sw: make_color_rgb(12, 18, 28),
        ambient_tag: "[GEO-ORBITAL 0.0G // ELEVATOR RING // DOCKING GANTRY]"
    },
    {
        id: 16,
        name: "COMET CORE ICE QUARRY",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.05,
        desc: "Micro-gravity 0.05G hydrocarbon ice spires and deep sublimation gas crevasses.",
        bg_col: make_color_rgb(8, 14, 20),
        grid_col_base: make_color_rgb(22, 38, 52),
        grid_col_elev1: make_color_rgb(38, 62, 84),
        grid_col_elev2: make_color_rgb(60, 92, 122),
        cliff_col_se: make_color_rgb(20, 34, 48),
        cliff_col_sw: make_color_rgb(10, 18, 28),
        ambient_tag: "[MICRO-G 0.05G // HYDROCARBON ICE SPIRES // SUBLIMATION RIFT]"
    },
    {
        id: 17,
        name: "LAGRANGE-5 LOGISTICS HUB",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.0,
        desc: "Orbital container freight stacks, automated cargo tracks, and solar sail berths.",
        bg_col: make_color_rgb(8, 10, 16),
        grid_col_base: make_color_rgb(26, 32, 46),
        grid_col_elev1: make_color_rgb(44, 54, 76),
        grid_col_elev2: make_color_rgb(68, 82, 112),
        cliff_col_se: make_color_rgb(24, 30, 44),
        cliff_col_sw: make_color_rgb(12, 16, 26),
        ambient_tag: "[LAGRANGE L5 0.0G // FREIGHT CONTAINER STACKS // CARGO BERTH]"
    },
    {
        id: 18,
        name: "DEEP VOID COMMS RELAY",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.0,
        desc: "High-gain antenna arrays, sensor dishes, cantilevered spars, and sheer void dropoffs.",
        bg_col: make_color_rgb(4, 5, 10),
        grid_col_base: make_color_rgb(14, 16, 26),
        grid_col_elev1: make_color_rgb(28, 34, 52),
        grid_col_elev2: make_color_rgb(48, 58, 86),
        cliff_col_se: make_color_rgb(18, 22, 36),
        cliff_col_sw: make_color_rgb(8, 10, 18),
        ambient_tag: "[DEEP VOID 0.0G // SATELLITE COMMS RELAY // ANTENNA SPAR]"
    },
    {
        id: 19,
        name: "SOLAR MIRROR SWARM STATION",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.0,
        desc: "Gleaming gold collector baffles, thermal radiator fins, and vacuum chasms.",
        bg_col: make_color_rgb(14, 12, 6),
        grid_col_base: make_color_rgb(36, 32, 18),
        grid_col_elev1: make_color_rgb(58, 52, 28),
        grid_col_elev2: make_color_rgb(85, 76, 42),
        cliff_col_se: make_color_rgb(30, 26, 14),
        cliff_col_sw: make_color_rgb(16, 14, 8),
        ambient_tag: "[SOLAR ORBIT 0.0G // THERMAL RADIATOR BAFFLE // GOLD MIRRORS]"
    },
    {
        id: 20,
        name: "TEST: ELEVATION BENCHMARK RANGE",
        theater: "EARTH",
        category: "TEST",
        gravity: 1.0,
        desc: "Tiered ziggurat staircases (Tiers 0, 1, 2, 3) to test climbing AP costs & height advantage.",
        bg_col: make_color_rgb(16, 20, 28),
        grid_col_base: make_color_rgb(30, 42, 58),
        grid_col_elev1: make_color_rgb(48, 66, 90),
        grid_col_elev2: make_color_rgb(72, 96, 128),
        cliff_col_se: make_color_rgb(22, 32, 46),
        cliff_col_sw: make_color_rgb(12, 18, 28),
        ambient_tag: "[CALIBRATION // ELEVATION TIERS 0-3 // CARDINAL RAMPS]"
    },
    {
        id: 21,
        name: "TEST: TERRAIN STRESS RANGE",
        theater: "EARTH",
        category: "TEST",
        gravity: 1.0,
        desc: "6 Parallel testing lanes (Dirt, Road, Rubble, Water, Vacuum, Slag) to verify mobility formulas.",
        bg_col: make_color_rgb(18, 18, 22),
        grid_col_base: make_color_rgb(36, 36, 44),
        grid_col_elev1: make_color_rgb(56, 56, 68),
        grid_col_elev2: make_color_rgb(80, 80, 96),
        cliff_col_se: make_color_rgb(26, 26, 34),
        cliff_col_sw: make_color_rgb(14, 14, 20),
        ambient_tag: "[CALIBRATION // 6 TERRAIN LANES // PROPULSION TEST]"
    },
    {
        id: 22,
        name: "TEST: OBSTACLE & COVER GAUNTLET",
        theater: "EARTH",
        category: "TEST",
        gravity: 1.0,
        desc: "Symmetrical geometric maze of light (25%) and heavy (40%) cover barriers and chokepoints.",
        bg_col: make_color_rgb(20, 16, 24),
        grid_col_base: make_color_rgb(40, 32, 48),
        grid_col_elev1: make_color_rgb(62, 50, 74),
        grid_col_elev2: make_color_rgb(88, 72, 104),
        cliff_col_se: make_color_rgb(28, 22, 36),
        cliff_col_sw: make_color_rgb(16, 12, 22),
        ambient_tag: "[CALIBRATION // LIGHT & HEAVY COVER // CHOKEPOINT CORRIDOR]"
    },
    {
        id: 23,
        name: "TEST: DUEL ARENA PROVING GROUND",
        theater: "EARTH",
        category: "TEST",
        gravity: 1.0,
        desc: "Pristine level tournament platform with 4 corner pillars for clean 1v1 Super Ace duels.",
        bg_col: make_color_rgb(12, 22, 20),
        grid_col_base: make_color_rgb(24, 46, 42),
        grid_col_elev1: make_color_rgb(38, 70, 64),
        grid_col_elev2: make_color_rgb(56, 98, 90),
        cliff_col_se: make_color_rgb(18, 34, 30),
        cliff_col_sw: make_color_rgb(10, 20, 18),
        ambient_tag: "[CALIBRATION // LEVEL 1 TOURNAMENT ARENA // 4 PILLARS]"
    },
    {
        id: 24,
        name: "USN-X HEPHAESTUS // EXTERIOR HULL",
        theater: "SPACE",
        category: "SPACE",
        gravity: 0.0,
        desc: "Armored dorsal foundry hull plating, point-defense flak turrets, and vacuum drop-offs.",
        bg_col: make_color_rgb(5, 8, 16),
        grid_col_base: make_color_rgb(28, 36, 52),
        grid_col_elev1: make_color_rgb(46, 58, 82),
        grid_col_elev2: make_color_rgb(72, 88, 118),
        cliff_col_se: make_color_rgb(20, 26, 38),
        cliff_col_sw: make_color_rgb(10, 14, 22),
        ambient_tag: "[FLAGSHIP SIEGE // HULL EXTERIOR // PD FLAK & VACUUM]"
    }
];

is_flagship_siege_battle = false;
siege_wave = 1;
siege_max_waves = 3;
siege_attacker_faction = "faction_a";
siege_retreat_toast_timer = 0;
art_bug_toast_timer = 0;
art_bug_toast_text = "";

trigger_art_bug_report = function(_note = "F8 hotkey from rm_combat") {
    var _target_u = undefined;
    if (hover_c >= 0 && hover_r >= 0 && hover_c < grid_cols && hover_r < grid_rows) {
        for (var _hi = 0; _hi < array_length(units); _hi++) {
            var _hu = units[_hi];
            if (is_struct(_hu) && !_hu.is_destroyed && _hu.grid_c == hover_c && _hu.grid_r == hover_r) {
                _target_u = _hu;
                break;
            }
        }
    }
    if (is_undefined(_target_u) && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
        _target_u = units[selected_unit_idx];
    }
    if (is_undefined(_target_u) && target_unit_idx >= 0 && target_unit_idx < array_length(units)) {
        _target_u = units[target_unit_idx];
    }

    var _u_callsign = "NONE";
    var _spr_idle_name = "none";
    var _spr_act_name = "none";
    var _port_name = "none";

    if (is_struct(_target_u)) {
        _u_callsign = string(variable_struct_get(_target_u, "callsign") ?? (variable_struct_get(_target_u, "pilot_name") ?? (variable_struct_get(_target_u, "id") ?? "UNKNOWN")));
        var _si = -1;
        if (variable_struct_exists(_target_u, "sprite_idle") && is_numeric(_target_u.sprite_idle) && sprite_exists(_target_u.sprite_idle)) {
            _si = _target_u.sprite_idle;
        } else if (variable_struct_exists(_target_u, "sprite_asset") && is_numeric(_target_u.sprite_asset) && sprite_exists(_target_u.sprite_asset)) {
            _si = _target_u.sprite_asset;
        }
        if (_si != -1 && sprite_exists(_si)) {
            _spr_idle_name = sprite_get_name(_si);
        }
        var _sa = variable_instance_exists(id, "get_unit_sprite") ? get_unit_sprite(_target_u) : _si;
        if (is_numeric(_sa) && _sa != -1 && sprite_exists(_sa)) {
            _spr_act_name = sprite_get_name(_sa);
            if (_spr_idle_name == "none") _spr_idle_name = _spr_act_name;
        }
        var _pa = -1;
        if (variable_struct_exists(_target_u, "portrait_asset") && is_numeric(_target_u.portrait_asset) && sprite_exists(_target_u.portrait_asset)) {
            _pa = _target_u.portrait_asset;
        } else if (variable_struct_exists(_target_u, "portrait") && is_numeric(_target_u.portrait) && sprite_exists(_target_u.portrait)) {
            _pa = _target_u.portrait;
        }
        if (_pa != -1 && sprite_exists(_pa)) {
            _port_name = sprite_get_name(_pa);
        }
    }

    var _room_name = room_get_name(room);
    var _theater_name = variable_instance_exists(id, "resolve_arena_theater") ? string(resolve_arena_theater(-1)) : "UNKNOWN";
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "report_art_bug")) {
        obj_GameManager.report_art_bug(_room_name, _theater_name, _u_callsign, _spr_idle_name, _spr_act_name, _port_name, _note);
    }
    if (variable_instance_exists(id, "add_log")) {
        add_log("[ART BUG REPORT] Logged " + _u_callsign + " (" + _spr_act_name + ") in " + _theater_name + " -> art_bug_reports.json");
    }
    art_bug_toast_timer = 150;
    art_bug_toast_text = "ART BUG LOGGED -> art_bug_reports.json [" + _u_callsign + "]";
    scr_audio_play_ui("confirm");
};

grid_cols = 20;
grid_rows = 20;
tile_w = 64.0;
tile_h = 32.0;
elev_h = 16.0;

grid_elev = array_create(grid_cols);
grid_terrain = array_create(grid_cols);
grid_cover = array_create(grid_cols);
grid_cover_hp = array_create(grid_cols);
grid_hazards = array_create(grid_cols);
grid_hazard_timers = array_create(grid_cols);
grid_base_owner = array_create(grid_cols);
for (var c = 0; c < grid_cols; c++) {
    grid_elev[c] = array_create(grid_rows, 0);
    grid_terrain[c] = array_create(grid_rows, 0);
    grid_cover[c] = array_create(grid_rows, 0);
    grid_cover_hp[c] = array_create(grid_rows, 0);
    grid_hazards[c] = array_create(grid_rows, 0);
    grid_hazard_timers[c] = array_create(grid_rows, 0);
    grid_base_owner[c] = array_create(grid_rows, "NEUTRAL");
}

load_map = function(_map_idx) {
    current_map_id = clamp(_map_idx, 0, array_length(map_definitions) - 1);
    for (var c = 0; c < grid_cols; c++) {
        for (var r = 0; r < grid_rows; r++) {
            grid_elev[c][r] = 0;
            grid_terrain[c][r] = 0;
            grid_cover[c][r] = 0;
        }
    }

    if (current_map_id == 0) {
        // MAP 0: SECTOR 4 MINING OUTPOST (EARTH)
        for (var c = 5; c <= 14; c++) {
            for (var r = 5; r <= 14; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 2;
            }
        }
        for (var c = 8; c <= 11; c++) {
            for (var r = 8; r <= 11; r++) {
                grid_elev[c][r] = 2;
                grid_terrain[c][r] = 1;
            }
        }
        for (var r = 0; r < grid_rows; r++) {
            grid_terrain[9][r] = 1; grid_terrain[10][r] = 1;
        }
        grid_cover[8][8] = 2; grid_cover[11][11] = 2; grid_cover[5][5] = 1; grid_cover[14][14] = 1;
    } else if (current_map_id == 1) {
        // MAP 1: NEO-VERONA COASTAL RUINS (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                var _diag = c + r;
                if (_diag >= 17 && _diag <= 21) {
                    grid_terrain[c][r] = 3; // Water canal
                    grid_elev[c][r] = 0;
                } else {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = (_diag < 17) ? 1 : 2;
                }
                if (c >= 8 && c <= 11 && r >= 8 && r <= 11) {
                    grid_elev[c][r] = 2;
                    grid_terrain[c][r] = 1;
                    grid_cover[c][r] = 1;
                }
            }
        }
        grid_cover[7][7] = 2; grid_cover[12][12] = 2;
    } else if (current_map_id == 2) {
        // MAP 2: VOLCANIC CALDERA RIDGE (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                if (c <= 2 || c >= 17 || r <= 2 || r >= 17) {
                    grid_elev[c][r] = 2;
                    grid_terrain[c][r] = 2;
                }
                if (abs(c - r) <= 1) {
                    grid_terrain[c][r] = 5; // Slag fissure
                    grid_elev[c][r] = 0;
                }
            }
        }
        grid_elev[9][9] = 1; grid_terrain[9][9] = 1;
        grid_elev[10][10] = 1; grid_terrain[10][10] = 1;
        grid_cover[6][6] = 2; grid_cover[13][13] = 2;
    } else if (current_map_id == 3) {
        // MAP 3: GLACIAL CREVASSE PASS (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                if (r <= 2 || r >= 17) grid_elev[c][r] = 2;
                if (c >= 8 && c <= 11) {
                    grid_terrain[c][r] = 4; // Glacial chasm
                    grid_elev[c][r] = 0;
                }
            }
        }
        for (var c = 8; c <= 11; c++) {
            grid_elev[c][5] = 1; grid_terrain[c][5] = 1;
            grid_elev[c][6] = 1; grid_terrain[c][6] = 1;
            grid_elev[c][13] = 1; grid_terrain[c][13] = 1;
            grid_elev[c][14] = 1; grid_terrain[c][14] = 1;
        }
        grid_cover[5][5] = 2; grid_cover[14][14] = 2;
    } else if (current_map_id == 4) {
        // MAP 4: VERDANT JUNGLE DELTA (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                var _riv_r = 8 + floor(sin(c * 0.4) * 3);
                if (abs(r - _riv_r) <= 1) {
                    grid_terrain[c][r] = 3; // River
                    grid_elev[c][r] = 0;
                }
                if ((c >= 2 && c <= 5 && r >= 2 && r <= 5) || (c >= 14 && c <= 17 && r >= 14 && r <= 17)) {
                    grid_elev[c][r] = 2;
                    grid_cover[c][r] = 2;
                }
            }
        }
        grid_elev[9][8] = 1; grid_terrain[9][8] = 1;
        grid_elev[10][8] = 1; grid_terrain[10][8] = 1;
    } else if (current_map_id == 5) {
        // MAP 5: SAHARA DUNE REFINERY (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 0;
                grid_terrain[c][r] = 0;
                if (c == 9 || c == 10 || r == 9 || r == 10) grid_terrain[c][r] = 1; // Pipeline road
                if ((c >= 4 && c <= 6 && r >= 4 && r <= 6) || (c >= 13 && c <= 15 && r >= 13 && r <= 15)) {
                    grid_elev[c][r] = 1;
                    grid_cover[c][r] = 2;
                }
            }
        }
    } else if (current_map_id == 6) {
        // MAP 6: MEGA-CITY SECTOR 9 GRID (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 0;
                grid_terrain[c][r] = 2; // Rubble
                if (c == 8 || c == 9 || c == 10 || r == 8 || r == 9 || r == 10) grid_terrain[c][r] = 1; // Avenues
                if ((c >= 2 && c <= 5 && r >= 2 && r <= 5) ||
                    (c >= 14 && c <= 17 && r >= 2 && r <= 5) ||
                    (c >= 2 && c <= 5 && r >= 14 && r <= 17) ||
                    (c >= 14 && c <= 17 && r >= 14 && r <= 17)) {
                    grid_elev[c][r] = 2;
                    grid_cover[c][r] = 2;
                }
            }
        }
    } else if (current_map_id == 7) {
        // MAP 7: SUBTERRANEAN MAGMA VAULT (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                if (r == 5 || r == 6 || r == 13 || r == 14) {
                    grid_terrain[c][r] = 5; // Slag river
                    grid_elev[c][r] = 0;
                }
                if (c >= 8 && c <= 11) {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 1; // Catwalk bridge
                }
            }
        }
        grid_cover[5][9] = 2; grid_cover[14][9] = 2;
    } else if (current_map_id == 8) {
        // MAP 8: ABANDONED SPACEPORT TERMINAL (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 0;
                grid_terrain[c][r] = 0;
                if ((r >= 4 && r <= 6) || (r >= 13 && r <= 15) || (c == 9 || c == 10)) {
                    grid_terrain[c][r] = 1; // Tarmac runways
                }
                if ((c >= 2 && c <= 4 && r >= 9 && r <= 11) || (c >= 15 && c <= 17 && r >= 9 && r <= 11)) {
                    grid_terrain[c][r] = 2; // Blast craters
                }
                if (c <= 2 && (r <= 3 || r >= 16)) {
                    grid_elev[c][r] = 2;
                    grid_cover[c][r] = 2;
                }
            }
        }
    } else if (current_map_id == 9) {
        // MAP 9: IRRADIATED SALT FLATS (EARTH)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                if ((c >= 4 && c <= 7 && r >= 6 && r <= 13) || (c >= 12 && c <= 15 && r >= 6 && r <= 13)) {
                    grid_terrain[c][r] = 3; // Brine pool
                    grid_elev[c][r] = 0;
                }
                if (r == 9 || r == 10) {
                    grid_elev[c][r] = 0;
                    grid_terrain[c][r] = 1; // Sunken trench
                }
            }
        }
        grid_cover[9][8] = 2; grid_cover[10][8] = 2; grid_cover[9][11] = 2; grid_cover[10][11] = 2;
    } else if (current_map_id == 10) {
        // MAP 10: HELIOS-7 ORBITAL ARRAY (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_terrain[c][r] = 4; // Vacuum void
                grid_elev[c][r] = 0;
                if (c >= 8 && c <= 11 || r >= 8 && r <= 11) {
                    grid_terrain[c][r] = 1; // Catwalk
                    grid_elev[c][r] = 1;
                }
                if (c >= 8 && c <= 11 && r >= 8 && r <= 11) {
                    grid_elev[c][r] = 2;
                    grid_cover[c][r] = 2; // Spire platform
                }
                if ((c >= 2 && c <= 4 && r >= 2 && r <= 4) ||
                    (c >= 15 && c <= 17 && r >= 2 && r <= 4) ||
                    (c >= 2 && c <= 4 && r >= 15 && r <= 17) ||
                    (c >= 15 && c <= 17 && r >= 15 && r <= 17)) {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 1;
                    grid_cover[c][r] = 1;
                }
            }
        }
    } else if (current_map_id == 11) {
        // MAP 11: ASTEROID SYNDICATE FORTRESS (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                if (c >= 8 && c <= 11) {
                    grid_elev[c][r] = 0;
                    grid_terrain[c][r] = 5; // Slag trench
                }
                if ((c >= 3 && c <= 6 && r >= 3 && r <= 6) || (c >= 13 && c <= 16 && r >= 13 && r <= 16)) {
                    grid_elev[c][r] = 2;
                    grid_terrain[c][r] = 2;
                    grid_cover[c][r] = 2;
                }
            }
        }
        grid_terrain[9][5] = 1; grid_terrain[10][5] = 1; grid_elev[9][5] = 1; grid_elev[10][5] = 1;
        grid_terrain[9][14] = 1; grid_terrain[10][14] = 1; grid_elev[9][14] = 1; grid_elev[10][14] = 1;
    } else if (current_map_id == 12) {
        // MAP 12: COLONY CYLINDER SHELL (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                if (r == 9 || r == 10) {
                    grid_terrain[c][r] = 3; // Climate canal
                    grid_elev[c][r] = 0;
                }
                if (r == 7 || r == 12) grid_terrain[c][r] = 1; // Maglev rail
                if ((c >= 3 && c <= 6 && r <= 4) || (c >= 13 && c <= 16 && r >= 15)) {
                    grid_elev[c][r] = 2;
                    grid_cover[c][r] = 2;
                }
            }
        }
        grid_elev[5][9] = 1; grid_elev[5][10] = 1; grid_terrain[5][9] = 1; grid_terrain[5][10] = 1;
        grid_elev[14][9] = 1; grid_elev[14][10] = 1; grid_terrain[14][9] = 1; grid_terrain[14][10] = 1;
    } else if (current_map_id == 13) {
        // MAP 13: LUNAR REGOLITH CRATER (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                var _dist_sq = sqr(c - 9.5) + sqr(r - 9.5);
                if (_dist_sq <= 16) {
                    grid_elev[c][r] = 0;
                    grid_terrain[c][r] = 0; // Crater bottom
                } else if (_dist_sq >= 36 && _dist_sq <= 64) {
                    grid_elev[c][r] = 2;
                    grid_terrain[c][r] = 2; // Crater rim
                } else {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 0;
                }
            }
        }
        grid_cover[9][9] = 2; grid_cover[10][10] = 2;
    } else if (current_map_id == 14) {
        // MAP 14: DERELICT FLEET GRAVEYARD (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_terrain[c][r] = 4; // Void
                grid_elev[c][r] = 0;
                if ((c >= 2 && c <= 8 && r >= 2 && r <= 8) || (c >= 11 && c <= 17 && r >= 11 && r <= 17)) {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 2; // Ship hull debris
                    grid_cover[c][r] = 1;
                }
                if (c >= 8 && c <= 11 && r >= 8 && r <= 11) {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 1; // Armor bridge
                }
            }
        }
        grid_cover[5][5] = 2; grid_cover[14][14] = 2;
    } else if (current_map_id == 15) {
        // MAP 15: SPACE ELEVATOR RING TERMINAL (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                var _dist_sq = sqr(c - 9.5) + sqr(r - 9.5);
                if (_dist_sq <= 8 || _dist_sq >= 80) {
                    grid_terrain[c][r] = 4; // Void
                    grid_elev[c][r] = 0;
                } else {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 1; // Ring platform
                }
            }
        }
        grid_cover[9][4] = 2; grid_cover[9][15] = 2; grid_cover[4][9] = 2; grid_cover[15][9] = 2;
    } else if (current_map_id == 16) {
        // MAP 16: COMET CORE ICE QUARRY (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                if ((c >= 4 && c <= 6) || (c >= 13 && c <= 15)) {
                    grid_terrain[c][r] = 4; // Gas fissure
                    grid_elev[c][r] = 0;
                }
                if (r == 9 || r == 10) {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 1; // Conveyer bridge
                }
                if ((c <= 2 || c >= 17) && (r <= 2 || r >= 17)) {
                    grid_elev[c][r] = 2;
                    grid_cover[c][r] = 2;
                }
            }
        }
    } else if (current_map_id == 17) {
        // MAP 17: LAGRANGE-5 LOGISTICS HUB (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 1;
                if (c <= 1 || c >= 18 || r <= 1 || r >= 18) {
                    grid_terrain[c][r] = 4; // Berthing void
                    grid_elev[c][r] = 0;
                }
                if ((c % 4 == 0) && (r >= 4 && r <= 15)) {
                    grid_cover[c][r] = 2; // Container stacks
                }
            }
        }
    } else if (current_map_id == 18) {
        // MAP 18: DEEP VOID COMMS RELAY (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_terrain[c][r] = 4; // Void
                grid_elev[c][r] = 0;
                if (c >= 7 && c <= 12 && r >= 7 && r <= 12) {
                    grid_elev[c][r] = 2;
                    grid_terrain[c][r] = 1; // Dish platform
                    grid_cover[c][r] = 1;
                }
                if (c == 9 || c == 10 || r == 9 || r == 10) {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 1; // Antenna spar
                }
            }
        }
        grid_cover[9][9] = 2; grid_cover[10][10] = 2;
    } else if (current_map_id == 19) {
        // MAP 19: SOLAR MIRROR SWARM STATION (SPACE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_terrain[c][r] = 4; // Void
                grid_elev[c][r] = 0;
                if ((c >= 2 && c <= 7 && r >= 2 && r <= 7) ||
                    (c >= 12 && c <= 17 && r >= 2 && r <= 7) ||
                    (c >= 2 && c <= 7 && r >= 12 && r <= 17) ||
                    (c >= 12 && c <= 17 && r >= 12 && r <= 17)) {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 1; // Mirror array
                }
                if (c >= 8 && c <= 11 && r >= 8 && r <= 11) {
                    grid_elev[c][r] = 1;
                    grid_terrain[c][r] = 1; // Central hub
                }
                if (c == 9 || c == 10) {
                    if (r == 0 || r == 1 || r == 18 || r == 19) grid_terrain[c][r] = 5; // Radiator
                }
            }
        }
    } else if (current_map_id == 20) {
        // MAP 20: TEST: ELEVATION BENCHMARK RANGE (TEST)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 0;
                grid_terrain[c][r] = 0;
                if (c >= 3 && c <= 16 && r >= 3 && r <= 16) grid_elev[c][r] = 1;
                if (c >= 6 && c <= 13 && r >= 6 && r <= 13) grid_elev[c][r] = 2;
                if (c >= 8 && c <= 11 && r >= 8 && r <= 11) grid_elev[c][r] = 3;
                if (c == 9 || c == 10 || r == 9 || r == 10) grid_terrain[c][r] = 1; // Cardinal ramp
            }
        }
        grid_cover[8][8] = 2; grid_cover[11][11] = 2;
    } else if (current_map_id == 21) {
        // MAP 21: TEST: TERRAIN STRESS RANGE (TEST)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 0;
                if (r >= 0 && r <= 2) grid_terrain[c][r] = 0; // DIRT
                else if (r >= 3 && r <= 5) grid_terrain[c][r] = 1; // ROAD
                else if (r >= 6 && r <= 8) grid_terrain[c][r] = 2; // RUBBLE
                else if (r >= 9 && r <= 11) grid_terrain[c][r] = 3; // WATER
                else if (r >= 12 && r <= 14) grid_terrain[c][r] = 4; // VACUUM
                else grid_terrain[c][r] = 5; // SLAG
                if (c == 4 || c == 5 || c == 14 || c == 15) {
                    grid_terrain[c][r] = 1; // Test bridge
                    grid_elev[c][r] = 1;
                }
            }
        }
    } else if (current_map_id == 22) {
        // MAP 22: TEST: OBSTACLE & COVER GAUNTLET (TEST)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 0;
                grid_terrain[c][r] = 1; // Clear floor
                if ((c % 3 == 0) && (r % 3 == 0)) {
                    grid_cover[c][r] = 2; // Heavy pillar
                } else if ((c % 2 == 1) && (r % 2 == 1)) {
                    grid_cover[c][r] = 1; // Light barricade
                }
            }
        }
    } else if (current_map_id == 23) {
        // MAP 23: TEST: DUEL ARENA PROVING GROUND (TEST)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                grid_elev[c][r] = 1;
                grid_terrain[c][r] = 0;
                if (c >= 6 && c <= 13 && r >= 6 && r <= 13) grid_terrain[c][r] = 1; // Center ring
            }
        }
        grid_cover[5][5] = 2; grid_cover[14][5] = 2; grid_cover[5][14] = 2; grid_cover[14][14] = 2;
    } else if (current_map_id == 24) {
        // MAP 24: USN-X HEPHAESTUS // EXTERIOR HULL (FLAGSHIP SIEGE)
        for (var c = 0; c < grid_cols; c++) {
            for (var r = 0; r < grid_rows; r++) {
                if (r <= 2 || r >= 17) {
                    if (c == 5 || c == 14) {
                        grid_terrain[c][r] = 1; // Flanking boarding gantries
                        grid_elev[c][r] = 1;
                    } else {
                        grid_terrain[c][r] = 4; // Deep space vacuum void
                        grid_elev[c][r] = 0;
                    }
                } else {
                    grid_terrain[c][r] = 1; // Central hull spine armor plating
                    grid_elev[c][r] = (c >= 6 && c <= 13 && r >= 7 && r <= 12) ? 2 : 1; // Dorsal spine elev 2
                }
            }
        }
        // Point-defense flak turrets / armored bulkheads (Heavy cover = 2, 220 HP)
        grid_cover[5][6] = 2;
        grid_cover[5][13] = 2;
        grid_cover[11][6] = 2;
        grid_cover[11][13] = 2;
        grid_cover[8][9] = 2;
        // Hull radiator baffles / cargo locks (Light cover = 1, 100 HP)
        grid_cover[7][5] = 1;
        grid_cover[7][14] = 1;
        grid_cover[14][7] = 1;
        grid_cover[14][12] = 1;
    }

    // Initialize Gihren's Greed BASE hex ownership & Wave 2 Destructible Cover HP (220 Heavy / 100 Light)
    for (var bc = 0; bc < grid_cols; bc++) {
        for (var br = 0; br < grid_rows; br++) {
            grid_cover_hp[bc][br] = (grid_cover[bc][br] == 2) ? 220 : ((grid_cover[bc][br] == 1) ? 100 : 0);
            if (grid_cover[bc][br] == 2) {
                if (bc < floor(grid_cols * 0.45)) grid_base_owner[bc][br] = "ALLIED";
                else if (bc > floor(grid_cols * 0.55)) grid_base_owner[bc][br] = "HOSTILE";
                else grid_base_owner[bc][br] = "NEUTRAL";
            } else {
                grid_base_owner[bc][br] = "NEUTRAL";
            }
        }
    }
};

resolve_arena_theater = function(_terr_override = -1) {
    var _is_siege_flag = (variable_instance_exists(id, "is_flagship_siege_battle") && is_flagship_siege_battle);
    if (current_map_id == 24 || _is_siege_flag) {
        return "HEPHAESTUS_HULL";
    }
    var _safe_map_id = clamp(current_map_id, 0, max(0, array_length(map_definitions) - 1));
    var _cur_map = map_definitions[_safe_map_id];
    var _is_space = (string_upper(string(variable_struct_get(_cur_map, "theater") ?? "")) == "SPACE" || _terr_override == 4);
    var _is_mars_ctx = false;
    var _is_space_ctx = false;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context")) {
        if (is_struct(obj_GameManager.active_combat_context)) {
            var _ctx_region = string_upper(string(obj_GameManager.active_combat_context[$ "region"] ?? ""));
            _is_mars_ctx = (_ctx_region == "MARS");
            _is_space_ctx = (_ctx_region == "SPACE");
        }
    }
    var _is_explicit_water = (_terr_override == 3 || current_map_id == 1 || current_map_id == 4);
    var _is_explicit_slag = (_terr_override == 5 || current_map_id == 2 || current_map_id == 7);
    if (_is_space || _is_space_ctx) return "DEEP_SPACE";
    if (_is_explicit_water) return "COASTAL_WATER";
    if (_is_explicit_slag || _is_mars_ctx) return "MARS_SLAG";
    return "EARTH_BADLANDS";
};

damage_tile_cover = function(_c, _r, _raw_dmg, _is_orbital = false) {
    if (_c < 0 || _c >= grid_cols || _r < 0 || _r >= grid_rows) return;
    if (grid_cover[_c][_r] <= 0) return;
    var _cov_dmg = _is_orbital ? max(1, floor(_raw_dmg)) : max(1, floor(_raw_dmg * 0.50));
    grid_cover_hp[_c][_r] = max(0, grid_cover_hp[_c][_r] - _cov_dmg);
    if (grid_cover_hp[_c][_r] <= 0) {
        grid_cover[_c][_r] = 0;
        grid_cover_hp[_c][_r] = 0;
        grid_hazards[_c][_r] = 2; // CRATER
        grid_hazard_timers[_c][_r] = 0;
        add_log("[COVER CRATERED] Cover at (" + string(_c) + ", " + string(_r) + ") collapsed into a CRATER!");
    } else if (grid_cover[_c][_r] == 2 && grid_cover_hp[_c][_r] <= 100) {
        grid_cover[_c][_r] = 1;
        add_log("[COVER DEGRADED] Heavy cover at (" + string(_c) + ", " + string(_r) + ") fractured to Light Cover (" + string(grid_cover_hp[_c][_r]) + " HP)!");
    }
};

check_base_capture = function(_unit) {
    if (is_undefined(_unit) || _unit.is_destroyed) return false;
    var _c = _unit.grid_c;
    var _r = _unit.grid_r;
    if (_c < 0 || _c >= grid_cols || _r < 0 || _r >= grid_rows) return false;
    if (grid_cover[_c][_r] == 2 && grid_base_owner[_c][_r] != _unit.team) {
        var _prev = grid_base_owner[_c][_r];
        grid_base_owner[_c][_r] = _unit.team;
        if (_unit.team == "ALLIED") {
            add_log("[BASE CAPTURED] " + _unit.callsign + " secured Supply Base (" + string(_c) + "," + string(_r) + ")! [+250 CR]");
            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(250);
            scr_audio_play_ui("confirm");
        } else {
            add_log("[BASE LOST] Hostile unit " + _unit.callsign + " seized Supply Base (" + string(_c) + "," + string(_r) + ")!");
        }
        return true;
    }
    return false;
};

is_unit_in_supply = function(_unit) {
    if (is_undefined(_unit) || _unit.is_destroyed) return true;
    var _any_base = false;
    for (var bc = 0; bc < grid_cols; bc++) {
        for (var br = 0; br < grid_rows; br++) {
            if (grid_cover[bc][br] == 2) {
                _any_base = true;
                if (grid_base_owner[bc][br] == _unit.team) {
                    if (iso_distance(_unit.grid_c, _unit.grid_r, bc, br) <= 7) {
                        return true;
                    }
                }
            }
        }
    }
    return !_any_base;
};

process_turn_supply = function(_team) {
    var _base_heal_pct = 0.15;
    if (_team == "ALLIED" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_difficulty_profile")) {
        _base_heal_pct = obj_GameManager.get_difficulty_profile().base_heal_pct;
    }
    for (var u = 0; u < array_length(units); u++) {
        var _u = units[u];
        if (_u.is_destroyed || _u.team != _team) continue;
        var _on_friendly_base = (_u.grid_c >= 0 && _u.grid_c < grid_cols && _u.grid_r >= 0 && _u.grid_r < grid_rows && grid_cover[_u.grid_c][_u.grid_r] == 2 && grid_base_owner[_u.grid_c][_u.grid_r] == _team);
        if (_on_friendly_base) {
            var _heal = max(25, floor(_u.components.torso.max * ((_team == "ALLIED") ? _base_heal_pct : 0.15)));
            _u.components.torso.cur = min(_u.components.torso.max, _u.components.torso.cur + _heal);
            if (variable_struct_exists(_u, "hp")) _u.hp = _u.components.torso.cur;
            var _m_en = _u[$ "max_en"] ?? 160;
            var _en_gain = max(25, floor(_m_en * 0.40));
            _u.en = min(_m_en, (_u[$ "en"] ?? _m_en) + _en_gain);
            if (variable_struct_exists(_u, "weapons") && is_array(_u.weapons)) {
                for (var _wi = 0; _wi < array_length(_u.weapons); _wi++) {
                    var _rw = _u.weapons[_wi];
                    if (is_struct(_rw) && (_rw[$ "max_ammo"] ?? 0) > 0) {
                        _rw.ammo = _rw.max_ammo;
                    }
                }
            }
            _u.out_of_supply = false;
            if (_team == "ALLIED") {
                add_log("[BASE RESUPPLY] " + _u.callsign + " repaired +" + string(_heal) + " HP, +" + string(_en_gain) + " EN & full Ammo on friendly BASE.");
            }
        } else {
            _u.out_of_supply = !is_unit_in_supply(_u);
            if (_u.out_of_supply && _team == "ALLIED") {
                add_log("[OUT OF SUPPLY] " + _u.callsign + " cut off from friendly BASE (-10% ACC)!");
            }
        }
    }
};

var _target_map_id = 0;
var _combat_ctx = undefined;
var _is_siege_ctx = false;
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context)) {
    _combat_ctx = obj_GameManager.active_combat_context;
    _target_map_id = scr_territory_get_battle_map_id(_combat_ctx.sector_id);
    _is_siege_ctx = (variable_struct_get(_combat_ctx, "is_flagship_siege") ?? false);
}
if (_is_siege_ctx) {
    is_flagship_siege_battle = true;
    siege_wave = 1;
    siege_max_waves = 3;
    siege_attacker_faction = string(variable_struct_get(_combat_ctx, "controlling_faction") ?? "faction_a");
    mission_objective_type = "ELIMINATE";
    _target_map_id = 24;
    nemesis_incursion_checked = true;
}
load_map(_target_map_id);
if (_is_siege_ctx) {
    scr_audio_play_location_bgm("flagship_siege");
} else if (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "is_boarding_defense") && _combat_ctx.is_boarding_defense) {
    scr_audio_play_location_bgm("boarding");
}

// Pass F + Pass L: Tile Hazards (1=Debris +15% Eva, 2=Crater -20% DMG, 3=Ion Storm +15 Heat, 4=ECM_CHAFE_CLOUD)
for (var hc = 0; hc < grid_cols; hc++) {
    for (var hr = 0; hr < grid_rows; hr++) {
        grid_hazards[hc][hr] = 0;
        grid_hazard_timers[hc][hr] = 0;
    }
}
var _hz_spots = [[5, 3], [6, 5], [7, 4], [8, 3]];
for (var hzi = 0; hzi < array_length(_hz_spots); hzi++) {
    var _hc = _hz_spots[hzi][0];
    var _hr = _hz_spots[hzi][1];
    if (_hc >= 0 && _hc < grid_cols && _hr >= 0 && _hr < grid_rows && grid_cover[_hc][_hr] == 0) {
        grid_hazards[_hc][_hr] = (hzi mod 3) + 1;
    }
}

var _is_hq_strike_ctx = (!is_undefined(_combat_ctx) && (_combat_ctx[$ "is_hq_strike"] ?? false));
if (_is_hq_strike_ctx) {
    map_definitions[current_map_id].name = "HQ STRIKE // " + string_upper(_combat_ctx.sector_name);
    map_definitions[current_map_id].desc = "Corporate HQ Citadel Assault // " + (variable_struct_get(_combat_ctx, "subregion") ?? "Orbital Citadel");
    map_definitions[current_map_id].ambient_tag = "[CORPORATE HQ STRIKE // DEFENSE: " + string(variable_struct_get(_combat_ctx, "defense_rating") ?? 60) + " // GARRISON: " + string_upper(variable_struct_get(_combat_ctx, "garrison_unit") ?? "HQ GUARD") + "]";
} else if (!is_undefined(_combat_ctx) && !_is_siege_ctx) {
    var _ctx_reg = string_upper(string(variable_struct_get(_combat_ctx, "region") ?? ""));
    if (_ctx_reg == "SPACE") {
        map_definitions[current_map_id].theater = "SPACE";
    } else if (_ctx_reg == "MARS" && string_upper(string(map_definitions[current_map_id].theater)) != "SPACE") {
        map_definitions[current_map_id].theater = "MARS";
    }
    map_definitions[current_map_id].name = string_upper(_combat_ctx.sector_name) + " FRONT";
    map_definitions[current_map_id].desc = "Tactical Engagement Zone // " + _combat_ctx.subregion;
    map_definitions[current_map_id].ambient_tag = "[" + _ctx_reg + " THEATER // " + (_combat_ctx.is_invasion ? "OFFENSIVE INVASION VECTOR" : "SOVEREIGN DEFENSE PERIMETER") + " // GARRISON: " + string_upper(_combat_ctx.garrison_unit) + "]";
}

// 3b. Pre-Battle Deployment Deck & Chassis Swapping Test Chamber
deployment_deck_active = false;
deployment_selected_slot = 0;
deployment_selected_team = "ALLIED";
deployment_chassis_idx = 0;
deployment_facing = 0;
deployment_perspective = "front";
deployment_anim_state = "idle";
deployment_map_page = 0;
deployment_map_filter = "ALL"; // "ALL", "EARTH", "SPACE", "TEST"

chassis_swap_pool = [
    { id: "custom_biped", name: "PMC Vanguard Heavy (Modular Socket)", type: "custom_biped", move_type: "biped", default_squad: "SUPER_ACE", armor: 2600, power: 1850, speed: 450, sprite_asset: spr_ms_custom_biped_heavy_idle, desc: "Modular heavy biped with 120mm cannon and solid ablative tower shield." },
    { id: "custom_hover", name: "PMC Ghost Hover Sniper (Modular Socket)", type: "custom_hover", move_type: "hover", default_squad: "SUPER_ACE", armor: 1750, power: 1950, speed: 680, sprite_asset: spr_ms_custom_hover_sniper_idle, desc: "Hover skirt chassis armed with high-velocity magnetic linear railgun." },
    { id: "custom_tread", name: "PMC Scrapper Tread Artillery (Modular Socket)", type: "custom_tread", move_type: "treads", default_squad: "PLATOON_3", armor: 3200, power: 2100, speed: 380, sprite_asset: spr_ms_custom_tread_artillery_idle, desc: "Caterpillar tank tread fortress carrying twin 200mm heavy howitzers." },
    { id: "custom_aero", name: "PMC Stratos Aero Striker (Modular Socket)", type: "custom_aero", move_type: "aero", default_squad: "SUPER_ACE", armor: 1900, power: 2200, speed: 820, sprite_asset: spr_ms_custom_aero_striker_idle, desc: "Aerodynamic swept-wing space vernier chassis with high-yield beam carbines." },
    // FACTION A: Terran Confederation
    { id: "ms_terran_trenchcoat_09", name: "TH-T09 Trenchcoat", type: "ms_terran_trenchcoat_09", move_type: "biped", default_squad: "PLATOON_3", armor: 2150, power: 10, speed: 50, sprite_asset: spr_ms_trenchcoat_idle, desc: "Close-quarters brawler renowned for lethal room-clearing inside domed cities." },
    { id: "ms_terran_ballista_04", name: "TH-M04 Ballista", type: "ms_terran_ballista_04", move_type: "treads", default_squad: "PLATOON_3", armor: 2350, power: 11, speed: 38, sprite_asset: spr_ms_ballista_idle, desc: "Quadruped heavy fire platform designed to saturate hostile trenches from over the horizon." },
    { id: "ms_terran_ironclad_07", name: "GHA-07 Ironclad", type: "ms_terran_ironclad_07", move_type: "biped", default_squad: "PLATOON_3", armor: 2480, power: 12, speed: 45, sprite_asset: spr_ms_ironclad_idle, desc: "The legendary backbone of Earth defense, capable of surviving orbital bombardment." },
    { id: "ms_terran_centurion_02", name: "TH-C02 Centurion", type: "ms_terran_centurion_02", move_type: "biped", default_squad: "PLATOON_3", armor: 2200, power: 14, speed: 62, sprite_asset: spr_ms_centurion_idle, desc: "Aggressive shock assault unit built to smash through perimeter gates and fortified bunkers." },
    { id: "ms_terran_siegebreaker_01", name: "TH-S01 Siegebreaker", type: "ms_terran_siegebreaker_01", move_type: "treads", default_squad: "SUPER_ACE", armor: 3400, power: 16, speed: 32, sprite_asset: spr_ms_siegebreaker_anchor, desc: "Massive stationary bombardment mech used to reduce Jovian fortresses." },
    { id: "ms_terran_titan_04", name: "TH-X04 Titan Prime", type: "ms_terran_titan_04", move_type: "biped", default_squad: "SUPER_ACE", armor: 4800, power: 25, speed: 40, sprite_asset: spr_ms_titan_proto, desc: "Super-heavy command frame fielding unmatched armor and rail weaponry." },
    // FACTION B: Outer Colony League
    { id: "ms_colony_kepler_02", name: "OC-K02 Kepler", type: "ms_colony_kepler_02", move_type: "hover", default_squad: "SUPER_ACE", armor: 1850, power: 12, speed: 70, sprite_asset: spr_ms_kepler_idle, desc: "Zero-G orbital sniper chassis equipped with long-range sensor scopes." },
    { id: "ms_colony_sylph_01", name: "AOD-01 Sylph Interceptor", type: "ms_colony_sylph_01", move_type: "aero", default_squad: "SUPER_ACE", armor: 1650, power: 11, speed: 78, sprite_asset: spr_ms_zephyr_idle, desc: "Light patrol chassis guarding outer Jovian listening posts." },
    { id: "ms_colony_aether_01", name: "OC-A01 Aether Striker", type: "ms_colony_aether_01", move_type: "aero", default_squad: "SUPER_ACE", armor: 2100, power: 16, speed: 85, sprite_asset: spr_ms_aether_idle, desc: "Sleek high-mobility space superiority striker with Cherenkov verniers." },
    { id: "ms_colony_cassian_custom", name: "Aether Commander (Cassian Custom)", type: "ms_colony_cassian_custom", move_type: "aero", default_squad: "SUPER_ACE", armor: 2450, power: 18, speed: 92, sprite_asset: spr_ms_cassian_custom_idle, desc: "Cassian Sorel's personal high-mobility interceptor with twin particle beam lance." },
    { id: "ms_colony_oberon_08", name: "OC-O08 Oberon", type: "ms_colony_oberon_08", move_type: "biped", default_squad: "SUPER_ACE", armor: 2750, power: 20, speed: 76, sprite_asset: spr_ms_oberon_idle, desc: "Heavy orbital defense flagship equipped with hexagonal deflector shields." },
    { id: "ms_colony_chronos_01", name: "OC-X04 Chronos Sovereign", type: "ms_colony_chronos_01", move_type: "aero", default_squad: "SUPER_ACE", armor: 3900, power: 28, speed: 96, sprite_asset: spr_ms_chronos_idle, desc: "Apex deep-space flagship with tachyon halo radiators and micro-hop drive." },
    // FACTION C: Rogue Syndicate
    { id: "ms_syndicate_scrapper_01", name: "RS-V03 Vandal Scrapper", type: "ms_syndicate_scrapper_01", move_type: "biped", default_squad: "PLATOON_3", armor: 1750, power: 10, speed: 62, sprite_asset: spr_ms_vandal_idle, desc: "Guerrilla ambush unit that blankets the area in blinding magnesium flares." },
    { id: "ms_syndicate_bloodhound_06", name: "RS-B06 Bloodhound", type: "ms_syndicate_bloodhound_06", move_type: "biped", default_squad: "PLATOON_3", armor: 1850, power: 9, speed: 74, sprite_asset: spr_ms_bloodhound_idle, desc: "Fast wheeled marauder that hunts in packs to ambush isolated military convoys." },
    { id: "ms_syndicate_hyena_12", name: "RS-H12 Hyena", type: "ms_syndicate_hyena_12", move_type: "biped", default_squad: "PLATOON_3", armor: 1980, power: 10, speed: 65, sprite_asset: spr_ms_hyena_idle, desc: "Built from cannibalized military wrecks, the Hyena drags enemy suits into brutal melee." },
    { id: "ms_syndicate_marauder_02", name: "RS-M02 Marauder Brawler", type: "ms_syndicate_marauder_02", move_type: "biped", default_squad: "SUPER_ACE", armor: 2650, power: 13, speed: 52, sprite_asset: spr_ms_marauder_idle, desc: "Frontal heavy scrap brawler with twin hydraulic demolition pincers." },
    { id: "ms_syndicate_gorgon_04", name: "RS-G04 Gorgon", type: "ms_syndicate_gorgon_04", move_type: "biped", default_squad: "PLATOON_3", armor: 2300, power: 12, speed: 45, sprite_asset: spr_ms_gorgon_idle, desc: "Feared asteroid boarding mech designed to breach titanium bulkheads and crush reactors." },
    { id: "ms_syndicate_iron_reaver_09", name: "RS-R09 Iron Reaver", type: "ms_syndicate_iron_reaver_09", move_type: "biped", default_squad: "SUPER_ACE", armor: 4200, power: 22, speed: 40, sprite_asset: spr_ms_iron_reaver_idle, desc: "Massive syndicate command rig with salvaged 200mm warship cannon." },
    // FACTION D: Omni-Corp Zaibatsu
    { id: "ms_zaibatsu_kage_07", name: "ZX-K07 Kage", type: "ms_zaibatsu_kage_07", move_type: "biped", default_squad: "SUPER_ACE", armor: 1650, power: 12, speed: 78, sprite_asset: spr_ms_kage_idle, desc: "Stealth operative utilizing active optical refraction to ambush enemy command units." },
    { id: "ms_zaibatsu_tessen_09", name: "ZX-T09 Tessen", type: "ms_zaibatsu_tessen_09", move_type: "biped", default_squad: "SUPER_ACE", armor: 1800, power: 13, speed: 72, sprite_asset: spr_ms_tessen_idle, desc: "Electronic warfare platform wielding razor-edged tachyon combat fans." },
    { id: "ms_zaibatsu_muramasa_03", name: "ZX-M03 Muramasa", type: "ms_zaibatsu_muramasa_03", move_type: "biped", default_squad: "SUPER_ACE", armor: 2150, power: 15, speed: 82, sprite_asset: spr_ms_muramasa_idle, desc: "Elite duel unit armed with high-frequency tachyon katanas for armor-shearing strikes." },
    { id: "ms_zaibatsu_takahashi_custom", name: "Muramasa Shadow (Takahashi Custom)", type: "ms_zaibatsu_takahashi_custom", move_type: "biped", default_squad: "SUPER_ACE", armor: 2600, power: 18, speed: 88, sprite_asset: spr_ms_takahashi_custom_idle, desc: "Lord Takahashi's personal duel craft with obsidian armor and gold kabuto crest." },
    { id: "ms_zaibatsu_kamaitachi_03", name: "ZX-K03 Kamaitachi", type: "ms_zaibatsu_kamaitachi_03", move_type: "biped", default_squad: "SUPER_ACE", armor: 2500, power: 19, speed: 94, sprite_asset: spr_ms_kamaitachi_idle, desc: "Reverse-joint skirmisher with twin scythe verniers and high-frequency plasma lances." },
    { id: "ms_zaibatsu_ronin_04", name: "ZX-R04 Ronin Master", type: "ms_zaibatsu_ronin_04", move_type: "biped", default_squad: "SUPER_ACE", armor: 3600, power: 24, speed: 90, sprite_asset: spr_ms_ronin_idle, desc: "Pinnacle of Zaibatsu engineering, wielding monomolecular blades that slice battle armor in twain." }
];

swap_unit_chassis = function(_unit_idx, _chassis_data) {
    if (_unit_idx < 0 || _unit_idx >= array_length(units)) return;
    var _u = units[_unit_idx];
    _u.mech_type = _chassis_data.type;
    _u.move_type = _chassis_data.move_type;
    _u.space_adapted = (_chassis_data.move_type == "aero" || _chassis_data.move_type == "hover");
    _u.squad_type = _chassis_data.default_squad;
    _u.squad_members_count = (_chassis_data.default_squad == "PLATOON_3") ? 3 : 1;
    _u.squad_max_count = _u.squad_members_count;
    _u.accuracy = clamp(floor(_chassis_data.speed * 0.12), 65, 92);
    _u.evasion = clamp(floor(_chassis_data.speed * 0.08), 25, 75);
    _u.components.torso.max = max(250, floor(_chassis_data.armor * 0.55));
    _u.components.torso.cur = _u.components.torso.max;
    _u.components.arm_left.max = floor(_chassis_data.armor * 0.22);
    _u.components.arm_left.cur = _u.components.arm_left.max;
    _u.components.arm_right.max = floor(_chassis_data.armor * 0.22);
    _u.components.arm_right.cur = _u.components.arm_right.max;
    _u.components.legs.max = floor(_chassis_data.armor * 0.30);
    _u.components.legs.cur = _u.components.legs.max;
    if (variable_struct_exists(_chassis_data, "sprite_asset") && is_numeric(_chassis_data.sprite_asset) && _chassis_data.sprite_asset != noone && sprite_exists(_chassis_data.sprite_asset)) {
        _u.sprite_asset = _chassis_data.sprite_asset;
    }
};

// 4. Isometric Camera & Viewport Controls
cam_x = 160.0;
cam_y = 140.0;
cam_target_x = 160.0;
cam_target_y = 140.0;
zoom = 1.02;
zoom_target = 1.02;

is_dragging = false;
drag_start_mx = 0;
drag_start_my = 0;
drag_start_cam_x = 0;
drag_start_cam_y = 0;

// Mouse Grid Cursor
hover_c = -1;
hover_r = -1;
selected_weapon = 0;
valid_move_tiles = [];
valid_target_tiles = [];

// 5. Platoon Battlegroups & Mobile Suit Rosters
units = [];
selected_unit_idx = 0;
target_unit_idx = -1;

// Helper: Create Front Mission Component Set
create_components = function(_torso_hp, _arm_hp, _leg_hp, _head_hp, _pack_hp, _armor) {
    return {
        torso:    { name: "Torso Core",       cur: _torso_hp, max: _torso_hp, armor: _armor, intact: true },
        head:     { name: "Sensor Array",     cur: _head_hp,  max: _head_hp,  armor: floor(_armor * 0.7), intact: true },
        arm_left: { name: "Left Weapon Arm",  cur: _arm_hp,   max: _arm_hp,   armor: _armor, intact: true },
        arm_right:{ name: "Right Weapon Arm", cur: _arm_hp,   max: _arm_hp,   armor: _armor, intact: true },
        legs:     { name: "Hydraulic Limbs",  cur: _leg_hp,   max: _leg_hp,   armor: _armor, intact: true },
        backpack: { name: "Vernier Pack",     cur: _pack_hp,  max: _pack_hp,  armor: floor(_armor * 0.6), intact: true }
    };
};
var _create_components = create_components;

// =========================================================================
// SRW AUTHENTIC TURN ECONOMY, WEAPON [P]/EN/AMMO/WILL & RESOURCE HELPERS
// =========================================================================
enrich_srw_weapon_metadata = function(_wpn, _u = undefined) {
    if (!is_struct(_wpn)) return _wpn;
    var _nm = string_upper(string(_wpn[$ "name"] ?? ""));
    var _sn = string_upper(string(_wpn[$ "short_name"] ?? ""));
    var _pt = string_upper(string(_wpn[$ "proj_type"] ?? ""));
    var _wt = string_upper(string(_wpn[$ "type"] ?? (_wpn[$ "dmg_type"] ?? "")));
    var _rmax = _wpn[$ "range_max"] ?? 1;
    // Hybrid AP-Tactics Scaling (A-148): tune standard weapon damage (~1.50x player / ~1.25x hostile)
    // for snappy multi-attack AP turns; exempt Limit-Break / Full-Burst specials (will_req >= 110).
    if (!variable_struct_exists(_wpn, "srw_dmg_scaled") || !_wpn.srw_dmg_scaled) {
        if ((_wpn[$ "will_req"] ?? 0) < 110) {
            var _is_allied_u = (is_struct(_u) && (string(_u[$ "team"] ?? "") == "ALLIED"));
            var _srw_mult = _is_allied_u ? 1.50 : 1.25;
            _wpn.damage = max(25, floor((_wpn[$ "damage"] ?? 100) * _srw_mult));
        }
        _wpn.srw_dmg_scaled = true;
    }
    var _dmg = _wpn[$ "damage"] ?? 100;
    var _is_melee = (_pt == "MELEE" || _wt == "MELEE" || string_pos("MELEE", _wt) > 0 || (_rmax <= 1 && string_pos("SABER", _nm + " " + _sn) > 0) || (_rmax <= 1 && string_pos("CLAW", _nm + " " + _sn) > 0) || (_rmax <= 1 && string_pos("KATANA", _nm + " " + _sn) > 0) || (_rmax <= 1 && string_pos("MACE", _nm + " " + _sn) > 0) || (_rmax <= 1 && string_pos("AXE", _nm + " " + _sn) > 0) || (_rmax <= 1 && string_pos("GLADIUS", _nm + " " + _sn) > 0));
    var _is_energy = (_wt == "ENERGY" || _wt == "BEAM" || _wt == "PLASMA" || string_pos("BEAM", _pt + " " + _nm) > 0 || string_pos("PLASMA", _pt + " " + _nm) > 0 || string_pos("LASER", _pt + " " + _nm) > 0 || string_pos("TACHYON", _pt + " " + _nm) > 0 || string_pos("RAILGUN", _pt + " " + _nm) > 0 || string_pos("Q-PULSE", _sn) > 0);
    var _is_special_wpn = ((_wpn[$ "will_req"] ?? 0) >= 110 || string_pos("LIMIT", _nm) > 0 || string_pos("FULL BURST", _nm) > 0 || string_pos("OVERDRIVE", _nm) > 0);

    // Hybrid AP-Tactics: all weapons are post-move capable; no per-weapon Ammo depletion;
    // EN/Will reserved strictly for Special / Finisher attacks.
    _wpn.post_move = true;
    if (_is_special_wpn) {
        if (!variable_struct_exists(_wpn, "en_cost") || _wpn.en_cost <= 0) {
            _wpn.en_cost = clamp(25 + floor(_dmg / 20), 25, 45);
        }
    } else {
        _wpn.en_cost = 0;
    }
    _wpn.max_ammo = 0;
    _wpn.ammo = 0;
    if (!variable_struct_exists(_wpn, "will_req")) {
        _wpn.will_req = 0;
    }
    if (!variable_struct_exists(_wpn, "crit_bonus")) {
        if (_is_melee || string_pos("KATANA", _nm) > 0 || string_pos("RAILGUN", _pt + " " + _nm) > 0 || string_pos("SNIPER", _nm) > 0) {
            _wpn.crit_bonus = 10;
        } else if (_is_energy) {
            _wpn.crit_bonus = 5;
        } else {
            _wpn.crit_bonus = 0;
        }
    }
    _wpn.ap_cost = _is_melee ? 2 : 3;
    if (!variable_struct_exists(_wpn, "heat_cost")) _wpn.heat_cost = 0;
    return _wpn;
};

resolve_base_move_range = function(_u) {
    if (!is_struct(_u)) return 5;
    var _mt_l = string_lower(string(_u[$ "mech_type"] ?? ""));
    var _mv_t = string_lower(string(_u[$ "move_type"] ?? "biped"));
    if (_mv_t == "aero" || string_pos("stratos", _mt_l) > 0 || string_pos("aether", _mt_l) > 0 || string_pos("muramasa", _mt_l) > 0 || string_pos("kamaitachi", _mt_l) > 0 || string_pos("chronos", _mt_l) > 0) {
        return 6;
    }
    if (_mv_t == "treads" || string_pos("siegebreaker", _mt_l) > 0 || string_pos("ballista", _mt_l) > 0 || string_pos("mammoth", _mt_l) > 0 || string_pos("titan", _mt_l) > 0) {
        return 4;
    }
    return 5;
};

ensure_srw_unit_fields = function(_u) {
    if (!is_struct(_u)) return _u;
    if (!variable_struct_exists(_u, "has_moved")) _u.has_moved = false;
    if (!variable_struct_exists(_u, "has_acted")) _u.has_acted = false;
    if (!variable_struct_exists(_u, "has_attacked_this_turn")) _u.has_attacked_this_turn = false;
    if (!variable_struct_exists(_u, "move_undo_c")) _u.move_undo_c = -1;
    if (!variable_struct_exists(_u, "move_undo_r")) _u.move_undo_r = -1;
    if (!variable_struct_exists(_u, "move_undo_ap")) _u.move_undo_ap = 0;
    if (!variable_struct_exists(_u, "move_undo_accel")) _u.move_undo_accel = false;
    if (!variable_struct_exists(_u, "move_undo_batch")) _u.move_undo_batch = 0;
    if (!variable_struct_exists(_u, "turn1_bonus_move")) {
        _u.turn1_bonus_move = _u[$ "turn1_bonus_ap"] ?? 0;
    }
    if (!variable_struct_exists(_u, "suppression_move_pen")) _u.suppression_move_pen = 0;

    var _mt_l = string_lower(string(_u[$ "mech_type"] ?? ""));
    var _mv_t = string_lower(string(_u[$ "move_type"] ?? "biped"));
    var _is_veh = (string_copy(_mt_l, 1, 4) == "veh_");
    if (!variable_struct_exists(_u, "move_range")) {
        _u.move_range = resolve_base_move_range(_u);
    }
    _u.move_range = max(3, _u.move_range);

    if (!variable_struct_exists(_u, "max_en")) {
        if (_is_veh) {
            _u.max_en = 90;
        } else {
            var _pwr = _u[$ "power_output"] ?? 12;
            var _etier = _u[$ "era_tier"] ?? 1;
            var _mw_b = (_u[$ "is_masterwork"] ?? false) ? 15 : 0;
            _u.max_en = clamp(140 + floor(_pwr * 2) + (_etier * 8) + _mw_b, 140, 220);
        }
    }
    if (!variable_struct_exists(_u, "en")) _u.en = _u.max_en;
    _u.en = clamp(_u.en, 0, _u.max_en);
    if (!variable_struct_exists(_u, "en_regen")) {
        _u.en_regen = max(12, floor(_u.max_en * 0.12));
    }

    if (!variable_struct_exists(_u, "max_will")) _u.max_will = 150;
    if (!variable_struct_exists(_u, "will")) _u.will = 100;
    _u.will = clamp(_u.will, 50, _u.max_will);
    if (!variable_struct_exists(_u, "sp_max")) _u.sp_max = 55;
    if (!variable_struct_exists(_u, "sp_cur")) _u.sp_cur = _u.sp_max;
    _u.sp_cur = clamp(_u.sp_cur, 0, _u.sp_max);

    if (!variable_struct_exists(_u, "spirit_strike")) _u.spirit_strike = (_u[$ "spirit_bullseye"] ?? false);
    if (!variable_struct_exists(_u, "spirit_bullseye")) _u.spirit_bullseye = _u.spirit_strike;
    if (!variable_struct_exists(_u, "spirit_flash")) _u.spirit_flash = (_u[$ "spirit_mirage"] ?? false);
    if (!variable_struct_exists(_u, "spirit_mirage")) _u.spirit_mirage = _u.spirit_flash;
    if (!variable_struct_exists(_u, "spirit_valor")) _u.spirit_valor = false;
    if (!variable_struct_exists(_u, "spirit_iron_wall")) _u.spirit_iron_wall = false;
    if (!variable_struct_exists(_u, "spirit_accelerate")) _u.spirit_accelerate = false;

    if (variable_struct_exists(_u, "components") && is_struct(_u.components) && variable_struct_exists(_u.components, "torso")) {
        _u.hp = _u.components.torso.cur;
        _u.max_hp = _u.components.torso.max;
    }

    // Enrich weapons + enforce Zero-Resource Soft-Lock Guard + guaranteed 110+/120+ finisher on ALLIED Mobile Suits
    if (!variable_struct_exists(_u, "weapons") || !is_array(_u.weapons)) _u.weapons = [];
    if (array_length(_u.weapons) == 0) {
        array_push(_u.weapons, {
            name: "Emergency Knuckle Strike", short_name: "KNUCKLE",
            proj_type: "MELEE", type: "MELEE", dmg_type: "MELEE",
            range_min: 1, range_max: 1, damage: 95, anim_state: "melee",
            post_move: true, en_cost: 0, max_ammo: 0, ammo: 0, will_req: 0, crit_bonus: 5,
            desc: "Zero-resource close-quarters fallback strike."
        });
    }
    var _has_zero_res = false;
    var _has_finisher = false;
    var _best_fallback_idx = 0;
    var _best_fallback_rmin = 999;
    for (var _wi = 0; _wi < array_length(_u.weapons); _wi++) {
        var _w = _u.weapons[_wi];
        if (!is_struct(_w)) continue;
        enrich_srw_weapon_metadata(_w, _u);
        var _w_pt = string_upper(string(_w[$ "proj_type"] ?? ""));
        var _w_tp = string_upper(string(_w[$ "type"] ?? ""));
        if (_w_pt == "MELEE" || _w_tp == "MELEE") {
            if ((_w[$ "will_req"] ?? 0) == 0) {
                _w.en_cost = 0;
                _w.max_ammo = 0;
                _w.ammo = 0;
                _w.post_move = true;
            }
        }
        if ((_w[$ "en_cost"] ?? 0) == 0 && (_w[$ "max_ammo"] ?? 0) == 0 && (_w[$ "will_req"] ?? 0) == 0 && (_w[$ "post_move"] ?? false)) {
            _has_zero_res = true;
        }
        if ((_w[$ "will_req"] ?? 0) >= 110) {
            _has_finisher = true;
        }
        var _w_rmin = _w[$ "range_min"] ?? 1;
        if (_w_rmin < _best_fallback_rmin) {
            _best_fallback_rmin = _w_rmin;
            _best_fallback_idx = _wi;
        }
    }
    if (!_has_zero_res && array_length(_u.weapons) > 0) {
        var _fb_w = _u.weapons[_best_fallback_idx];
        if (is_struct(_fb_w)) {
            _fb_w.en_cost = 0;
            _fb_w.max_ammo = 0;
            _fb_w.ammo = 0;
            _fb_w.will_req = 0;
            _fb_w.post_move = true;
        }
    }
    if (!_has_finisher && (_u[$ "team"] ?? "") == "ALLIED" && !_is_veh) {
        var _is_high_mob = (_mv_t == "aero" || _mv_t == "hover" || string_pos("stratos", _mt_l) > 0 || string_pos("aether", _mt_l) > 0 || string_pos("muramasa", _mt_l) > 0 || string_pos("cassian", _mt_l) > 0 || string_pos("takahashi", _mt_l) > 0);
        var _fin_wpn = _is_high_mob
            ? { name: "Limit-Break Overdrive", short_name: "LIMIT BREAK", proj_type: "BEAM_PULSE", type: "ENERGY", dmg_type: "ENERGY", anim_state: "fire_beam", damage: 295, range_min: 1, range_max: 3, post_move: true, ap_cost: 3, en_cost: 35, max_ammo: 0, ammo: 0, will_req: 120, crit_bonus: 15, srw_dmg_scaled: true, desc: "High-Will SRW finisher overdrive burst." }
            : { name: "Full-Burst Assault", short_name: "FULL BURST", proj_type: "KINETIC_CANNON", type: "KINETIC", dmg_type: "KINETIC", anim_state: "fire_rifle", damage: 275, range_min: 1, range_max: 3, post_move: true, ap_cost: 3, en_cost: 25, max_ammo: 0, ammo: 0, will_req: 110, crit_bonus: 10, srw_dmg_scaled: true, desc: "110+ Will synchronized full-arsenal finisher." };
        enrich_srw_weapon_metadata(_fin_wpn, _u);
        array_push(_u.weapons, _fin_wpn);
    }

    // Hybrid AP-Tactics Pool (minimum 6 AP so units can Move + Shoot or Double-Attack)
    _u.max_ap = max(6, _u[$ "max_ap"] ?? 6);
    if (!variable_struct_exists(_u, "current_ap")) _u.current_ap = _u.max_ap;
    _u.current_ap = clamp(_u.current_ap, 0, max(_u.max_ap, _u.current_ap));
    _u.current_heat = 0;
    if (!variable_struct_exists(_u, "max_heat")) _u.max_heat = 100;
    return _u;
};

can_unit_use_weapon = function(_u, _w, _dist = -1, _target = undefined, _is_counter = false) {
    if (!is_struct(_u) || (_u[$ "is_destroyed"] ?? false)) return { ok: false, reason: "DESTROYED" };
    if (!is_struct(_w)) return { ok: false, reason: "NO WEAPON" };
    if (!_is_counter && (_u[$ "braced"] ?? false)) return { ok: false, reason: "BRACED" };
    var _ap_req = _w[$ "ap_cost"] ?? 2;
    if (!_is_counter && (_u[$ "current_ap"] ?? 0) < _ap_req) return { ok: false, reason: "LOW AP (" + string(_ap_req) + ")" };
    var _en_req = _w[$ "en_cost"] ?? 0;
    if ((_u[$ "en"] ?? 0) < _en_req) return { ok: false, reason: "LOW EN" };
    var _w_req = _w[$ "will_req"] ?? 0;
    if ((_u[$ "will"] ?? 100) < _w_req) return { ok: false, reason: "WILL < " + string(_w_req) };
    if (is_struct(_target)) {
        var _w_pt = string_upper(string(_w[$ "proj_type"] ?? ""));
        var _tgt_air = (_target[$ "is_aircraft"] ?? false) || (string_lower(string(_target[$ "move_type"] ?? "")) == "aero");
        var _atk_air = (_u[$ "is_aircraft"] ?? false) || (string_lower(string(_u[$ "move_type"] ?? "")) == "aero");
        if (_w_pt == "MELEE" && _tgt_air && !_atk_air) return { ok: false, reason: "AIRBORNE" };
    }
    if (_dist >= 0) {
        var _u_el = _u[$ "elev"] ?? 0;
        var _t_el = is_struct(_target) ? (_target[$ "elev"] ?? 0) : 0;
        var _eff_max = (_w[$ "range_max"] ?? 1) + max(0, _u_el - _t_el);
        if (_dist < (_w[$ "range_min"] ?? 1) || _dist > _eff_max) return { ok: false, reason: "OUT OF RANGE" };
    }
    return { ok: true, reason: "READY" };
};

consume_unit_weapon_resources = function(_u, _w, _is_counter = false) {
    if (!is_struct(_u) || !is_struct(_w)) return;
    var _en_cost = _w[$ "en_cost"] ?? 0;
    if (_en_cost > 0) {
        _u.en = max(0, (_u[$ "en"] ?? 0) - _en_cost);
    }
    if (!_is_counter) {
        var _ap_cost = _w[$ "ap_cost"] ?? 2;
        _u.current_ap = max(0, (_u[$ "current_ap"] ?? 0) - _ap_cost);
        _u.has_attacked_this_turn = true;
        _u.move_undo_c = -1;
        _u.move_undo_r = -1;
        _u.move_undo_accel = false;
        _u.has_acted = (_u.current_ap <= 0);
    }
};

is_weapon_melee_class = function(_w) {
    if (!is_struct(_w)) return false;
    var _pt = string_upper(string(_w[$ "proj_type"] ?? ""));
    var _wt = string_upper(string(_w[$ "type"] ?? (_w[$ "dmg_type"] ?? "")));
    var _nm = string_upper(string(_w[$ "name"] ?? ""));
    var _sn = string_upper(string(_w[$ "short_name"] ?? ""));
    return (_pt == "MELEE" || _wt == "MELEE" || string_pos("MELEE", _wt) > 0 || ((_w[$ "range_max"] ?? 1) <= 1 && (string_pos("SABER", _nm + " " + _sn) > 0 || string_pos("BLADE", _nm + " " + _sn) > 0 || string_pos("AXE", _nm + " " + _sn) > 0 || string_pos("CLAW", _nm + " " + _sn) > 0 || string_pos("KATANA", _nm + " " + _sn) > 0 || string_pos("MACE", _nm + " " + _sn) > 0 || string_pos("GLADIUS", _nm + " " + _sn) > 0)));
};

is_weapon_special_class = function(_w) {
    if (!is_struct(_w)) return false;
    var _nm = string_upper(string(_w[$ "name"] ?? ""));
    return ((_w[$ "will_req"] ?? 0) >= 110 || (_w[$ "en_cost"] ?? 0) > 0 || string_pos("LIMIT", _nm) > 0 || string_pos("FULL BURST", _nm) > 0 || string_pos("OVERDRIVE", _nm) > 0);
};

select_smart_context_weapon = function(_atk, _def, _dist, _override_mode = "AUTO") {
    if (!is_struct(_atk) || !is_array(_atk[$ "weapons"]) || array_length(_atk.weapons) == 0) return undefined;
    var _ovr = string_upper(string(_override_mode));
    var _best_w = undefined;
    var _best_dmg = -1;

    if (_ovr == "MELEE") {
        for (var _i = 0; _i < array_length(_atk.weapons); _i++) {
            var _w = _atk.weapons[_i];
            if (is_weapon_melee_class(_w) && can_unit_use_weapon(_atk, _w, _dist, _def, false).ok) {
                if ((_w[$ "damage"] ?? 0) > _best_dmg) { _best_dmg = _w[$ "damage"] ?? 0; _best_w = _w; }
            }
        }
        return _best_w;
    }
    if (_ovr == "SPECIAL") {
        for (var _i = 0; _i < array_length(_atk.weapons); _i++) {
            var _w = _atk.weapons[_i];
            if (is_weapon_special_class(_w) && can_unit_use_weapon(_atk, _w, _dist, _def, false).ok) {
                if ((_w[$ "damage"] ?? 0) > _best_dmg) { _best_dmg = _w[$ "damage"] ?? 0; _best_w = _w; }
            }
        }
        return _best_w;
    }
    if (_ovr == "RANGED") {
        for (var _i = 0; _i < array_length(_atk.weapons); _i++) {
            var _w = _atk.weapons[_i];
            if (!is_weapon_melee_class(_w) && !is_weapon_special_class(_w) && can_unit_use_weapon(_atk, _w, _dist, _def, false).ok) {
                if ((_w[$ "damage"] ?? 0) > _best_dmg) { _best_dmg = _w[$ "damage"] ?? 0; _best_w = _w; }
            }
        }
        if (is_undefined(_best_w)) {
            for (var _i = 0; _i < array_length(_atk.weapons); _i++) {
                var _w = _atk.weapons[_i];
                if (!is_weapon_melee_class(_w) && can_unit_use_weapon(_atk, _w, _dist, _def, false).ok) {
                    if ((_w[$ "damage"] ?? 0) > _best_dmg) { _best_dmg = _w[$ "damage"] ?? 0; _best_w = _w; }
                }
            }
        }
        return _best_w;
    }

    // AUTO smart-context: Range 1 prefers Melee; Range 2+ prefers Primary Ranged (with fallback)
    if (_dist <= 1) {
        for (var _i = 0; _i < array_length(_atk.weapons); _i++) {
            var _w = _atk.weapons[_i];
            if (is_weapon_melee_class(_w) && can_unit_use_weapon(_atk, _w, _dist, _def, false).ok) {
                if ((_w[$ "damage"] ?? 0) > _best_dmg) { _best_dmg = _w[$ "damage"] ?? 0; _best_w = _w; }
            }
        }
        if (!is_undefined(_best_w)) return _best_w;
    }
    for (var _i = 0; _i < array_length(_atk.weapons); _i++) {
        var _w = _atk.weapons[_i];
        if (!is_weapon_melee_class(_w) && !is_weapon_special_class(_w) && can_unit_use_weapon(_atk, _w, _dist, _def, false).ok) {
            if ((_w[$ "damage"] ?? 0) > _best_dmg) { _best_dmg = _w[$ "damage"] ?? 0; _best_w = _w; }
        }
    }
    if (!is_undefined(_best_w)) return _best_w;
    for (var _i = 0; _i < array_length(_atk.weapons); _i++) {
        var _w = _atk.weapons[_i];
        if (can_unit_use_weapon(_atk, _w, _dist, _def, false).ok) {
            if ((_w[$ "damage"] ?? 0) > _best_dmg) { _best_dmg = _w[$ "damage"] ?? 0; _best_w = _w; }
        }
    }
    return _best_w;
};

apply_srw_will_gain = function(_u, _delta, _reason = "") {
    if (!is_struct(_u) || (_u[$ "is_destroyed"] ?? false) || _delta == 0) return;
    var _prev_w = _u[$ "will"] ?? 100;
    var _max_w = _u[$ "max_will"] ?? 150;
    _u.will = clamp(_prev_w + _delta, 50, _max_w);
    if (_prev_w < 110 && _u.will >= 110) {
        add_log("[WILL 110+] " + _u.callsign + " reached high morale! Finisher weapons unlocking!");
    } else if (_prev_w < 130 && _u.will >= 130) {
        add_log("[WILL 130+] " + _u.callsign + " hit Ace Overdrive morale!");
    }
};

// --- ALLIED / PLAYER PMC BATTLEGROUP (8 Units) ---
// 1. Alpha-01: Commander Unit (Player Heavy Ironclad)
array_push(units, {
    id: "ALLIED_0",
    callsign: "Alpha-01 'WARHAMMER'",
    pilot_name: "Commander",
    pilot_is_player: true,
    portrait: ((instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && is_numeric(obj_GameManager.player_commander.portrait_asset) && obj_GameManager.player_commander.portrait_asset != noone && sprite_exists(obj_GameManager.player_commander.portrait_asset)) ? obj_GameManager.player_commander.portrait_asset : spr_portrait_commander_silhouette),
    team: "ALLIED",
    mech_type: "ironclad",
    grid_c: 3, grid_r: 4, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 0,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 100.0, heat_dissipation: 35.0,
    accuracy: 82, evasion: 48, braced: false,
    components: _create_components(680, 420, 620, 180, 240, 32),
    weapons: [
        { name: "Type-77 120mm Cannon", short_name: "120MM CANNON", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 15, range_min: 1, range_max: 6, damage: 165, anim_state: "fire_rifle", desc: "Kinetic solid-slug with high penetration arc." },
        { name: "Cybernetic Demolition Mace & Shield", short_name: "CYBER MACE", proj_type: "MELEE", ap_cost: 3, heat_cost: 8, range_min: 1, range_max: 1, damage: 220, anim_state: "melee", desc: "High-voltage kinetic demolition mace and shield bash in close combat." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(180, 220, 255),
    is_destroyed: false
});

// 2. Alpha-02: Colony Interceptor (AET-01 Aether)
array_push(units, {
    id: "ALLIED_1",
    callsign: "Alpha-02 'VALKYRIE'",
    pilot_name: "Lt. Sonya Cruz",
    team: "ALLIED",
    mech_type: "aether",
    grid_c: 2, grid_r: 5, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 0,
    max_ap: 7, current_ap: 7,
    current_heat: 0.0, max_heat: 90.0, heat_dissipation: 40.0,
    accuracy: 88, evasion: 68, braced: false,
    components: _create_components(490, 310, 440, 160, 220, 22),
    weapons: [
        { name: "Coherent Beam Pulse Rifle", short_name: "BEAM RIFLE", proj_type: "BEAM_PULSE", ap_cost: 3, heat_cost: 20, range_min: 1, range_max: 7, damage: 180, anim_state: "fire_beam", desc: "High-intensity focused laser pulse." },
        { name: "High-Frequency Beam Saber", short_name: "BEAM SABER", proj_type: "MELEE", ap_cost: 2, heat_cost: 12, range_min: 1, range_max: 1, damage: 190, anim_state: "melee", desc: "Thermal plasma blade slash." },
        { name: "Ares Micro-Missile Pod", short_name: "POD MISSILES", proj_type: "MICRO_MISSILE", ap_cost: 3, heat_cost: 18, range_min: 2, range_max: 6, damage: 140, anim_state: "fire_missiles", desc: "Lightweight homing cluster." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(160, 235, 255),
    is_destroyed: false
});

// 3. Alpha-03: Zaibatsu High-Mobility Striker (Muramasa Prototype)
array_push(units, {
    id: "ALLIED_2",
    callsign: "Alpha-03 'KUSANAGI'",
    pilot_name: "Operative Ren",
    team: "ALLIED",
    mech_type: "muramasa",
    grid_c: 4, grid_r: 2, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 0,
    max_ap: 8, current_ap: 8,
    current_heat: 0.0, max_heat: 85.0, heat_dissipation: 35.0,
    accuracy: 85, evasion: 75, braced: false,
    components: _create_components(440, 280, 420, 150, 200, 18),
    weapons: [
        { name: "Muramasa Plasma Katana", short_name: "PLASMA BLADE", proj_type: "MELEE", ap_cost: 3, heat_cost: 14, range_min: 1, range_max: 1, damage: 240, anim_state: "melee", desc: "Monofilament thermal blade." },
        { name: "Dual Plasma Cannons", short_name: "PLASMA CANNON", proj_type: "RAILGUN_SLUG", ap_cost: 4, heat_cost: 28, range_min: 1, range_max: 5, damage: 205, anim_state: "fire_plasma", desc: "Twin magnetic containment bursts." },
        { name: "Rotary Vulcan Harass", short_name: "VULCAN", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 3, damage: 75, anim_state: "fire_chaingun", desc: "Point-defense deterrent." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.20,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(200, 200, 255),
    is_destroyed: false
});

// 4. Alpha-04: Terran Heavy Artillery (Siegebreaker Tank Chassis)
array_push(units, {
    id: "ALLIED_3",
    callsign: "Alpha-04 'SIEGEBREAKER'",
    pilot_name: "Gunner Miller",
    team: "ALLIED",
    mech_type: "siegebreaker",
    grid_c: 1, grid_r: 2, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 0,
    max_ap: 5, current_ap: 5,
    current_heat: 0.0, max_heat: 120.0, heat_dissipation: 28.0,
    accuracy: 90, evasion: 25, braced: true,
    components: _create_components(850, 450, 750, 220, 300, 45),
    weapons: [
        { name: "Titan 300mm Siege Railgun", short_name: "300MM RAILGUN", proj_type: "RAILGUN_SLUG", ap_cost: 4, heat_cost: 32, range_min: 3, range_max: 10, damage: 320, anim_state: "fire_siege", desc: "Ultra-high kinetic hypersonic slug." },
        { name: "Counter-Battery 120mm Shell", short_name: "120MM SOLID", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 15, range_min: 2, range_max: 7, damage: 170, anim_state: "fire_siege", desc: "Arced ballistic bombardment." },
        { name: "Defensive Flak Cannon", short_name: "DEF FLAK", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 3, damage: 90, anim_state: "fire_chaingun", desc: "Area denial shrapnel." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.12,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(220, 210, 180),
    is_destroyed: false
});

// 5. Bravo-01: Terran Coalition Line Unit (Mass Production Ironclad)
array_push(units, {
    id: "ALLIED_4",
    callsign: "Bravo-01 'BULWARK'",
    pilot_name: "Cpl. Diaz",
    team: "ALLIED",
    mech_type: "ironclad",
    grid_c: 3, grid_r: 6, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 0,
    max_ap: 5, current_ap: 5,
    current_heat: 0.0, max_heat: 100.0, heat_dissipation: 30.0,
    accuracy: 75, evasion: 42, braced: false,
    components: _create_components(620, 380, 560, 160, 210, 30),
    weapons: [
        { name: "Type-77 120mm Cannon", short_name: "120MM CANNON", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 15, range_min: 1, range_max: 6, damage: 150, anim_state: "fire_rifle", desc: "Standard issue kinetic cannon." },
        { name: "GAU-88 Heavy Vulcan", short_name: "VULCAN", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 4, damage: 80, anim_state: "fire_chaingun", desc: "Rapid fire rotary." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(170, 200, 230),
    is_destroyed: false
});

// 6. Bravo-02: Terran Coalition Heavy Line (Ironclad MP)
array_push(units, {
    id: "ALLIED_5",
    callsign: "Bravo-02 'AEGIS'",
    pilot_name: "Sgt. Kovacs",
    team: "ALLIED",
    mech_type: "ironclad",
    grid_c: 4, grid_r: 5, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 0,
    max_ap: 5, current_ap: 5,
    current_heat: 0.0, max_heat: 100.0, heat_dissipation: 30.0,
    accuracy: 76, evasion: 40, braced: false,
    components: _create_components(640, 390, 580, 170, 220, 32),
    weapons: [
        { name: "Type-77 120mm Cannon", short_name: "120MM CANNON", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 15, range_min: 1, range_max: 6, damage: 155, anim_state: "fire_rifle", desc: "Standard cannon." },
        { name: "Ares Micro-Missile Pod", short_name: "MISSILES", proj_type: "MICRO_MISSILE", ap_cost: 4, heat_cost: 20, range_min: 2, range_max: 6, damage: 170, anim_state: "fire_missiles", desc: "Missile pod." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(170, 200, 230),
    is_destroyed: false
});

// 7. Bravo-03: Colony Escort (Aether MP)
array_push(units, {
    id: "ALLIED_6",
    callsign: "Bravo-03 'ZEPHYR'",
    pilot_name: "Ens. Novak",
    team: "ALLIED",
    mech_type: "aether",
    grid_c: 2, grid_r: 3, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 0,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 90.0, heat_dissipation: 38.0,
    accuracy: 84, evasion: 64, braced: false,
    components: _create_components(460, 290, 410, 150, 210, 20),
    weapons: [
        { name: "Coherent Beam Rifle", short_name: "BEAM RIFLE", proj_type: "BEAM_PULSE", ap_cost: 3, heat_cost: 18, range_min: 1, range_max: 6, damage: 165, anim_state: "fire_beam", desc: "Laser pulse weapon." },
        { name: "Beam Saber", short_name: "SABER", proj_type: "MELEE", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 1, damage: 175, anim_state: "melee", desc: "Thermal slash." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(150, 220, 245),
    is_destroyed: false
});

// 8. Bravo-04: Zaibatsu Escort (Muramasa MP)
array_push(units, {
    id: "ALLIED_7",
    callsign: "Bravo-04 'RONIN'",
    pilot_name: "Agent Jin",
    team: "ALLIED",
    mech_type: "muramasa",
    grid_c: 5, grid_r: 4, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 0,
    max_ap: 7, current_ap: 7,
    current_heat: 0.0, max_heat: 85.0, heat_dissipation: 32.0,
    accuracy: 82, evasion: 70, braced: false,
    components: _create_components(430, 270, 400, 140, 190, 18),
    weapons: [
        { name: "Plasma Katana", short_name: "KATANA", proj_type: "MELEE", ap_cost: 3, heat_cost: 12, range_min: 1, range_max: 1, damage: 220, anim_state: "melee", desc: "Energy blade." },
        { name: "Plasma Cannon", short_name: "PLASMA", proj_type: "RAILGUN_SLUG", ap_cost: 4, heat_cost: 24, range_min: 1, range_max: 4, damage: 185, anim_state: "fire_plasma", desc: "Plasma bolt." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.20,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(190, 190, 240),
    is_destroyed: false
});


// --- HOSTILE SYNDICATE & OUTLAW BATTLEGROUP (13 Units) ---
// 1. Viper-01: Syndicate Boss Flagship (Reaver Prime - Customized Ironclad)
array_push(units, {
    id: "HOSTILE_0",
    callsign: "Viper-01 'REAVER PRIME'",
    pilot_name: "Warlord Malakar",
    team: "HOSTILE",
    mech_type: "ironclad",
    grid_c: 16, grid_r: 16, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 7, current_ap: 7,
    current_heat: 0.0, max_heat: 130.0, heat_dissipation: 35.0,
    accuracy: 82, evasion: 45, braced: false,
    components: _create_components(880, 520, 780, 220, 320, 36),
    weapons: [
        { name: "Syndicate Siege 120mm", short_name: "120MM REAVER", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 16, range_min: 1, range_max: 7, damage: 185, anim_state: "fire_rifle", desc: "Overcharged kinetic breech." },
        { name: "Rotary Flak Cannon", short_name: "HEAVY FLAK", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 4, damage: 95, anim_state: "fire_chaingun", desc: "Serrated shrapnel stream." },
        { name: "Heavy Spiked Claw", short_name: "CRUSHER CLAW", proj_type: "MELEE", ap_cost: 3, heat_cost: 10, range_min: 1, range_max: 1, damage: 250, anim_state: "melee", desc: "Devastating melee clamp." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 110, 110),
    is_destroyed: false
});

// 2. Viper-02: Raider Skirmisher (SCR-12 Hyena)
array_push(units, {
    id: "HOSTILE_1",
    callsign: "Viper-02 'SCAVENGER'",
    pilot_name: "Rogue Gnasher",
    team: "HOSTILE",
    mech_type: "hyena",
    grid_c: 15, grid_r: 14, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 80.0, heat_dissipation: 30.0,
    accuracy: 72, evasion: 62, braced: false,
    components: _create_components(420, 290, 440, 130, 170, 18),
    weapons: [
        { name: "Scrapper Flak Scattergun", short_name: "FLAK SCATTER", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 12, range_min: 1, range_max: 4, damage: 110, anim_state: "fire_flak", desc: "Scrap metal shrapnel blast." },
        { name: "Hydraulic Scrap Claw", short_name: "SCRAP CLAW", proj_type: "MELEE", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 1, damage: 180, anim_state: "melee", desc: "Industrial cutting claw." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 170, 120),
    is_destroyed: false
});

// 3. Viper-03: Raider Skirmisher (SCR-12 Hyena)
array_push(units, {
    id: "HOSTILE_2",
    callsign: "Viper-03 'CARRION'",
    pilot_name: "Rogue Grin",
    team: "HOSTILE",
    mech_type: "hyena",
    grid_c: 17, grid_r: 15, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 80.0, heat_dissipation: 30.0,
    accuracy: 74, evasion: 60, braced: false,
    components: _create_components(430, 290, 450, 130, 170, 18),
    weapons: [
        { name: "Scrapper Flak Scattergun", short_name: "FLAK SCATTER", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 12, range_min: 1, range_max: 4, damage: 110, anim_state: "fire_flak", desc: "Flak scatter." },
        { name: "Hydraulic Scrap Claw", short_name: "SCRAP CLAW", proj_type: "MELEE", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 1, damage: 180, anim_state: "melee", desc: "Scrap claw." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 170, 120),
    is_destroyed: false
});

// 4. Viper-04: Raider Skirmisher (SCR-12 Hyena)
array_push(units, {
    id: "HOSTILE_3",
    callsign: "Viper-04 'RUSTFANG'",
    pilot_name: "Rogue Snarl",
    team: "HOSTILE",
    mech_type: "hyena",
    grid_c: 14, grid_r: 16, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 80.0, heat_dissipation: 30.0,
    accuracy: 70, evasion: 65, braced: false,
    components: _create_components(410, 280, 430, 120, 160, 16),
    weapons: [
        { name: "Scrap Rocket Salvo", short_name: "ROCKETS", proj_type: "MICRO_MISSILE", ap_cost: 3, heat_cost: 16, range_min: 2, range_max: 5, damage: 145, anim_state: "fire_flak", desc: "Improvised rockets." },
        { name: "Hydraulic Scrap Claw", short_name: "SCRAP CLAW", proj_type: "MELEE", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 1, damage: 185, anim_state: "melee", desc: "Claw tear." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 170, 120),
    is_destroyed: false
});

// 5. Viper-05: Rogue Assassin (Stolen Muramasa Blade)
array_push(units, {
    id: "HOSTILE_4",
    callsign: "Viper-05 'SHADOW'",
    pilot_name: "Ex-Agent Kuro",
    team: "HOSTILE",
    mech_type: "muramasa",
    grid_c: 13, grid_r: 14, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 8, current_ap: 8,
    current_heat: 0.0, max_heat: 85.0, heat_dissipation: 34.0,
    accuracy: 86, evasion: 74, braced: false,
    components: _create_components(450, 280, 420, 150, 200, 20),
    weapons: [
        { name: "Plasma Katana", short_name: "KATANA", proj_type: "MELEE", ap_cost: 3, heat_cost: 14, range_min: 1, range_max: 1, damage: 235, anim_state: "melee", desc: "Energy blade." },
        { name: "Plasma Cannon", short_name: "PLASMA", proj_type: "RAILGUN_SLUG", ap_cost: 4, heat_cost: 25, range_min: 1, range_max: 5, damage: 195, anim_state: "fire_plasma", desc: "Magnetic burst." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.20,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(230, 140, 240),
    is_destroyed: false
});

// 6. Outlaw-01: Captured Ironclad Heavy Frontline
array_push(units, {
    id: "HOSTILE_5",
    callsign: "Outlaw-01 'DREAD'",
    pilot_name: "Marauder Jax",
    team: "HOSTILE",
    mech_type: "ironclad",
    grid_c: 15, grid_r: 12, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 5, current_ap: 5,
    current_heat: 0.0, max_heat: 100.0, heat_dissipation: 30.0,
    accuracy: 74, evasion: 44, braced: false,
    components: _create_components(620, 380, 560, 160, 220, 30),
    weapons: [
        { name: "Type-77 120mm Autocannon", short_name: "120MM CANNON", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 15, range_min: 1, range_max: 6, damage: 150, anim_state: "fire_rifle", desc: "Captured 120mm." },
        { name: "GAU-88 Heavy Vulcan", short_name: "VULCAN", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 4, damage: 80, anim_state: "fire_chaingun", desc: "Vulcan stream." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 120, 120),
    is_destroyed: false
});

// 7. Outlaw-02: Stolen Aether Interceptor
array_push(units, {
    id: "HOSTILE_6",
    callsign: "Outlaw-02 'SPECTRE'",
    pilot_name: "Deserter Vane",
    team: "HOSTILE",
    mech_type: "aether",
    grid_c: 12, grid_r: 15, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 90.0, heat_dissipation: 38.0,
    accuracy: 84, evasion: 66, braced: false,
    components: _create_components(460, 290, 420, 150, 210, 20),
    weapons: [
        { name: "Coherent Beam Rifle", short_name: "BEAM RIFLE", proj_type: "BEAM_PULSE", ap_cost: 3, heat_cost: 18, range_min: 1, range_max: 6, damage: 170, anim_state: "fire_beam", desc: "Stolen laser rifle." },
        { name: "Beam Saber", short_name: "SABER", proj_type: "MELEE", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 1, damage: 180, anim_state: "melee", desc: "High heat saber." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 150, 180),
    is_destroyed: false
});

// 8. Outlaw-03: Heavy Outlaw Grunt (Ironclad)
array_push(units, {
    id: "HOSTILE_7",
    callsign: "Outlaw-03 'GARGOYLE'",
    pilot_name: "Marauder Tyke",
    team: "HOSTILE",
    mech_type: "ironclad",
    grid_c: 16, grid_r: 13, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 5, current_ap: 5,
    current_heat: 0.0, max_heat: 100.0, heat_dissipation: 30.0,
    accuracy: 72, evasion: 40, braced: false,
    components: _create_components(600, 360, 540, 150, 200, 28),
    weapons: [
        { name: "120mm Autocannon", short_name: "120MM CANNON", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 15, range_min: 1, range_max: 5, damage: 145, anim_state: "fire_rifle", desc: "Kinetic weapon." },
        { name: "Missile Pod", short_name: "MISSILES", proj_type: "MICRO_MISSILE", ap_cost: 4, heat_cost: 20, range_min: 2, range_max: 6, damage: 165, anim_state: "fire_missiles", desc: "Rocket swarm." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 120, 120),
    is_destroyed: false
});

// 9. Outlaw-04: Rogue Muramasa Skirmisher
array_push(units, {
    id: "HOSTILE_8",
    callsign: "Outlaw-04 'ONI'",
    pilot_name: "Rogue Kenji",
    team: "HOSTILE",
    mech_type: "muramasa",
    grid_c: 14, grid_r: 15, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 7, current_ap: 7,
    current_heat: 0.0, max_heat: 85.0, heat_dissipation: 32.0,
    accuracy: 80, evasion: 70, braced: false,
    components: _create_components(430, 270, 410, 140, 190, 18),
    weapons: [
        { name: "Plasma Katana", short_name: "KATANA", proj_type: "MELEE", ap_cost: 3, heat_cost: 12, range_min: 1, range_max: 1, damage: 215, anim_state: "melee", desc: "Blade slash." },
        { name: "Plasma Cannon", short_name: "PLASMA", proj_type: "RAILGUN_SLUG", ap_cost: 4, heat_cost: 24, range_min: 1, range_max: 4, damage: 180, anim_state: "fire_plasma", desc: "Plasma strike." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.20,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(230, 130, 220),
    is_destroyed: false
});

// 10. Outlaw-05: Hyena Salvage Raider
array_push(units, {
    id: "HOSTILE_9",
    callsign: "Outlaw-05 'SCRAPHEAP'",
    pilot_name: "Rogue Patch",
    team: "HOSTILE",
    mech_type: "hyena",
    grid_c: 13, grid_r: 12, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 80.0, heat_dissipation: 30.0,
    accuracy: 70, evasion: 60, braced: false,
    components: _create_components(400, 270, 410, 120, 150, 16),
    weapons: [
        { name: "Scrapper Flak", short_name: "FLAK", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 4, damage: 105, anim_state: "fire_flak", desc: "Flak burst." },
        { name: "Scrap Claw", short_name: "CLAW", proj_type: "MELEE", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 1, damage: 175, anim_state: "melee", desc: "Claw strike." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 170, 120),
    is_destroyed: false
});

// 11. Outlaw-06: Hyena Salvage Raider
array_push(units, {
    id: "HOSTILE_10",
    callsign: "Outlaw-06 'BONECRUSHER'",
    pilot_name: "Rogue Maul",
    team: "HOSTILE",
    mech_type: "hyena",
    grid_c: 15, grid_r: 15, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 80.0, heat_dissipation: 30.0,
    accuracy: 71, evasion: 62, braced: false,
    components: _create_components(410, 280, 420, 120, 160, 16),
    weapons: [
        { name: "Scrapper Flak", short_name: "FLAK", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 4, damage: 105, anim_state: "fire_flak", desc: "Flak." },
        { name: "Scrap Claw", short_name: "CLAW", proj_type: "MELEE", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 1, damage: 175, anim_state: "melee", desc: "Claw." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 170, 120),
    is_destroyed: false
});

// 12. Outlaw-07: Stolen Aether Sniper
array_push(units, {
    id: "HOSTILE_11",
    callsign: "Outlaw-07 'WRAITH'",
    pilot_name: "Rogue Ghost",
    team: "HOSTILE",
    mech_type: "aether",
    grid_c: 16, grid_r: 11, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 6, current_ap: 6,
    current_heat: 0.0, max_heat: 90.0, heat_dissipation: 38.0,
    accuracy: 86, evasion: 65, braced: false,
    components: _create_components(450, 280, 410, 150, 200, 20),
    weapons: [
        { name: "Coherent Beam Rifle", short_name: "BEAM RIFLE", proj_type: "BEAM_PULSE", ap_cost: 3, heat_cost: 18, range_min: 2, range_max: 7, damage: 175, anim_state: "fire_beam", desc: "Long range laser beam." },
        { name: "Beam Saber", short_name: "SABER", proj_type: "MELEE", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 1, damage: 170, anim_state: "melee", desc: "Saber." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.18,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 150, 180),
    is_destroyed: false
});

// 13. Outlaw-08: Captured Ironclad Line
array_push(units, {
    id: "HOSTILE_12",
    callsign: "Outlaw-08 'RUSTBUCKET'",
    pilot_name: "Marauder Clank",
    team: "HOSTILE",
    mech_type: "ironclad",
    grid_c: 17, grid_r: 12, elev: 0,
    visual_x: 0, visual_y: 0,
    facing: 3,
    max_ap: 5, current_ap: 5,
    current_heat: 0.0, max_heat: 100.0, heat_dissipation: 30.0,
    accuracy: 70, evasion: 38, braced: false,
    components: _create_components(590, 350, 530, 150, 190, 26),
    weapons: [
        { name: "120mm Autocannon", short_name: "120MM CANNON", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 15, range_min: 1, range_max: 5, damage: 140, anim_state: "fire_rifle", desc: "Standard solid cannon." },
        { name: "Vulcan Harass", short_name: "VULCAN", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 3, damage: 75, anim_state: "fire_chaingun", desc: "Vulcan." }
    ],
    anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
    recoil_x: 0, recoil_y: 0, recoil_shake: 0,
    image_blend: make_color_rgb(255, 120, 120),
    is_destroyed: false
});

// =========================================================================
// INTERACTIVE PROLOGUE AMBUSH SORTIE OVERRIDE (DOC 51)
// =========================================================================
if (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "is_prologue") && _combat_ctx.is_prologue) {
    load_map(10); // Deep Space Orbital Docking Perimeter (theater: "SPACE")
    units = [];
    var _cmdr_callsign = (instance_exists(obj_GameManager) ? ("Genesis-01 '" + obj_GameManager.player_commander.callsign + "'") : "Genesis-01 'PILOT'");
    var _cmdr_name = (instance_exists(obj_GameManager) ? obj_GameManager.player_commander.name : "Acting Pilot");
    var _cmdr_spr = spr_ms_pmc_aegis_visor;
    
    // Calculate Pilot Stat influence
    var _acc_bonus = 0;
    var _eva_bonus = 0;
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.player_commander, "stats")) {
        var _c_stats = obj_GameManager.player_commander.stats;
        _acc_bonus = floor((_c_stats.gunnery - 40) * 0.4);
        _eva_bonus = floor((_c_stats.evasion - 40) * 0.4);
    }

    // Unit 0: Player's newly forged Flagship Mobile Suit (fallback to GHA-00 Genesis Prototype only if Hangar empty)
    var _pro_dm = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs") && is_array(obj_GameManager.inventory.deployable_mechs) && array_length(obj_GameManager.inventory.deployable_mechs) > 0)
        ? obj_GameManager.inventory.deployable_mechs[0]
        : undefined;
    var _pro_spr = _cmdr_spr;
    var _pro_mtype = "pmc_aegis_visor";
    var _pro_blend = c_white;
    var _pro_hp = 750;
    var _pro_ap = 8;
    var _pro_callsign = _cmdr_callsign;
    var _pro_aid = "alloy_vanguard_comp";
    var _pro_qg = "B";
    var _pro_acc_idx = 0;
    var _pro_cr_idx = 1;
    var _pro_wov_p = "";
    var _pro_wov_s = "";
    var _pro_pc = undefined;
    var _pro_raw_wpns = undefined;
    var _pro_wpns = [
        { name: "120mm Proto-Rail Rifle", short_name: "RAIL RIFLE", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 5, damage: 135, anim_state: "fire_rifle", desc: "Experimental pre-war rapid magnetic slug accelerator." },
        { name: "Hyper-Particle Beam Rifle", short_name: "BEAM RIFLE", proj_type: "BEAM_PULSE", ap_cost: 3, heat_cost: 18, range_min: 1, range_max: 7, damage: 220, anim_state: "fire_rifle", desc: "Devastating focused particle beam punch." },
        { name: "Pre-War Plasma Saber", short_name: "PLASMA SABER", proj_type: "MELEE", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 1, damage: 260, anim_state: "melee", desc: "Superheated plasma cutting blade." },
        { name: "VLS Micro-Missile Pod", short_name: "VLS MISSILES", proj_type: "MICRO_MISSILE", ap_cost: 3, heat_cost: 16, range_min: 2, range_max: 6, damage: 175, anim_state: "fire_rifle", desc: "Multi-target tracking swarm warheads." }
    ];
    if (is_struct(_pro_dm)) {
        _pro_callsign = string(variable_struct_get(_pro_dm, "callsign") ?? (variable_struct_get(_pro_dm, "name") ?? _cmdr_callsign));
        var _p_spr = variable_struct_get(_pro_dm, "sprite_asset");
        if (is_numeric(_p_spr) && _p_spr != noone && _p_spr != -1 && sprite_exists(_p_spr)) {
            _pro_spr = _p_spr;
            var _ps_nm = string_lower(sprite_get_name(_p_spr));
            if (string_pos("stratos", _ps_nm) > 0) _pro_mtype = "pmc_stratos_vector";
            else if (string_pos("colossus", _ps_nm) > 0) _pro_mtype = "pmc_colossus_forge";
            else if (string_pos("aegis", _ps_nm) > 0) _pro_mtype = "pmc_aegis_visor";
        } else {
            var _p_cid = string(variable_struct_get(_pro_dm, "chassis_id") ?? (variable_struct_get(_pro_dm, "mech_type") ?? ""));
            if (_p_cid != "") _pro_mtype = _p_cid;
        }
        _pro_spr = scr_resolve_sd_variant_sprite(_pro_dm, _pro_spr);
        _pro_aid = string(variable_struct_get(_pro_dm, "alloy_id") ?? _pro_aid);
        _pro_qg = string(variable_struct_get(_pro_dm, "quality_grade") ?? _pro_qg);
        _pro_pc = variable_struct_get(_pro_dm, "part_composition");
        _pro_raw_wpns = variable_struct_get(_pro_dm, "weapons");
        _pro_wov_p = string(variable_struct_get(_pro_dm, "weapon_overlay_primary") ?? "");
        _pro_wov_s = string(variable_struct_get(_pro_dm, "weapon_overlay_secondary") ?? "");
        var _p_acci = variable_struct_get(_pro_dm, "alloy_accent_idx");
        var _p_cri  = variable_struct_get(_pro_dm, "tier_crest_idx");
        _pro_acc_idx = is_numeric(_p_acci) ? _p_acci : scr_resolve_alloy_accent_index(_pro_aid);
        _pro_cr_idx  = is_numeric(_p_cri) ? _p_cri : scr_resolve_quality_crest_index(_pro_qg);
        var _p_pid = string(variable_struct_get(_pro_dm, "paint_id") ?? "paint_alloy");
        var _p_fp = (_p_pid == "paint_factory") || (variable_struct_get(_pro_dm, "use_factory_paint") == true);
        var _p_cp = variable_struct_get(_pro_dm, "custom_paint_color");
        if (_p_fp) {
            _pro_blend = c_white;
        } else if (is_numeric(_p_cp) && _p_cp != -1 && _p_cp != c_white) {
            _pro_blend = _p_cp;
        } else {
            _pro_blend = scr_get_alloy_procedural_color(_pro_aid);
        }
        var _p_arm = variable_struct_get(_pro_dm, "armor_rating") ?? 750;
        _pro_hp = max(750, floor(_p_arm * 0.75));
        _pro_ap = 8 + (variable_struct_get(_pro_dm, "reactor_ap_bonus") ?? 0);
        var _p_cwp = (is_struct(_pro_pc) && variable_struct_exists(_pro_pc, "weapon") && is_struct(_pro_pc.weapon)) ? _pro_pc.weapon : undefined;
        var _p_rwl = is_array(_pro_raw_wpns) ? _pro_raw_wpns : [];
        var _p_built = scr_resolve_combat_weapons_list(_p_rwl, _p_cwp, true);
        if (array_length(_p_built) > 0) _pro_wpns = _p_built;
    }

    var _pro_cmdr_rp = undefined;
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "facilities") && variable_struct_exists(obj_GameManager.facilities, "roster_pilots") && is_array(obj_GameManager.facilities.roster_pilots)) {
        for (var _pri = 0; _pri < array_length(obj_GameManager.facilities.roster_pilots); _pri++) {
            var _prp = obj_GameManager.facilities.roster_pilots[_pri];
            if (is_struct(_prp) && ((variable_struct_get(_prp, "is_player_commander") ?? false) || (variable_struct_get(_prp, "id") ?? "") == "player_commander")) {
                _pro_cmdr_rp = _prp;
                break;
            }
        }
    }

    array_push(units, {
        id: "ALLIED_0",
        callsign: _pro_callsign,
        linked_mech_id: is_struct(_pro_dm) ? (variable_struct_get(_pro_dm, "id") ?? "") : "",
        blueprint_id: is_struct(_pro_dm) ? (variable_struct_get(_pro_dm, "blueprint_id") ?? "") : "",
        pilot_name: _cmdr_name,
        pilot_is_player: true,
        character_id: is_struct(_pro_cmdr_rp) ? scr_pilot_get_uid(_pro_cmdr_rp) : "player_commander",
        pilot_id: is_struct(_pro_cmdr_rp) ? scr_pilot_get_uid(_pro_cmdr_rp) : "player_commander",
        pilot_struct: _pro_cmdr_rp,
        doctrine: is_struct(_pro_cmdr_rp) ? string(variable_struct_get(_pro_cmdr_rp, "doctrine") ?? "") : "",
        doctrine_perks: (is_struct(_pro_cmdr_rp) && variable_struct_exists(_pro_cmdr_rp, "doctrine_perks") && is_array(_pro_cmdr_rp.doctrine_perks)) ? _pro_cmdr_rp.doctrine_perks : [],
        rank_perks: (is_struct(_pro_cmdr_rp) && variable_struct_exists(_pro_cmdr_rp, "rank_perks") && is_array(_pro_cmdr_rp.rank_perks)) ? _pro_cmdr_rp.rank_perks : [],
        kills: 0,
        battle_kills: 0,
        portrait: ((instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && is_numeric(obj_GameManager.player_commander.portrait_asset) && obj_GameManager.player_commander.portrait_asset != noone && sprite_exists(obj_GameManager.player_commander.portrait_asset)) ? obj_GameManager.player_commander.portrait_asset : spr_portrait_commander_silhouette),
        team: "ALLIED",
        mech_type: _pro_mtype,
        sprite_asset: _pro_spr,
        sprite_idle: _pro_spr,
        alloy_id: _pro_aid,
        quality_grade: _pro_qg,
        alloy_accent_idx: _pro_acc_idx,
        tier_crest_idx: _pro_cr_idx,
        weapon_overlay_primary: _pro_wov_p,
        weapon_overlay_secondary: _pro_wov_s,
        part_composition: _pro_pc,
        raw_weapons_ids: _pro_raw_wpns,
        is_player_custom: true,
        paint_id: is_struct(_pro_dm) ? string(variable_struct_get(_pro_dm, "paint_id") ?? "paint_alloy") : "paint_alloy",
        use_factory_paint: is_struct(_pro_dm) && ((string(variable_struct_get(_pro_dm, "paint_id") ?? "") == "paint_factory") || (variable_struct_get(_pro_dm, "use_factory_paint") == true)),
        custom_paint_color: _pro_blend,
        grid_c: 4, grid_r: 4, elev: 0,
        visual_x: 0, visual_y: 0,
        facing: 0,
        max_ap: _pro_ap, current_ap: _pro_ap,
        current_heat: 0.0, max_heat: 100.0, heat_dissipation: 45.0,
        accuracy: 86 + _acc_bonus, evasion: 52 + _eva_bonus, braced: false,
        components: _create_components(_pro_hp, floor(_pro_hp * 0.56), floor(_pro_hp * 0.82), floor(_pro_hp * 0.32), floor(_pro_hp * 0.38), 32),
        weapons: _pro_wpns,
        anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
        recoil_x: 0, recoil_y: 0, recoil_shake: 0,
        image_blend: _pro_blend,
        is_destroyed: false
    });

    // Hostile 0: Era 0 Space-Capable Rim-Syndicate Pirate Interceptor (NO Ground Trucks or Enemy MS in Space Era 0!)
    array_push(units, {
        id: "HOSTILE_0",
        callsign: "Raider-01 'SKULL DART'",
        pilot_name: "Hyena Space Raider",
        team: "HOSTILE",
        mech_type: "veh_colony_dart",
        sprite_asset: spr_veh_colony_dart_idle,
        move_type: "aero",
        space_adapted: true,
        grid_c: 7, grid_r: 3, elev: 0,
        visual_x: 0, visual_y: 0,
        facing: 3,
        max_ap: 6, current_ap: 6,
        current_heat: 0.0, max_heat: 75.0, heat_dissipation: 30.0,
        accuracy: 66, evasion: 42, braced: false,
        components: _create_components(185, 90, 150, 60, 80, 10),
        weapons: [
            { name: "30mm Nose Autocannon", short_name: "30mm AUTO", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 4, damage: 65, anim_state: "fire_rifle", desc: "Zero-G interceptor rotary burst." },
            { name: "Micro-Rocket Salvo", short_name: "MICRO-RKT", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 12, range_min: 1, range_max: 4, damage: 85, anim_state: "fire_rifle", desc: "Conventional space anti-armor rocket." }
        ],
        anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.16,
        recoil_x: 0, recoil_y: 0, recoil_shake: 0,
        image_blend: make_color_rgb(255, 155, 120),
        is_destroyed: false
    });

    // Hostile 1: Era 0 Space-Capable Rim-Syndicate Boarding Gunship (NO Atmospheric Choppers in Space!)
    array_push(units, {
        id: "HOSTILE_1",
        callsign: "Raider-02 'VULTURE GUNSHIP'",
        pilot_name: "Hyena Gunship Pilot",
        team: "HOSTILE",
        mech_type: "veh_colony_gunship",
        sprite_asset: spr_veh_colony_gunship_idle,
        move_type: "aero",
        space_adapted: true,
        grid_c: 8, grid_r: 4, elev: 0,
        visual_x: 0, visual_y: 0,
        facing: 3,
        max_ap: 6, current_ap: 6,
        current_heat: 0.0, max_heat: 75.0, heat_dissipation: 30.0,
        accuracy: 68, evasion: 50, braced: false,
        components: _create_components(195, 95, 155, 65, 85, 10),
        weapons: [
            { name: "Twin 25mm Pod Autocannons", short_name: "TWIN 25mm", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 8, range_min: 1, range_max: 4, damage: 70, anim_state: "fire_rifle", desc: "Zero-G gunship strafing burst." },
            { name: "Unguided Rocket Pod", short_name: "ROCKET POD", proj_type: "MICRO_MISSILE", ap_cost: 3, heat_cost: 14, range_min: 2, range_max: 5, damage: 85, anim_state: "fire_rifle", desc: "Conventional rocket pod salvo." }
        ],
        anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.16,
        recoil_x: 0, recoil_y: 0, recoil_shake: 0,
        image_blend: make_color_rgb(255, 165, 125),
        is_destroyed: false
    });

    // Hostile 2: Era 0 Conventional Rim-Syndicate Heavy Scrap Bomber
    array_push(units, {
        id: "HOSTILE_2",
        callsign: "Raider-03 'SCRAP BOMBER'",
        pilot_name: "Hyena Flight Lead",
        team: "HOSTILE",
        mech_type: "veh_syndicate_bomber",
        sprite_asset: spr_veh_syndicate_bomber_idle,
        grid_c: 7, grid_r: 6, elev: 0,
        visual_x: 0, visual_y: 0,
        facing: 3,
        max_ap: 6, current_ap: 6,
        current_heat: 0.0, max_heat: 85.0, heat_dissipation: 28.0,
        accuracy: 72, evasion: 38, braced: false,
        components: _create_components(310, 150, 240, 95, 120, 14),
        weapons: [
            { name: "Heavy Nose Autocannon", short_name: "NOSE CANNON", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 14, range_min: 1, range_max: 6, damage: 115, anim_state: "fire_rifle", desc: "Heavy conventional airframe cannon." },
            { name: "Dumb-Fire Torpedo Rack", short_name: "TORPEDO", proj_type: "MICRO_MISSILE", ap_cost: 3, heat_cost: 18, range_min: 2, range_max: 5, damage: 130, anim_state: "fire_rifle", desc: "Conventional anti-ship warhead." }
        ],
        anim_state: "idle", anim_timer: 0, anim_frame: 0.0, anim_speed: 0.15,
        recoil_x: 0, recoil_y: 0, recoil_shake: 0,
        image_blend: make_color_rgb(255, 135, 115),
        is_destroyed: false
    });
    // Disable random Nemesis incursion during prologue
    nemesis_incursion_checked = true;
    add_log("[ERA 0 FIRST CONTACT] Hyena Raiders (Conventional Vehicles): 'WHAT THE HELL IS THAT?! A WALKING TANK?!'");
}

// Ensure sprite_asset is initialized on every combat unit
for (var i = 0; i < array_length(units); i++) {
    var _u = units[i];
    if (!variable_struct_exists(_u, "sprite_asset") || !is_numeric(_u.sprite_asset) || _u.sprite_asset == noone || !sprite_exists(_u.sprite_asset)) {
        var _cand = asset_get_index("spr_ms_" + string(_u.mech_type) + "_idle");
        if (is_numeric(_cand) && _cand != -1 && sprite_exists(_cand)) {
            _u.sprite_asset = _cand;
        } else {
            _u.sprite_asset = spr_ms_ironclad_idle;
        }
    }
}

// Tactical Radio Comms Opening Intercom Bark (Doc 52)
var _is_board_ctx = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "is_boarding_defense") && _combat_ctx.is_boarding_defense);
if (_is_board_ctx) {
    // Beat 3 Maiden Boarding Defense: deploy only the player's active sortie prototype(s) (solo maiden sortie)
    var _bd_keep = 1;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "selected_sortie_indices") && is_array(obj_GameManager.selected_sortie_indices)) {
        _bd_keep = clamp(array_length(obj_GameManager.selected_sortie_indices), 1, 4);
    }
    var _bd_kept = 0;
    for (var _bdi = 0; _bdi < array_length(units); _bdi++) {
        if (units[_bdi].team == "ALLIED") {
            if (_bd_kept < _bd_keep) {
                _bd_kept++;
            } else {
                array_delete(units, _bdi, 1);
                _bdi--;
            }
        }
    }
}
if ((is_undefined(_combat_ctx) || !variable_struct_exists(_combat_ctx, "is_prologue") || !_combat_ctx.is_prologue) && !_is_board_ctx && !_is_siege_ctx && array_length(units) > 0) {
    var _first_enemy = undefined;
    for (var u = 0; u < array_length(units); u++) {
        if (units[u].team == "HOSTILE") {
            _first_enemy = units[u];
            break;
        }
    }
    if (!is_undefined(_first_enemy)) {
        var _enemy_portrait = (variable_struct_exists(_first_enemy, "portrait") && is_numeric(_first_enemy.portrait) && _first_enemy.portrait != noone && sprite_exists(_first_enemy.portrait)) ? _first_enemy.portrait : ((variable_struct_exists(_first_enemy, "sprite_asset") && is_numeric(_first_enemy.sprite_asset) && _first_enemy.sprite_asset != noone && sprite_exists(_first_enemy.sprite_asset)) ? _first_enemy.sprite_asset : spr_portrait_commander_male);
        scr_vn_trigger_combat_intercom(_first_enemy.pilot_name + " [" + _first_enemy.callsign + "]", _enemy_portrait, "Hostile vanguard detected on tactical radar. All units, weapons free! Tear their armor apart!", 180, make_color_rgb(255, 90, 90));
    }
}

// Initialize unit visual coordinates & base SRW move_range before perks/doctrines/affinity
for (var i = 0; i < array_length(units); i++) {
    var _u = units[i];
    _u.elev = grid_elev[_u.grid_c][_u.grid_r];
    _u.visual_x = iso_to_screen_x(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
    _u.visual_y = iso_to_screen_y(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
    if (!variable_struct_exists(_u, "move_type")) {
        var _umt_0 = string_lower(string(_u[$ "mech_type"] ?? ""));
        if (_umt_0 == "aether" || _umt_0 == "zephyr" || _umt_0 == "custom_aero" || string_pos("stratos", _umt_0) > 0) _u.move_type = "aero";
        else if (_umt_0 == "kepler" || _umt_0 == "oberon" || _umt_0 == "custom_hover") _u.move_type = "hover";
        else if (_umt_0 == "ballista" || _umt_0 == "titan" || _umt_0 == "siegebreaker" || _umt_0 == "custom_tread") _u.move_type = "treads";
        else _u.move_type = "biped";
    }
    if (!variable_struct_exists(_u, "move_range")) {
        _u.move_range = resolve_base_move_range(_u);
    }
}

// Helper: Apply Pilot Rank Perks, Fatigue, Rested Bonus, Bonds & Doctrine Perks (Idempotent per unit)
apply_pilot_combat_perks_and_doctrines = function(_u, _plt) {
    if (!is_struct(_u) || !is_struct(_plt)) return;
    if (variable_struct_exists(_u, "pilot_perks_applied") && _u.pilot_perks_applied) return;
    _u.pilot_perks_applied = true;

    scr_pilot_ensure_stats(_plt);
    _u.pilot_struct = _plt;
    _u.pilot_ref_id = scr_pilot_get_uid(_plt);
    _u.wingman_id = string(variable_struct_get(_plt, "wingman_id") ?? "");
    _u.doctrine = string(variable_struct_get(_plt, "doctrine") ?? "");
    _u.doctrine_perks = (variable_struct_exists(_plt, "doctrine_perks") && is_array(_plt.doctrine_perks)) ? _plt.doctrine_perks : [];
    _u.twin_bonds = (variable_struct_exists(_plt, "twin_bonds") && is_struct(_plt.twin_bonds)) ? _plt.twin_bonds : {};
    _u.support_def_bonds = (variable_struct_exists(_plt, "support_def_bonds") && is_struct(_plt.support_def_bonds)) ? _plt.support_def_bonds : {};
    _u.fatigue = variable_struct_get(_plt, "fatigue") ?? (_u[$ "fatigue"] ?? 0);

    if (variable_struct_exists(_plt, "rested_bonus") && _plt.rested_bonus) {
        _u.accuracy = min(99, _u.accuracy + 5);
        _u.evasion = min(85, _u.evasion + 5);
        _plt.rested_bonus = false;
        add_log("[RESTED READINESS] " + _plt.callsign + " well-rested (+5% Acc/Eva)!");
    }
    if ((variable_struct_get(_plt, "fatigue") ?? 0) >= 50) {
        _u.evasion = max(0, _u.evasion - 10);
        add_log("[FATIGUED PILOT] " + _plt.name + " (" + _plt.callsign + ") suffering combat exhaustion (-10% Eva)!");
    }
    if (variable_struct_exists(_plt, "rank_perks") && is_array(_plt.rank_perks)) {
        if (array_contains(_plt.rank_perks, "Quick Draw")) {
            _u.turn1_bonus_move = (_u[$ "turn1_bonus_move"] ?? 0) + 1;
            _u.turn1_bonus_ap = (_u[$ "turn1_bonus_ap"] ?? 0) + 1;
            add_log("[ACE PERK] " + _plt.callsign + " triggered 'Quick Draw' (+1 Turn 1 Move)!");
        }
        if (array_contains(_plt.rank_perks, "Deadeye")) {
            _u.crit_chance = min(99, (variable_struct_exists(_u, "crit_chance") ? _u.crit_chance : 10) + 15);
            add_log("[ACE PERK] " + _plt.callsign + " active 'Deadeye' (+15% Crit Rate)!");
        }
        if (array_contains(_plt.rank_perks, "Overdrive")) {
            _u.has_overdrive = true;
        }
        if (array_contains(_plt.rank_perks, "Point-Blank Specialist")) {
            _u.accuracy = min(99, _u.accuracy + 12);
            add_log("[ACE PERK] " + _plt.callsign + " active 'Point-Blank Specialist' (+12% Acc)!");
        }
        if (array_contains(_plt.rank_perks, "Chaff Decoy")) {
            _u.evasion = min(85, _u.evasion + 12);
            add_log("[ACE PERK] " + _plt.callsign + " active 'Chaff Decoy' (+12% Evasion)!");
        }
        if (array_contains(_plt.rank_perks, "Scrapper's Eye")) {
            _u.crit_chance = min(99, (variable_struct_exists(_u, "crit_chance") ? _u.crit_chance : 10) + 10);
            add_log("[ACE PERK] " + _plt.callsign + " active 'Scrapper's Eye' (+10% Crit)!");
        }
    }

    var _db = scr_pilot_get_doctrine_bonuses(_plt);
    var _pr_idx = variable_struct_get(_plt, "rank_idx") ?? ((variable_struct_get(_plt, "is_ace") ?? false) ? 4 : 1);
    var _sp_base = clamp(40 + _pr_idx * 15, 40, 100);
    if (!variable_struct_exists(_u, "sp_max")) _u.sp_max = _sp_base;
    if (!variable_struct_exists(_u, "sp_cur")) _u.sp_cur = _sp_base;
    if (_db.max_sp_bonus > 0) {
        _u.sp_max += _db.max_sp_bonus;
        _u.sp_cur += _db.max_sp_bonus;
    }
    _u.evasion = min(90, _u.evasion + _db.evasion_pct);
    _u.move_range = (_u[$ "move_range"] ?? 5) + _db.move_range_bonus;
    _u.max_en = (_u[$ "max_en"] ?? 160) + (_db.max_ap_bonus * 15) + floor(_db.max_heat_bonus * 0.5);
    _u.en = _u.max_en;
    _u.max_ap += _db.max_ap_bonus;
    _u.current_ap += _db.max_ap_bonus;
    _u.spirit_discount = (_u[$ "spirit_discount"] ?? 0) + _db.spirit_sp_discount;
    _u.crit_chance = min(99, (_u[$ "crit_chance"] ?? 10) + _db.crit_chance_pct);
    if (_db.torso_armor_flat > 0 && variable_struct_exists(_u, "components") && variable_struct_exists(_u.components, "torso")) {
        _u.components.torso.armor += _db.torso_armor_flat;
    }
    if (_db.ranged_max_range_bonus > 0 && variable_struct_exists(_u, "weapons") && is_array(_u.weapons)) {
        for (var _dwi = 0; _dwi < array_length(_u.weapons); _dwi++) {
            var _dw = _u.weapons[_dwi];
            if (is_struct(_dw) && (_dw[$ "range_max"] ?? 1) >= 2) {
                _dw.range_max += _db.ranged_max_range_bonus;
            }
        }
    }

    _u.doc_cqb_dmg_pct = _db.cqb_dmg_pct;
    _u.doc_armor_ignore_mult = _db.armor_ignore_mult;
    _u.doc_vs_braced_heavy_dmg_pct = _db.vs_braced_heavy_dmg_pct;
    _u.doc_incoming_hull_dmg_mult = _db.incoming_hull_dmg_mult;
    _u.breacher_endure_ready = _db.breacher_endure;
    _u.doc_long_range_acc_pct = _db.long_range_acc_pct;
    _u.doc_cover_ignore_pct = _db.cover_ignore_pct;
    _u.doc_sniper_t3_dmg_pct = _db.sniper_t3_dmg_pct;
    _u.doc_crit_mult_bonus = _db.crit_mult_bonus;
    _u.doc_high_ground_hit_pct = _db.high_ground_hit_pct;
    _u.doc_high_ground_dmg_pct = _db.high_ground_dmg_pct;
    _u.doc_counter_hit_pct = _db.counter_hit_pct;
    _u.doc_counter_dmg_pct = _db.counter_dmg_pct;
    _u.doc_counter_ap_min = _db.counter_ap_min;
    _u.doc_flank_dmg_pct = _db.flank_dmg_pct;
    _u.doc_fatigue_reduction = _db.sortie_fatigue_reduction;
    _u.has_ew_doctrine = _db.unlock_ew_ping;
    _u.doc_ew_range_bonus = _db.ew_ping_range_bonus;
    _u.doc_enemy_hit_penalty_pct = _db.enemy_hit_penalty_pct;
    _u.doc_ew_lock_stacks = _db.ew_ping_lock_stacks;
    _u.doc_ew_chaff_turns = _db.ew_chaff_turns;
    _u.doc_vs_ew_locked_dmg_pct = _db.vs_ew_locked_dmg_pct;
    _u.doc_commander_t1 = scr_pilot_has_doctrine_perk(_plt, "doc_commander_t1");
    _u.doc_commander_t3 = scr_pilot_has_doctrine_perk(_plt, "doc_commander_t3");
    _u.doc_twin_sp_disc = _db.twin_sp_discount;
    _u.doc_start_will_aura_applied = false;
};

// 5a-ii. Pilot Roster Integration, Frame Affinity & Active Perks (Doc 51)
if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
    var _r_pilots = obj_GameManager.facilities.roster_pilots;
    var _is_prol_5a = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "is_prologue") && _combat_ctx.is_prologue);
    var _has_dep_mechs_5a = (variable_struct_exists(obj_GameManager, "inventory") && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs") && is_array(obj_GameManager.inventory.deployable_mechs) && array_length(obj_GameManager.inventory.deployable_mechs) > 0);
    var _has_player_unit_5a = false;
    for (var _pu5a = 0; _pu5a < array_length(units); _pu5a++) {
        if (units[_pu5a].team == "ALLIED" && (units[_pu5a][$ "pilot_is_player"] ?? false)) {
            _has_player_unit_5a = true;
            break;
        }
    }
    if (!_is_prol_5a) {
        var _allied_idx = 0;
        for (var u = 0; u < array_length(units); u++) {
            var _un = units[u];
            if (_un.team == "ALLIED" && (_un[$ "pilot_is_player"] ?? false)) continue;
            if (_un.team == "ALLIED") {
                while (_allied_idx < array_length(_r_pilots)) {
                    var _cand_p = _r_pilots[_allied_idx];
                    var _cand_is_cmdr = is_struct(_cand_p) && ((_cand_p[$ "is_player_commander"] ?? false) || ((_cand_p[$ "id"] ?? "") == "player_commander"));
                    if (_has_player_unit_5a && _cand_is_cmdr) {
                        _allied_idx++;
                        continue;
                    }
                    break;
                }
                if (_allied_idx >= array_length(_r_pilots)) break;
                var _pilot = _r_pilots[_allied_idx];
                if (_pilot.status == "ACTIVE") {
                    scr_pilot_ensure_stats(_pilot);
                    _un.pilot_struct = _pilot;
                    _un.character_id = scr_pilot_get_uid(_pilot);
                    _un.pilot_id = _un.character_id;
                    _un.wingman_id = string(variable_struct_get(_pilot, "wingman_id") ?? "");
                    _un.doctrine = string(variable_struct_get(_pilot, "doctrine") ?? "");
                    _un.doctrine_perks = (variable_struct_exists(_pilot, "doctrine_perks") && is_array(_pilot.doctrine_perks)) ? _pilot.doctrine_perks : [];
                    _un.twin_bonds = (variable_struct_exists(_pilot, "twin_bonds") && is_struct(_pilot.twin_bonds)) ? _pilot.twin_bonds : {};
                    _un.support_def_bonds = (variable_struct_exists(_pilot, "support_def_bonds") && is_struct(_pilot.support_def_bonds)) ? _pilot.support_def_bonds : {};
                    _un.pilot_name = _pilot.name;
                    _un.callsign = _pilot.callsign + " [" + string_upper(_un.mech_type) + "]";
                    _un.accuracy = max(55, _pilot.accuracy);
                    _un.evasion = max(35, _pilot.reflexes);
                    _un.pilot_reflexes = _pilot.reflexes;
                    _un.combat_stat = variable_struct_exists(_pilot, "combat_stat") ? _pilot.combat_stat : 8;
                    _un.tactics_stat = variable_struct_exists(_pilot, "tactics_stat") ? _pilot.tactics_stat : 8;
                    _un.rank_perks = (variable_struct_exists(_pilot, "rank_perks") && is_array(_pilot.rank_perks)) ? _pilot.rank_perks : [];
                    _un.pilot_affinity = (variable_struct_exists(_pilot, "affinity") ? _pilot.affinity : "ironclad");
                    _un.mutated_traits = (variable_struct_exists(_pilot, "mutated_traits") && is_array(_pilot.mutated_traits)) ? _pilot.mutated_traits : [];
                    _un.kills = 0;

                    // A-068/A-071: Defer sortie fatigue until post-prune deployed units loop
                    _un.fatigue = variable_struct_exists(_pilot, "fatigue") ? _pilot.fatigue : 0;

                    // Frame Affinity Resonance Check
                    var _p_aff = string_lower(_un.pilot_affinity);
                    var _m_type = string_lower(_un.mech_type);
                    if (_p_aff == _m_type ||
                        (_p_aff == "ironclad" && (_m_type == "ironclad" || _m_type == "biped")) ||
                        (_p_aff == "aether" && (_m_type == "aether" || _m_type == "aero")) ||
                        (_p_aff == "muramasa" && (_m_type == "muramasa" || _m_type == "hover")) ||
                        (_p_aff == "treads" && (_m_type == "titan" || _m_type == "treads"))) {
                        _un.has_affinity_match = true;
                        _un.accuracy += 8;
                        _un.evasion += 8;
                        _un.move_range = (_un[$ "move_range"] ?? 5) + 1;
                        _un.max_en = (_un[$ "max_en"] ?? 160) + 15;
                        _un.en = _un.max_en;
                    }
                    if (!_has_dep_mechs_5a || _allied_idx >= 4) {
                        apply_pilot_combat_perks_and_doctrines(_un, _pilot);
                    }
                    _allied_idx++;
                }
            }
        }
    }
}

// 5a. Dynamic Mass-Production Line Chassis Assignment (docs/29 & docs/30)
if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "mass_production_contracts")) {
    var _mp_terran = obj_FactionManager.mass_production_contracts[$ "faction_a"];
    var _mp_syndicate = obj_FactionManager.mass_production_contracts[$ "faction_c"];
    
    for (var u = 0; u < array_length(units); u++) {
        var _un = units[u];
        // Allied line units field the active Terran Mass-Production Suit
        if (_un.id == "ALLIED_4" || _un.id == "ALLIED_5") {
            if (!is_undefined(_mp_terran)) {
                _un.callsign = ((_un.id == "ALLIED_4") ? "Bravo-01 " : "Bravo-02 ") + "(" + _mp_terran.baseline_suit_name + ")";
                if (variable_struct_exists(_mp_terran, "sprite_asset") && is_numeric(_mp_terran.sprite_asset) && _mp_terran.sprite_asset != noone && sprite_exists(_mp_terran.sprite_asset)) {
                    _un.sprite_asset = _mp_terran.sprite_asset;
                }
            }
        }
        // Hostile Outlaw grunts field the active Syndicate Mass-Production Suit
        if (string_pos("OUTLAW_", _un.id) > 0 || _un.id == "ENEMY_5" || _un.id == "ENEMY_7") {
            if (!is_undefined(_mp_syndicate)) {
                _un.callsign = "Raider (" + _mp_syndicate.baseline_suit_name + ")";
                if (variable_struct_exists(_mp_syndicate, "sprite_asset") && is_numeric(_mp_syndicate.sprite_asset) && _mp_syndicate.sprite_asset != noone && sprite_exists(_mp_syndicate.sprite_asset)) {
                    _un.sprite_asset = _mp_syndicate.sprite_asset;
                }
            }
        }
    }
}

// 5b. Flagship Strategic Division Buffs & Theater Alignment (Goal C)
if (instance_exists(obj_GameManager)) {
    var _gm = obj_GameManager;
    var _gm_fs = _gm.flagship;
    var _cur_map = map_definitions[current_map_id];
    var _in_theater = _gm.flagship_is_in_theater(_cur_map.theater);

    if (_in_theater) {
        add_log("[ORBITAL SUPPORT ONLINE] USN-X Hephaestus in position over " + _cur_map.theater + " theater.");
        if (_gm_fs.upgrades.command_tier >= 5) {
            for (var i = 0; i < array_length(units); i++) {
                if (units[i].team == "ALLIED") {
                    units[i].move_range = (units[i][$ "move_range"] ?? 5) + 1;
                    units[i].max_en = (units[i][$ "max_en"] ?? 160) + 20;
                    units[i].en = units[i].max_en;
                    units[i].accuracy = min(99, units[i].accuracy + 20);
                }
            }
        }
    } else if (_gm_fs.transit_turns_left > 0) {
        add_log("[ORBITAL SUPPORT OFFLINE] Hephaestus in transit to " + _gm_fs.destination_sphere + " (" + string(_gm_fs.transit_turns_left) + "T).");
    } else {
        add_log("[ORBITAL SUPPORT OFFLINE] Hephaestus stationed in " + _gm_fs.current_sphere + " (out of range).");
    }
}

// 5c-0. Strategic Tech Tree Multipliers to Fielded Allied Forces (Doc 41)
var _en_res_bonus = floor(scr_research_get_bonus("ap_max")) * 12;
var _ev_bonus = floor(scr_research_get_bonus("evasion") * 100);
for (var u = 0; u < array_length(units); u++) {
    if (units[u].team == "ALLIED") {
        units[u].max_en = (units[u][$ "max_en"] ?? 160) + _en_res_bonus;
        units[u].en = units[u].max_en;
        units[u].evasion += _ev_bonus;
    }
}

// 5c-1. Strategic Logistics & Supply Starvation Check (Goal A)
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "supply_starvation") && obj_GameManager.supply_starvation) {
    for (var i = 0; i < array_length(units); i++) {
        if (units[i].team == "ALLIED") {
            units[i].move_range = max(2, (units[i][$ "move_range"] ?? 5) - 1);
            units[i].max_en = max(60, floor((units[i][$ "max_en"] ?? 160) * 0.80));
            units[i].en = min(units[i][$ "en"] ?? units[i].max_en, units[i].max_en);
            units[i].evasion = max(0, units[i].evasion - 25);
            units[i].supply_starved = true;
        }
    }
    add_log("[SUPPLY DEFICIT] Allied battlegroup suffering maintenance & fuel starvation (-1 Move, -20% EN, -25% Evasion)!");
}

// 5c-2. Custom Cooked Alloy Trait Synergy in Combat (D3 - per-unit pilot perks moved into Section 5c & 5a-ii)
if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "alloy_catalog")) {
    for (var u = 0; u < array_length(units); u++) {
        var _un = units[u];
        if (_un.team == "ALLIED") {
            // D3: Custom Cooked Alloy Trait Synergy in Combat
            var _u_aid = variable_struct_exists(_un, "alloy_id") ? _un.alloy_id : "";
            if (_u_aid != "" && variable_struct_exists(obj_GameManager.alloy_catalog, _u_aid)) {
                var _u_al = variable_struct_get(obj_GameManager.alloy_catalog, _u_aid);
                var _tr = variable_struct_exists(_u_al, "trait_name") ? _u_al.trait_name : "";
                if (_tr == "Kinetic Hardened") {
                    _un.armor = (_un.armor ?? 20) + 10;
                    add_log("[ALLOY SYNERGY] " + _un.callsign + " (" + _tr + "): +10 Armor!");
                } else if (_tr == "Zero-Void Matrix") {
                    _un.max_hp = floor(_un.max_hp * 1.10); _un.hp = _un.max_hp;
                    add_log("[ALLOY SYNERGY] " + _un.callsign + " (" + _tr + "): +10% Hull HP!");
                } else if (_tr == "Plasma Conduit") {
                    _un.accuracy = min(99, _un.accuracy + 8);
                    add_log("[ALLOY SYNERGY] " + _un.callsign + " (" + _tr + "): +8% Accuracy!");
                } else if (_tr == "Cryo-Crystalline") {
                    _un.move_range = (_un.move_range ?? 4) + 1;
                    _un.evasion = min(75, _un.evasion + 10);
                    add_log("[ALLOY SYNERGY] " + _un.callsign + " (" + _tr + "): +1 Move & +10% Eva!");
                }
            }
        }
    }
}
// 5b. Flagship Strategic Division Buffs (Doc 24)
if (instance_exists(obj_GameManager)) {
    var _gm_fs = obj_GameManager.flagship;
    // Command Tier 5: Tactical Supremacy (+1 Move, +20 EN, +20% accuracy)
    if (_gm_fs.upgrades.command_tier >= 5) {
        for (var i = 0; i < array_length(units); i++) {
            if (units[i].team == "ALLIED") {
                units[i].move_range = (units[i][$ "move_range"] ?? 5) + 1;
                units[i].max_en = (units[i][$ "max_en"] ?? 160) + 20;
                units[i].en = units[i].max_en;
                units[i].accuracy = min(99, units[i].accuracy + 20);
            }
        }
    }
    // Pilot Suite Tier 4+: Genkai Reflex Limit (+20% evasion)
    if (_gm_fs.upgrades.pilot_suite_tier >= 4) {
        for (var i = 0; i < array_length(units); i++) {
            if (units[i].team == "ALLIED") {
                units[i].evasion = min(99, units[i].evasion + 20);
            }
        }
    }
    // Master Protocol B: Orbital Siege Fortress (+35% armor rating, +10 EN regen)
    if (_gm_fs.specialization_protocol == "siege_fortress") {
        for (var i = 0; i < array_length(units); i++) {
            if (units[i].team == "ALLIED") {
                units[i].en_regen = (units[i][$ "en_regen"] ?? 18) + 10;
                if (variable_struct_exists(units[i], "components") && variable_struct_exists(units[i].components, "torso")) {
                    units[i].components.torso.armor = floor(units[i].components.torso.armor * 1.35);
                }
            }
        }
    }
}

// 5c. Ongoing Campaign Reflection: Tech Era Escalation & Competitor R&D Lineage (Doc 27)
if (instance_exists(obj_GameManager)) {
    var _gm = obj_GameManager;
    var _era = _gm[$ "timeline_era"] ?? 1;
    var _era_name = _gm[$ "timeline_era_name"] ?? "Early Solar Skirmishes";
    
    // Stage 3 Balance & Module 5 Difficulty Presets: Era 0 -> Era 4 Enemy Combat Scaling
    var _diff_prof = variable_instance_exists(_gm, "get_difficulty_profile")
        ? _gm.get_difficulty_profile()
        : { enemy_hp_mult: 1.0, enemy_armor_mult: 1.0, enemy_dmg_mult: 1.0, enemy_acc_mod: 0, enemy_crit_add: 0, base_heal_pct: 0.15, payout_mult: 1.0, salvage_mult: 1.0 };
    var _diff_mode  = variable_instance_exists(_gm, "campaign_difficulty") ? _gm.campaign_difficulty : "STANDARD";
    var _diff_hp_m  = _diff_prof.enemy_hp_mult;
    var _diff_arm_m = _diff_prof.enemy_armor_mult;
    var _diff_dmg_m = _diff_prof.enemy_dmg_mult;
    var _diff_acc_m = _diff_prof.enemy_acc_mod;
    var _hp_mult    = ((_era <= 1) ? 0.85 : ((_era == 2) ? 1.15 : ((_era == 3) ? 1.35 : 1.60))) * _diff_hp_m;
    var _armor_mult = ((_era <= 1) ? 0.90 : ((_era == 2) ? 1.15 : ((_era == 3) ? 1.30 : 1.50))) * _diff_arm_m;
    var _dmg_add    = (_era <= 1) ? 0    : ((_era == 2) ? 10   : ((_era == 3) ? 22   : 35));
    var _acc_add    = (_era <= 1) ? 0    : ((_era == 2) ? 5    : ((_era == 3) ? 10   : 15));

    for (var i = 0; i < array_length(units); i++) {
        if (units[i].team == "HOSTILE") {
            units[i].accuracy = clamp(units[i].accuracy + _acc_add + _diff_acc_m, 45, 97);
            if (_era >= 3 && (units[i].id == "HOSTILE_0" || (variable_struct_exists(units[i], "is_pilot_ace") && units[i].is_pilot_ace))) {
                units[i].max_en = (units[i][$ "max_en"] ?? 160) + 25;
                units[i].en = units[i].max_en;
                units[i].move_range = (units[i][$ "move_range"] ?? 5) + 1;
            }
            if (variable_struct_exists(units[i], "components")) {
                var _c_keys = ["torso", "arm_left", "arm_right", "legs", "head"];
                for (var ck = 0; ck < array_length(_c_keys); ck++) {
                    if (variable_struct_exists(units[i].components, _c_keys[ck])) {
                        var _cp_s = variable_struct_get(units[i].components, _c_keys[ck]);
                        if (variable_struct_exists(_cp_s, "max")) {
                            _cp_s.max = max(60, floor(_cp_s.max * _hp_mult));
                            _cp_s.cur = _cp_s.max;
                        }
                        if (variable_struct_exists(_cp_s, "armor")) {
                            _cp_s.armor = floor(_cp_s.armor * _armor_mult);
                        }
                    }
                }
            }
            if ((_dmg_add > 0 || _diff_dmg_m != 1.0) && variable_struct_exists(units[i], "weapons")) {
                for (var w = 0; w < array_length(units[i].weapons); w++) {
                    units[i].weapons[w].damage = max(15, floor((units[i].weapons[w].damage + _dmg_add) * _diff_dmg_m));
                }
            }
        }
    }
    
    // Module 1: Full Arms-Dealer Consequences -- Opposing Faction Deploys YOUR Licensed Mechs in Their Livery!
    if (instance_exists(obj_FactionManager)) {
        var _fm = obj_FactionManager;
        var _opp_raw = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "controlling_faction")) ? string_lower(string(_combat_ctx.controlling_faction)) : ((!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "faction")) ? string_lower(string(_combat_ctx.faction)) : "faction_c");
        var _opp_fk = "faction_c";
        var _opp_livery = scr_faction_get_livery_color("faction_c");
        var _opp_tag = "SYN";
        if (string_pos("terran", _opp_raw) > 0 || _opp_raw == "faction_a") { _opp_fk = "faction_a"; _opp_livery = scr_faction_get_livery_color("faction_a"); _opp_tag = "TER"; }
        else if (string_pos("colony", _opp_raw) > 0 || _opp_raw == "faction_b") { _opp_fk = "faction_b"; _opp_livery = scr_faction_get_livery_color("faction_b"); _opp_tag = "COL"; }
        else if (string_pos("zaibatsu", _opp_raw) > 0 || _opp_raw == "faction_d") { _opp_fk = "faction_d"; _opp_livery = scr_faction_get_livery_color("faction_d"); _opp_tag = "ZAI"; }
        else if (string_pos("astran", _opp_raw) > 0 || string_pos("sidereal", _opp_raw) > 0 || _opp_raw == "faction_e") { _opp_fk = "faction_e"; _opp_livery = scr_faction_get_livery_color("faction_e"); _opp_tag = "AST"; }
        else if (string_pos("martian", _opp_raw) > 0 || string_pos("tharsis", _opp_raw) > 0 || _opp_raw == "faction_f") { _opp_fk = "faction_f"; _opp_livery = scr_faction_get_livery_color("faction_f"); _opp_tag = "MAR"; }

        if (variable_struct_exists(_fm.mass_production_contracts, _opp_fk)) {
            var _mp = variable_struct_get(_fm.mass_production_contracts, _opp_fk);
            // Era 0 / Pre-Reverse-Engineering Lore Gate: Enemy factions use CONVENTIONAL VEHICLES until Era >= 2, Reverse-Engineering >= 100%, or Licensing a Player MS!
            var _is_prol_chk = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "is_prologue") && _combat_ctx.is_prologue);
            var _re_corp = (_opp_fk == "faction_a") ? "corp_vhi" : ((_opp_fk == "faction_b") ? "corp_aod" : ((_opp_fk == "faction_d") ? "corp_hats" : "corp_rust"));
            var _re_prog = (variable_instance_exists(_gm, "reverse_engineering_progress") && variable_struct_exists(_gm.reverse_engineering_progress, _re_corp)) ? variable_struct_get(_gm.reverse_engineering_progress, _re_corp) : 0;
            var _mp_stage = string(variable_struct_get(_mp, "adoption_stage") ?? "UNADOPTED");
            var _mp_deployed = (_mp.replaced && (_mp_stage == "ROLLOUT" || _mp_stage == "FRONTLINE" || _mp_stage == "MATURE"));
            var _opp_has_ms = (_era >= 2 || _re_prog >= 100 || _mp_deployed);
            if (!_is_prol_chk && !_opp_has_ms) {
                var _is_space_conv = (map_definitions[current_map_id].theater == "SPACE");
                var _conv_pool = _is_space_conv ? [
                    { mtype: "veh_colony_dart",      spr: spr_veh_colony_dart_idle,      cname: "RS-D01 Skull Dart Fighter" },
                    { mtype: "veh_colony_gunship",   spr: spr_veh_colony_gunship_idle,   cname: "RS-G09 Vulture Gunship" },
                    { mtype: "veh_syndicate_bomber", spr: spr_veh_syndicate_bomber_idle, cname: "Scrap Strike Bomber" }
                ] : [
                    { mtype: "veh_syndicate_technical", spr: spr_veh_syndicate_technical_idle, cname: "SCR-T01 Rustfang Technical" },
                    { mtype: "veh_syndicate_chopper",   spr: spr_veh_syndicate_chopper_idle,   cname: "H-09 Buzzsaw Chopper" },
                    { mtype: "veh_syndicate_bomber",    spr: spr_veh_syndicate_bomber_idle,    cname: "Scrap Strike Bomber" }
                ];
                if (_opp_fk == "faction_a") {
                    _conv_pool = [
                        { mtype: "veh_terran_mammoth",   spr: spr_veh_terran_mammoth_idle,   cname: "T-720 Mammoth Tank" },
                        { mtype: "veh_terran_skyhammer", spr: spr_veh_terran_skyhammer_idle, cname: "UH-44 Skyhammer Gunship" },
                        { mtype: "veh_terran_sabre",     spr: spr_veh_terran_sabre_idle,     cname: "A-14 Sabre Strike Jet" }
                    ];
                } else if (_opp_fk == "faction_b") {
                    _conv_pool = [
                        { mtype: "veh_colony_stiletto", spr: spr_veh_colony_stiletto_idle, cname: "K-4 Stiletto Skimmer" },
                        { mtype: "veh_colony_gunship",  spr: spr_veh_colony_gunship_idle,  cname: "V-88 Valkyrie Gunship" },
                        { mtype: "veh_colony_dart",     spr: spr_veh_colony_dart_idle,     cname: "S-10 Dart Interceptor" }
                    ];
                } else if (_opp_fk == "faction_d") {
                    _conv_pool = [
                        { mtype: "veh_zaibatsu_kurogane",  spr: spr_veh_zaibatsu_kurogane_idle,  cname: "Kurogane Cyber-Tank" },
                        { mtype: "veh_zaibatsu_rotor",     spr: spr_veh_zaibatsu_rotor_idle,     cname: "Zaibatsu Security Rotor" },
                        { mtype: "veh_zaibatsu_drone_jet", spr: spr_veh_zaibatsu_drone_jet_idle, cname: "Zaibatsu Interceptor Drone" }
                    ];
                }
                var _is_board_def = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "is_boarding_defense") && _combat_ctx.is_boarding_defense);
                if (_is_board_def) {
                    var _bd_h_kept = 0;
                    for (var u_bd = 0; u_bd < array_length(units); u_bd++) {
                        if (units[u_bd].team == "HOSTILE") {
                            if (_bd_h_kept < 3) {
                                _bd_h_kept++;
                            } else {
                                array_delete(units, u_bd, 1);
                                u_bd--;
                            }
                        }
                    }
                }
                var _cv_i = 0;
                for (var u = array_length(units) - 1; u >= 0; u--) {
                    if (units[u].team == "HOSTILE" && !(variable_struct_exists(units[u], "is_apex_boss") && units[u].is_apex_boss)) {
                        var _cpk = _is_board_def ? _conv_pool[_cv_i == 2 ? 1 : 0] : _conv_pool[_cv_i % array_length(_conv_pool)];
                        units[u].mech_type = _cpk.mtype;
                        units[u].sprite_asset = _cpk.spr;
                        units[u].callsign = _cpk.cname + " #" + string(_cv_i + 1);
                        // Gihren's Greed MS Supremacy: Conventional tanks/aircraft have fragile hulls & low evasion vs Mobile Suits!
                        units[u].evasion = min(units[u].evasion, _is_board_def ? 18 : 25);
                        if (variable_struct_exists(units[u], "components") && variable_struct_exists(units[u].components, "torso")) {
                            units[u].components.torso.max = max(110, floor(units[u].components.torso.max * (_is_board_def ? 0.45 : 0.58)));
                            units[u].components.torso.cur = units[u].components.torso.max;
                            units[u].components.torso.armor = max(4, floor(units[u].components.torso.armor * 0.50));
                        }
                        _cv_i++;
                    }
                }
                add_log("[ERA 0/1 CONVENTIONAL ARMOR] " + _opp_tag + " has not reverse-engineered Mobile Suits yet (" + string(floor(_re_prog)) + "%) - engaging conventional armor & air wings!");
                if (_is_board_def) {
                    var _b_enemy = undefined;
                    for (var _bu = 0; _bu < array_length(units); _bu++) {
                        if (units[_bu].team == "HOSTILE") { _b_enemy = units[_bu]; break; }
                    }
                    var _b_port = (!is_undefined(_b_enemy) && variable_struct_exists(_b_enemy, "portrait") && is_numeric(_b_enemy.portrait) && _b_enemy.portrait != noone && sprite_exists(_b_enemy.portrait)) ? _b_enemy.portrait : ((!is_undefined(_b_enemy) && variable_struct_exists(_b_enemy, "sprite_asset") && is_numeric(_b_enemy.sprite_asset) && _b_enemy.sprite_asset != noone && sprite_exists(_b_enemy.sprite_asset)) ? _b_enemy.sprite_asset : spr_veh_syndicate_technical_idle);
                    scr_vn_trigger_combat_intercom("HYENA RAIDER LEAD [BOARDING FORCE]", _b_port, "WHAT THE HELL IS THAT?! A walking armored giant just breached the apron?! Open fire with everything -- stop that thing!", 220, make_color_rgb(255, 130, 75));
                    add_log("[HEPHAESTUS FORGE OS] TACTICAL LOCK ENGAGED: First bipedal Mobile Suit sortie vs. conventional Hyena raiders. Break the boarding spearhead!");
                }
            }
            if (_mp_deployed) {
                var _exp_spr = variable_struct_get(_mp, "exported_sprite_asset") ?? (variable_struct_get(_mp, "sprite_asset") ?? -1);
                var _exp_liv = variable_struct_get(_mp, "exported_livery_col") ?? _opp_livery;
                var _exp_g   = string_upper(string(variable_struct_get(_mp, "exported_grade") ?? "C"));
                var _exp_al  = string(variable_struct_get(_mp, "exported_alloy_id") ?? (variable_struct_get(_mp, "alloy_id") ?? ""));
                var _exp_qg  = string(variable_struct_get(_mp, "exported_quality_grade") ?? _exp_g);
                var _exp_wpn = variable_struct_get(_mp, "exported_weapons") ?? (variable_struct_get(_mp, "weapons") ?? undefined);
                var _exp_pc  = variable_struct_get(_mp, "exported_part_composition") ?? variable_struct_get(_mp, "part_composition");
                var _exp_ipc = ((variable_struct_get(_mp, "is_player_custom") == true) || (_exp_al != "") || is_struct(_exp_pc));
                var _exp_wov_p = string(variable_struct_get(_mp, "weapon_overlay_primary") ?? "");
                var _exp_wov_s = string(variable_struct_get(_mp, "weapon_overlay_secondary") ?? "");
                var _exp_acc_raw = variable_struct_get(_mp, "alloy_accent_idx");
                var _exp_cr_raw  = variable_struct_get(_mp, "tier_crest_idx");
                var _exp_acc_i = is_numeric(_exp_acc_raw) ? _exp_acc_raw : ((_exp_al != "") ? scr_resolve_alloy_accent_index(_exp_al) : undefined);
                var _exp_cr_i  = is_numeric(_exp_cr_raw) ? _exp_cr_raw : ((_exp_qg != "") ? scr_resolve_quality_crest_index(_exp_qg) : undefined);
                var _exp_cw_part = (is_struct(_exp_pc) && variable_struct_exists(_exp_pc, "weapon") && is_struct(_exp_pc.weapon)) ? _exp_pc.weapon : undefined;
                var _exp_hp_b = (_exp_g == "S" || _exp_g == "S_GRADE_MASTERWORK") ? 1.25 : ((_exp_g == "A") ? 1.15 : ((_exp_g == "B") ? 1.08 : 1.0));
                var _deployed_lic = 0;
                for (var u = 0; u < array_length(units); u++) {
                    if (units[u].team == "HOSTILE" && !(variable_struct_exists(units[u], "is_apex_boss") && units[u].is_apex_boss)) {
                        units[u].callsign = _mp.replacement_name + " [" + _opp_tag + "]";
                        units[u].blueprint_exploited = true;
                        units[u].image_blend = _exp_liv;
                        if (is_numeric(_exp_spr) && _exp_spr != -1 && sprite_exists(_exp_spr)) {
                            units[u].sprite_asset = _exp_spr;
                            units[u].sprite_idle = _exp_spr;
                        }
                        if (_exp_al != "") units[u].alloy_id = _exp_al;
                        if (_exp_qg != "") units[u].quality_grade = _exp_qg;
                        if (is_array(_exp_wpn) && array_length(_exp_wpn) > 0) units[u].raw_weapons_ids = _exp_wpn;
                        if (is_struct(_exp_pc)) units[u].part_composition = _exp_pc;
                        if (_exp_wov_p != "") units[u].weapon_overlay_primary = _exp_wov_p;
                        if (_exp_wov_s != "") units[u].weapon_overlay_secondary = _exp_wov_s;
                        if (is_numeric(_exp_acc_i)) units[u].alloy_accent_idx = _exp_acc_i;
                        if (is_numeric(_exp_cr_i)) units[u].tier_crest_idx = _exp_cr_i;
                        var _exp_built_wpns = scr_resolve_combat_weapons_list(_exp_wpn, _exp_cw_part, true);
                        if (array_length(_exp_built_wpns) > 0) units[u].weapons = _exp_built_wpns;
                        if (_exp_ipc) units[u].is_player_custom = true;
                        if (_exp_hp_b > 1.0 && variable_struct_exists(units[u], "components") && variable_struct_exists(units[u].components, "torso")) {
                            units[u].components.torso.max = floor(units[u].components.torso.max * _exp_hp_b);
                            units[u].components.torso.cur = units[u].components.torso.max;
                        }
                        _deployed_lic++;
                    }
                }
                if (_deployed_lic > 0) {
                    add_log("[ARMS DEALER PARADOX] Hostiles are fielding YOUR licensed " + _mp.replacement_name + " (" + _opp_tag + " livery) - +15% Crit vs known weak spots!");
                }
            }
            // Arms-Dealer Risk/Reward: Superpowers that licensed your Patented Custom Alloy field its combat trait!
            if (variable_instance_exists(_gm, "licensed_faction_alloy_traits") && variable_struct_exists(_gm.licensed_faction_alloy_traits, _opp_fk)) {
                var _lic_trs = variable_struct_get(_gm.licensed_faction_alloy_traits, _opp_fk);
                if (is_array(_lic_trs) && array_length(_lic_trs) > 0) {
                    for (var _lu = 0; _lu < array_length(units); _lu++) {
                        if (units[_lu].team == "HOSTILE") {
                            for (var _lti = 0; _lti < array_length(_lic_trs); _lti++) {
                                var _ltr = _lic_trs[_lti];
                                if (_ltr == "KINETIC_RICOCHET") units[_lu].ricochet_bonus = (variable_struct_get(units[_lu], "ricochet_bonus") ?? 0) + 18;
                                else if (_ltr == "FEATHERWEIGHT_VERNIER") units[_lu].evasion = min(75, units[_lu].evasion + 10);
                                else if (_ltr == "BEAM_AMPLIFIER") units[_lu].beam_dmg_bonus = (variable_struct_get(units[_lu], "beam_dmg_bonus") ?? 0) + 0.15;
                                else if (_ltr == "STEALTH_RAM") units[_lu].evasion = min(75, units[_lu].evasion + 12);
                            }
                        }
                    }
                    add_log("[PATENTED ALLOY PARADOX] " + _opp_tag + " forces are armored with YOUR licensed alloy (" + string(_lic_trs[0]) + ")!");
                }
            }
        }
        if (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "is_flyoff_trial") && _combat_ctx.is_flyoff_trial) {
            add_log("[LIVE FLY-OFF TRIAL] Defeat the incumbent squadron to override board rejection & win the contract!");
        }
    }
    
    // Corporate HQ Strike Boss & Citadel Garrison Scaling (A-032)
    if (!is_undefined(_combat_ctx) && (_combat_ctx[$ "is_hq_strike"] ?? false)) {
        var _hq_def_r = variable_struct_get(_combat_ctx, "defense_rating") ?? 60;
        var _hq_scale = clamp(0.85 + (_hq_def_r / 200.0), 0.90, 1.35);
        var _hq_gname = variable_struct_get(_combat_ctx, "garrison_unit") ?? "HQ Citadel Guard";
        for (var _hqu = 0; _hqu < array_length(units); _hqu++) {
            if (units[_hqu].team == "HOSTILE") {
                if (variable_struct_exists(units[_hqu], "components") && variable_struct_exists(units[_hqu].components, "torso")) {
                    units[_hqu].components.torso.max = max(120, floor(units[_hqu].components.torso.max * _hq_scale));
                    units[_hqu].components.torso.cur = units[_hqu].components.torso.max;
                    units[_hqu].components.torso.armor = floor(units[_hqu].components.torso.armor * _hq_scale);
                }
                if (units[_hqu].id == "HOSTILE_0") {
                    units[_hqu].is_pilot_ace = true;
                    units[_hqu].callsign = _hq_gname + " [LEAD]";
                    units[_hqu].max_en = (units[_hqu][$ "max_en"] ?? 160) + 30;
                    units[_hqu].en = units[_hqu].max_en;
                }
            }
        }
        add_log("[HQ STRIKE] Assaulting corporate citadel: " + string(_combat_ctx.sector_name) + " (Defense Rating " + string(_hq_def_r) + ")!");
    }

    // Check Competitor Rare Prototype X-Chassis Incursion (skip eliminated corps)
    if (variable_struct_exists(_gm, "competitor_catalog") && is_struct(_gm.competitor_catalog)) {
        var _rival_keys = variable_struct_get_names(_gm.competitor_catalog);
        for (var r = 0; r < array_length(_rival_keys); r++) {
            var _rk_id = _rival_keys[r];
            var _rc = _gm.competitor_catalog[$ _rk_id];
            var _rc_elim = (is_struct(_rc) && (variable_struct_get(_rc, "is_eliminated") ?? false));
            if (!_rc_elim && variable_instance_exists(_gm, "rival_corporations") && is_struct(_gm.rival_corporations) && variable_struct_exists(_gm.rival_corporations, _rk_id)) {
                var _rc_stat = variable_struct_get(_gm.rival_corporations, _rk_id);
                if (is_struct(_rc_stat) && ((variable_struct_get(_rc_stat, "is_acquired") ?? false) || (variable_struct_get(_rc_stat, "is_destroyed") ?? false))) {
                    _rc_elim = true;
                }
            }
            if (!_rc_elim && is_struct(_rc) && _rc.has_rare_x_spec && variable_struct_exists(_rc, "rare_x_chassis") && !is_undefined(_rc.rare_x_chassis) && _era >= 3) {
                // Elite hostile leader upgrades to competitor prototype
                for (var u = 0; u < array_length(units); u++) {
                    if (units[u].id == "HOSTILE_0") {
                        units[u].callsign = units[u].pilot_name + " [" + _rc.rare_x_chassis.name + "]";
                        units[u].max_en = (units[u][$ "max_en"] ?? 160) + 25;
                        units[u].en = units[u].max_en;
                        if (variable_struct_exists(units[u], "components") && variable_struct_exists(units[u].components, "torso")) {
                            units[u].components.torso.armor += 10;
                        }
                        break;
                    }
                }
                break;
            }
        }
    }
    
    // Sync Allied Units with Player Commissioned Deployable Mechs & Pedigree
    if (variable_struct_exists(_gm, "inventory") && variable_struct_exists(_gm.inventory, "deployable_mechs")) {
        var _dmechs = _gm.inventory.deployable_mechs;
        var _sortie_list = (variable_instance_exists(_gm, "selected_sortie_indices") && is_array(_gm.selected_sortie_indices) && array_length(_gm.selected_sortie_indices) > 0) ? _gm.selected_sortie_indices : [0, 1, 2, 3];

        // Game Master Decision: Consume Tritium fuel on Battle/Sortie launch (not idle HQ days or defensive Flagship Siege)
        var _is_prol_run = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "is_prologue") && _combat_ctx.is_prologue);
        if (!_is_prol_run && !_is_siege_ctx && variable_instance_exists(_gm, "spend_raw_material")) {
            var _sortie_fuel = max(1, ceil(min(array_length(_sortie_list), 4) / 2));
            if (_gm.spend_raw_material("mat_tritium", _sortie_fuel)) {
                _gm.supply_starvation = false;
                add_log("[SORTIE FUEL] Consumed " + string(_sortie_fuel) + "x Tritium for combat launch.");
            } else {
                _gm.supply_starvation = true;
                add_log("[LOW FUEL] Insufficient Tritium - deploying on reserve power (-1 Move / -20% EN / -25% Eva)!");
            }
        }
        var _used_allied_pilot_ids = [];
        var _synced_allied_refs = [];
        if (!_is_prol_run) for (var m = 0; m < min(array_length(_sortie_list), 4); m++) {
            if (m >= array_length(units) || units[m].team != "ALLIED") continue;
            var _dm_idx = _sortie_list[m];
            if (_dm_idx < 0 || _dm_idx >= array_length(_dmechs)) continue;
            var _dm = _dmechs[_dm_idx];
            var _au = units[m];
            if (is_struct(_dm) && variable_struct_exists(_dm, "name") && _dm.name != "") {
                array_push(_synced_allied_refs, _au);
                _au.callsign = variable_struct_get(_dm, "callsign") ?? _dm.name;
                if (variable_struct_exists(_dm, "id")) _au.linked_mech_id = _dm.id;
                _au.blueprint_id = variable_struct_get(_dm, "blueprint_id") ?? "";
                _au.power_output = variable_struct_get(_dm, "power_output") ?? 12;
                if (variable_struct_exists(_dm, "part_composition") && is_struct(_dm.part_composition) && variable_struct_exists(_dm.part_composition, "head") && is_struct(_dm.part_composition.head)) {
                    _au.head_id = variable_struct_get(_dm.part_composition.head, "id") ?? "";
                }

                // Game Master Wiring: Sync Built Mech Sprite, Mech Type, Custom Paint, Armor, Speed & Research Passives
                if (variable_struct_exists(_dm, "lineage_idx")) {
                    _au.lineage_idx = _dm.lineage_idx;
                }
                if (variable_struct_exists(_dm, "chassis_id") && is_string(_dm.chassis_id) && _dm.chassis_id != "") {
                    _au.mech_type = _dm.chassis_id;
                } else if (variable_struct_exists(_dm, "mech_type") && is_string(_dm.mech_type) && _dm.mech_type != "") {
                    _au.mech_type = _dm.mech_type;
                } else if (variable_struct_exists(_dm, "lineage_idx")) {
                    if (_dm.lineage_idx == 2) _au.mech_type = "pmc_stratos_vector";
                    else if (_dm.lineage_idx == 1) _au.mech_type = "pmc_colossus_forge";
                    else if (_dm.lineage_idx == 0) _au.mech_type = "pmc_aegis_visor";
                }
                if (variable_struct_exists(_dm, "sprite_asset") && is_numeric(_dm.sprite_asset) && _dm.sprite_asset != noone && _dm.sprite_asset != -1 && sprite_exists(_dm.sprite_asset)) {
                    _au.sprite_idle = _dm.sprite_asset;
                    _au.sprite_asset = _dm.sprite_asset;
                    if (string_pos("stratos", string_lower(sprite_get_name(_dm.sprite_asset))) > 0) {
                        _au.mech_type = "pmc_stratos_vector";
                    } else if (string_pos("colossus", string_lower(sprite_get_name(_dm.sprite_asset))) > 0) {
                        _au.mech_type = "pmc_colossus_forge";
                    } else if (string_pos("aegis", string_lower(sprite_get_name(_dm.sprite_asset))) > 0) {
                        _au.mech_type = "pmc_aegis_visor";
                    }
                } else {
                    var _mt_l = string_lower(string(_au.mech_type));
                    var _rs_spr = -1;
                    if (_mt_l == "pmc_aegis_visor" || _mt_l == "aegis_visor") _rs_spr = spr_ms_pmc_aegis_visor;
                    else if (_mt_l == "pmc_colossus_forge" || _mt_l == "colossus_forge") _rs_spr = spr_ms_pmc_colossus_forge;
                    else if (_mt_l == "pmc_stratos_vector" || _mt_l == "stratos_vector") _rs_spr = spr_ms_pmc_stratos_vector;
                    else {
                        _rs_spr = asset_get_index("spr_ms_" + _mt_l + "_idle");
                        if (_rs_spr == -1 || !sprite_exists(_rs_spr)) _rs_spr = asset_get_index("spr_ms_" + _mt_l);
                    }
                    if (_rs_spr != -1 && sprite_exists(_rs_spr)) {
                        _au.sprite_idle = _rs_spr;
                        _au.sprite_asset = _rs_spr;
                    }
                }
                if ((variable_struct_get(_dm, "is_player_custom") ?? false) || string_pos("pmc", string_lower(string(_au.mech_type))) > 0 || string_pos("aegis", string_lower(string(_au.mech_type))) > 0 || string_pos("colossus", string_lower(string(_au.mech_type))) > 0 || string_pos("stratos", string_lower(string(_au.mech_type))) > 0) {
                    var _dm_sd_spr = scr_resolve_sd_variant_sprite(_dm, _au.sprite_asset);
                    if (_dm_sd_spr != -1 && sprite_exists(_dm_sd_spr)) {
                        _au.sprite_idle = _dm_sd_spr;
                        _au.sprite_asset = _dm_sd_spr;
                    }
                }
                var _dm_aid = variable_struct_get(_dm, "alloy_id") ?? "alloy_vanguard_comp";
                if (variable_struct_exists(_dm, "move_type") && is_string(_dm.move_type) && _dm.move_type != "") {
                    _au.move_type = _dm.move_type;
                } else {
                    var _au_mt_s = string_lower(string(_au.mech_type));
                    if (string_pos("stratos", _au_mt_s) > 0 || string_pos("aether", _au_mt_s) > 0 || string_pos("muramasa", _au_mt_s) > 0 || string_pos("aero", _au_mt_s) > 0) _au.move_type = "aero";
                    else if (string_pos("siegebreaker", _au_mt_s) > 0 || string_pos("ballista", _au_mt_s) > 0 || string_pos("tread", _au_mt_s) > 0) _au.move_type = "treads";
                    else if (string_pos("hover", _au_mt_s) > 0 || string_pos("kepler", _au_mt_s) > 0) _au.move_type = "hover";
                    else _au.move_type = "biped";
                }
                _au.move_range = resolve_base_move_range(_au);
                _au.alloy_id = _dm_aid;
                _au.quality_grade = variable_struct_get(_dm, "quality_grade") ?? "B";
                _au.part_composition = variable_struct_get(_dm, "part_composition");
                _au.raw_weapons_ids = variable_struct_get(_dm, "weapons");
                _au.weapon_overlay_primary = variable_struct_get(_dm, "weapon_overlay_primary") ?? "";
                _au.weapon_overlay_secondary = variable_struct_get(_dm, "weapon_overlay_secondary") ?? "";
                var _dm_acc_raw = variable_struct_get(_dm, "alloy_accent_idx");
                var _dm_cr_raw  = variable_struct_get(_dm, "tier_crest_idx");
                _au.alloy_accent_idx = is_numeric(_dm_acc_raw) ? _dm_acc_raw : scr_resolve_alloy_accent_index(_dm_aid);
                _au.tier_crest_idx = is_numeric(_dm_cr_raw) ? _dm_cr_raw : scr_resolve_quality_crest_index(_au.quality_grade);
                if (variable_struct_exists(_dm, "overlay_primary_offset") && is_struct(_dm.overlay_primary_offset)) {
                    _au.overlay_primary_offset = _dm.overlay_primary_offset;
                }
                if (variable_struct_exists(_dm, "overlay_shield_offset") && is_struct(_dm.overlay_shield_offset)) {
                    _au.overlay_shield_offset = _dm.overlay_shield_offset;
                }
                _au.is_player_custom = true;
                var _dm_pid = string(variable_struct_get(_dm, "paint_id") ?? "paint_alloy");
                var _dm_fp = (_dm_pid == "paint_factory") || (variable_struct_get(_dm, "use_factory_paint") == true);
                _au.paint_id = _dm_pid;
                _au.use_factory_paint = _dm_fp;
                if (_dm_fp) {
                    _au.custom_paint_color = c_white;
                    _au.image_blend = c_white;
                } else if (variable_struct_exists(_dm, "custom_paint_color") && _dm.custom_paint_color != -1 && _dm.custom_paint_color != c_white) {
                    _au.custom_paint_color = _dm.custom_paint_color;
                    _au.image_blend = _dm.custom_paint_color;
                } else if (!(variable_struct_get(_dm, "is_starter_frame") ?? false)) {
                    var _raw_al_col = scr_get_alloy_procedural_color(_dm_aid);
                    _au.custom_paint_color = _raw_al_col;
                    _au.image_blend = _raw_al_col;
                }
                if (variable_struct_exists(_dm, "armor_rating") && _dm.armor_rating > 0 && variable_struct_exists(_au, "components") && variable_struct_exists(_au.components, "torso")) {
                    var _shield_bon = scr_research_get_bonus("shield_armor");
                    var _built_torso = max(_au.components.torso.max, floor(_dm.armor_rating * 0.55) + floor(_shield_bon));
                    _au.components.torso.max = _built_torso;
                    _au.components.torso.cur = _built_torso;
                }
                if (variable_struct_exists(_dm, "speed") && _dm.speed >= 70) {
                    _au.evasion = min(75, _au.evasion + floor((_dm.speed - 60) * 0.25));
                }
                // Game Master Wiring: Honor refitted _dm.weapons[] first, falling back to part_composition.weapon via shared helper
                var _cw_part = (variable_struct_exists(_dm, "part_composition") && is_struct(_dm.part_composition) && variable_struct_exists(_dm.part_composition, "weapon") && is_struct(_dm.part_composition.weapon))
                    ? _dm.part_composition.weapon
                    : undefined;
                var _raw_dm_wpns = (variable_struct_exists(_dm, "weapons") && is_array(_dm.weapons)) ? _dm.weapons : [];
                var _built_wpns = scr_resolve_combat_weapons_list(_raw_dm_wpns, _cw_part, true);
                if (array_length(_built_wpns) > 0) {
                    _au.weapons = _built_wpns;
                }

                // 6-Part Modular Passives (Active on any Unified / Modular frame)
                if (variable_struct_exists(_dm, "part_composition") && is_struct(_dm.part_composition)) {
                    _au.accuracy = min(99, _au.accuracy + 6);
                    _au.evasion  = min(80, _au.evasion + 6);
                    if ((variable_struct_get(_dm, "power_output") ?? 0) >= 8) {
                        _au.max_en = (_au[$ "max_en"] ?? 160) + 15;
                        _au.en = _au.max_en;
                    }
                    if ((variable_struct_get(_dm, "speed") ?? 0) >= 65) _au.move_range += 1;
                }

                // Wire Remaining Research Tree Combat Bonuses (Kinetic, Beam, Railgun, Melee, Missile, I-Field)
                var _res_kin  = scr_research_get_bonus("kinetic_pen") + scr_research_get_bonus("railgun_pierce");
                var _res_beam = scr_research_get_bonus("beam_cap");
                var _res_mel  = scr_research_get_bonus("melee_base") + scr_research_get_bonus("beam_melee");
                var _res_mis  = scr_research_get_bonus("missile_blast");
                var _res_def  = scr_research_get_bonus("missile_deflect") + scr_research_get_bonus("i_field_beam");
                if (_res_def > 0 && variable_struct_exists(_au, "components") && variable_struct_exists(_au.components, "torso")) {
                    _au.components.torso.max += floor(_res_def * 2);
                    _au.components.torso.cur = _au.components.torso.max;
                }
                if ((_res_kin > 0 || _res_beam > 0 || _res_mel > 0 || _res_mis > 0) && variable_struct_exists(_au, "weapons")) {
                    for (var rwi = 0; rwi < array_length(_au.weapons); rwi++) {
                        var _rw = _au.weapons[rwi];
                        if (!is_struct(_rw) || !variable_struct_exists(_rw, "damage")) continue;
                        var _rw_t = string_upper(string(variable_struct_get(_rw, "type") ?? (variable_struct_get(_rw, "dmg_type") ?? "KINETIC")));
                        if ((_rw_t == "MELEE" || string_pos("MELEE", _rw_t) > 0) && _res_mel > 0) _rw.damage += floor(_res_mel);
                        else if ((_rw_t == "ENERGY" || string_pos("BEAM", _rw_t) > 0) && _res_beam > 0) _rw.damage += floor(_res_beam);
                        else if (string_pos("MISSILE", _rw_t) > 0 && _res_mis > 0) _rw.damage += floor(_res_mis);
                        else if ((_rw_t == "KINETIC" || string_pos("BALLISTIC", _rw_t) > 0) && _res_kin > 0) _rw.damage += floor(_res_kin);
                    }
                }
                var _res_en_cap = scr_research_get_bonus("heat_venting") + scr_research_get_bonus("heat_reduction");
                if (_res_en_cap > 0) {
                    _au.max_en = (_au[$ "max_en"] ?? 160) + floor(_res_en_cap * 0.5);
                    _au.en = _au.max_en;
                }

                // Pillar 2: Sintered Alloy Combat Traits (Movement / EN)
                var _alloy_id = variable_struct_exists(_dm, "alloy_id") ? _dm.alloy_id : "alloy_vanguard_comp";
                _au.alloy_id = _alloy_id;
                if (variable_struct_exists(_dm, "terrain") && is_struct(_dm.terrain)) {
                    _au.terrain = _dm.terrain;
                }
                if (_alloy_id == "alloy_aerosteel_flux") {
                    _au.move_range += 1;
                    add_log("[ALLOY PASSIVE] " + _au.callsign + " Aerosteel Flux Frame (+1 Move Range)");
                } else if (_alloy_id == "alloy_tachyon_superalloy") {
                    _au.max_en = (_au[$ "max_en"] ?? 160) + 25;
                    _au.en = _au.max_en;
                    add_log("[ALLOY PASSIVE] " + _au.callsign + " Tachyon Superalloy Overdrive (+25 Max EN)");
                }
                // Custom Synthesized Alloy Traits from Crucible (Stat-Threshold Trait Synthesizer!)
                if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "alloy_catalog") && variable_struct_exists(obj_GameManager.alloy_catalog, _alloy_id)) {
                    var _ac_def = variable_struct_get(obj_GameManager.alloy_catalog, _alloy_id);
                    var _ac_traits = variable_struct_exists(_ac_def, "traits") && is_array(_ac_def.traits) ? _ac_def.traits : [];
                    for (var _ti = 0; _ti < array_length(_ac_traits); _ti++) {
                        var _tr = _ac_traits[_ti];
                        if (_ti == 0) _au.alloy_trait = _tr;
                        if (_tr == "KINETIC_RICOCHET") {
                            _au.alloy_trait = "KINETIC_RICOCHET";
                            _au.ricochet_bonus = (variable_struct_get(_au, "ricochet_bonus") ?? 0) + 25;
                            add_log("[CUSTOM ALLOY] " + _au.callsign + " KINETIC RICOCHET (+25% Shell Deflect!)");
                        } else if (_tr == "FEATHERWEIGHT_VERNIER") {
                            _au.move_range += 1;
                            _au.evasion = min(85, _au.evasion + 12);
                            add_log("[CUSTOM ALLOY] " + _au.callsign + " FEATHERWEIGHT VERNIER (+1 Move, +12 Evade!)");
                        } else if (_tr == "BEAM_AMPLIFIER") {
                            _au.beam_dmg_bonus = (variable_struct_get(_au, "beam_dmg_bonus") ?? 0) + 0.20;
                            add_log("[CUSTOM ALLOY] " + _au.callsign + " BEAM AMPLIFIER (+20% Beam DMG!)");
                        } else if (_tr == "THERMAL_SINK") {
                            _au.max_en = (_au[$ "max_en"] ?? 160) + 25;
                            _au.en = _au.max_en;
                            add_log("[CUSTOM ALLOY] " + _au.callsign + " THERMAL CAPACITOR (+25 Max EN!)");
                        } else if (_tr == "STEALTH_RAM") {
                            _au.alloy_trait = "STEALTH_RAM";
                            _au.evasion = min(85, _au.evasion + 15);
                            add_log("[CUSTOM ALLOY] " + _au.callsign + " STEALTH RAM COATING (-15% Enemy Hit!)");
                        }
                    }
                }

                // Research-Unlocked Munition & Subsystem Loadout Modifiers
                var _mun_id = variable_struct_exists(_dm, "munition_id") ? _dm.munition_id : "STD";
                var _sub_id = variable_struct_exists(_dm, "subsystem_id") ? _dm.subsystem_id : "NONE";
                _au.munition_id = _mun_id;
                _au.subsystem_id = _sub_id;
                _au.propulsion_id = variable_struct_exists(_dm, "propulsion_id") ? string(_dm.propulsion_id) : "";
                if (variable_struct_exists(_dm, "era_tier") && is_numeric(_dm.era_tier)) {
                    _au.era_tier = _dm.era_tier;
                } else if (variable_struct_exists(_dm, "tier") && is_numeric(_dm.tier)) {
                    _au.era_tier = _dm.tier;
                }
                var _mun_def = scr_loadout_get_def(scr_loadout_get_munitions(), _mun_id);
                var _sub_def = scr_loadout_get_def(scr_loadout_get_subsystems(), _sub_id);
                if (_mun_def.range_bonus > 0 && variable_struct_exists(_au, "weapons")) {
                    for (var wi = 0; wi < array_length(_au.weapons); wi++) {
                        _au.weapons[wi].range_max += _mun_def.range_bonus;
                    }
                }
                if (_sub_def.move_bonus > 0) _au.move_range += _sub_def.move_bonus;
                if (variable_struct_exists(_dm, "move_bonus") && _dm.move_bonus > 0) _au.move_range += _dm.move_bonus;
                if (variable_struct_exists(_dm, "reactor_ap_bonus") && _dm.reactor_ap_bonus > 0) {
                    _au.max_en = (_au[$ "max_en"] ?? 160) + (_dm.reactor_ap_bonus * 15);
                    _au.en = _au.max_en;
                }
                if (variable_struct_exists(_dm, "wpn_dmg_bonus") && _dm.wpn_dmg_bonus > 0) _au.wpn_dmg_bonus = (variable_struct_get(_au, "wpn_dmg_bonus") ?? 0) + _dm.wpn_dmg_bonus;
                if (_sub_def.acc_bonus > 0) _au.accuracy = min(99, _au.accuracy + _sub_def.acc_bonus);
                if (variable_struct_exists(_dm, "sensor_acc_bonus") && _dm.sensor_acc_bonus > 0) _au.accuracy = min(99, _au.accuracy + _dm.sensor_acc_bonus);
                if (_sub_def.hp_mult > 1.0 && variable_struct_exists(_au, "components")) {
                    var _hparts = ["torso", "arm_left", "arm_right", "legs", "head"];
                    for (var hp_i = 0; hp_i < array_length(_hparts); hp_i++) {
                        if (variable_struct_exists(_au.components, _hparts[hp_i])) {
                            var _hc = variable_struct_get(_au.components, _hparts[hp_i]);
                            _hc.max = floor(_hc.max * _sub_def.hp_mult);
                            _hc.cur = floor(_hc.cur * _sub_def.hp_mult);
                        }
                    }
                }
                if (_mun_def.id != "STD" || _sub_def.id != "NONE") {
                    add_log("[LOADOUT] " + _au.callsign + " equipped " + _mun_def.label + " / " + _sub_def.label);
                }

                // Pillar 3: Pre-Battle Hull Attrition Sync
                var _cond_pct = variable_struct_exists(_dm, "current_condition_pct") ? clamp(_dm.current_condition_pct, 0.25, 1.0) : 1.0;
                if (_cond_pct < 0.99 && variable_struct_exists(_au, "components")) {
                    var _parts = ["torso", "arm_left", "arm_right", "legs", "head"];
                    for (var p = 0; p < array_length(_parts); p++) {
                        var _pname = _parts[p];
                        if (variable_struct_exists(_au.components, _pname)) {
                            var _comp = variable_struct_get(_au.components, _pname);
                            _comp.cur = max(1, floor(_comp.max * _cond_pct));
                        }
                    }
                    add_log("[HULL ATTRITION] " + _au.callsign + " deployed at " + string(floor(_cond_pct * 100)) + "% structural integrity.");
                }

                if (variable_struct_exists(_dm, "combat_pedigree") && is_struct(_dm.combat_pedigree)) {
                    var _tele = _dm.combat_pedigree.telemetry_bonus;
                // S-Grade Masterwork EN Tuning (Goal D)
                if (variable_struct_exists(_dm, "is_masterwork") && _dm.is_masterwork) {
                    _au.max_en = (_au[$ "max_en"] ?? 160) + 20;
                    _au.en = _au.max_en;
                    _au.is_masterwork = true;
                    add_log("[S-GRADE MASTERWORK] " + _au.callsign + " active masterwork tuning (+20 EN)!");
                }
                    _au.accuracy = min(99, _au.accuracy + floor(_tele));
                }

                // Living Pilot Assignment Sync: Carry assigned pilot's Name, 3 Core Stats, Rank & Ace Perk into Combat
                var _matched_plt = undefined;
                var _ap_name = variable_struct_get(_dm, "assigned_pilot") ?? "Unassigned";
                var _ap_id   = variable_struct_get(_dm, "assigned_pilot_id") ?? "";
                var _cmdr_nm = (variable_struct_exists(_gm, "player_commander") && is_struct(_gm.player_commander)) ? (variable_struct_get(_gm.player_commander, "name") ?? "") : "";
                var _cmdr_port_5b = (variable_struct_exists(_gm, "player_commander") && is_struct(_gm.player_commander) && is_numeric(_gm.player_commander.portrait_asset) && _gm.player_commander.portrait_asset != noone && sprite_exists(_gm.player_commander.portrait_asset)) ? _gm.player_commander.portrait_asset : spr_portrait_commander_silhouette;
                var _is_cmdr_assigned = (_ap_name == "Commander" || _ap_id == "player_commander" || (_cmdr_nm != "" && _ap_name == _cmdr_nm));
                if (_is_cmdr_assigned) {
                    _au.pilot_is_player = true;
                    _au.pilot_name = (_cmdr_nm != "") ? _cmdr_nm : "Commander";
                    _au.portrait = _cmdr_port_5b;
                    if (array_get_index(_used_allied_pilot_ids, "player_commander") == -1) {
                        array_push(_used_allied_pilot_ids, "player_commander");
                    }
                }
                if (variable_struct_exists(_gm, "facilities") && variable_struct_exists(_gm.facilities, "roster_pilots")) {
                    var _rplist = _gm.facilities.roster_pilots;
                    for (var _pi = 0; _pi < array_length(_rplist); _pi++) {
                        var _rp_c = _rplist[_pi];
                        if (!is_struct(_rp_c)) continue;
                        scr_pilot_ensure_stats(_rp_c);
                        if (!_rp_c.is_alive || _rp_c.status != "ACTIVE") continue;
                        var _rcid = variable_struct_get(_rp_c, "character_id") ?? (variable_struct_get(_rp_c, "id") ?? "");
                        var _r_is_cmdr = (variable_struct_get(_rp_c, "is_player_commander") ?? false) || (_rcid == "player_commander");
                        if ((_is_cmdr_assigned && _r_is_cmdr) || (_ap_id != "" && _rcid == _ap_id) || (_ap_name != "Unassigned" && _rp_c.name == _ap_name)) {
                            _matched_plt = _rp_c;
                            break;
                        }
                    }
                    // Fallback: if unassigned, seat the first unused healthy roster pilot
                    if (!_is_cmdr_assigned && is_undefined(_matched_plt)) {
                        for (var _fbi = 0; _fbi < array_length(_rplist); _fbi++) {
                            var _fb_p = _rplist[_fbi];
                            if (!is_struct(_fb_p)) continue;
                            scr_pilot_ensure_stats(_fb_p);
                            var _fb_id = variable_struct_get(_fb_p, "character_id") ?? (variable_struct_get(_fb_p, "id") ?? _fb_p.name);
                            var _fb_is_cmdr = (variable_struct_get(_fb_p, "is_player_commander") ?? false) || (_fb_id == "player_commander");
                            if (_fb_is_cmdr && array_get_index(_used_allied_pilot_ids, "player_commander") != -1) continue;
                            if (_fb_p.is_alive && _fb_p.status == "ACTIVE" && array_get_index(_used_allied_pilot_ids, _fb_id) == -1) {
                                _matched_plt = _fb_p;
                                break;
                            }
                        }
                    }
                }
                if (!is_undefined(_matched_plt)) {
                    var _mp_uid = variable_struct_get(_matched_plt, "character_id") ?? (variable_struct_get(_matched_plt, "id") ?? _matched_plt.name);
                    var _mp_is_cmdr = (variable_struct_get(_matched_plt, "is_player_commander") ?? false) || (_mp_uid == "player_commander");
                    array_push(_used_allied_pilot_ids, _mp_uid);
                    if (_mp_is_cmdr && array_get_index(_used_allied_pilot_ids, "player_commander") == -1) {
                        array_push(_used_allied_pilot_ids, "player_commander");
                    }
                    _au.pilot_is_player = (_is_cmdr_assigned || _mp_is_cmdr);
                    var _mp_port = scr_nemesis_resolve_portrait_sprite(_matched_plt, _au.pilot_is_player);
                    _au.portrait = _au.pilot_is_player ? _cmdr_port_5b : ((is_numeric(_mp_port) && _mp_port != noone && sprite_exists(_mp_port)) ? _mp_port : undefined);
                    _au.pilot_struct   = _matched_plt;
                    _au.pilot_name     = _matched_plt.name;
                    _au.character_id   = variable_struct_get(_matched_plt, "character_id") ?? (variable_struct_get(_matched_plt, "id") ?? _au.id);
                    _au.pilot_id       = _au.character_id;
                    _au.wingman_id     = variable_struct_get(_matched_plt, "wingman_id") ?? "";
                    _au.pilot_rank     = _matched_plt.rank;
                    _au.is_pilot_ace   = _matched_plt.is_ace;
                    _au.pilot_ace_perk = _matched_plt.ace_perk;
                    _au.battle_kills   = 0;
                    _au.accuracy = clamp(floor(_au.accuracy * 0.45 + _matched_plt.gunnery * 0.55), 50, 99);
                    _au.evasion  = clamp(floor(_au.evasion  * 0.50 + max(0, _matched_plt.reflex - 45) * 0.65), 8, 82);
                    // Wave 2 Pass L: Psychological Trauma & Cyber-Splice Combat Effects
                    var _plt_trauma = variable_struct_get(_matched_plt, "combat_trauma_mode") ?? "";
                    if (_plt_trauma == "SHELL_SHOCK") {
                        _au.accuracy = max(25, _au.accuracy - 10);
                        _au.will = max(50, (variable_struct_get(_au, "will") ?? 100) - 10);
                        add_log("[TRAUMA: SHELL_SHOCK] " + _matched_plt.name + " suffers -10 Gunnery & -10 Starting Will!");
                    } else if (_plt_trauma == "HYPER_VIGILANCE") {
                        _au.evasion = min(85, _au.evasion + 10);
                        _au.hyper_vigilance_fatigue = true;
                        add_log("[TRAUMA: HYPER_VIGILANCE] " + _matched_plt.name + " gains +10 Reflex/Evasion (+15 Fatigue post-sortie)!");
                    } else if (_plt_trauma == "PHANTOM_PAIN") {
                        _au.suppression_move_pen = (_au[$ "suppression_move_pen"] ?? 0) + 1;
                        add_log("[TRAUMA: PHANTOM_PAIN] " + _matched_plt.name + " loses -1 Move on Turn 1!");
                    }
                    var _plt_splice = (variable_struct_get(_matched_plt, "has_cyber_splice") ?? false)
                        || (is_array(variable_struct_get(_matched_plt, "rank_perks")) && array_get_index(_matched_plt.rank_perks, "CYBER_REFLEX_SPLICE") != -1)
                        || (is_array(variable_struct_get(_matched_plt, "mutated_traits")) && array_get_index(_matched_plt.mutated_traits, "CYBER_REFLEX_SPLICE") != -1);
                    if (_plt_splice) {
                        _au.has_cyber_splice = true;
                        _au.accuracy = min(99, _au.accuracy + 8);
                        _au.max_will = 135;
                        _au.will = min(135, variable_struct_get(_au, "will") ?? 100);
                        add_log("[CYBER_REFLEX_SPLICE] " + _matched_plt.name + " neural shunt active (+8 Gunnery, Max Will capped at 135)!");
                    }
                    // Pass B: Pilot-Mech Ace Bond, Former Rival Retention & Home-Faction Loyalty
                    var _bond_cnt = scr_pilot_get_mech_bond(_matched_plt, _dm.id);
                    var _bond_rank = scr_pilot_get_bond_rank(_bond_cnt);
                    _au.bond_count = _bond_cnt;
                    _au.bond_rank  = _bond_rank;
                    _au.is_former_rival = variable_struct_get(_matched_plt, "is_former_rival") ?? false;
                    _au.former_rival_faction = variable_struct_get(_matched_plt, "former_rival_faction") ?? "";
                    _au.spirit_discount = 0;
                    if (_bond_rank >= 2 || (variable_struct_get(_dm, "is_custom_ace") ?? false)) {
                        _au.is_custom_ace = true;
                        _au.accuracy = min(99, _au.accuracy + 10);
                        _au.evasion  = min(85, _au.evasion + 10);
                        _au.will     = max(variable_struct_get(_au, "will") ?? 100, 110);
                        _au.spirit_discount = 5;
                        add_log("[ACE CUSTOM] " + _matched_plt.name + " synced with " + _au.callsign + " (+10 Acc/Eva, +10 Will, -5 SP Cost)!");
                    }
                    var _bfac_norm = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "faction")) ? scr_normalize_faction_key(_combat_ctx.faction) : "";
                    var _plt_home = variable_struct_get(_matched_plt, "home_faction") ?? "independent";
                    if (_plt_home != "independent" && _bfac_norm != "" && _plt_home == _bfac_norm && _bond_rank < 2) {
                        _matched_plt.morale = max(10, (variable_struct_get(_matched_plt, "morale") ?? 80) - 8);
                        add_log("[LOYALTY PROTEST] " + _matched_plt.name + " (" + scr_faction_display_label(_plt_home) + "): \"I didn't sign on to gun down my own people!\" (-8 Morale)");
                    }
                    if (_matched_plt.is_ace) {
                        // Pilot-Earned [ACE CUSTOM] Bond: An Ace-rank pilot turns ANY mech into an [ACE CUSTOM] (+15% HP/DMG + Ace Perk!)
                        _au.is_custom_ace = true;
                        if (variable_struct_exists(_au, "components") && variable_struct_exists(_au.components, "torso")) {
                            _au.components.torso.max = floor(_au.components.torso.max * 1.15);
                            _au.components.torso.cur = min(_au.components.torso.max, max(1, floor(_au.components.torso.cur * 1.15)));
                        }
                        if (variable_struct_exists(_au, "weapons")) {
                            for (var awi = 0; awi < array_length(_au.weapons); awi++) {
                                if (is_struct(_au.weapons[awi]) && variable_struct_exists(_au.weapons[awi], "damage")) {
                                    _au.weapons[awi].damage = floor(_au.weapons[awi].damage * 1.15);
                                }
                            }
                        }
                        if (string_pos("Deadeye", _matched_plt.ace_perk) > 0) _au.accuracy = min(99, _au.accuracy + 12);
                        else if (string_pos("Phantom", _matched_plt.ace_perk) > 0) _au.evasion = min(85, _au.evasion + 15);
                        else if (string_pos("Blitzkrieg", _matched_plt.ace_perk) > 0) { _au.move_range = (_au[$ "move_range"] ?? 5) + 1; }
                        else if (string_pos("Iron Will", _matched_plt.ace_perk) > 0 && variable_struct_exists(_au, "components") && variable_struct_exists(_au.components, "torso")) {
                            _au.components.torso.max = floor(_au.components.torso.max * 1.10);
                            _au.components.torso.cur = min(_au.components.torso.max, max(1, floor(_au.components.torso.cur * 1.10)));
                        }
                        add_log("[ACE CUSTOM BOND] " + _matched_plt.name + " tuned " + _au.callsign + " (+15% HP/DMG + " + _matched_plt.ace_perk + ")!");
                    }
                    apply_pilot_combat_perks_and_doctrines(_au, _matched_plt);
                    if (array_length(_au.doctrine_perks) > 0) {
                        var _doc_sum_5c = scr_pilot_get_doctrine_bonuses(_matched_plt);
                        if (_doc_sum_5c.payout_bonus_pct > 0 || _au.doctrine != "") {
                            add_log("[PILOT DOCTRINE] " + _matched_plt.callsign + " active focus: " + (_au.doctrine != "" ? _au.doctrine : "HYBRID") + " (" + string(array_length(_au.doctrine_perks)) + " tiers).");
                        }
                    }
                } else if (_au.pilot_name == "Commander" || _au.id == "ALLIED_0") {
                    _au.pilot_is_player = true;
                    _au.portrait = _cmdr_port_5b;
                    if (array_get_index(_used_allied_pilot_ids, "player_commander") == -1) {
                        array_push(_used_allied_pilot_ids, "player_commander");
                    }
                }
                // Ghosts of the Hangar: Legacy Chassis Succession Bonus (+10 Will / +5 Resolve)
                var _leg_name = variable_struct_get(_dm, "legacy_pilot_name") ?? "";
                if (_leg_name != "") {
                    _au.legacy_pilot_name = _leg_name;
                    _au.will = 110;
                    if (!is_undefined(_matched_plt)) {
                        _au.accuracy = min(99, _au.accuracy + 3);
                    }
                    add_log("[LEGACY CHASSIS] " + _au.callsign + " carries " + _leg_name + "'s memorial plaque (+10 Starting Will, +5 Resolve)!");
                }
            }
        }
        // A-058: Prune unsynced phantom ALLIED units in non-prologue sorties & scale Era 0-1 Sector Defense hostiles
        if (!_is_prol_run) {
            for (var _pu_i = array_length(units) - 1; _pu_i >= 0; _pu_i--) {
                var _pu = units[_pu_i];
                if (is_struct(_pu) && _pu.team == "ALLIED") {
                    if (array_length(_synced_allied_refs) > 0) {
                        if (array_get_index(_synced_allied_refs, _pu) == -1) {
                            array_delete(units, _pu_i, 1);
                        }
                    } else if (_pu.id != "ALLIED_0") {
                        array_delete(units, _pu_i, 1);
                    }
                }
            }
        }
        _is_hq_strike_ctx = (!is_undefined(_combat_ctx) && (_combat_ctx[$ "is_hq_strike"] ?? false));
        var _is_sd_scale = (!_is_prol_run && !_is_siege_ctx && !_is_hq_strike_ctx && _era <= 1 && !is_undefined(_combat_ctx) && ((variable_struct_get(_combat_ctx, "is_sector_defense") ?? false) || (!(_combat_ctx[$ "is_invasion"] ?? true) && !(_combat_ctx[$ "is_boarding_defense"] ?? false))));
        if (_is_sd_scale) {
            var _sd_cap = clamp(2 + max(1, array_length(_synced_allied_refs)), 3, 5);
            var _sd_kept = 0;
            for (var _hi_sd = 0; _hi_sd < array_length(units); _hi_sd++) {
                if (units[_hi_sd].team == "HOSTILE") {
                    if (_sd_kept < _sd_cap) {
                        _sd_kept++;
                    } else {
                        array_delete(units, _hi_sd, 1);
                        _hi_sd--;
                    }
                }
            }
            add_log("[SECTOR DEFENSE] Scaled Era " + string(_era) + " hostile vanguard to " + string(_sd_kept) + " units.");
        }
        selected_unit_idx = 0;
        // Ensure every deployed allied unit gets perks & doctrines, and apply single sortie fatigue post-prune
        var _fatigued_uids = [];
        for (var _fbu_i = 0; _fbu_i < array_length(units); _fbu_i++) {
            var _fbu = units[_fbu_i];
            if (is_struct(_fbu) && _fbu.team == "ALLIED" && is_struct(_fbu[$ "pilot_struct"])) {
                if (!(_fbu[$ "pilot_perks_applied"] ?? false)) {
                    apply_pilot_combat_perks_and_doctrines(_fbu, _fbu.pilot_struct);
                }
                var _pilot = _fbu.pilot_struct;
                var _f_uid = scr_pilot_get_uid(_pilot);
                if (!_is_prol_run && array_get_index(_fatigued_uids, _f_uid) == -1) {
                    array_push(_fatigued_uids, _f_uid);
                    var _fat_red_5c = _fbu[$ "doc_fatigue_reduction"] ?? (scr_pilot_has_doctrine_perk(_pilot, "doc_interceptor_t3") ? 5 : 0);
                    _pilot.fatigue = min(100, (variable_struct_exists(_pilot, "fatigue") ? _pilot.fatigue : 0) + max(0, 25 - _fat_red_5c));
                }
                var _un = _fbu;
                _un.fatigue = variable_struct_exists(_pilot, "fatigue") ? _pilot.fatigue : 0;
            }
        }

        // Ensure every unit has SRW Pilot Will (50-150), Spirit Points (SP), and Compact Frontline Spawns (Max 6 per hex!)
        var _ally_slots = [[4, 3], [4, 5], [3, 2], [3, 4], [3, 6], [5, 4]];
        var _foe_slots  = [[7, 3], [7, 5], [8, 2], [8, 4], [8, 6], [9, 3], [9, 5]];
        var _a_sidx = 0;
        var _f_sidx = 0;
        for (var _su_i = 0; _su_i < array_length(units); _su_i++) {
            var _su = units[_su_i];
            if (!variable_struct_exists(_su, "will")) _su.will = 100;
            if (!variable_struct_exists(_su, "squad_type")) _su.squad_type = "SQUAD";
            if (!variable_struct_exists(_su, "squad_members_count")) _su.squad_members_count = 1;
            // Spread units cleanly across compact frontline hexes (strictly max 6 per hex!)
            if (_su.team == "ALLIED") {
                var _apick = _ally_slots[_a_sidx mod array_length(_ally_slots)];
                _su.grid_c = _apick[0];
                _su.grid_r = _apick[1];
                _a_sidx++;
            } else {
                var _fpick = _foe_slots[_f_sidx mod array_length(_foe_slots)];
                _su.grid_c = _fpick[0];
                _su.grid_r = _fpick[1];
                _f_sidx++;
            }
            var _r_idx = 1;
            if (variable_struct_exists(_su, "pilot_struct") && is_struct(_su.pilot_struct)) {
                _r_idx = variable_struct_get(_su.pilot_struct, "rank_idx") ?? 1;
            } else if (variable_struct_get(_su, "is_pilot_ace") ?? false) {
                _r_idx = 4;
            }
            var _sp_m = clamp(40 + _r_idx * 15, 40, 100);
            if (!variable_struct_exists(_su, "sp_max")) _su.sp_max = _sp_m;
            if (!variable_struct_exists(_su, "sp_cur")) _su.sp_cur = _sp_m;
            if (!variable_struct_exists(_su, "spirit_bullseye")) _su.spirit_bullseye = false;
            if (!variable_struct_exists(_su, "spirit_mirage")) _su.spirit_mirage = false;
            if (!variable_struct_exists(_su, "spirit_valor")) _su.spirit_valor = false;
            if (!variable_struct_exists(_su, "max_will")) _su.max_will = 150;
            if (!variable_struct_exists(_su, "nemesis_target_id")) _su.nemesis_target_id = "";
            if (!variable_struct_exists(_su, "support_def_used")) _su.support_def_used = false;
            if (!variable_struct_exists(_su, "ew_lock_stacks")) _su.ew_lock_stacks = 0;
            if (!variable_struct_exists(_su, "power_output")) _su.power_output = 12;
            if (!variable_struct_exists(_su, "pilot_id")) _su.pilot_id = variable_struct_get(_su, "character_id") ?? _su.id;
            if (!variable_struct_exists(_su, "wingman_id")) _su.wingman_id = "";
            if (!variable_struct_exists(_su, "bond_rank")) _su.bond_rank = 0;
            if (_su.team == "ALLIED" && !variable_struct_exists(_su, "formation_role_idx")) {
                _su.formation_role_idx = (_a_sidx - 1) % 4;
            }
        }

        // Living Galaxy Hostile Pilot Sync: Pull surviving AI faction pilots (skip during Prologue & Boarding Defense!)
        var _is_board_def_sync = (!is_undefined(_combat_ctx) && (variable_struct_get(_combat_ctx, "is_boarding_defense") == true));
        if (!_is_prol_run && !_is_board_def_sync && instance_exists(obj_NemesisManager)) {
            var _efac_raw = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "faction")) ? string_lower(string(_combat_ctx.faction)) : "faction_syndicate";
            var _efac_id = "faction_syndicate";
            if (string_pos("terran", _efac_raw) > 0 || _efac_raw == "faction_a") _efac_id = "faction_terran";
            else if (string_pos("colony", _efac_raw) > 0 || _efac_raw == "faction_b") _efac_id = "faction_colony";
            else if (string_pos("zaibatsu", _efac_raw) > 0 || _efac_raw == "faction_d") _efac_id = "faction_zaibatsu";

            var _epool = obj_NemesisManager.get_faction_pilots(_efac_id, false);
            var _named_rv = scr_nemesis_get_named_rival_for_faction(_efac_id);
            var _e_used = [];
            for (var eu_i = 0; eu_i < array_length(units); eu_i++) {
                var _eu = units[eu_i];
                if (_eu.team != "HOSTILE" || _eu.is_destroyed) continue;
                _eu.faction_id = _efac_id;
                // Pass B: Seed Signature Named Faction Rival as Enemy Squad Leader (75% chance or 100% if scarred vendetta active)
                if (_eu.id == "HOSTILE_0" && !is_undefined(_named_rv) && (_named_rv.vendetta_pilot_id != "" || irandom(99) < 75)) {
                    var _rv_char = obj_NemesisManager.get_character(_named_rv.pilot_id);
                    _eu.pilot_struct = _rv_char;
                    _eu.pilot_name = _named_rv.name;
                    _eu.character_id = _named_rv.pilot_id;
                    _eu.pilot_id = _eu.character_id;
                    _eu.pilot_rank = "ACE";
                    _eu.is_pilot_ace = true;
                    _eu.is_nemesis = true;
                    _eu.nemesis_target_id = "";
                    if (_named_rv.vendetta_pilot_id != "") {
                        for (var _vt_i = 0; _vt_i < array_length(units); _vt_i++) {
                            if (units[_vt_i].team == "ALLIED" && !units[_vt_i].is_destroyed && (variable_struct_get(units[_vt_i], "character_id") ?? "") == _named_rv.vendetta_pilot_id) {
                                _eu.nemesis_target_id = units[_vt_i].id;
                                break;
                            }
                        }
                    }
                    _eu.is_named_rival = true;
                    _eu.rival_id = _named_rv.rival_id;
                    _eu.vendetta_pilot_id = _named_rv.vendetta_pilot_id;
                    _eu.callsign = _named_rv.signature_chassis_tiers[_named_rv.era_tier] + " [" + _named_rv.callsign + "]";
                    _eu.accuracy = min(98, _eu.accuracy + 8 + _named_rv.era_tier * 2);
                    _eu.evasion = min(82, _eu.evasion + 6 + _named_rv.era_tier * 2);
                    if (_named_rv.era_tier >= 1 && variable_struct_exists(_eu, "components") && variable_struct_exists(_eu.components, "torso")) {
                        var _rv_hp_m = 1.0 + _named_rv.era_tier * 0.12;
                        _eu.components.torso.max = floor(_eu.components.torso.max * _rv_hp_m);
                        _eu.components.torso.cur = _eu.components.torso.max;
                    }
                    var _bark_t = (_named_rv.vendetta_pilot_name != "") ? _named_rv.vendetta_pilot_name : "Vanguard";
                    var _bark_line = scr_nemesis_format_rival_bark(_named_rv.duel_barks[irandom(array_length(_named_rv.duel_barks) - 1)], _bark_t);
                    add_log("[NAMED RIVAL // ERA " + string(_named_rv.era_tier) + "] " + _named_rv.name + ": \"" + _bark_line + "\"");
                    array_push(_e_used, _named_rv.pilot_id);
                    continue;
                }
                if (array_length(_epool) == 0) break;
                // Pick an unused living pilot from the enemy faction (higher chance to draw Veterans/Aces for squad leader)
                var _ep_pick = undefined;
                for (var tries = 0; tries < 8; tries++) {
                    var _cand_e = _epool[irandom(array_length(_epool) - 1)];
                    scr_pilot_ensure_stats(_cand_e);
                    if (_cand_e.is_alive && _cand_e.status == "ACTIVE" && array_get_index(_e_used, _cand_e.id) == -1) {
                        _ep_pick = _cand_e;
                        if (_eu.id == "HOSTILE_0" && _cand_e.rank_idx < 2 && tries < 5) continue;
                        break;
                    }
                }
                if (!is_undefined(_ep_pick)) {
                    array_push(_e_used, _ep_pick.id);
                    _eu.pilot_struct   = _ep_pick;
                    _eu.pilot_name     = _ep_pick.name;
                    _eu.character_id   = _ep_pick.id;
                    _eu.pilot_id       = _eu.character_id;
                    _eu.pilot_rank     = _ep_pick.rank;
                    _eu.is_pilot_ace   = _ep_pick.is_ace;
                    _eu.pilot_ace_perk = _ep_pick.ace_perk;
                    _eu.battle_kills   = 0;
                    _eu.accuracy = clamp(floor(_eu.accuracy * 0.50 + _ep_pick.gunnery * 0.50), 45, 96);
                    _eu.evasion  = clamp(floor(_eu.evasion  * 0.55 + max(0, _ep_pick.reflex - 50) * 0.55), 5, 78);
                    if (_ep_pick.is_ace) {
                        _eu.callsign = _ep_pick.callsign + " [ACE]";
                        if (_era >= 3 && _eu.id != "HOSTILE_0") { _eu.max_en = (_eu[$ "max_en"] ?? 160) + 20; _eu.en = _eu.max_en; }
                        if (string_pos("Blitzkrieg", _ep_pick.ace_perk) > 0) { _eu.move_range = (_eu[$ "move_range"] ?? 5) + 1; }
                        else if (string_pos("Deadeye", _ep_pick.ace_perk) > 0) _eu.accuracy = min(98, _eu.accuracy + 10);
                        else if (string_pos("Phantom", _ep_pick.ace_perk) > 0) _eu.evasion = min(82, _eu.evasion + 12);
                        add_log("[ENEMY ACE] " + _ep_pick.name + " [" + _ep_pick.callsign + "] detected on radar (" + _ep_pick.ace_perk + ")!");
                    }
                }
            }
        }

        // Wave 2 Pass H: Leaked Sub-Contract Knockoff Variant Deployment
        if (!_is_prol_run && variable_instance_exists(_gm, "leaked_knockoff_blueprints") && is_array(_gm.leaked_knockoff_blueprints) && array_length(_gm.leaked_knockoff_blueprints) > 0) {
            var _ko_pool = _gm.leaked_knockoff_blueprints;
            var _ko_opp_raw = (!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "controlling_faction")) ? string_lower(string(_combat_ctx.controlling_faction)) : ((!is_undefined(_combat_ctx) && variable_struct_exists(_combat_ctx, "faction")) ? string_lower(string(_combat_ctx.faction)) : "faction_c");
            var _ko_deployed = 0;
            for (var _ki = 0; _ki < array_length(units); _ki++) {
                var _ku_ko = units[_ki];
                if (_ku_ko.team != "HOSTILE" || _ku_ko.is_destroyed) continue;
                if ((variable_struct_get(_ku_ko, "is_boss") ?? false) || (variable_struct_get(_ku_ko, "is_apex_boss") ?? false) || (variable_struct_get(_ku_ko, "is_named_rival") ?? false)) continue;
                var _is_ko_elite = (_ku_ko.id == "HOSTILE_0" || (variable_struct_get(_ku_ko, "is_pilot_ace") ?? false) || (variable_struct_get(_ku_ko, "squad_type") ?? "") == "SUPER_ACE");
                if (!_is_ko_elite && irandom(99) >= 25) continue;

                // Prefer knockoff leaked to the active opposing faction
                var _ko_pick = _ko_pool[irandom(array_length(_ko_pool) - 1)];
                for (var _kpi = 0; _kpi < array_length(_ko_pool); _kpi++) {
                    var _k_cand = _ko_pool[_kpi];
                    if (is_struct(_k_cand) && string_lower(string(variable_struct_get(_k_cand, "leaker_faction_id") ?? "")) == _ko_opp_raw) {
                        _ko_pick = _k_cand;
                        break;
                    }
                }
                if (!is_struct(_ko_pick)) continue;
                var _ko_name = variable_struct_get(_ko_pick, "blueprint_name") ?? "Leaked Frame";
                _ku_ko.is_knockoff_variant = true;
                _ku_ko.knockoff_source_id = variable_struct_get(_ko_pick, "blueprint_id") ?? "";
                _ku_ko.callsign = "KNOCKOFF // " + _ko_name;
                var _ko_arm = variable_struct_get(_ko_pick, "armor_rating") ?? 700;
                if (variable_struct_exists(_ku_ko, "components") && variable_struct_exists(_ku_ko.components, "torso")) {
                    _ku_ko.components.torso.max = max(_ku_ko.components.torso.max, floor(_ko_arm * 0.65));
                    _ku_ko.components.torso.cur = _ku_ko.components.torso.max;
                    _ku_ko.components.torso.armor = max(_ku_ko.components.torso.armor, floor(_ko_arm / 32));
                }
                var _ko_spr = variable_struct_get(_ko_pick, "sprite_asset") ?? -1;
                if (is_numeric(_ko_spr) && _ko_spr != -1 && sprite_exists(_ko_spr)) {
                    _ku_ko.sprite_asset = _ko_spr;
                    _ku_ko.sprite_idle = _ko_spr;
                }
                var _ko_pc = variable_struct_get(_ko_pick, "part_composition");
                var _ko_cw_fb = (is_struct(_ko_pc) && variable_struct_exists(_ko_pc, "weapon") && is_struct(_ko_pc.weapon)) ? _ko_pc.weapon : undefined;
                // Equip matching weapon & overlay metadata if valid
                var _ko_wpns = [];
                var _ko_pwid = variable_struct_get(_ko_pick, "primary_wpn_id") ?? "";
                var _ko_mwid = variable_struct_get(_ko_pick, "melee_wpn_id") ?? "";
                var _ko_pw = scr_resolve_combat_weapon_entry(_ko_pwid, _ko_cw_fb);
                var _ko_mw = scr_resolve_combat_weapon_entry(_ko_mwid);
                if (!is_undefined(_ko_pw)) array_push(_ko_wpns, _ko_pw);
                if (!is_undefined(_ko_mw)) array_push(_ko_wpns, _ko_mw);
                if (array_length(_ko_wpns) > 0) _ku_ko.weapons = _ko_wpns;
                var _ko_raw_ids = [];
                if (_ko_pwid != "") array_push(_ko_raw_ids, _ko_pwid);
                if (_ko_mwid != "") array_push(_ko_raw_ids, _ko_mwid);
                if (array_length(_ko_raw_ids) > 0) _ku_ko.raw_weapons_ids = _ko_raw_ids;
                if (is_struct(_ko_pc)) _ku_ko.part_composition = _ko_pc;
                var _ko_aid = string(variable_struct_get(_ko_pick, "alloy_id") ?? "");
                if (_ko_aid != "") _ku_ko.alloy_id = _ko_aid;
                var _ko_qg = string(variable_struct_get(_ko_pick, "quality_grade") ?? (variable_struct_get(_ko_pick, "grade") ?? ""));
                if (_ko_qg != "") _ku_ko.quality_grade = _ko_qg;
                var _ko_wov_p = string(variable_struct_get(_ko_pick, "weapon_overlay_primary") ?? "");
                var _ko_wov_s = string(variable_struct_get(_ko_pick, "weapon_overlay_secondary") ?? "");
                if (_ko_wov_p != "") _ku_ko.weapon_overlay_primary = _ko_wov_p;
                if (_ko_wov_s != "") _ku_ko.weapon_overlay_secondary = _ko_wov_s;
                var _ko_acc_raw = variable_struct_get(_ko_pick, "alloy_accent_idx");
                var _ko_cr_raw  = variable_struct_get(_ko_pick, "tier_crest_idx");
                if (is_numeric(_ko_acc_raw)) _ku_ko.alloy_accent_idx = _ko_acc_raw;
                else if (_ko_aid != "") _ku_ko.alloy_accent_idx = scr_resolve_alloy_accent_index(_ko_aid);
                if (is_numeric(_ko_cr_raw)) _ku_ko.tier_crest_idx = _ko_cr_raw;
                else if (_ko_qg != "") _ku_ko.tier_crest_idx = scr_resolve_quality_crest_index(_ko_qg);
                _ku_ko.is_player_custom = true;
                _ko_deployed++;
            }
            if (_ko_deployed > 0) {
                add_log("[ESPIONAGE KNOCKOFF] Hostiles deployed " + string(_ko_deployed) + " knockoff variant(s) reverse-engineered from your sub-contracts!");
            }
        }

        // Strategic Pre-Sortie Operations Effects (Orbital Recon & Supply Sabotage)
        if (!is_undefined(_combat_ctx)) {
            if (variable_struct_exists(_combat_ctx, "recon_active") && _combat_ctx.recon_active) {
                for (var ri = 0; ri < array_length(units); ri++) {
                    if (units[ri].team == "ALLIED" && !units[ri].is_destroyed) {
                        units[ri].accuracy = min(99, units[ri].accuracy + 10);
                    }
                }
                add_log("[ORBITAL RECON] Allied targeting link calibrated (+10% Accuracy)!");
            }
            if (variable_struct_exists(_combat_ctx, "sabotaged_active") && _combat_ctx.sabotaged_active) {
                for (var si = 0; si < array_length(units); si++) {
                    if (units[si].team == "HOSTILE" && !units[si].is_destroyed && variable_struct_exists(units[si], "components")) {
                        var _sparts = ["torso", "arm_left", "arm_right", "legs", "head"];
                        for (var spi = 0; spi < array_length(_sparts); spi++) {
                            if (variable_struct_exists(units[si].components, _sparts[spi])) {
                                var _sc = variable_struct_get(units[si].components, _sparts[spi]);
                                _sc.cur = max(1, floor(_sc.cur * 0.85));
                            }
                        }
                    }
                }
                add_log("[SUPPLY SABOTAGE] Hostile garrison deployed at 85% structural integrity!");
            }
        }
    }

    // 5d. Faction Diplomatic Battlefield Intervention Execution (docs/28)
    if (instance_exists(obj_FactionManager)) {
        var _interventions = obj_FactionManager.evaluate_battlefield_faction_intervention("");
        for (var it = 0; it < array_length(_interventions); it++) {
            var _action = _interventions[it];
            if (_action.type == "ALLIED_ASSIST") {
                // Orbital MAC Strike
                if (_action.dmg_to_boss > 0) {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].id == "HOSTILE_0" && !units[u].is_destroyed) {
                            if (variable_struct_exists(units[u].components, "torso")) {
                                units[u].components.torso.cur = max(50, units[u].components.torso.cur - _action.dmg_to_boss);
                            }
                            add_log("[ALLIED INTERVENTION] " + _action.title + " strikes " + units[u].callsign + " for -" + string(_action.dmg_to_boss) + " DMG!");
                            break;
                        }
                    }
                }
                // ECM Blinding Chaff
                if (_action.hit_penalty > 0) {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].team == "HOSTILE") {
                            units[u].accuracy = max(20, units[u].accuracy - _action.hit_penalty);
                            units[u].move_range = max(2, (units[u][$ "move_range"] ?? 5) + _action.ap_mod);
                        }
                    }
                    add_log("[ALLIED INTERVENTION] " + _action.title + ": Hostile sensors blinded (-20% Hit, -1 Move)!");
                }
                // Field Rig Repair
                if (_action.armor_repair > 0) {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].team == "ALLIED") {
                            if (variable_struct_exists(units[u].components, "torso")) {
                                units[u].components.torso.cur = min(units[u].components.torso.max, units[u].components.torso.cur + _action.armor_repair);
                            }
                        }
                    }
                    add_log("[ALLIED INTERVENTION] " + _action.title + ": Emergency nanites repair +" + string(_action.armor_repair) + " Armor!");
                }
                // Cyber-Neural Overload
                if (_action.heat_spike > 0) {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].id == "HOSTILE_0") {
                            units[u].en = max(0, (units[u][$ "en"] ?? 160) - _action.heat_spike);
                            add_log("[ALLIED INTERVENTION] " + _action.title + ": Hostile reactor drained -" + string(_action.heat_spike) + " EN!");
                            break;
                        }
                    }
                }
            } else if (_action.type == "HOSTILE_HINDRANCE") {
                // Airspace Lockout
                if (variable_struct_exists(_action, "allied_ap_penalty") && _action.allied_ap_penalty > 0) {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].team == "ALLIED") {
                            units[u].move_range = max(2, (units[u][$ "move_range"] ?? 5) - 1);
                        }
                    }
                    add_log("[HOSTILE HINDRANCE] " + _action.title + ": Airspace interdiction active (-1 Move on Sortie)!");
                }
                // Thermal Flare Storm
                if (variable_struct_exists(_action, "allied_heat_penalty") && _action.allied_heat_penalty > 0) {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].team == "ALLIED") {
                            units[u].en_regen = max(6, (units[u][$ "en_regen"] ?? 18) - 5);
                        }
                    }
                    add_log("[HOSTILE HINDRANCE] " + _action.title + ": Solar flare storm (-5 EN Regen)!");
                }
                // Targeting Scrambler Worm
                if (variable_struct_exists(_action, "allied_acc_penalty") && _action.allied_acc_penalty > 0) {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].team == "ALLIED") {
                            units[u].accuracy = max(30, units[u].accuracy - _action.allied_acc_penalty);
                        }
                    }
                    add_log("[HOSTILE HINDRANCE] " + _action.title + ": Targeting scrambler worm active (-15% Accuracy)!");
                }
                // Mercenary Flankers
                if (variable_struct_exists(_action, "spawn_flankers") && _action.spawn_flankers) {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].team == "HOSTILE" && units[u].mech_type == "hyena") {
                            units[u].evasion = min(90, units[u].evasion + 15);
                        }
                    }
                    add_log("[HOSTILE HINDRANCE] " + _action.title + ": Pirate raiders flanking battlefield (+15% Evasion)!");
                }
            }
        }
    }
}


// Ensure all units possess platoon vs super-ace, movement profile & targeting properties
var _is_tut_ctx_sq = (!is_undefined(_combat_ctx) && ((variable_struct_get(_combat_ctx, "is_prologue") == true) || (variable_struct_get(_combat_ctx, "is_boarding_defense") == true)));
for (var u = 0; u < array_length(units); u++) {
    var _un = units[u];
    if (!variable_struct_exists(_un, "squad_type")) {
        var _bm_era_sq = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "timeline_era")) ? obj_GameManager.timeline_era : 0;
        var _is_boss_or_riv = (variable_struct_get(_un, "is_named_rival") ?? false) || (variable_struct_get(_un, "is_nemesis") ?? false) || (variable_struct_get(_un, "is_pilot_ace") ?? false);
        if (_un.id == "ALLIED_0" || _un.id == "ALLIED_2" || (!_is_tut_ctx_sq && (_is_boss_or_riv || (_bm_era_sq >= 1 && (_un.id == "HOSTILE_0" || _un.id == "HOSTILE_4"))))) {
            _un.squad_type = "SUPER_ACE";
        } else {
            _un.squad_type = "PLATOON_3";
        }
    }
    if (!variable_struct_exists(_un, "squad_members_count")) {
        var _is_veh_sq = (string_copy(string(variable_struct_get(_un, "mech_type") ?? ""), 1, 4) == "veh_");
        _un.squad_members_count = (_un.squad_type == "PLATOON_3" && !_is_tut_ctx_sq && !_is_veh_sq) ? 3 : 1;
    }
    if (!variable_struct_exists(_un, "squad_max_count")) {
        _un.squad_max_count = _un.squad_members_count;
    }
    if (!variable_struct_exists(_un, "move_type")) {
        if (_un.mech_type == "aether" || _un.mech_type == "zephyr" || _un.mech_type == "custom_aero" || string_pos("stratos", string_lower(string(_un.mech_type))) > 0) _un.move_type = "aero";
        else if (_un.mech_type == "kepler" || _un.mech_type == "oberon" || _un.mech_type == "custom_hover") _un.move_type = "hover";
        else if (_un.mech_type == "ballista" || _un.mech_type == "titan" || _un.mech_type == "siegebreaker" || _un.mech_type == "custom_tread") _un.move_type = "treads";
        else _un.move_type = "biped";
    }
    if (!variable_struct_exists(_un, "space_adapted")) {
        _un.space_adapted = (_un.move_type == "aero" || _un.move_type == "hover");
    }
    if (!variable_struct_exists(_un, "targeted_limb")) _un.targeted_limb = "body";
    if (!variable_struct_exists(_un, "is_aimed_shot")) _un.is_aimed_shot = false;
}

// 6. In-Flight Physical Projectiles & Combat FX Queues
projectiles = [];
combat_fx = [];
floating_texts = [];

// 7. Tactical Combat Log (already initialized at top of Create_0 so setup hooks can log safely)
add_floating_text = function(_x, _y, _txt, _col) {
    array_push(floating_texts, {
        x: _x,
        y: _y,
        text: _txt,
        color: _col,
        alpha: 1.0,
        timer: 60,
        vy: -1.3
    });
};

trigger_unit_destruction_fx = function(_u) {
    if (!is_struct(_u)) return;
    if (variable_struct_exists(_u, "components") && variable_struct_exists(_u.components, "torso")) {
        _u.components.torso.intact = false;
    }
    if (variable_struct_exists(_u, "damaged_parts") && is_struct(_u.damaged_parts)) {
        _u.damaged_parts.torso = true;
    }
    _u.is_destroyed = true;
    _u.anim_state = "destroyed";
    _u.anim_timer = 40;
    if (!(_u[$ "destruction_fx_fired"] ?? false)) {
        _u.destruction_fx_fired = true;
        _u.death_fx_timer = 40;
        _u.death_alpha = 1.0;

        var _ux = iso_to_screen_x(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
        var _uy = iso_to_screen_y(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
        var _st_off = [
            { dx: 0, dy: -6, f: 0.0, sc: 1.55 },
            { dx: -16, dy: -16, f: -1.3, sc: 1.30 },
            { dx: 15, dy: 4, f: -2.6, sc: 1.45 }
        ];
        for (var _ei = 0; _ei < array_length(_st_off); _ei++) {
            var _eo = _st_off[_ei];
            array_push(combat_fx, {
                sprite: spr_fx_explosion,
                x: _ux + (_eo.dx * zoom),
                y: _uy + (_eo.dy * zoom),
                frame: _eo.f,
                speed: 0.28,
                scale: _eo.sc * zoom
            });
        }
        for (var _si = 0; _si < 3; _si++) {
            array_push(combat_fx, {
                sprite: spr_fx_spark,
                x: _ux + irandom_range(-18, 18) * zoom,
                y: _uy + irandom_range(-18, 10) * zoom,
                frame: 0.0,
                speed: 0.35,
                scale: 1.15 * zoom
            });
        }
        screen_shake = max(screen_shake, 14.0);
        scr_audio_play_sfx(snd_explosion_large, 0.95, 0.06);

        if (variable_instance_exists(id, "battle_cinematic") && is_struct(battle_cinematic) && battle_cinematic.active) {
            var _is_def_c = (!is_undefined(battle_cinematic.defender) && battle_cinematic.defender == _u);
            var _is_atk_c = (!is_undefined(battle_cinematic.attacker) && battle_cinematic.attacker == _u);
            if (_is_def_c || _is_atk_c) {
                var _cx = 936;
                var _cy = 445;
                var _c_off = [
                    { dx: 0, dy: 0, f: 0.0, sc: 1.9 },
                    { dx: -32, dy: -28, f: -1.3, sc: 1.6 },
                    { dx: 28, dy: 18, f: -2.6, sc: 1.75 }
                ];
                for (var _ci = 0; _ci < array_length(_c_off); _ci++) {
                    var _co = _c_off[_ci];
                    array_push(battle_cinematic.particles, {
                        sprite: spr_fx_explosion,
                        x: _cx + _co.dx,
                        y: _cy + _co.dy,
                        frame: _co.f,
                        speed: 0.32,
                        scale: _co.sc,
                        alpha: 1.0
                    });
                }
                battle_cinematic.screen_shake = max(battle_cinematic.screen_shake, 18.0);
                if (_is_def_c) {
                    battle_cinematic.def_death_timer = 1;
                    battle_cinematic.def_death_alpha = 1.0;
                    battle_cinematic.def_anim_state = "destroyed";
                    battle_cinematic.def_anim_timer = 0;
                }
                if (_is_atk_c) {
                    battle_cinematic.atk_death_timer = 1;
                    battle_cinematic.atk_death_alpha = 1.0;
                    battle_cinematic.atk_anim_state = "destroyed";
                    battle_cinematic.atk_anim_timer = 0;
                }
            }
        }
    }
};

// 8. Dynamic Sprite Selector (Front vs Back Perspective & Actions)
get_unit_sprite = function(_u, _act_override = undefined) {
    var _is_back = iso_is_back_facing(_u.facing);
    var _type = _u.mech_type;
    var _type_l = string_lower(string(_type));
    var _act = !is_undefined(_act_override) ? _act_override : _u.anim_state;

    var _resolve_action_spr = function(_base_spr, _act_name, _type_hint = "") {
        if (!is_numeric(_base_spr) || _base_spr == noone || !sprite_exists(_base_spr) || _act_name == "idle") return _base_spr;
        var _is_sd_var_base = scr_is_sd_variant_sprite(_base_spr);
        if (scr_is_sd_pmc_lineage_sprite(_base_spr) && scr_is_b028_unupgraded_pmc_state(_act_name, false)) {
            return scr_get_sd_pmc_idle_base_sprite(_base_spr);
        }
        var _base_n = sprite_get_name(_base_spr);
        var _base_sufs = [
            "_back_idle", "_idle_damaged", "_idle_critical", "_crippled_idle", "_idle", "_anchor",
            "_attack_ace", "_fire_signature",
            "_fire_chaingun", "_fire_missiles", "_fire_rifle", "_fire_beam", "_fire_plasma", "_fire_flak", "_fire",
            "_attack_melee", "_attack_saber", "_attack_blade", "_attack_claw", "_melee",
            "_entry_flight", "_entry_charge",
            "_guard", "_evade", "_hit_kinetic", "_hit", "_boost", "_sprint", "_walk", "_destroyed", "_defeat"
        ];
        for (var _si = 0; _si < array_length(_base_sufs); _si++) {
            var _sf = _base_sufs[_si];
            var _sl = string_length(_sf);
            if (string_length(_base_n) > _sl && string_copy(_base_n, string_length(_base_n) - _sl + 1, _sl) == _sf) {
                _base_n = string_copy(_base_n, 1, string_length(_base_n) - _sl);
                break;
            }
        }
        var _act_cands = [];
        if (_act_name == "attack_ace" || _act_name == "_attack_ace") {
            _act_cands = ["_attack_ace", "_fire_signature", "_attack_melee", "_attack_saber", "_attack_blade", "_fire", "_fire_beam", "_fire_rifle"];
        } else if (_act_name == "fire_signature") {
            _act_cands = ["_fire_signature", "_fire", "_fire_beam", "_fire_rifle", "_fire_plasma", "_fire_chaingun"];
        } else if (_act_name == "entry_flight" || _act_name == "entry_charge") {
            _act_cands = (_act_name == "entry_flight") ? ["_entry_flight", "_boost", "_sprint", "_walk"] : ["_entry_charge", "_walk", "_boost", "_sprint"];
        } else if (_act_name == "guard" || _act_name == "block") {
            _act_cands = ["_guard", "_hit_kinetic", "_hit", "_idle"];
        } else if (_act_name == "evade" || _act_name == "dodge") {
            _act_cands = ["_evade", "_idle"];
        } else if (_act_name == "hit" || _act_name == "hit_kinetic") {
            _act_cands = ["_hit_kinetic", "_hit", "_idle_damaged"];
        } else if (_act_name == "damaged") {
            _act_cands = ["_idle_damaged", "_hit_kinetic", "_hit"];
        } else if (_act_name == "crippled") {
            _act_cands = ["_crippled_idle", "_idle_critical", "_idle_damaged", "_crippled", "_hit_kinetic", "_hit"];
        } else if (_act_name == "melee") {
            _act_cands = ["_attack_melee", "_attack_saber", "_attack_blade", "_attack_claw", "_melee"];
        } else if (string_pos("fire", _act_name) > 0) {
            if (_act_name != "fire") array_push(_act_cands, "_" + _act_name);
            if (_act_name == "fire_beam") array_push(_act_cands, "_fire_plasma");
            var _fc_all = ["_fire", "_fire_rifle", "_fire_chaingun", "_fire_beam", "_fire_plasma", "_fire_flak", "_fire_missiles"];
            for (var _fi = 0; _fi < array_length(_fc_all); _fi++) array_push(_act_cands, _fc_all[_fi]);
        } else if (_act_name == "boost" || _act_name == "walk" || _act_name == "sprint") {
            _act_cands = ["_boost", "_sprint", "_walk"];
        } else if (_act_name == "destroyed" || _act_name == "defeat") {
            _act_cands = ["_destroyed", "_defeat"];
        }
        var _is_pmc_pose_act = (_act_name == "attack_ace" || _act_name == "_attack_ace"
            || _act_name == "fire_signature"
            || _act_name == "entry_flight" || _act_name == "entry_charge"
            || _act_name == "guard" || _act_name == "block"
            || _act_name == "evade" || _act_name == "dodge");
        if (_is_pmc_pose_act) {
            var _direct_sufs = (_act_name == "attack_ace" || _act_name == "_attack_ace")
                ? ["_attack_ace", "_fire_signature"]
                : ((_act_name == "fire_signature") ? ["_fire_signature"]
                : ((_act_name == "entry_flight") ? ["_entry_flight"]
                : ((_act_name == "entry_charge") ? ["_entry_charge"]
                : ((_act_name == "guard" || _act_name == "block") ? ["_guard"] : ["_evade"]))));
            for (var _di = 0; _di < array_length(_direct_sufs); _di++) {
                var _d_idx = asset_get_index(_base_n + _direct_sufs[_di]);
                if (_d_idx != -1 && sprite_exists(_d_idx)) return _d_idx;
            }
            if (_is_sd_var_base) return _base_spr;
            var _pmc_b = scr_ms_resolve_pmc_sprite_base(undefined, _type_hint, _base_n);
            if (_pmc_b != "") {
                for (var _pi = 0; _pi < array_length(_act_cands); _pi++) {
                    var _p_idx = asset_get_index(_pmc_b + _act_cands[_pi]);
                    if (_p_idx != -1 && sprite_exists(_p_idx)) return _p_idx;
                }
            }
        }
        for (var _ai = 0; _ai < array_length(_act_cands); _ai++) {
            var _a_idx = asset_get_index(_base_n + _act_cands[_ai]);
            if (_a_idx != -1 && sprite_exists(_a_idx)) return _a_idx;
        }
        return _base_spr;
    };

    if (_u.is_destroyed) {
        if (string_copy(_type_l, 1, 4) == "veh_") {
            var _is_air_veh = (
                string_pos("sabre", _type_l) > 0 || string_pos("skyhammer", _type_l) > 0 ||
                string_pos("stiletto", _type_l) > 0 || string_pos("dart", _type_l) > 0 ||
                string_pos("gunship", _type_l) > 0 || string_pos("chopper", _type_l) > 0 ||
                string_pos("bomber", _type_l) > 0 || string_pos("rotor", _type_l) > 0 ||
                string_pos("drone_jet", _type_l) > 0
            );
            if (_is_air_veh) {
                if (sprite_exists(spr_veh_wreckage_plane)) return spr_veh_wreckage_plane;
            } else {
                var _is_ground_veh = (
                    string_pos("tank", _type_l) > 0 || string_pos("mammoth", _type_l) > 0 ||
                    string_pos("hovertank", _type_l) > 0 || string_pos("technical", _type_l) > 0 ||
                    string_pos("kurogane", _type_l) > 0
                );
                if (_is_ground_veh && sprite_exists(spr_veh_wreckage_tank)) return spr_veh_wreckage_tank;
                if (sprite_exists(spr_veh_wreckage_tank)) return spr_veh_wreckage_tank;
            }
        } else {
            var _dest_persp = _is_back ? "back" : "front";
            if (variable_struct_exists(_u, "sprite_asset") && is_numeric(_u.sprite_asset) && sprite_exists(_u.sprite_asset)) {
                if (scr_is_sd_variant_sprite(_u.sprite_asset)) return _u.sprite_asset;
                if (scr_is_sd_pmc_lineage_sprite(_u.sprite_asset)) return scr_get_sd_pmc_idle_base_sprite(_u.sprite_asset);
                var _sa_dest = _resolve_action_spr(_u.sprite_asset, "destroyed");
                if (sprite_exists(_sa_dest)) {
                    var _sa_n = sprite_get_name(_sa_dest);
                    if (string_pos("_destroyed", _sa_n) > 0 || string_pos("_defeat", _sa_n) > 0) {
                        return _sa_dest;
                    }
                }
            }
            var _db_dest = scr_ms_db_get_unit_sprite(_u, "destroyed", _dest_persp);
            if (_db_dest == -1) _db_dest = scr_ms_db_get_unit_sprite(_type_l, "destroyed", _dest_persp);
            if (_db_dest != -1 && sprite_exists(_db_dest)) {
                var _db_n = sprite_get_name(_db_dest);
                if (string_pos("_destroyed", _db_n) > 0 || string_pos("_defeat", _db_n) > 0) {
                    return _db_dest;
                }
                var _db_res = _resolve_action_spr(_db_dest, "destroyed");
                if (sprite_exists(_db_res)) {
                    var _db_rn = sprite_get_name(_db_res);
                    if (string_pos("_destroyed", _db_rn) > 0 || string_pos("_defeat", _db_rn) > 0) {
                        return _db_res;
                    }
                }
            }
            var _ms_cand = asset_get_index("spr_ms_" + _type_l + "_idle");
            if (_ms_cand != -1 && sprite_exists(_ms_cand)) {
                var _ms_dest = _resolve_action_spr(_ms_cand, "destroyed");
                if (sprite_exists(_ms_dest)) {
                    var _ms_dn = sprite_get_name(_ms_dest);
                    if (string_pos("_destroyed", _ms_dn) > 0 || string_pos("_defeat", _ms_dn) > 0) {
                        return _ms_dest;
                    }
                }
            }
            // A-071: When facing away without bespoke *_destroyed/_defeat, stay on back-idle sprite before front fallbacks
            if (_is_back) {
                if (variable_struct_exists(_u, "sprite_asset") && is_numeric(_u.sprite_asset) && sprite_exists(_u.sprite_asset)) {
                    var _sa_sn = sprite_get_name(_u.sprite_asset);
                    var _sa_bn = string_replace(_sa_sn, "_idle", "_back_idle");
                    if (_sa_bn == _sa_sn) _sa_bn = _sa_sn + "_back_idle";
                    var _sa_bs = asset_get_index(_sa_bn);
                    if (_sa_bs != -1 && sprite_exists(_sa_bs)) return _sa_bs;
                }
                var _db_bk = scr_ms_db_get_unit_sprite(_u, "idle", "back");
                if (_db_bk == -1) _db_bk = scr_ms_db_get_unit_sprite(_type_l, "idle", "back");
                if (_db_bk != -1 && sprite_exists(_db_bk)) return _db_bk;
                var _bk_spr = asset_get_index("spr_ms_" + _type_l + "_back_idle");
                if (_bk_spr != -1 && sprite_exists(_bk_spr)) return _bk_spr;
            }
            // No bespoke destroyed/defeat sprite: keep unit's own _hit_kinetic -> _hit -> _idle sprite
            if (variable_struct_exists(_u, "sprite_asset") && is_numeric(_u.sprite_asset) && sprite_exists(_u.sprite_asset)) {
                var _sa_hk = _resolve_action_spr(_u.sprite_asset, "hit_kinetic");
                if (sprite_exists(_sa_hk)) return _sa_hk;
                return _u.sprite_asset;
            }
            var _db_hk = scr_ms_db_get_unit_sprite(_u, "hit_kinetic", "front");
            if (_db_hk == -1) _db_hk = scr_ms_db_get_unit_sprite(_type_l, "hit_kinetic", "front");
            if (_db_hk != -1 && sprite_exists(_db_hk)) return _db_hk;
            var _db_idle = scr_ms_db_get_unit_sprite(_u, "idle", "front");
            if (_db_idle == -1) _db_idle = scr_ms_db_get_unit_sprite(_type_l, "idle", "front");
            if (_db_idle != -1 && sprite_exists(_db_idle)) return _db_idle;
            var _hk_spr = asset_get_index("spr_ms_" + _type_l + "_hit_kinetic");
            if (_hk_spr != -1 && sprite_exists(_hk_spr)) return _hk_spr;
            var _h_spr = asset_get_index("spr_ms_" + _type_l + "_hit");
            if (_h_spr != -1 && sprite_exists(_h_spr)) return _h_spr;
            if (_ms_cand != -1 && sprite_exists(_ms_cand)) return _ms_cand;
        }
        _act = "hit_kinetic";
    }

    // 1. Direct sprite asset override if defined on unit (preserves Era 0 spr_veh_* AND bespoke PMC/SD sprites!)
    if (variable_struct_exists(_u, "sprite_asset") && is_numeric(_u.sprite_asset) && _u.sprite_asset != noone && sprite_exists(_u.sprite_asset)) {
        if (scr_is_sd_variant_sprite(_u.sprite_asset)) {
            if (_act != "idle") return _resolve_action_spr(_u.sprite_asset, _act, _type_l);
            return _u.sprite_asset;
        }
        if (scr_is_sd_pmc_lineage_sprite(_u.sprite_asset)) {
            if (_is_back || scr_is_b028_unupgraded_pmc_state(_act, _is_back)) {
                return scr_get_sd_pmc_idle_base_sprite(_u.sprite_asset);
            }
            if (_act != "idle") return _resolve_action_spr(_u.sprite_asset, _act, _type_l);
            return scr_get_sd_pmc_idle_base_sprite(_u.sprite_asset);
        }
        if (_is_back) {
            var _spr_name = sprite_get_name(_u.sprite_asset);
            var _back_spr_name = string_replace(_spr_name, "_idle", "_back_idle");
            if (_back_spr_name == _spr_name) _back_spr_name = _spr_name + "_back_idle";
            var _back_asset = asset_get_index(_back_spr_name);
            if (_back_asset != -1 && sprite_exists(_back_asset)) {
                return _back_asset;
            }
        } else if (_act != "idle") {
            return _resolve_action_spr(_u.sprite_asset, _act, _type_l);
        }
        return _u.sprite_asset;
    }

    // 2. Dynamic catalog lookup from obj_GameManager (Universal 100-Suit Catalog)
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_mobile_suit")) {
        var _cat_entry = obj_GameManager.get_mobile_suit(_type);
        if (!is_undefined(_cat_entry) && is_struct(_cat_entry) && variable_struct_exists(_cat_entry, "sprite_asset")) {
            var _c_asset = _cat_entry.sprite_asset;
            var _c_idx = is_string(_c_asset) ? asset_get_index(_c_asset) : _c_asset;
            if (_c_idx != -1 && sprite_exists(_c_idx)) {
                if (_is_back) {
                    var _s_name = sprite_get_name(_c_idx);
                    var _b_name = string_replace(_s_name, "_idle", "_back_idle");
                    var _b_idx = asset_get_index(_b_name);
                    if (_b_idx != -1 && sprite_exists(_b_idx)) return _b_idx;
                } else if (_act != "idle") {
                    return _resolve_action_spr(_c_idx, _act, _type_l);
                }
                return _c_idx;
            }
        }
    }

    // 3. Dynamic naming convention lookup (spr_ms_<type>_idle / _back_idle)
    var _cand_idle = asset_get_index("spr_ms_" + _type + "_idle");
    if (_cand_idle != -1 && sprite_exists(_cand_idle)) {
        if (_is_back) {
            var _cand_back = asset_get_index("spr_ms_" + _type + "_back_idle");
            if (_cand_back != -1 && sprite_exists(_cand_back)) return _cand_back;
        } else if (_act != "idle") {
            return _resolve_action_spr(_cand_idle, _act, _type_l);
        }
        return _cand_idle;
    }

    if (_is_back) {
        // DEDICATED BACK-FACING ISOMETRIC SPRITES (160x160, origin 80, 145)
        // Terran Mass-Production Candidates & Lineage
        // Player Custom Combinations Back
        if (_type == "custom_biped" || _type == "vanguard_heavy" || _type == "bp_player_vanguard_heavy") return spr_ms_custom_biped_heavy_back_idle;
        if (_type == "custom_hover" || _type == "ghost_sniper" || _type == "bp_player_ghost_sniper") return spr_ms_custom_hover_sniper_back_idle;
        if (_type == "custom_tread" || _type == "scrapper_brawler" || _type == "bp_player_scrapper_brawler") return spr_ms_custom_tread_artillery_back_idle;
        if (_type == "custom_aero" || _type == "stratos_interceptor" || _type == "bp_player_stratos_interceptor") return spr_ms_custom_aero_striker_back_idle;

        if (_type == "ballista") return spr_ms_ballista_back_idle;
        if (_type == "centurion") return spr_ms_centurion_back_idle;
        if (_type == "trenchcoat") return spr_ms_trenchcoat_back_idle;

        // Colony Mass-Production Candidates & Lineage
        if (_type == "zephyr" || _type == "sylph" || _type == "ms_colony_sylph_01") return spr_ms_zephyr_back_idle;
        if (_type == "kepler") return spr_ms_kepler_back_idle;
        if (_type == "oberon") return spr_ms_oberon_back_idle;
        if (_type == "chronos") return spr_ms_chronos_back_idle;
        if (_type == "cassian" || _type == "cassian_custom") return spr_ms_cassian_custom_back_idle;

        // Syndicate Mass-Production Candidates & Lineage
        if (_type == "gorgon") return spr_ms_gorgon_back_idle;
        if (_type == "bloodhound") return spr_ms_bloodhound_back_idle;
        if (_type == "vandal" || _type == "ms_syndicate_scrapper_01" || _type == "scrapper_01") return spr_ms_vandal_back_idle;
        if (_type == "marauder") return spr_ms_marauder_back_idle;
        if (_type == "iron_reaver" || _type == "reaver") return spr_ms_iron_reaver_back_idle;

        // Zaibatsu Mass-Production Candidates & Lineage
        if (_type == "kamaitachi") return spr_ms_kamaitachi_back_idle;
        if (_type == "kage" || _type == "shinobi") return spr_ms_kage_back_idle;
        if (_type == "ronin") return spr_ms_ronin_back_idle;
        if (_type == "tessen") return spr_ms_tessen_back_idle;
        if (_type == "takahashi" || _type == "takahashi_custom") return spr_ms_takahashi_custom_back_idle;

        // Apex Prototypes & Juggernauts
        if (_type == "hephaestus") return spr_ms_hephaestus_avatar_back_idle;
        if (_type == "titan" || _type == "juggernaut") return spr_ms_titan_proto_back_idle;

        // Core Faction Archetypes
        if (_type == "aether" || _type == "helios" || _type == "seraphim" || _type == "stratos" || _type == "pmc_02") return spr_ms_aether_back_idle;
        if (_type == "hyena" || _type == "slag_lobber" || _type == "chimera" || _type == "scrapper" || _type == "pmc_03") return spr_ms_hyena_back_idle;
        if (_type == "muramasa" || _type == "raiden" || _type == "susanoo" || _type == "ghost" || _type == "pmc_04") return spr_ms_muramasa_back_idle;
        return spr_ms_ironclad_back_idle;
    } else {
        // FRONT PERSPECTIVE SPRITES (160x160, origin 80, 145)
        if (_act == "guard" || _act == "block" || _act == "evade" || _act == "dodge"
            || _act == "attack_ace" || _act == "_attack_ace" || _act == "fire_signature" || _act == "entry_flight" || _act == "entry_charge") {
            var _is_guard_act = (_act == "guard" || _act == "block");
            var _is_evade_act = (_act == "evade" || _act == "dodge");
            var _is_ace_act = (_act == "attack_ace" || _act == "_attack_ace");
            var _is_fsig_act = (_act == "fire_signature");
            var _pmc_base = "";
            if (string_pos("aegis", _type_l) > 0 || _type_l == "pmc_01" || _type_l == "custom_biped" || _type_l == "vanguard_heavy" || _type_l == "bp_player_vanguard_heavy") {
                _pmc_base = "spr_ms_pmc_aegis_visor";
            } else if (string_pos("colossus", _type_l) > 0 || _type_l == "pmc_02" || _type_l == "custom_tread" || _type_l == "scrapper_brawler" || _type_l == "bp_player_scrapper_brawler") {
                _pmc_base = "spr_ms_pmc_colossus_forge";
            } else if (string_pos("stratos", _type_l) > 0 || _type_l == "pmc_03" || _type_l == "custom_aero" || _type_l == "stratos_interceptor" || _type_l == "bp_player_stratos_interceptor") {
                _pmc_base = "spr_ms_pmc_stratos_vector";
            }
            var _pose_cands = _is_guard_act ? ["_guard", "_hit_kinetic", "_hit"]
                : (_is_evade_act ? ["_evade", "_idle"]
                : (_is_ace_act ? ["_attack_ace", "_fire_signature", "_attack_melee", "_attack_saber", "_attack_blade", "_fire", "_fire_beam", "_fire_rifle"]
                : (_is_fsig_act ? ["_fire_signature", "_fire", "_fire_beam", "_fire_rifle", "_fire_plasma"]
                : ((_act == "entry_flight") ? ["_entry_flight", "_boost", "_sprint", "_walk"] : ["_entry_charge", "_walk", "_boost", "_sprint"]))));
            if (_pmc_base != "") {
                for (var _pci = 0; _pci < array_length(_pose_cands); _pci++) {
                    var _pmc_act_spr = asset_get_index(_pmc_base + _pose_cands[_pci]);
                    if (_pmc_act_spr != -1 && sprite_exists(_pmc_act_spr)) return _pmc_act_spr;
                }
            }
            var _type_spr_base = _type_l;
            if (_type_l == "cassian") _type_spr_base = "cassian_custom";
            else if (_type_l == "takahashi") _type_spr_base = "takahashi_custom";
            else if (_type_l == "titan" || _type_l == "juggernaut") _type_spr_base = "titan_proto";
            else if (_type_l == "sylph" || _type_l == "ms_colony_sylph_01") _type_spr_base = "zephyr";
            else if (_type_l == "reaver") _type_spr_base = "iron_reaver";
            else if (_type_l == "scrapper_01" || _type_l == "ms_syndicate_scrapper_01") _type_spr_base = "vandal";
            else if (_type_l == "seeker") _type_spr_base = "martian_seeker";
            for (var _tci = 0; _tci < array_length(_pose_cands); _tci++) {
                var _type_act_spr = asset_get_index("spr_ms_" + _type_spr_base + _pose_cands[_tci]);
                if (_type_act_spr != -1 && sprite_exists(_type_act_spr)) return _type_act_spr;
            }
        }
        if (_act == "fire_rifle" && (_type == "ironclad" || _type == "bulwark" || _type == "behemoth" || _type == "vanguard" || _type == "pmc_01")) return spr_ms_ironclad_fire_rifle;
        if (_act == "fire_chaingun" && (_type == "ironclad" || _type == "bulwark" || _type == "behemoth" || _type == "vanguard" || _type == "pmc_01")) return spr_ms_ironclad_fire_chaingun;
        if (_act == "fire_missiles" && (_type == "ironclad" || _type == "bulwark" || _type == "behemoth" || _type == "vanguard" || _type == "pmc_01")) return spr_ms_ironclad_fire_missiles;
        if (_act == "melee" && (_type == "ironclad" || _type == "bulwark" || _type == "behemoth" || _type == "vanguard" || _type == "pmc_01")) return spr_ms_ironclad_attack_melee;
        if ((_act == "hit" || _act == "hit_kinetic") && (_type == "ironclad" || _type == "bulwark" || _type == "behemoth" || _type == "vanguard" || _type == "pmc_01")) return spr_ms_ironclad_hit_kinetic;
        if (_act == "damaged" && (_type == "ironclad" || _type == "bulwark" || _type == "behemoth" || _type == "vanguard" || _type == "pmc_01")) return spr_ms_ironclad_idle_damaged;
        if (_act == "crippled" && (_type == "ironclad" || _type == "bulwark" || _type == "behemoth" || _type == "vanguard" || _type == "pmc_01")) return spr_ms_ironclad_crippled_idle;

        // J1: Centurion Full Kinetic Combat Suite
        if (_type == "centurion") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_centurion_hit_kinetic;
            if (_act == "damaged" || _act == "crippled") return spr_ms_centurion_idle_damaged;
            if (_act == "fire" || _act == "fire_chaingun" || _act == "fire_rifle") return spr_ms_centurion_fire_chaingun;
            if (_act == "melee") return spr_ms_centurion_attack_melee;
            if (_act == "boost") return spr_ms_centurion_boost;
            if (_act == "destroyed") return spr_ms_centurion_destroyed;
            return spr_ms_centurion_idle;
        }
        // L2 + M1: Ballista & Trenchcoat Kinetic Suites
        if (_type == "ballista") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_ballista_hit_kinetic;
            if (_act == "melee") return spr_ms_ballista_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_ballista_fire;
        }
        if (_type == "trenchcoat") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_trenchcoat_hit_kinetic;
            if (_act == "melee") return spr_ms_trenchcoat_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_trenchcoat_fire;
        }

        if ((_act == "fire" || _act == "fire_beam") && (_type == "aether" || _type == "helios" || _type == "seraphim" || _type == "stratos" || _type == "pmc_02")) return spr_ms_aether_fire_beam;
        if (_act == "melee" && (_type == "aether" || _type == "helios" || _type == "seraphim" || _type == "stratos" || _type == "pmc_02")) return spr_ms_aether_attack_saber;
        if (_act == "boost" && (_type == "aether" || _type == "helios" || _type == "seraphim" || _type == "stratos" || _type == "pmc_02")) return spr_ms_aether_boost;
        if ((_act == "hit" || _act == "hit_kinetic") && (_type == "aether" || _type == "helios" || _type == "seraphim")) return spr_ms_aether_hit_kinetic;

        if ((_act == "fire" || _act == "fire_flak") && (_type == "hyena" || _type == "slag_lobber" || _type == "chimera" || _type == "scrapper" || _type == "pmc_03")) return spr_ms_hyena_fire_flak;
        if (_act == "melee" && (_type == "hyena" || _type == "slag_lobber" || _type == "chimera" || _type == "scrapper" || _type == "pmc_03")) return spr_ms_hyena_attack_claw;
        if (_act == "walk" && (_type == "hyena" || _type == "slag_lobber" || _type == "chimera" || _type == "scrapper" || _type == "pmc_03")) return spr_ms_hyena_walk;
        if ((_act == "hit" || _act == "hit_kinetic") && (_type == "hyena" || _type == "slag_lobber" || _type == "chimera" || _type == "scrapper")) return spr_ms_hyena_hit_kinetic;

        if (string_pos("fire", _act) > 0 && (_type == "muramasa" || _type == "raiden" || _type == "susanoo" || _type == "ghost" || _type == "pmc_04")) return spr_ms_muramasa_fire_plasma;
        if (_act == "melee" && (_type == "muramasa" || _type == "raiden" || _type == "susanoo" || _type == "ghost" || _type == "pmc_04")) return spr_ms_muramasa_attack_blade;
        if ((_act == "sprint" || _act == "boost") && (_type == "muramasa" || _type == "raiden" || _type == "susanoo" || _type == "ghost" || _type == "pmc_04")) return spr_ms_muramasa_sprint;
        if ((_act == "hit" || _act == "hit_kinetic") && (_type == "muramasa" || _type == "raiden" || _type == "susanoo" || _type == "ghost")) return spr_ms_muramasa_hit_kinetic;

        // N1-N2 + O1-O3 + W3-C: Zephyr/Sylph, Oberon, Kepler, Chronos, Cassian, Gorgon, Siegebreaker, Titan, Kamaitachi, Bloodhound Kinetic Suites
        if (_type == "zephyr" || _type == "sylph" || _type == "ms_colony_sylph_01") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_zephyr_hit_kinetic;
            if (_act == "melee") return spr_ms_zephyr_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_zephyr_fire;
        }
        if (_type == "kepler") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_kepler_hit_kinetic;
            if (_act == "melee") return spr_ms_kepler_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_kepler_fire;
        }
        if (_type == "gorgon") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_gorgon_hit_kinetic;
            if (_act == "melee") return spr_ms_gorgon_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_gorgon_fire;
        }
        if (_type == "oberon") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_oberon_hit_kinetic;
            if (_act == "melee") return spr_ms_oberon_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_oberon_fire;
        }
        if ((_type == "siegebreaker" || _type == "behemoth") && (_act == "hit" || _act == "hit_kinetic")) return spr_ms_siegebreaker_hit_kinetic;
        if ((_type == "siegebreaker" || _type == "behemoth") && _act == "melee") return spr_ms_siegebreaker_attack_melee;
        if ((_type == "siegebreaker" || _type == "behemoth") && string_pos("fire", _act) > 0) return spr_ms_siegebreaker_fire;
        if ((_type == "titan" || _type == "titan_proto" || _type == "juggernaut") && string_pos("fire", _act) > 0) return spr_ms_titan_proto_fire;
        if ((_type == "titan" || _type == "titan_proto" || _type == "juggernaut") && _act == "melee") return spr_ms_titan_proto_attack_melee;
        if ((_type == "titan" || _type == "titan_proto" || _type == "juggernaut") && (_act == "hit" || _act == "hit_kinetic")) return spr_ms_titan_proto_hit_kinetic;
        if (_type == "kamaitachi") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_kamaitachi_hit_kinetic;
            if (_act == "melee") return spr_ms_kamaitachi_attack_blade;
            if (_act == "boost" || _act == "sprint") return spr_ms_kamaitachi_boost;
            if (string_pos("fire", _act) > 0) return spr_ms_kamaitachi_fire_plasma;
        }
        if (_type == "bloodhound") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_bloodhound_hit_kinetic;
            if (_act == "melee") return spr_ms_bloodhound_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_bloodhound_fire;
        }
        if (_type == "marauder") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_marauder_hit_kinetic;
            if (_act == "melee") return spr_ms_marauder_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_marauder_fire;
        }
        if (_type == "ronin") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_ronin_hit_kinetic;
            if (_act == "melee") return spr_ms_ronin_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_ronin_fire;
        }
        if (_type == "kage" || _type == "shinobi") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_kage_hit_kinetic;
            if (_act == "melee") return spr_ms_kage_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_kage_fire;
        }
        if (_type == "tessen") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_tessen_hit_kinetic;
            if (_act == "melee") return spr_ms_tessen_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_tessen_fire;
        }
        if (_type == "vandal" || _type == "ms_syndicate_scrapper_01" || _type == "scrapper_01") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_vandal_hit_kinetic;
            if (_act == "melee") return spr_ms_vandal_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_vandal_fire;
        }
        if (_type == "iron_reaver" || _type == "reaver") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_iron_reaver_hit_kinetic;
            if (_act == "melee") return spr_ms_iron_reaver_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_iron_reaver_fire;
        }
        if (_type == "chronos") {
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_chronos_hit_kinetic;
            if (_act == "melee") return spr_ms_chronos_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_chronos_fire;
        }
        if ((_type == "martian_seeker" || _type == "seeker") && (_act == "fire" || _act == "fire_rifle" || _act == "fire_beam")) return spr_ms_martian_seeker_fire;
        if ((_type == "martian_seeker" || _type == "seeker") && _act == "melee") return spr_ms_martian_seeker_attack_melee;
        if ((_type == "martian_seeker" || _type == "seeker") && (_act == "hit" || _act == "hit_kinetic")) return spr_ms_martian_seeker_hit_kinetic;
        if (_type == "cassian" || _type == "cassian_custom") {
            if (_act == "attack_ace" || _act == "_attack_ace") return spr_ms_cassian_custom_attack_ace;
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_cassian_custom_hit_kinetic;
            if (_act == "melee") return spr_ms_cassian_custom_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_cassian_custom_fire;
        }
        if (_type == "takahashi" || _type == "takahashi_custom") {
            if (_act == "attack_ace" || _act == "_attack_ace") return spr_ms_takahashi_custom_attack_ace;
            if (_act == "hit" || _act == "hit_kinetic") return spr_ms_takahashi_custom_hit_kinetic;
            if (_act == "melee") return spr_ms_takahashi_custom_attack_melee;
            if (string_pos("fire", _act) > 0) return spr_ms_takahashi_custom_fire;
        }

        if (_act == "fire_siege" && (_type == "siegebreaker" || _type == "behemoth" || _type == "slag_lobber")) return spr_ms_siegebreaker_fire;
        if (_act == "anchor" && (_type == "siegebreaker" || _type == "behemoth" || _type == "slag_lobber")) return spr_ms_siegebreaker_anchor;

        // Default Front Idles (160x160, origin 80, 145)
        if (_type == "aether" || _type == "helios" || _type == "seraphim" || _type == "stratos" || _type == "pmc_02") return spr_ms_aether_idle;
        if (_type == "hyena" || _type == "slag_lobber" || _type == "chimera" || _type == "scrapper" || _type == "pmc_03") return spr_ms_hyena_idle;
        if (_type == "muramasa" || _type == "raiden" || _type == "susanoo" || _type == "ghost" || _type == "pmc_04") return spr_ms_muramasa_idle;
        if (_type == "siegebreaker" || _type == "behemoth") return spr_ms_siegebreaker_anchor;
        // Player Custom Combinations Front
        if (_type == "custom_biped" || _type == "vanguard_heavy" || _type == "bp_player_vanguard_heavy") return spr_ms_custom_biped_heavy_idle;
        if (_type == "custom_hover" || _type == "ghost_sniper" || _type == "bp_player_ghost_sniper") return spr_ms_custom_hover_sniper_idle;
        if (_type == "custom_tread" || _type == "scrapper_brawler" || _type == "bp_player_scrapper_brawler") return spr_ms_custom_tread_artillery_idle;
        if (_type == "custom_aero" || _type == "stratos_interceptor" || _type == "bp_player_stratos_interceptor") return spr_ms_custom_aero_striker_idle;

        if (_type == "ballista") return spr_ms_ballista_idle;
        if (_type == "centurion") return spr_ms_centurion_idle;
        if (_type == "trenchcoat") return spr_ms_trenchcoat_idle;
        if (_type == "zephyr" || _type == "sylph" || _type == "ms_colony_sylph_01") return spr_ms_zephyr_idle;
        if (_type == "kepler") return spr_ms_kepler_idle;
        if (_type == "oberon") return spr_ms_oberon_idle;
        if (_type == "gorgon") return spr_ms_gorgon_idle;
        if (_type == "bloodhound") return spr_ms_bloodhound_idle;
        if (_type == "vandal" || _type == "ms_syndicate_scrapper_01" || _type == "scrapper_01") return spr_ms_vandal_idle;
        if (_type == "marauder") return spr_ms_marauder_idle;
        if (_type == "kamaitachi") return spr_ms_kamaitachi_idle;
        if (_type == "kage" || _type == "shinobi") return spr_ms_kage_idle;
        if (_type == "ronin") return spr_ms_ronin_idle;
        if (_type == "tessen") return spr_ms_tessen_idle;
        if (_type == "iron_reaver" || _type == "reaver") return spr_ms_iron_reaver_idle;
        if (_type == "chronos") return spr_ms_chronos_idle;
        if (_type == "martian_seeker" || _type == "seeker") return spr_ms_martian_seeker_idle;
        if (_type == "cassian" || _type == "cassian_custom") return spr_ms_cassian_custom_idle;
        if (_type == "takahashi" || _type == "takahashi_custom") return spr_ms_takahashi_custom_idle;
        if (_type == "hephaestus") return spr_ms_hephaestus_avatar;
        if (_type == "titan" || _type == "juggernaut") return spr_ms_titan_proto;
        return spr_ms_ironclad_idle;
    }
};

// J2 + K1-K2: Top-Down Tactical Grid Bust Token Resolver (48x48 centered icons)
get_unit_token_sprite = function(_u) {
    var _type = string_lower(variable_struct_exists(_u, "mech_type") ? _u.mech_type : "ironclad");
    var _lin = variable_struct_exists(_u, "lineage_idx") ? _u.lineage_idx : -1;
    // Era 0 Conventional Vehicles use their authentic vehicle sprite on the hex counter!
    if (string_copy(_type, 1, 4) == "veh_" && variable_struct_exists(_u, "sprite_asset") && is_numeric(_u.sprite_asset) && _u.sprite_asset != noone && sprite_exists(_u.sprite_asset)) {
        return _u.sprite_asset;
    }
    // Infantry units render their squad sprite directly
    if (string_copy(_type, 1, 4) == "inf_") {
        return get_unit_sprite(_u);
    }
    // Precedence: check scrapper_brawler/custom_tread & scrapper_01/vandal BEFORE hyena/scrapper
    if (string_pos("scrapper_brawler", _type) > 0 || string_pos("custom_tread", _type) > 0 || string_pos("ballista", _type) > 0) return spr_tok_ballista;
    if (string_pos("scrapper_01", _type) > 0 || string_pos("vandal", _type) > 0) return spr_tok_vandal;
    if (string_pos("custom_biped", _type) > 0 || string_pos("vanguard_heavy", _type) > 0) return spr_tok_pmc_aegis_visor;
    if (string_pos("custom_hover", _type) > 0 || string_pos("ghost_sniper", _type) > 0 || string_pos("kepler", _type) > 0) return spr_tok_kepler;
    if (string_pos("custom_aero", _type) > 0 || string_pos("stratos_interceptor", _type) > 0) return spr_tok_pmc_stratos_vector;
    if (string_pos("ms_colony_sylph_01", _type) > 0 || string_pos("zephyr", _type) > 0) return spr_tok_zephyr;
    if (string_pos("centurion", _type) > 0) return spr_tok_centurion;
    if (string_pos("trenchcoat", _type) > 0) return spr_tok_trenchcoat;
    if (string_pos("aether", _type) > 0 || _type == "sylph" || _type == "helios" || _type == "seraphim") return spr_tok_aether;
    if (string_pos("marauder", _type) > 0) return spr_tok_marauder;
    if (string_pos("hyena", _type) > 0 || string_pos("scrapper", _type) > 0 || _type == "slag_lobber" || _type == "chimera") return spr_tok_hyena;
    if (string_pos("ronin", _type) > 0) return spr_tok_ronin;
    if (string_pos("kage", _type) > 0 || _type == "shinobi") return spr_tok_kage;
    if (string_pos("muramasa", _type) > 0 || _type == "raiden" || _type == "susanoo" || _type == "ghost" || _type == "pmc_04") return spr_tok_muramasa;
    if (string_pos("kamaitachi", _type) > 0) return spr_tok_kamaitachi;
    if (string_pos("tessen", _type) > 0) return spr_tok_tessen;
    if (string_pos("oberon", _type) > 0) return spr_tok_oberon;
    if (string_pos("bloodhound", _type) > 0) return spr_tok_bloodhound;
    if (string_pos("gorgon", _type) > 0) return spr_tok_gorgon;
    if (string_pos("iron_reaver", _type) > 0) return spr_tok_iron_reaver;
    if (string_pos("chronos", _type) > 0) return spr_tok_chronos;
    if (string_pos("martian_seeker", _type) > 0 || string_pos("seeker", _type) > 0) return spr_tok_martian_seeker;
    if (string_pos("cassian", _type) > 0) return spr_tok_cassian;
    if (string_pos("takahashi", _type) > 0) return spr_tok_takahashi;
    if (string_pos("siegebreaker", _type) > 0 || _type == "behemoth") return spr_tok_siegebreaker;
    if (string_pos("titan", _type) > 0 || _type == "juggernaut") return spr_tok_titan_proto;
    if (_lin == 0 || string_pos("aegis", _type) > 0 || _type == "pmc_01") return spr_tok_pmc_aegis_visor;
    if (_lin == 1 || string_pos("colossus", _type) > 0 || _type == "pmc_02") return spr_tok_pmc_colossus_forge;
    if (_lin == 2 || string_pos("stratos", _type) > 0 || _type == "pmc_03") return spr_tok_pmc_stratos_vector;
    if (string_pos("ironclad", _type) > 0 || _type == "vanguard" || _type == "bulwark") return spr_tok_ironclad;
    return get_unit_sprite(_u);
};

// 9. Combat Distance & Hit Probability Functions (True Odd-q Hex Distance)
calculate_distance = function(_c1, _r1, _c2, _r2) {
    return iso_distance(_c1, _r1, _c2, _r2);
};

// =========================================================================
// 9B. SRW ACE FANTASY ENGINE: LIVERIES, ACTIVE SKILLS, 2-HEX AURAS & BANTER
// =========================================================================
cross_banter_triggered_pairs = {};
hostile_turn_ace_ticked = false;

resolve_unit_ace_id = function(_u) {
    if (!is_struct(_u)) return "";
    var _ex = _u[$ "ace_character_id"] ?? "";
    if (is_string(_ex) && _ex != "") {
        var _ex_res = scr_ace_resolve_char_id(_ex);
        var _ex_p = scr_ace_get_profile(_ex_res);
        if (is_struct(_ex_p) && variable_struct_exists(_ex_p, "ace_active_skill")) return _ex_res;
    }
    var _cands = [
        _u[$ "character_id"] ?? "",
        _u[$ "pilot_id"] ?? "",
        _u[$ "nemesis_id"] ?? "",
        _u[$ "pilot_ref_id"] ?? "",
        string_replace(string(_u[$ "id"] ?? ""), "NEMESIS_", "")
    ];
    var _ps = _u[$ "pilot_struct"];
    if (is_struct(_ps)) {
        array_push(_cands, _ps[$ "character_id"] ?? "");
        array_push(_cands, _ps[$ "id"] ?? "");
    }
    for (var _ci = 0; _ci < array_length(_cands); _ci++) {
        var _raw = _cands[_ci];
        if (!is_string(_raw) || _raw == "") continue;
        var _res = scr_ace_resolve_char_id(_raw);
        var _prof = scr_ace_get_profile(_res);
        if (is_struct(_prof)) {
            if (variable_struct_exists(_prof, "ace_active_skill")) {
                return _res;
            }
            return "";
        }
    }
    var _pname = string_lower(string(_u[$ "pilot_name"] ?? ""));
    var _csign = string_lower(string(_u[$ "callsign"] ?? ""));
    if (string_pos("deborah vance", _pname) > 0 || string_pos("iron matron", _pname) > 0 || string_pos("iron matron", _csign) > 0) return "char_terran_vance";
    if (string_pos("gregory briggs", _pname) > 0 || string_pos("trenchwall", _pname) > 0 || string_pos("trenchwall", _csign) > 0) return "char_terran_briggs";
    if (string_pos("marcus cole", _pname) > 0 || string_pos("marcus 'breaker' cole", _pname) > 0 || _csign == "breaker" || string_pos("'breaker'", _csign) > 0 || string_pos("[breaker]", _csign) > 0 || string_pos("breaker [", _csign) > 0) return "pilot_terran_cole";
    if (string_pos("cassian vane", _pname) > 0 || string_pos("silver falcon", _pname) > 0 || string_pos("silver falcon", _csign) > 0) return "char_colony_cassian";
    if (string_pos("sorren", _pname) > 0 || string_pos("ghost of sol", _pname) > 0 || string_pos("ghost of sol", _csign) > 0) return "pilot_colony_sorren";
    if (string_pos("elysium", _pname) > 0 || string_pos("elysium", _csign) > 0 || string_pos("trans-am phantom", _pname) > 0 || string_pos("trans-am phantom", _csign) > 0) return "pilot_colony_elysium_zero";
    if (string_pos("helmut zhao", _pname) > 0 || string_pos("starlight vanguard", _pname) > 0 || string_pos("starlight vanguard", _csign) > 0) return "char_colony_helmut_zhao";
    if (string_pos("rosalind cruz", _pname) > 0 || string_pos("queen of slag", _pname) > 0 || string_pos("queen of slag", _csign) > 0) return "char_syndicate_cruz";
    if (string_pos("nadia ortiz", _pname) > 0 || string_pos("nadia 'spark' ortiz", _pname) > 0 || string_pos("arc spark", _pname) > 0 || string_pos("arc spark", _csign) > 0) return "pilot_syndicate_nadia";
    if (string_pos("wreckage", _pname) > 0 || string_pos("wreckage", _csign) > 0 || string_pos("apex corsair", _pname) > 0 || string_pos("apex corsair", _csign) > 0 || string_pos("chimera", _csign) > 0) return "pilot_syndicate_apex_chimera_dread";
    if (string_pos("jax 'jackal' vance", _pname) > 0 || string_pos("jax vance", _pname) > 0 || _csign == "jackal" || string_pos("'jackal'", _csign) > 0 || string_pos("[jackal]", _csign) > 0 || string_pos("jackal [", _csign) > 0) return "pilot_syndicate_jackal";
    if (string_pos("renzo takahashi", _pname) > 0 || string_pos("executive zero", _pname) > 0 || string_pos("executive zero", _csign) > 0) return "char_zaibatsu_renzo";
    if (string_pos("null-07", _pname) > 0 || string_pos("null07", _pname) > 0 || string_pos("null-07", _csign) > 0 || string_pos("neural-zero", _pname) > 0 || string_pos("neural-zero", _csign) > 0) return "pilot_zaibatsu_null07";
    if (string_pos("shiro kuroda", _pname) > 0 || string_pos("board member kuroda", _pname) > 0 || string_pos("shadow-board", _pname) > 0 || string_pos("shadow-board", _csign) > 0) return "char_zaibatsu_shiro_kuroda";
    if (string_pos("jin takahashi-chen", _pname) > 0 || string_pos("the hybrid", _pname) > 0 || string_pos("the hybrid", _csign) > 0) return "pilot_indep_transhuman_nomad_jin";
    if (string_pos("consensus node 0", _pname) > 0 || string_pos("node 0-prime", _pname) > 0 || string_pos("ares primus", _pname) > 0 || string_pos("ares primus", _csign) > 0) return "char_martian_node0";
    return "";
};

init_unit_ace_fantasy = function(_u) {
    if (!is_struct(_u)) return;
    if (!variable_struct_exists(_u, "squad_type")) _u.squad_type = "SOLO";
    if (!variable_struct_exists(_u, "squad_members_count")) _u.squad_members_count = 1;
    if (!variable_struct_exists(_u, "squad_max_count")) _u.squad_max_count = _u.squad_members_count;
    if (!variable_struct_exists(_u, "is_aimed_shot")) _u.is_aimed_shot = false;
    if (!variable_struct_exists(_u, "ace_skill_used")) _u.ace_skill_used = false;
    if (!variable_struct_exists(_u, "ace_perfect_evade_turns")) _u.ace_perfect_evade_turns = 0;
    if (!variable_struct_exists(_u, "ace_double_turn_ready")) _u.ace_double_turn_ready = false;
    if (!variable_struct_exists(_u, "ace_character_id")) _u.ace_character_id = "";
    if (!variable_struct_exists(_u, "ace_livery_color")) _u.ace_livery_color = c_white;
    if (!variable_struct_exists(_u, "ace_bastion_turns")) _u.ace_bastion_turns = 0;
    if (!variable_struct_exists(_u, "ace_bastion_dmg_red_pct")) _u.ace_bastion_dmg_red_pct = 0;
    if (!variable_struct_exists(_u, "ace_bastion_counter_mult")) _u.ace_bastion_counter_mult = 1.0;
    if (!variable_struct_exists(_u, "ace_perfect_evade_counter_mult")) _u.ace_perfect_evade_counter_mult = 1.0;
    if (!variable_struct_exists(_u, "ace_overdrive_turns")) _u.ace_overdrive_turns = 0;
    if (!variable_struct_exists(_u, "ace_overdrive_dmg_mult")) _u.ace_overdrive_dmg_mult = 1.0;
    if (!variable_struct_exists(_u, "ace_overdrive_crit_pct")) _u.ace_overdrive_crit_pct = 0;
    if (!variable_struct_exists(_u, "ace_overdrive_evasion_pct")) _u.ace_overdrive_evasion_pct = 0;
    if (!variable_struct_exists(_u, "ace_armor_shred_pct")) _u.ace_armor_shred_pct = 0;
    if (!variable_struct_exists(_u, "ace_salvage_bonus_pct")) _u.ace_salvage_bonus_pct = 0;

    _u.ace_character_id = resolve_unit_ace_id(_u);
    if (_u.ace_character_id != "") {
        _u.is_pilot_ace = true;
        if ((_u[$ "squad_members_count"] ?? 1) <= 1) {
            _u.squad_type = "SUPER_ACE";
        }
        var _liv = scr_ace_get_livery_color(_u.ace_character_id);
        _u.ace_livery_color = _liv;
        _u.image_blend = _liv;
    } else {
        _u.ace_livery_color = c_white;
    }
};

get_unit_ace_aura_mods = function(_unit) {
    var _res = {
        friendly_active: false,
        enemy_active: false,
        source_count: 0,
        aura_color: c_white,
        armor_pct: 0,
        accuracy_pct: 0,
        evasion_pct: 0,
        dmg_pct: 0,
        crit_pct: 0,
        beam_dmg_pct: 0,
        melee_dmg_pct: 0,
        counter_dmg_pct: 0,
        splash_dmg_taken_pct: 0,
        salvage_yield_pct: 0,
        will_per_turn: 0,
        heat_disp_delta: 0,
        enemy_heat_per_turn: 0
    };
    if (!is_struct(_unit) || (_unit[$ "is_destroyed"] ?? false)) return _res;
    if (!variable_instance_exists(id, "units") || !is_array(units)) return _res;

    var _ulen = array_length(units);
    for (var _ai = 0; _ai < _ulen; _ai++) {
        var _owner = units[_ai];
        if (!is_struct(_owner) || (_owner[$ "is_destroyed"] ?? false)) continue;
        var _ocid = _owner[$ "ace_character_id"] ?? "";
        if (_ocid == "") continue;
        if (calculate_distance(_owner.grid_c, _owner.grid_r, _unit.grid_c, _unit.grid_r) > 2) continue;

        var _aura = scr_ace_get_passive_aura(_ocid);
        if (!is_struct(_aura) || !variable_struct_exists(_aura, "stat_mods") || !is_struct(_aura.stat_mods)) continue;

        var _sm = _aura.stat_mods;
        var _scope = string_upper(string(_sm[$ "target_scope"] ?? "ALLY"));
        if (_owner.team == _unit.team && (_scope == "ALLY" || _scope == "BOTH")) {
            _res.armor_pct += (_sm[$ "armor_pct"] ?? 0);
            _res.accuracy_pct += (_sm[$ "accuracy_pct"] ?? 0);
            _res.evasion_pct += (_sm[$ "evasion_pct"] ?? 0);
            _res.dmg_pct += (_sm[$ "dmg_pct"] ?? 0);
            _res.crit_pct += (_sm[$ "crit_pct"] ?? 0);
            _res.beam_dmg_pct += (_sm[$ "beam_dmg_pct"] ?? 0);
            _res.melee_dmg_pct += (_sm[$ "melee_dmg_pct"] ?? 0);
            _res.counter_dmg_pct += (_sm[$ "counter_dmg_pct"] ?? 0);
            _res.splash_dmg_taken_pct += (_sm[$ "splash_dmg_taken_pct"] ?? 0);
            _res.salvage_yield_pct += (_sm[$ "salvage_yield_pct"] ?? 0);
            _res.will_per_turn += (_sm[$ "will_per_turn"] ?? 0);
            _res.heat_disp_delta += (_sm[$ "heat_disp_delta"] ?? 0);
            _res.friendly_active = true;
            _res.source_count += 1;
            if (_res.aura_color == c_white) {
                _res.aura_color = _owner[$ "ace_livery_color"] ?? scr_ace_get_livery_color(_ocid);
            }
        } else if (_owner.team != _unit.team && (_scope == "ENEMY" || _scope == "BOTH")) {
            _res.armor_pct += (_sm[$ "enemy_armor_pct"] ?? 0);
            _res.accuracy_pct += (_sm[$ "enemy_accuracy_pct"] ?? 0);
            _res.evasion_pct += (_sm[$ "enemy_evasion_pct"] ?? 0);
            _res.dmg_pct += (_sm[$ "enemy_dmg_pct"] ?? 0);
            _res.crit_pct += (_sm[$ "enemy_crit_pct"] ?? 0);
            _res.will_per_turn += (_sm[$ "enemy_will_per_turn"] ?? 0);
            _res.enemy_heat_per_turn += (_sm[$ "enemy_heat_per_turn"] ?? 0);
            _res.enemy_active = true;
        }
    }
    return _res;
};

get_unit_doctrine_aura_mods = function(_unit) {
    var _res = { acc_pct: 0, dmg_pct: 0, eva_pct: 0, twin_sp_disc: 0 };
    if (!is_struct(_unit) || (_unit[$ "is_destroyed"] ?? false)) return _res;
    if (!variable_instance_exists(id, "units") || !is_array(units)) return _res;
    var _ulen = array_length(units);
    for (var _di = 0; _di < _ulen; _di++) {
        var _owner = units[_di];
        if (!is_struct(_owner) || (_owner[$ "is_destroyed"] ?? false)) continue;
        if (_owner.team != _unit.team) continue;
        if (calculate_distance(_owner.grid_c, _owner.grid_r, _unit.grid_c, _unit.grid_r) <= 2) {
            if (_owner[$ "doc_commander_t1"] ?? false) _res.acc_pct += 8;
            if (_owner[$ "doc_commander_t3"] ?? false) {
                _res.dmg_pct += 10;
                _res.eva_pct += 8;
                _res.twin_sp_disc = max(_res.twin_sp_disc, 10);
            }
        }
    }
    return _res;
};

try_apply_breacher_endure = function(_unit, _part, _limb) {
    if (is_struct(_unit) && _unit.team == "ALLIED" && _part == "torso" && (_unit[$ "breacher_endure_ready"] ?? false) && is_struct(_limb) && _limb.cur <= 0) {
        _limb.cur = 1;
        _limb.intact = true;
        _unit.breacher_endure_ready = false;
        _unit.is_destroyed = false;
        add_log("[JUGGERNAUT PROTOCOL] " + _unit.callsign + " survived lethal core hit at 1 HP!");
        return true;
    }
    return false;
};

tick_team_ace_durations = function(_team) {
    if (!variable_instance_exists(id, "units") || !is_array(units)) return;
    for (var _ti = 0; _ti < array_length(units); _ti++) {
        var _tu = units[_ti];
        if (!is_struct(_tu) || (_tu[$ "is_destroyed"] ?? false) || _tu.team != _team) continue;
        if ((_tu[$ "ace_bastion_turns"] ?? 0) > 0) {
            _tu.ace_bastion_turns = max(0, _tu.ace_bastion_turns - 1);
            if (_tu.ace_bastion_turns <= 0) {
                _tu.ace_bastion_dmg_red_pct = 0;
                _tu.ace_bastion_counter_mult = 1.0;
            }
        }
        if ((_tu[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
            _tu.ace_perfect_evade_turns = max(0, _tu.ace_perfect_evade_turns - 1);
            if (_tu.ace_perfect_evade_turns <= 0) {
                _tu.ace_perfect_evade_counter_mult = 1.0;
            }
        }
        if ((_tu[$ "ace_overdrive_turns"] ?? 0) > 0) {
            _tu.ace_overdrive_turns = max(0, _tu.ace_overdrive_turns - 1);
            if (_tu.ace_overdrive_turns <= 0) {
                _tu.ace_overdrive_dmg_mult = 1.0;
                _tu.ace_overdrive_crit_pct = 0;
                _tu.ace_overdrive_evasion_pct = 0;
            }
        }
        _tu.ace_double_turn_ready = false;
    }
};

advance_combat_turn_timers = function(_tick_all_ace = false) {
    if (_tick_all_ace) {
        tick_team_ace_durations("ALLIED");
        tick_team_ace_durations("HOSTILE");
        hostile_turn_ace_ticked = false;
    }
    process_turn_supply("ALLIED");
    process_turn_supply("HOSTILE");
    if (variable_instance_exists(id, "carrier_overwatch_turns") && carrier_overwatch_turns > 0) {
        carrier_overwatch_turns = max(0, carrier_overwatch_turns - 1);
        if (carrier_overwatch_turns == 0) add_log("[OVERWATCH CIWS] Hephaestus point-defense barrage cycle complete.");
    }
    if (variable_instance_exists(id, "grid_hazard_timers")) {
        for (var _hc_d = 0; _hc_d < grid_cols; _hc_d++) {
            for (var _hr_d = 0; _hr_d < grid_rows; _hr_d++) {
                if (grid_hazard_timers[_hc_d][_hr_d] > 0) {
                    grid_hazard_timers[_hc_d][_hr_d]--;
                    if (grid_hazard_timers[_hc_d][_hr_d] <= 0 && grid_hazards[_hc_d][_hr_d] == 4) {
                        grid_hazards[_hc_d][_hr_d] = 0;
                    }
                }
            }
        }
    }
    for (var u = 0; u < array_length(units); u++) {
        var _u = units[u];
        _u.has_moved = false;
        _u.move_undo_c = -1;
        _u.move_undo_r = -1;
        _u.move_undo_ap = 0;
        _u.move_undo_accel = false;
        _u.move_undo_batch = 0;
        _u.has_acted = false;
        _u.has_attacked_this_turn = false;
        _u.current_ap = _u.max_ap + ((_u.team == "ALLIED") ? floor(scr_research_get_bonus("move_range")) : 0);
        _u.spirit_iron_wall = false;
        _u.spirit_accelerate = false;
        _u.suppression_move_pen = 0;
        var _aura = (!_u.is_destroyed) ? get_unit_ace_aura_mods(_u) : { will_per_turn: 0, heat_disp_delta: 0, enemy_heat_per_turn: 0 };
        var _hz_pen = (variable_instance_exists(id, "grid_hazards") && _u.grid_c >= 0 && _u.grid_c < grid_cols && _u.grid_r >= 0 && _u.grid_r < grid_rows && grid_hazards[_u.grid_c][_u.grid_r] == 4) ? 4 : 0;
        if (!_u.is_destroyed) {
            var _m_en = _u[$ "max_en"] ?? 160;
            var _regen = max(6, (_u[$ "en_regen"] ?? max(12, floor(_m_en * 0.12))) - _hz_pen + floor(_aura.heat_disp_delta * 0.5));
            _u.en = min(_m_en, (_u[$ "en"] ?? _m_en) + _regen);
            if (_aura.enemy_heat_per_turn > 0) {
                _u.en = max(0, _u.en - floor(_aura.enemy_heat_per_turn));
            }
            if (_aura.will_per_turn != 0) {
                _u.will = clamp((_u[$ "will"] ?? 100) + _aura.will_per_turn, 50, _u[$ "max_will"] ?? 150);
            }
        }
        _u.current_heat = 0;
        _u.skill_acc_buff = 0;
        _u.skill_dmg_buff = 0;
        _u.skill_eva_buff = 0;
        _u.braced = false;
        _u.hits_taken_this_turn = 0;
        _u.support_fire_used = false;
        _u.support_def_used = false;
        if ((_u[$ "ew_lock_stacks"] ?? 0) > 0) {
            _u.ew_lock_stacks = max(0, _u.ew_lock_stacks - 1);
        }
        // Pass F: Ion Storm Hazard (-15 EN)
        if (variable_instance_exists(id, "grid_hazards") && _u.grid_c >= 0 && _u.grid_c < grid_cols && _u.grid_r >= 0 && _u.grid_r < grid_rows) {
            if (grid_hazards[_u.grid_c][_u.grid_r] == 3 && !_u.is_destroyed) {
                _u.en = max(0, (_u[$ "en"] ?? 0) - 15);
                if (_u.team == "ALLIED") add_log("[ION STORM] " + _u.callsign + " lost -15 EN to electromagnetic surge!");
            }
        }
        // Goal F: Crossfire Suppression Recovery
        if (variable_struct_exists(_u, "is_suppressed") && _u.is_suppressed) {
            _u.suppression_move_pen = 2;
            _u.is_suppressed = false;
            add_log("[PINNED RECOVERY] " + _u.callsign + " pinned down (-2 Move applied)!");
        }
    }
};

is_ace_overdrive_ready = function(_u) {
    if (!is_struct(_u) || (_u[$ "is_destroyed"] ?? false)) return false;
    if (_u[$ "ace_skill_used"] ?? false) return false;
    var _acid = _u[$ "ace_character_id"] ?? "";
    if (_acid == "") return false;
    if (!is_struct(scr_ace_get_active_skill(_acid))) return false;
    var _will_ok = ((_u[$ "will"] ?? 100) >= 120);
    var _hp_ok = false;
    if (variable_struct_exists(_u, "components") && is_struct(_u.components) && variable_struct_exists(_u.components, "torso")) {
        _hp_ok = ((_u.components.torso.cur / max(1, _u.components.torso.max)) <= 0.40);
    }
    return (_will_ok || _hp_ok);
};

apply_ace_skill_damage = function(_caster, _target, _raw_dmg, _acc_pct, _armor_pierce_pct, _crit_bonus_pct) {
    if (!is_struct(_target) || (_target[$ "is_destroyed"] ?? false)) return false;
    var _tsx = iso_to_screen_x(_target.grid_c, _target.grid_r, _target.elev, cam_x, cam_y, zoom);
    var _tsy = iso_to_screen_y(_target.grid_c, _target.grid_r, _target.elev, cam_x, cam_y, zoom) - (40 * zoom);

    if ((_target[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
        add_floating_text(_tsx, _tsy - 34, "EVADED // MIRAGE", make_color_rgb(90, 240, 255));
        add_log("[ACE SKILL EVADED] " + _target.callsign + " phased through incoming strike!");
        return false;
    }

    var _c_aura = get_unit_ace_aura_mods(_caster);
    var _t_aura = get_unit_ace_aura_mods(_target);

    var _hit = true;
    if (_acc_pct < 100) {
        var _t_od_eva = ((_target[$ "ace_overdrive_turns"] ?? 0) > 0) ? (_target[$ "ace_overdrive_evasion_pct"] ?? 0) : 0;
        var _eff_hit = clamp(round(_acc_pct - ((_target.evasion + _t_aura.evasion_pct + _t_od_eva) * 0.28)), 25, 98);
        _hit = (irandom_range(1, 100) <= _eff_hit);
    }
    if (!_hit) {
        array_push(combat_fx, { sprite: spr_fx_spark, x: _tsx, y: _tsy, frame: 0.0, speed: 0.35, scale: 1.0 * zoom });
        add_floating_text(_tsx, _tsy - 30, "EVADED", c_aqua);
        add_log("[ACE SKILL MISS] " + _target.callsign + " evaded " + _caster.callsign + "'s strike!");
        return false;
    }

    var _limb = _target.components.torso;
    var _shred_f = max(0.25, 1.0 - ((_target[$ "ace_armor_shred_pct"] ?? 0) / 100.0));
    var _pierce_f = max(0.0, 1.0 - (clamp(_armor_pierce_pct, 0, 100) / 100.0));
    var _aura_arm_f = max(0.25, 1.0 + (_t_aura.armor_pct / 100.0));
    var _eff_arm = floor(_limb.armor * _shred_f * _pierce_f * _aura_arm_f);
    var _dmg = max(15, floor(_raw_dmg) - _eff_arm);

    if ((_target[$ "ace_bastion_turns"] ?? 0) > 0) {
        _dmg = max(5, floor(_dmg * max(0.10, 1.0 - ((_target[$ "ace_bastion_dmg_red_pct"] ?? 0) / 100.0))));
    }
    if (_target[$ "spirit_iron_wall"] ?? false) {
        _dmg = max(5, floor(_dmg * 0.50));
    }
    if (_target[$ "braced"] ?? false) {
        _dmg = max(5, floor(_dmg * 0.60));
    }

    var _c_od_crit = ((_caster[$ "ace_overdrive_turns"] ?? 0) > 0) ? (_caster[$ "ace_overdrive_crit_pct"] ?? 0) : 0;
    var _crit_c = 5 + _crit_bonus_pct + _c_aura.crit_pct + _c_od_crit;
    var _is_crit = (irandom(99) < _crit_c);
    if (_is_crit) _dmg = floor(_dmg * 1.5);

    if ((_target[$ "barrier_cur"] ?? 0) > 0) {
        var _abs = min(_target.barrier_cur, _dmg);
        _target.barrier_cur -= _abs;
        _dmg -= _abs;
        add_log("[BARRIER ABSORB] Phase Barrier absorbed " + string(_abs) + " damage! (" + string(_target.barrier_cur) + " remaining)");
    }

    _limb.cur = max(0, _limb.cur - _dmg);
    _target.recoil_shake = 8.0;
    _target.anim_state = "hit";
    _target.anim_timer = 24;
    screen_shake = max(screen_shake, 9.0);
    array_push(combat_fx, { sprite: spr_fx_explosion, x: _tsx, y: _tsy, frame: 0.0, speed: 0.28, scale: 1.3 * zoom });
    add_floating_text(_tsx, _tsy - 34, "-" + string(_dmg) + (_is_crit ? " CRIT!" : "!"), _is_crit ? make_color_rgb(255, 225, 80) : c_yellow);
    add_log("[ACE SKILL HIT] " + _caster.callsign + " dealt " + string(_dmg) + " HULL to " + _target.callsign + (_is_crit ? " [CRIT]" : "") + "!");

    if (_limb.cur <= 0 && (_limb.intact || !_target.is_destroyed)) {
        _limb.intact = false;
        if (variable_struct_exists(_target, "damaged_parts") && is_struct(_target.damaged_parts)) {
            _target.damaged_parts.torso = true;
        }
        trigger_unit_destruction_fx(_target);
        scr_audio_play_sfx(snd_explosion_large, 1.0, 0.05);
        add_floating_text(_tsx, _tsy - 68, "CHASSIS DESTROYED!", c_red);
        add_log("[CATASTROPHIC KILL] " + _target.callsign + " destroyed by Ace Overdrive!");

        if (is_struct(_caster)) {
            apply_srw_will_gain(_caster, 5, "KILL");
            _caster.kills = (_caster[$ "kills"] ?? 0) + 1;
            for (var _awi = 0; _awi < array_length(units); _awi++) {
                var _awu = units[_awi];
                if (is_struct(_awu) && _awu != _caster && _awu.team == _caster.team && !(_awu[$ "is_destroyed"] ?? false)) {
                    apply_srw_will_gain(_awu, 1, "ALLY_KILL");
                }
            }
        }
        grid_cover[_target.grid_c][_target.grid_r] = 2;
        grid_cover_hp[_target.grid_c][_target.grid_r] = 220;

        if (is_struct(_caster) && variable_struct_exists(_caster, "pilot_struct") && is_struct(_caster.pilot_struct)) {
            _caster.battle_kills = (variable_struct_get(_caster, "battle_kills") ?? 0) + 1;
            var _atk_lbl_s = (_caster.team == "ALLIED") ? "PMC" : "Hostile";
            var _xp_res_s = scr_pilot_award_xp(_caster.pilot_struct, 80, 1, _atk_lbl_s);
            if (_xp_res_s.promoted) {
                add_log("[RANK UP!] " + _caster.pilot_name + " promoted to " + string_upper(_xp_res_s.new_rank) + "!");
            }
        }
        if (variable_struct_exists(_target, "pilot_struct") && is_struct(_target.pilot_struct)) {
            var _ovk_s = max(0, -_limb.cur) / max(1, _limb.max);
            var _k_id_s = is_struct(_caster) ? (variable_struct_get(_caster, "character_id") ?? "player") : "player";
            var _ctx_sec_s = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) ? (variable_struct_get(obj_GameManager.active_combat_context, "sector_name") ?? "Combat Zone") : "Combat Zone";
            var _dest_res_s = scr_pilot_resolve_destruction(_target.pilot_struct, (_target.team == "ALLIED"), _ovk_s, _k_id_s, _ctx_sec_s);
            add_log("[PILOT FATE] " + _target.pilot_name + ": " + _dest_res_s.summary);
        } else if (instance_exists(obj_NemesisManager)) {
            var _vic_id_s = _target[$ "character_id"] ?? (_target[$ "pilot_name"] ?? _target.id);
            var _atk_id_s = is_struct(_caster) ? (_caster[$ "character_id"] ?? (_caster[$ "pilot_name"] ?? "player")) : "player";
            scr_nemesis_event_dispatch(_vic_id_s, _atk_id_s, "combat_kill");
        }

        if (variable_struct_get(_target, "is_named_rival") ?? false) {
            var _atk_pid_s = is_struct(_caster) ? (variable_struct_get(_caster, "character_id") ?? (variable_struct_get(_caster, "id") ?? "")) : "";
            var _atk_pnm_s = is_struct(_caster) ? (variable_struct_get(_caster, "pilot_name") ?? _caster.callsign) : "Vanguard";
            var _rv_upd_s = scr_nemesis_record_rival_clash(_target.rival_id, _atk_pid_s, _atk_pnm_s, "DEFEATED");
            if (!is_undefined(_rv_upd_s) && instance_exists(obj_GameManager)) {
                obj_GameManager.last_rival_aar_note = _rv_upd_s.post_battle_quip;
                if (variable_instance_exists(obj_GameManager, "record_ace_part_salvage")) {
                    var _ap_salv_s = obj_GameManager.record_ace_part_salvage(_rv_upd_s.name, _rv_upd_s.faction_id, _rv_upd_s.signature_chassis_tiers[_rv_upd_s.era_tier]);
                    add_log("[ACE SALVAGE] Recovered " + _ap_salv_s.name + " (" + _ap_salv_s.bonus_lbl + ")!");
                }
            }
        } else if (variable_struct_exists(_target, "character_id") && (_target[$ "character_id"] ?? "") != "" && (_target[$ "is_nemesis"] ?? false)) {
            if (instance_exists(obj_NemesisManager)) {
                obj_NemesisManager.add_prisoner(_target.character_id, _target[$ "pilot_name"] ?? _target.callsign);
            }
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.funds += 150000;
                add_log("[NEMESIS BOUNTY] +150,000 Cr bounty awarded!");
                if ((_target[$ "is_pilot_ace"] ?? false) && variable_instance_exists(obj_GameManager, "record_ace_part_salvage")) {
                    var _ap_salv_s2 = obj_GameManager.record_ace_part_salvage(_target[$ "pilot_name"] ?? _target.callsign, _target[$ "faction_id"] ?? "independent", _target.callsign);
                    add_log("[ACE SALVAGE] Recovered " + _ap_salv_s2.name + " (" + _ap_salv_s2.bonus_lbl + ")!");
                }
            }
            scr_research_award_salvage_intel("WEAPONS", 25);
        }

        if (_target.id == "apex_boss_ouroboros" || _target.id == "BOSS_OUROBOROS" || (_target[$ "is_apex_boss"] ?? false) || ((_target[$ "is_boss"] ?? false) && is_crisis_boss_battle)) {
            crisis_defeated = true;
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.crisis_defeated = true;
                obj_GameManager.funds += 500000;
                obj_GameManager.evaluate_campaign_victory();
            }
            scr_research_award_salvage_intel(choose("WEAPONS", "REACTORS", "SHIELDS", "UPGRADES"), 1.00);
            add_log("[APEX CRISIS DEFEATED] DEUS-MACHINA: OUROBOROS PRIME CORE DESTROYED! Sol System Saved!");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("APEX CRISIS VANQUISHED! SOL SYSTEM SAVED! +500,000 Cr & Eureka Tech!", c_lime);
            }
        }

        if (instance_exists(obj_BlueprintManager)) {
            var _vic_cs = _target[$ "chassis_id"] ?? (_target[$ "mech_type"] ?? "ironclad");
            var _atk_cs = is_struct(_caster) ? (_caster[$ "chassis_id"] ?? (_caster[$ "mech_type"] ?? "ironclad")) : "ironclad";
            obj_BlueprintManager.record_suit_casualty(_vic_cs, _atk_cs);
        }
        if (_target.team == "HOSTILE" && instance_exists(obj_GameManager)) {
            var _scarcity_s = (variable_instance_exists(obj_GameManager, "active_mutators") && is_array(obj_GameManager.active_mutators) && array_get_index(obj_GameManager.active_mutators, "SCARCITY_PROTOCOL") != -1);
            var _liq_s = (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "salvage_double_active") && obj_FactionManager.salvage_double_active) ? 2 : 1;
            obj_GameManager.add_raw_material("mat_tungsten", (_scarcity_s ? 4 : 3) * _liq_s);
            obj_GameManager.add_raw_material("mat_silica_carb", (_scarcity_s ? 2 : 1) * _liq_s);
            if (variable_instance_exists(obj_GameManager, "record_chassis_salvage")) {
                var _def_cs_s = _target[$ "chassis_id"] ?? (_target[$ "mech_type"] ?? "ironclad");
                obj_GameManager.record_chassis_salvage(_def_cs_s, _target.callsign);
            }
        }
        if (state != COMBAT_STATE.ATTACK_EXECUTION) check_combat_resolution();
    }
    return true;
};

trigger_ace_active_skill = function(_u, _target_override = undefined) {
    if (!is_ace_overdrive_ready(_u)) return false;
    var _sk = scr_ace_get_active_skill(_u.ace_character_id);
    if (!is_struct(_sk)) return false;

    _u.ace_skill_used = true;
    var _sk_name = string(_sk[$ "name"] ?? "ACE OVERDRIVE");
    var _sk_quote = (_u[$ "pilot_is_player"] ?? false) ? "" : string(_sk[$ "cutin_quote"] ?? "");
    var _eff = string(_sk[$ "effect_type"] ?? "");
    var _params = (variable_struct_exists(_sk, "params") && is_struct(_sk.params)) ? _sk.params : {};

    trigger_srw_cutin(_u, "ACE OVERDRIVE // " + _sk_name, _sk_quote, false);

    // Select primary opposing target
    var _primary = undefined;
    if (is_struct(_target_override) && !(_target_override[$ "is_destroyed"] ?? false) && _target_override.team != _u.team) {
        _primary = _target_override;
    } else if (target_unit_idx >= 0 && target_unit_idx < array_length(units)) {
        var _t_sel = units[target_unit_idx];
        if (is_struct(_t_sel) && !(_t_sel[$ "is_destroyed"] ?? false) && _t_sel.team != _u.team) {
            _primary = _t_sel;
        }
    }
    if (is_undefined(_primary)) {
        var _best_d = 999999;
        for (var _ui = 0; _ui < array_length(units); _ui++) {
            var _cand = units[_ui];
            if (!is_struct(_cand) || (_cand[$ "is_destroyed"] ?? false) || _cand.team == _u.team) continue;
            var _d = calculate_distance(_u.grid_c, _u.grid_r, _cand.grid_c, _cand.grid_r);
            if (_d < _best_d) {
                _best_d = _d;
                _primary = _cand;
            }
        }
    }

    // Baseline weapon damage scaled by caster's aura dmg_pct
    var _base_wdmg = 160;
    if (variable_struct_exists(_u, "weapons") && is_array(_u.weapons) && array_length(_u.weapons) > 0) {
        _base_wdmg = 0;
        for (var _wi = 0; _wi < array_length(_u.weapons); _wi++) {
            var _wd = _u.weapons[_wi][$ "damage"] ?? 0;
            if (_wd > _base_wdmg) _base_wdmg = _wd;
        }
        if (_base_wdmg <= 0) _base_wdmg = 160;
    }
    var _u_aura = get_unit_ace_aura_mods(_u);
    _base_wdmg = floor(_base_wdmg * max(0.25, 1.0 + (_u_aura.dmg_pct / 100.0)));

    var _usx = iso_to_screen_x(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
    var _usy = iso_to_screen_y(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom) - (40 * zoom);
    add_floating_text(_usx, _usy - 62, string_upper(_sk_name) + "!", make_color_rgb(255, 225, 85));
    add_log("[ACE OVERDRIVE] " + _u.callsign + " activated " + _sk_name + " (" + _eff + ")!");

    if (_eff == "MAP_AOE_BOMBARDMENT") {
        var _dmg_m = _params[$ "dmg_mult"] ?? 1.5;
        var _rad_h = _params[$ "radius_hex"] ?? 4;
        var _shred_p = _params[$ "armor_shred_pct"] ?? 0;
        var _will_d = _params[$ "will_delta"] ?? 0;
        var _acc_p = _params[$ "accuracy_pct"] ?? 95;
        var _beam_b = _params[$ "beam_bonus_pct"] ?? 0;
        var _aoe_dmg = floor(_base_wdmg * _dmg_m * (1.0 + (_beam_b / 100.0)));
        if (_will_d != 0) {
            _u.will = clamp((_u[$ "will"] ?? 100) + _will_d, 50, _u[$ "max_will"] ?? 150);
        }
        if (!is_undefined(_primary)) {
            var _targets = [];
            for (var _oi = 0; _oi < array_length(units); _oi++) {
                var _opp = units[_oi];
                if (!is_struct(_opp) || (_opp[$ "is_destroyed"] ?? false) || _opp.team == _u.team) continue;
                if (_opp == _primary || calculate_distance(_primary.grid_c, _primary.grid_r, _opp.grid_c, _opp.grid_r) <= _rad_h) {
                    array_push(_targets, _opp);
                }
            }
            for (var _ti = 0; _ti < array_length(_targets); _ti++) {
                var _tgt = _targets[_ti];
                if (_shred_p > 0) {
                    _tgt.ace_armor_shred_pct = min(60, (_tgt[$ "ace_armor_shred_pct"] ?? 0) + _shred_p);
                }
                apply_ace_skill_damage(_u, _tgt, _aoe_dmg, _acc_p, 0, 0);
            }
        }
    } else if (_eff == "FORTRESS_BASTION_AEGIS") {
        var _dmg_red = _params[$ "dmg_reduction_pct"] ?? 50;
        var _cnt_mult = _params[$ "counter_dmg_mult"] ?? 1.4;
        var _rad_b = _params[$ "radius_hex"] ?? 2;
        var _turns_b = max(1, _params[$ "turns"] ?? 2);
        for (var _bi = 0; _bi < array_length(units); _bi++) {
            var _ally = units[_bi];
            if (!is_struct(_ally) || (_ally[$ "is_destroyed"] ?? false) || _ally.team != _u.team) continue;
            if (_ally == _u || calculate_distance(_u.grid_c, _u.grid_r, _ally.grid_c, _ally.grid_r) <= _rad_b) {
                _ally.ace_bastion_turns = max(_ally[$ "ace_bastion_turns"] ?? 0, _turns_b);
                _ally.ace_bastion_dmg_red_pct = max(_ally[$ "ace_bastion_dmg_red_pct"] ?? 0, _dmg_red);
                _ally.ace_bastion_counter_mult = max(_ally[$ "ace_bastion_counter_mult"] ?? 1.0, _cnt_mult);
            }
        }
        add_log("[BASTION AEGIS] " + _u.callsign + " & nearby allies gain -" + string(_dmg_red) + "% DMG & " + string(_cnt_mult) + "x Counter for " + string(_turns_b) + "T!");
    } else if (_eff == "BARRIER_REGEN_BEAM_SWEEP") {
        var _heal_p = _params[$ "heal_pct"] ?? 35;
        var _bar_hp = _params[$ "barrier_hp"] ?? 450;
        var _dmg_mb = _params[$ "dmg_mult"] ?? 1.55;
        var _line_r = _params[$ "line_range_hex"] ?? 4;
        if (variable_struct_exists(_u, "components") && variable_struct_exists(_u.components, "torso")) {
            _u.components.torso.cur = min(_u.components.torso.max, _u.components.torso.cur + floor(_u.components.torso.max * (_heal_p / 100.0)));
        }
        _u.barrier_max = max(_u[$ "barrier_max"] ?? 0, _bar_hp);
        _u.barrier_cur = min(_u.barrier_max, (_u[$ "barrier_cur"] ?? 0) + _bar_hp);
        var _cands_sw = [];
        for (var _si = 0; _si < array_length(units); _si++) {
            var _opp_sw = units[_si];
            if (!is_struct(_opp_sw) || (_opp_sw[$ "is_destroyed"] ?? false) || _opp_sw.team == _u.team) continue;
            var _sd = calculate_distance(_u.grid_c, _u.grid_r, _opp_sw.grid_c, _opp_sw.grid_r);
            if (_sd <= _line_r) {
                array_push(_cands_sw, { unit: _opp_sw, dist: (_opp_sw == _primary ? -1 : _sd) });
            }
        }
        for (var _a = 1; _a < array_length(_cands_sw); _a++) {
            var _k = _cands_sw[_a];
            var _j = _a - 1;
            while (_j >= 0 && _cands_sw[_j].dist > _k.dist) {
                _cands_sw[_j + 1] = _cands_sw[_j];
                _j--;
            }
            _cands_sw[_j + 1] = _k;
        }
        var _sw_dmg = floor(_base_wdmg * _dmg_mb);
        for (var _hi = 0; _hi < min(3, array_length(_cands_sw)); _hi++) {
            apply_ace_skill_damage(_u, _cands_sw[_hi].unit, _sw_dmg, 95, 0, 0);
        }
    } else if (_eff == "DOUBLE_TURN_OVERDRIVE") {
        var _od_dmg = _params[$ "dmg_mult"] ?? 1.35;
        var _od_crit = _params[$ "crit_pct"] ?? 25;
        var _od_eva = _params[$ "evasion_pct"] ?? 20;
        var _od_t = max(1, _params[$ "turns"] ?? 1);
        _u.ace_double_turn_ready = true;
        _u.has_moved = false;
        _u.move_undo_c = -1;
        _u.move_undo_r = -1;
        _u.move_undo_accel = false;
        _u.has_acted = false;
        _u.has_attacked_this_turn = false;
        _u.current_ap = max(_u.max_ap, _u.current_ap);
        var _u_men_dt = _u[$ "max_en"] ?? 160;
        _u.en = min(_u_men_dt, (_u[$ "en"] ?? _u_men_dt) + 30);
        _u.ace_overdrive_turns = max(_u[$ "ace_overdrive_turns"] ?? 0, _od_t);
        _u.ace_overdrive_dmg_mult = max(_u[$ "ace_overdrive_dmg_mult"] ?? 1.0, _od_dmg);
        _u.ace_overdrive_crit_pct = max(_u[$ "ace_overdrive_crit_pct"] ?? 0, _od_crit);
        _u.ace_overdrive_evasion_pct = max(_u[$ "ace_overdrive_evasion_pct"] ?? 0, _od_eva);
        if (_u.team == "ALLIED") recalculate_moves();
        add_log("[DOUBLE TURN OVERDRIVE] " + _u.callsign + " refreshed Move & Action (+30 EN) & " + string(_od_dmg) + "x DMG!");
    } else if (_eff == "ZERO_RANGE_PIERCE_SNIPE") {
        var _sn_acc = _params[$ "accuracy_pct"] ?? 100;
        var _sn_prc = _params[$ "pierce_pct"] ?? 85;
        var _sn_dmg = _params[$ "dmg_mult"] ?? 1.85;
        var _sn_crt = _params[$ "crit_pct"] ?? 40;
        if (!is_undefined(_primary)) {
            apply_ace_skill_damage(_u, _primary, floor(_base_wdmg * _sn_dmg), _sn_acc, _sn_prc, _sn_crt);
        }
    } else if (_eff == "PLUNDER_SALVAGE_BREACH") {
        var _pl_dmg = _params[$ "dmg_mult"] ?? 1.5;
        var _pl_hits = max(1, _params[$ "hits"] ?? 3);
        var _pl_salv = _params[$ "salvage_bonus_pct"] ?? 40;
        var _pl_cred = _params[$ "credit_bonus"] ?? 15000;
        if (!is_undefined(_primary)) {
            var _per_hit = max(25, floor((_base_wdmg * _pl_dmg) / _pl_hits));
            for (var _ph = 0; _ph < _pl_hits; _ph++) {
                if (_primary.is_destroyed) break;
                apply_ace_skill_damage(_u, _primary, _per_hit, 95, 0, 10);
            }
        }
        _u.ace_salvage_bonus_pct = (_u[$ "ace_salvage_bonus_pct"] ?? 0) + _pl_salv;
        if (_u.team == "ALLIED" && _pl_cred > 0 && instance_exists(obj_GameManager)) {
            obj_GameManager.add_funds(_pl_cred);
            add_log("[PLUNDER BREACH] Seized +" + string(_pl_cred) + " Cr & +" + string(_pl_salv) + "% Salvage Yield!");
        }
    } else if (_eff == "ENEMY_OVERHEAT_KILLSWITCH") {
        var _oh_heat = _params[$ "heat_delta"] ?? 55;
        var _oh_rad = _params[$ "radius_hex"] ?? 3;
        var _oh_dmg_m = _params[$ "dmg_mult"] ?? 0;
        var _oh_shred = _params[$ "armor_shred_pct"] ?? 0;
        var _oh_will = _params[$ "will_delta"] ?? 0;
        var _oh_ap = _params[$ "ap_drain"] ?? 0;
        var _oh_ctr = !is_undefined(_primary) ? _primary : _u;
        var _oh_tgts = [];
        for (var _ohi = 0; _ohi < array_length(units); _ohi++) {
            var _opp_oh = units[_ohi];
            if (!is_struct(_opp_oh) || (_opp_oh[$ "is_destroyed"] ?? false) || _opp_oh.team == _u.team) continue;
            if (_opp_oh == _primary || calculate_distance(_oh_ctr.grid_c, _oh_ctr.grid_r, _opp_oh.grid_c, _opp_oh.grid_r) <= _oh_rad) {
                array_push(_oh_tgts, _opp_oh);
            }
        }
        for (var _oti = 0; _oti < array_length(_oh_tgts); _oti++) {
            var _ot = _oh_tgts[_oti];
            _ot.en = max(0, (_ot[$ "en"] ?? 160) - _oh_heat);
            if (_oh_shred > 0) _ot.ace_armor_shred_pct = min(60, (_ot[$ "ace_armor_shred_pct"] ?? 0) + _oh_shred);
            if (_oh_will != 0) _ot.will = clamp((_ot[$ "will"] ?? 100) + _oh_will, 50, _ot[$ "max_will"] ?? 150);
            if (_oh_ap > 0) _ot.en = max(0, (_ot[$ "en"] ?? 0) - (_oh_ap * 15));
            if (_oh_dmg_m > 0) {
                apply_ace_skill_damage(_u, _ot, floor(_base_wdmg * _oh_dmg_m), 95, 0, 0);
            } else {
                var _osx = iso_to_screen_x(_ot.grid_c, _ot.grid_r, _ot.elev, cam_x, cam_y, zoom);
                var _osy = iso_to_screen_y(_ot.grid_c, _ot.grid_r, _ot.elev, cam_x, cam_y, zoom) - (40 * zoom);
                add_floating_text(_osx, _osy - 36, "KILL-SWITCH -" + string(_oh_heat) + " EN!", c_orange);
            }
        }
    } else if (_eff == "ARMOR_SHRED_CLEAVE") {
        var _cl_dmg_m = _params[$ "dmg_mult"] ?? 1.7;
        var _cl_shred = _params[$ "armor_shred_pct"] ?? 35;
        var _cl_rad = _params[$ "radius_hex"] ?? 1;
        var _cl_crit = _params[$ "crit_pct"] ?? 0;
        var _cl_hits = max(1, _params[$ "hits"] ?? 1);
        if (!is_undefined(_primary)) {
            var _cl_tgts = [];
            for (var _cli = 0; _cli < array_length(units); _cli++) {
                var _opp_cl = units[_cli];
                if (!is_struct(_opp_cl) || (_opp_cl[$ "is_destroyed"] ?? false) || _opp_cl.team == _u.team) continue;
                if (_opp_cl == _primary || calculate_distance(_primary.grid_c, _primary.grid_r, _opp_cl.grid_c, _opp_cl.grid_r) <= _cl_rad) {
                    array_push(_cl_tgts, _opp_cl);
                }
            }
            var _cl_per_hit = max(25, floor((_base_wdmg * _cl_dmg_m) / _cl_hits));
            for (var _cti = 0; _cti < array_length(_cl_tgts); _cti++) {
                var _ct = _cl_tgts[_cti];
                _ct.ace_armor_shred_pct = min(60, (_ct[$ "ace_armor_shred_pct"] ?? 0) + _cl_shred);
                for (var _ch = 0; _ch < _cl_hits; _ch++) {
                    if (_ct.is_destroyed) break;
                    apply_ace_skill_damage(_u, _ct, _cl_per_hit, 95, 0, _cl_crit);
                }
            }
        }
    } else if (_eff == "MORALE_EMP_DOMINATION") {
        var _ew_d = _params[$ "enemy_will_delta"] ?? -30;
        var _aw_d = _params[$ "ally_will_delta"] ?? 25;
        var _eap_d = _params[$ "enemy_ap_drain"] ?? 2;
        var _m_rad = _params[$ "radius_hex"] ?? 5;
        for (var _mi = 0; _mi < array_length(units); _mi++) {
            var _mu = units[_mi];
            if (!is_struct(_mu) || (_mu[$ "is_destroyed"] ?? false)) continue;
            var _md = calculate_distance(_u.grid_c, _u.grid_r, _mu.grid_c, _mu.grid_r);
            if (_mu.team == _u.team && _md <= _m_rad) {
                _mu.will = clamp((_mu[$ "will"] ?? 100) + _aw_d, 50, _mu[$ "max_will"] ?? 150);
            } else if (_mu.team != _u.team && (_md <= _m_rad || (!is_undefined(_primary) && calculate_distance(_primary.grid_c, _primary.grid_r, _mu.grid_c, _mu.grid_r) <= _m_rad))) {
                _mu.will = clamp((_mu[$ "will"] ?? 100) + _ew_d, 50, _mu[$ "max_will"] ?? 150);
                _mu.en = max(0, (_mu[$ "en"] ?? 160) - (_eap_d * 15));
            }
        }
        add_log("[MORALE DOMINATION] Enemy Will " + string(_ew_d) + " / -" + string(_eap_d * 15) + " EN, Allied Will +" + string(_aw_d) + "!");
    } else if (_eff == "PERFECT_DODGE_PHASE") {
        var _pd_cnt = _params[$ "counter_dmg_mult"] ?? 1.6;
        var _pd_crit = _params[$ "crit_pct"] ?? 30;
        var _pd_t = max(1, _params[$ "turns"] ?? 1);
        _u.ace_perfect_evade_turns = max(_u[$ "ace_perfect_evade_turns"] ?? 0, _pd_t);
        _u.ace_perfect_evade_counter_mult = max(_u[$ "ace_perfect_evade_counter_mult"] ?? 1.0, _pd_cnt);
        _u.ace_overdrive_crit_pct = max(_u[$ "ace_overdrive_crit_pct"] ?? 0, _pd_crit);
        _u.spirit_mirage = true;
        add_log("[PERFECT DODGE PHASE] " + _u.callsign + " entered Zero-Latency Mirage (100% Dodge, " + string(_pd_cnt) + "x Counter)!");
    }

    check_combat_resolution();
    return true;
};

resolve_banter_pilot_portrait = function(_ux, _ux_name, _cx_res, _is_plr) {
    if (_is_plr) {
        return (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && is_numeric(obj_GameManager.player_commander.portrait_asset) && obj_GameManager.player_commander.portrait_asset != noone && sprite_exists(obj_GameManager.player_commander.portrait_asset)) ? obj_GameManager.player_commander.portrait_asset : spr_portrait_commander_silhouette;
    }
    if (is_struct(_ux)) {
        var _p_cand = _ux[$ "portrait"];
        if (!is_undefined(_p_cand) && is_numeric(_p_cand) && _p_cand != noone && sprite_exists(_p_cand)) {
            return _p_cand;
        }
    }
    if (_cx_res != "") {
        var _prof = scr_ace_get_profile(_cx_res);
        var _p_str = is_struct(_prof) ? string(_prof[$ "portrait_asset"] ?? "") : "";
        var _p_idx = (_p_str != "") ? asset_get_index(_p_str) : -1;
        if (is_numeric(_p_idx) && _p_idx != -1 && sprite_exists(_p_idx)) {
            return _p_idx;
        }
    }
    if (variable_instance_exists(id, "resolve_unit_pilot_portrait")) {
        var _up_res = resolve_unit_pilot_portrait(_ux_name, _ux);
        if (is_numeric(_up_res) && _up_res != noone && _up_res != -1 && sprite_exists(_up_res) && _up_res != spr_portrait_commander_male) {
            return _up_res;
        }
    }
    var _nem_ref = (_cx_res != "") ? _cx_res : _ux;
    var _nem_res = scr_nemesis_resolve_portrait_sprite(_nem_ref, false);
    if (is_numeric(_nem_res) && _nem_res != noone && _nem_res != -1 && sprite_exists(_nem_res)) {
        return _nem_res;
    }
    return spr_portrait_commander_male;
};

try_trigger_cross_character_banter = function(_ua, _ub, _force_override = false) {
    if (!is_struct(_ua) || !is_struct(_ub) || _ua == _ub) return false;
    if ((_ua[$ "is_destroyed"] ?? false) || (_ub[$ "is_destroyed"] ?? false)) return false;
    var _ca = _ua[$ "ace_character_id"] ?? "";
    var _cb = _ub[$ "ace_character_id"] ?? "";
    if (_ca == "" || _cb == "" || _ca == _cb) return false;

    var _b = scr_nemesis_get_cross_banter(_ca, _cb);
    if (!is_struct(_b)) return false;

    var _pid = string(_b[$ "pair_id"] ?? (_ca + "_" + _cb));
    if (variable_struct_exists(cross_banter_triggered_pairs, _pid)) return false;

    if (!_force_override && variable_global_exists("combat_intercom") && is_struct(global.combat_intercom) && (global.combat_intercom[$ "active"] ?? false)) {
        return false;
    }

    cross_banter_triggered_pairs[$ _pid] = true;
    var _ua_plr = (_ua[$ "pilot_is_player"] ?? false);
    var _ub_plr = (_ub[$ "pilot_is_player"] ?? false);
    if (_ua_plr && _ub_plr) return false;

    var _ba_id = scr_ace_resolve_char_id(string(_b[$ "char_id_a"] ?? ""));
    var _ca_res = scr_ace_resolve_char_id(_ca);
    var _cb_res = scr_ace_resolve_char_id(_cb);
    var _line_1 = (_ca_res == _ba_id) ? string(_b[$ "line_a_to_b"] ?? "") : string(_b[$ "line_b_to_a"] ?? "");
    var _line_2 = (_ca_res == _ba_id) ? string(_b[$ "line_b_to_a"] ?? "") : string(_b[$ "line_a_to_b"] ?? "");
    var _ua_name = string(_ua[$ "pilot_name"] ?? _ua.callsign);
    var _ub_name = string(_ub[$ "pilot_name"] ?? _ub.callsign);
    var _combined = _line_1 + ((!_ub_plr && _line_2 != "") ? ("  //  " + _ub_name + ": " + _line_2) : "");

    var _ua_port = resolve_banter_pilot_portrait(_ua, _ua_name, _ca_res, _ua_plr);

    if (_ua_plr) {
        if (_line_2 == "") return false;
        var _ub_port = resolve_banter_pilot_portrait(_ub, _ub_name, _cb_res, _ub_plr);
        var _ub_col = (_ub.team == "ALLIED") ? make_color_rgb(100, 225, 255) : make_color_rgb(255, 110, 95);
        scr_vn_trigger_combat_intercom(_ub_name + " [" + _ub.callsign + "]", _ub_port, _line_2, 220, _ub_col, undefined, false);
        add_log("[CROSS BANTER // " + string(_b[$ "relationship_tag"] ?? "RIVALRY") + "] " + _ub_name + " -> " + _ua_name);
        return true;
    }

    var _ua_col = (_ua.team == "ALLIED") ? make_color_rgb(100, 225, 255) : make_color_rgb(255, 110, 95);
    scr_vn_trigger_combat_intercom(_ua_name + " [" + _ua.callsign + "]", _ua_port, _combined, 220, _ua_col, undefined, false);
    add_log("[CROSS BANTER // " + string(_b[$ "relationship_tag"] ?? "RIVALRY") + "] " + _ua_name + " <-> " + _ub_name);
    return true;
};

check_proximity_cross_banter = function() {
    if (!variable_instance_exists(id, "units") || !is_array(units)) return;
    var _ulen = array_length(units);
    for (var _i = 0; _i < _ulen; _i++) {
        var _ua = units[_i];
        if (!is_struct(_ua) || (_ua[$ "is_destroyed"] ?? false)) continue;
        if ((_ua[$ "ace_character_id"] ?? "") == "") continue;
        for (var _j = _i + 1; _j < _ulen; _j++) {
            var _ub = units[_j];
            if (!is_struct(_ub) || (_ub[$ "is_destroyed"] ?? false)) continue;
            if ((_ub[$ "ace_character_id"] ?? "") == "") continue;
            if (calculate_distance(_ua.grid_c, _ua.grid_r, _ub.grid_c, _ub.grid_r) <= 3) {
                if (try_trigger_cross_character_banter(_ua, _ub, false)) return;
            }
        }
    }
};

calculate_hit_chance = function(_atk, _def, _dist, _wpn = undefined) {
    if (is_struct(_def) && (_def[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
        return 0;
    }
    var _atk_aura = get_unit_ace_aura_mods(_atk);
    var _def_aura = get_unit_ace_aura_mods(_def);
    var _atk_doc_aura = get_unit_doctrine_aura_mods(_atk);
    var _def_doc_aura = get_unit_doctrine_aura_mods(_def);
    var _base = _atk.accuracy + _atk_aura.accuracy_pct + _atk_doc_aura.acc_pct + (variable_struct_get(_atk, "sensor_acc_bonus") ?? 0);
    var _eva = _def.evasion + _def_aura.evasion_pct + _def_doc_aura.eva_pct + (variable_struct_get(_def, "evade_bonus") ?? 0) + (((_def[$ "ace_overdrive_turns"] ?? 0) > 0) ? (_def[$ "ace_overdrive_evasion_pct"] ?? 0) : 0);
    if (_dist >= 3) {
        _base += (_atk[$ "doc_long_range_acc_pct"] ?? 0);
    }
    _base -= (_def[$ "doc_enemy_hit_penalty_pct"] ?? 0);
    if (_atk.team == "ALLIED") {
        _base += floor(scr_research_get_bonus("hit_accuracy") * 100);
    }
    if (_def.team == "ALLIED") {
        _eva += floor(scr_research_get_bonus("evasion") * 100);
    }

    // Pilot Rank Perks & Frame Affinity Resonance (Doc 51)
    if (variable_struct_exists(_atk, "has_affinity_match") && _atk.has_affinity_match) {
        _base += 8;
    }
    if (variable_struct_exists(_def, "has_affinity_match") && _def.has_affinity_match) {
        _eva += 8;
    }
    if (variable_struct_exists(_atk, "rank_perks") && is_array(_atk.rank_perks)) {
        for (var pk = 0; pk < array_length(_atk.rank_perks); pk++) {
            if (_atk.rank_perks[pk] == "Deadly Aim") _base += 8;
        }
    }
    if (variable_struct_exists(_def, "rank_perks") && is_array(_def.rank_perks)) {
        for (var pk = 0; pk < array_length(_def.rank_perks); pk++) {
            if (_def.rank_perks[pk] == "Vernier Drift") _eva += 10;
        }
    }

    // Suppression & Out-of-Supply aim penalties
    if (variable_struct_exists(_atk, "is_suppressed") && _atk.is_suppressed) {
        _base -= 20;
    }
    if (variable_struct_exists(_atk, "out_of_supply") && _atk.out_of_supply) {
        _base -= 10;
    }

    // Directional facing hit modifiers (Goal F)
    var _inc_dir = iso_get_facing(_def.grid_c, _def.grid_r, _atk.grid_c, _atk.grid_r);
    var _is_rear = (_inc_dir == (_def.facing + 2) % 4);
    var _is_flank = (_inc_dir == (_def.facing + 1) % 4 || _inc_dir == (_def.facing + 3) % 4);
    if (_is_rear) {
        _base += 30;
    } else if (_is_flank) {
        _base += 15;
    }

    // Blueprint Vulnerability Exploitation (Arms Dealer Paradox / Known Specs)
    if (_def[$ "blueprint_exploited"] == true) {
        _base += 15;
    }
    // Pass L: Electronic Warfare Sensor Lock-On (+15% Acc per stack; 2 stacks ignore DEBRIS)
    var _def_ew_stacks = variable_struct_get(_def, "ew_lock_stacks") ?? 0;
    if (_atk.team == "ALLIED" && _def_ew_stacks > 0) {
        _base += (_def_ew_stacks * 15);
    }
    // Pass F + Pass L: Asteroid Debris Hazard (+15% Evasion, ignored at 2 EW Lock stacks) & ECM_CHAFE_CLOUD (hazard 4: -20% ranged hit)
    if (variable_instance_exists(id, "grid_hazards") && _def.grid_c >= 0 && _def.grid_c < grid_cols && _def.grid_r >= 0 && _def.grid_r < grid_rows) {
        if (grid_hazards[_def.grid_c][_def.grid_r] == 1 && !(_atk.team == "ALLIED" && _def_ew_stacks >= 2)) _eva += 15;
        if (_dist > 1 && grid_hazards[_def.grid_c][_def.grid_r] == 4) _base -= 20;
    }
    if (variable_instance_exists(id, "grid_hazards") && _atk.grid_c >= 0 && _atk.grid_c < grid_cols && _atk.grid_r >= 0 && _atk.grid_r < grid_rows) {
        if (_dist > 1 && grid_hazards[_atk.grid_c][_atk.grid_r] == 4) _base -= 20;
    }
    // Pass K: Squadron Formation Hit/Evasion Modifiers
    var _cur_form_hc = variable_instance_exists(id, "active_squad_formation") ? active_squad_formation : "NONE";
    if (_def.team == "ALLIED") {
        if (_cur_form_hc == "SPEARHEAD_WEDGE" && (variable_struct_get(_def, "formation_role_idx") ?? 0) == 0) _eva -= 10;
        else if (_cur_form_hc == "SKIRMISH_ECW") _eva += 10;
    }

    // Gihren's Greed Pilot Limit % (Genkai) Cap Calculus (Doc 20)
    var _atk_lim = _atk[$ "pilot_limit_pct"] ?? 115;
    var _atk_ref = _atk[$ "pilot_reflexes"] ?? 50;
    var _atk_cap_bonus = min(_atk_ref, _atk_lim - 100) * 0.45;
    _base += _atk_cap_bonus;

    var _def_lim = _def[$ "pilot_limit_pct"] ?? 115;
    var _def_ref = _def[$ "pilot_reflexes"] ?? 50;
    var _def_cap_bonus = min(_def_ref, _def_lim - 100) * 0.50;
    _eva += _def_cap_bonus;

    // Minovsky / ECM Particle Dispersion Jamming (Doc 20)
    var _ecm_jamming = (_def[$ "ecm_dispersion_pct"] ?? 20) * 0.20;
    _base -= _ecm_jamming;

    // Gihren's Greed 5-Theater Terrain Adaptability Modifiers (Land, Mountain, Water, Air, Space)
    var _atk_rank = get_unit_tile_terrain_rank(_atk, _atk.grid_c, _atk.grid_r);
    var _def_rank = get_unit_tile_terrain_rank(_def, _def.grid_c, _def.grid_r);
    if (_atk_rank == "S") _base += 8;
    else if (_atk_rank == "A") _base += 3;
    else if (_atk_rank == "C") _base -= 10;
    else if (_atk_rank == "D") _base -= 20;

    if (_def_rank == "S") _eva += 12;
    else if (_def_rank == "A") _eva += 5;
    else if (_def_rank == "C") _eva -= 10;
    else if (_def_rank == "D") _eva -= 20;

    if (_def.braced) _eva += 35;
    if (variable_struct_exists(_def, "skill_eva_buff") && _def.skill_eva_buff > 0) _eva += _def.skill_eva_buff;
    if (variable_struct_exists(_atk, "skill_acc_buff") && _atk.skill_acc_buff > 0) _base += _atk.skill_acc_buff;
    var _atk_will = _atk[$ "will"] ?? 100;
    var _def_will = _def[$ "will"] ?? 100;
    _base += floor((_atk_will - 100) * 0.18);
    _eva  += floor((_def_will - 100) * 0.15);
    if (!_atk.components.head.intact) _base -= 40;
    if (!_def.components.legs.intact) _eva = 0;
    var _cov = (grid_cover[_def.grid_c][_def.grid_r] == 1) ? 15 : ((grid_cover[_def.grid_c][_def.grid_r] == 2) ? 25 : 0);
    if (!is_undefined(_wpn) && variable_struct_exists(_wpn, "proj_type")) {
        if (_wpn.proj_type == "KINETIC_CANNON" || _wpn.proj_type == "MISSILE" || _wpn.proj_type == "TACHYON_BEAM") {
            _cov = floor(_cov * 0.50);
        }
    }
    var _doc_cov_ign = _atk[$ "doc_cover_ignore_pct"] ?? 0.0;
    if (_doc_cov_ign > 0.0) {
        _cov = floor(_cov * max(0.0, 1.0 - _doc_cov_ign));
    }
    // Mobile Suit Panoramic Fire-Control Supremacy vs Conventional Era-0 Vehicles (tanks, choppers, jets!)
    var _atk_is_v_hc = (string_copy(string(variable_struct_get(_atk, "mech_type") ?? ""), 1, 4) == "veh_");
    var _def_is_v_hc = (string_copy(string(variable_struct_get(_def, "mech_type") ?? ""), 1, 4) == "veh_");
    if (_def_is_v_hc) {
        _eva = min(_eva, 28);
        if (!_atk_is_v_hc) {
            _base += 22;
            _cov = floor(_cov * 0.50);
        }
    }
    // Milestone 56: Pilot Cockpit Fatigue Degradation
    if (variable_struct_exists(_atk, "fatigue")) {
        if (_atk.fatigue >= 75) {
            _base -= 20; // Exhausted / Combat Shock
        } else if (_atk.fatigue >= 50) {
            _base -= 10; // Fatigued
        } else if (_atk.fatigue >= 25) {
            _base -= 5;  // Winded
        }
    }
    // Milestone 56: Mutated Traits Modifiers
    if (variable_struct_exists(_atk, "mutated_traits") && is_array(_atk.mutated_traits)) {
        if (array_contains(_atk.mutated_traits, "Cybernetic Reflex Augment")) {
            _base += 6;
        }
    }
    if (variable_struct_exists(_def, "mutated_traits") && is_array(_def.mutated_traits)) {
        if (array_contains(_def.mutated_traits, "Ghost of Phobos")) {
            _eva += 10;
        }
    }

    var _elev_diff = _atk.elev - _def.elev;
    var _elev_bonus = (_elev_diff > 0) ? (_elev_diff * 10 + (_atk[$ "doc_high_ground_hit_pct"] ?? 0)) : (_elev_diff * 15);
    return clamp(round(_base - (_eva * 0.28) - _cov - (_dist * 2) + _elev_bonus), 25, 98);
};

// 10. Recompute Movement Tiles for Selected Unit with Dynamic Terrain Costs
get_unit_tile_terrain_rank = function(_u, _c, _r) {
    var _ter = _u[$ "terrain"] ?? { land: "A", mountain: "B", water: "C", air: "B", space: "B" };
    if (map_definitions[current_map_id].theater == "SPACE") {
        return _ter[$ "space"] ?? "B";
    }
    if ((_u[$ "move_type"] ?? "biped") == "aero") {
        return _ter[$ "air"] ?? "A";
    }
    var _t = grid_terrain[_c][_r];
    if (_t == 3) return _ter[$ "water"] ?? "C";
    if (_t == 2 || _t == 4 || _t == 5 || grid_elev[_c][_r] >= 2) return _ter[$ "mountain"] ?? "B";
    return _ter[$ "land"] ?? (_ter[$ "ground"] ?? "A");
};

get_terrain_move_cost = function(_u, _from_c, _from_r, _to_c, _to_r) {
    if (_to_c < 0 || _to_c >= grid_cols || _to_r < 0 || _to_r >= grid_rows) return 999;
    var _terr = grid_terrain[_to_c][_to_r];
    var _from_elev = grid_elev[_from_c][_from_r];
    var _to_elev = grid_elev[_to_c][_to_r];
    var _elev_diff = _to_elev - _from_elev;

    var _m_type = string_lower(string(_u[$ "move_type"] ?? "biped"));

    if (abs(_elev_diff) > 1 && _m_type != "aero") return 999;
    if (_m_type == "aero") return 1;

    var _has_rough_cover = (grid_cover[_to_c][_to_r] > 0);
    // Flat SRW movement cost: 1 for open/road/space (zero space lockout), 2 capped for rough/rubble/water/slag/uphill
    if (_has_rough_cover || _terr == 2 || _terr == 3 || _terr == 5 || _elev_diff > 0) {
        return 2;
    }
    return 1;
};

undo_unit_move = function(_u) {
    if (!is_struct(_u) || _u.is_destroyed) return false;
    if ((_u[$ "has_attacked_this_turn"] ?? false) || (_u[$ "move_undo_c"] ?? -1) < 0) return false;
    var _target_batch = _u[$ "move_undo_batch"] ?? 0;
    var _src_c = _u.grid_c;
    var _src_r = _u.grid_r;
    var _restored_cnt = 0;
    for (var _ui = 0; _ui < array_length(units); _ui++) {
        var _mu = units[_ui];
        if (!is_struct(_mu) || _mu.is_destroyed || _mu.team != _u.team) continue;
        if ((_mu[$ "has_attacked_this_turn"] ?? false) || (_mu[$ "move_undo_c"] ?? -1) < 0) continue;
        var _same_batch = (_target_batch > 0 && (_mu[$ "move_undo_batch"] ?? 0) == _target_batch);
        var _same_tile = (_mu == _u) || (_target_batch <= 0 && _mu.grid_c == _src_c && _mu.grid_r == _src_r);
        if (_same_batch || _same_tile) {
            _mu.grid_c = _mu.move_undo_c;
            _mu.grid_r = _mu.move_undo_r;
            _mu.elev = grid_elev[_mu.grid_c][_mu.grid_r];
            _mu.current_ap = _mu[$ "move_undo_ap"] ?? _mu.max_ap;
            _mu.has_moved = false;
            _mu.has_acted = (_mu.current_ap <= 0);
            if (_mu[$ "move_undo_accel"] ?? false) {
                _mu.spirit_accelerate = true;
            }
            _mu.move_undo_c = -1;
            _mu.move_undo_r = -1;
            _mu.move_undo_ap = 0;
            _mu.move_undo_accel = false;
            _mu.move_undo_batch = 0;
            _restored_cnt++;
        }
    }
    if (_restored_cnt <= 0) return false;
    recalculate_moves();
    state = COMBAT_STATE.MOVE_MODE;
    scr_audio_play_ui("cancel");
    add_log("[UNDO MOVE] Returned " + string(_restored_cnt) + " unit(s) to (" + string(_u.grid_c) + ", " + string(_u.grid_r) + ") [AP " + string(_u.current_ap) + "/" + string(_u.max_ap) + "]");
    return true;
};

recalculate_moves = function() {
    valid_move_tiles = [];
    if (selected_unit_idx < 0 || selected_unit_idx >= array_length(units)) return;
    var _sel = units[selected_unit_idx];
    if (_sel.current_ap <= 0 || (_sel[$ "braced"] ?? false) || _sel.is_destroyed) return;
    var _move_pool = _sel.components.legs.intact ? _sel.current_ap : min(1, _sel.current_ap);
    if (_sel.team == "ALLIED" && variable_instance_exists(id, "active_squad_formation") && active_squad_formation == "AEGIS_PHALANX" && _move_pool > 1) {
        _move_pool -= 1;
    }
    if (!(_sel[$ "has_moved"] ?? false) && _sel.components.legs.intact) {
        if (turn_number == 1 && (_sel[$ "turn1_bonus_move"] ?? 0) > 0) {
            _sel.current_ap += _sel.turn1_bonus_move;
            _sel.turn1_bonus_move = 0;
            _move_pool = _sel.current_ap;
        }
    }
    _move_pool = max(0, min(_sel.current_ap, _move_pool - (_sel[$ "suppression_move_pen"] ?? 0)));
    if (_move_pool <= 0) return;

    // True 6-neighbor odd-q hex Dijkstra/BFS (no ds_list/ds_map leaks)
    var _best_cost = array_create(grid_cols);
    for (var cc = 0; cc < grid_cols; cc++) {
        _best_cost[cc] = array_create(grid_rows, 999999);
    }
    _best_cost[_sel.grid_c][_sel.grid_r] = 0;

    var _queue = [{ col: _sel.grid_c, row: _sel.grid_r, cost: 0 }];
    var _q_head = 0;

    while (_q_head < array_length(_queue)) {
        var _cur = _queue[_q_head];
        _q_head++;
        if (_cur.cost > _best_cost[_cur.col][_cur.row]) continue;

        var _nbrs = hex_get_neighbors(_cur.col, _cur.row);
        for (var n = 0; n < 6; n++) {
            var _nc = _nbrs[n][0];
            var _nr = _nbrs[n][1];
            if (_nc < 0 || _nc >= grid_cols || _nr < 0 || _nr >= grid_rows) continue;

            // Cannot traverse through hostile-occupied hexes
            var _hostile_block = false;
            for (var u = 0; u < array_length(units); u++) {
                var _chk = units[u];
                if (!_chk.is_destroyed && _chk.team != _sel.team && _chk.grid_c == _nc && _chk.grid_r == _nr) {
                    _hostile_block = true;
                    break;
                }
            }
            if (_hostile_block) continue;

            var _step_cost = get_terrain_move_cost(_sel, _cur.col, _cur.row, _nc, _nr);
            if (_step_cost >= 999) continue;

            var _new_cost = _cur.cost + _step_cost;
            if (_new_cost <= _move_pool && _new_cost < _best_cost[_nc][_nr]) {
                _best_cost[_nc][_nr] = _new_cost;
                array_push(_queue, { col: _nc, row: _nr, cost: _new_cost });
            }
        }
    }

    for (var c = 0; c < grid_cols; c++) {
        for (var r = 0; r < grid_rows; r++) {
            if (_best_cost[c][r] > 0 && _best_cost[c][r] <= _move_pool) {
                var _occupied = false;
                for (var u = 0; u < array_length(units); u++) {
                    var _chk = units[u];
                    if (!_chk.is_destroyed && _chk != _sel && _chk.grid_c == c && _chk.grid_r == r) {
                        _occupied = true;
                        break;
                    }
                }
                if (!_occupied) {
                    array_push(valid_move_tiles, { col: c, row: r, cost: _best_cost[c][r] });
                }
            }
        }
    }
};

// 11. Cycle Units & Facing Controls
select_unit = function(_idx) {
    if (_idx >= 0 && _idx < array_length(units)) {
        selected_unit_idx = _idx;
        twin_attack_armed = false;
        var _u = units[_idx];
        cam_target_x = 510.0 - iso_to_screen_x(_u.grid_c, _u.grid_r, 0, 0, 0, zoom);
        cam_target_y = 390.0 - iso_to_screen_y(_u.grid_c, _u.grid_r, 0, 0, 0, zoom);
        recalculate_moves();
    }
};

get_twin_attack_partner = function(_atk, _target = undefined) {
    var _req_sp = 35;
    var _tw_aura = is_struct(_atk) ? get_unit_doctrine_aura_mods(_atk) : { acc_pct: 0, dmg_pct: 0, eva_pct: 0, twin_sp_disc: 0 };
    if (is_struct(_atk) && ((_atk[$ "doc_twin_sp_disc"] ?? 0) > 0 || _tw_aura.twin_sp_disc > 0)) {
        _req_sp = max(15, _req_sp - max(_atk[$ "doc_twin_sp_disc"] ?? 0, _tw_aura.twin_sp_disc));
    }
    var _fail = { eligible: false, partner: undefined, partner_idx: -1, reason: "", sp_cost: _req_sp };
    if (!is_struct(_atk) || _atk.team != "ALLIED" || _atk.is_destroyed) {
        _fail.reason = "Requires active allied unit";
        return _fail;
    }
    var _sp_cur = variable_struct_get(_atk, "sp_cur") ?? 55;
    if (_sp_cur < _req_sp) {
        _fail.reason = "Need " + string(_req_sp) + " SP";
        return _fail;
    }
    if ((_atk[$ "braced"] ?? false) || (_atk[$ "current_ap"] ?? 0) < 2) {
        _fail.reason = "Requires >= 2 AP";
        return _fail;
    }
    var _has_wpn_ok = false;
    if (is_array(_atk.weapons)) {
        for (var _wi = 0; _wi < array_length(_atk.weapons); _wi++) {
            var _aw = _atk.weapons[_wi];
            var _td = is_undefined(_target) ? -1 : calculate_distance(_atk.grid_c, _atk.grid_r, _target.grid_c, _target.grid_r);
            if (can_unit_use_weapon(_atk, _aw, _td, _target, false).ok) {
                _has_wpn_ok = true;
                break;
            }
        }
    }
    if (!_has_wpn_ok) {
        _fail.reason = is_undefined(_target) ? "No ready weapon (EN/Ammo/Will/[P])" : "No usable weapon in range";
        return _fail;
    }

    var _atk_bond = variable_struct_get(_atk, "bond_rank") ?? 0;
    var _atk_pid  = variable_struct_get(_atk, "pilot_id") ?? (variable_struct_get(_atk, "character_id") ?? "");
    var _atk_wm   = variable_struct_get(_atk, "wingman_id") ?? "";
    var _atk_ps   = _atk[$ "pilot_struct"];

    for (var _ui = 0; _ui < array_length(units); _ui++) {
        var _wing = units[_ui];
        if (!is_struct(_wing) || _wing == _atk || _wing.team != "ALLIED" || _wing.is_destroyed) continue;
        if ((_wing[$ "has_acted"] ?? false) || (_wing[$ "braced"] ?? false) || (_wing[$ "current_ap"] ?? 0) < 2) continue;
        if (!(calculate_distance(_atk.grid_c, _atk.grid_r, _wing.grid_c, _wing.grid_r) == 1)) continue;

        var _wing_bond = variable_struct_get(_wing, "bond_rank") ?? 0;
        var _wing_pid  = variable_struct_get(_wing, "pilot_id") ?? (variable_struct_get(_wing, "character_id") ?? "");
        var _wing_wm   = variable_struct_get(_wing, "wingman_id") ?? "";
        var _wing_ps   = _wing[$ "pilot_struct"];
        var _shared_s  = 0;
        if (is_struct(_atk_ps) && is_struct(_wing_ps)) {
            _shared_s = scr_pilot_get_shared_sorties(_atk_ps, _wing_ps);
        }
        var _linked_wm = ((_atk_pid != "" && _wing_wm == _atk_pid) || (_wing_pid != "" && _atk_wm == _wing_pid));
        var _bond_ok   = (_atk_bond >= 2 && _wing_bond >= 2) || (_shared_s >= 2) || (_linked_wm && (_shared_s >= 1 || _atk_bond >= 1 || _wing_bond >= 1));
        if (!_bond_ok) continue;

        if (!is_array(_wing.weapons) || array_length(_wing.weapons) == 0) continue;
        var _wing_ready_wpn = false;
        var _wtd = is_undefined(_target) ? -1 : calculate_distance(_wing.grid_c, _wing.grid_r, _target.grid_c, _target.grid_r);
        for (var _wwi = 0; _wwi < array_length(_wing.weapons); _wwi++) {
            var _ww = _wing.weapons[_wwi];
            if (!is_struct(_ww)) continue;
            if (!can_unit_use_weapon(_wing, _ww, -1, _target, false).ok) continue;
            if (is_undefined(_target) || _wtd <= 2 || (_wtd >= _ww.range_min && _wtd <= (_ww.range_max + max(0, _wing.elev - _target.elev)))) {
                _wing_ready_wpn = true;
                break;
            }
        }
        if (!_wing_ready_wpn) continue;
        return { eligible: true, partner: _wing, partner_idx: _ui, reason: "READY", sp_cost: _req_sp };
    }
    _fail.reason = "No adjacent ready bonded wingman (hex_dist==1, >=2 AP, Bond>=2 or >=2 sorties)";
    return _fail;
};

cycle_allied_unit = function() {
    var _start = selected_unit_idx;
    for (var i = 1; i <= array_length(units); i++) {
        var _idx = (_start + i) % array_length(units);
        var _u = units[_idx];
        if (_u.team == "ALLIED" && !_u.is_destroyed && !(_u[$ "braced"] ?? false) && (_u[$ "current_ap"] ?? 0) > 0) {
            select_unit(_idx);
            add_log("[UNIT SELECTED] Active control: " + _u.callsign);
            return;
        }
    }
    for (var i = 1; i <= array_length(units); i++) {
        var _idx = (_start + i) % array_length(units);
        var _u = units[_idx];
        if (_u.team == "ALLIED" && !_u.is_destroyed) {
            select_unit(_idx);
            return;
        }
    }
};

cycle_unit_facing = function(_u) {
    _u.facing = (_u.facing + 1) % 4;
    var _dir_names = ["SE (Front-Right)", "SW (Front-Left)", "NE (Back-Right)", "NW (Back-Left)"];
    add_log("[PERSPECTIVE ROTATE] " + _u.callsign + " facing -> " + _dir_names[_u.facing]);
};

// 12. Spawn Physical Projectile Across Screen & Platoon Synchronized Volleys
legacy_spawn_combat_projectile = function(_atk, _def, _wpn, _def_reaction = "COUNTER", _counter_wpn = undefined, _allow_counter = true) {
    try_trigger_cross_character_banter(_atk, _def, true);
    var _sx = iso_to_screen_x(_atk.grid_c, _atk.grid_r, _atk.elev, cam_x, cam_y, zoom);
    var _sy = iso_to_screen_y(_atk.grid_c, _atk.grid_r, _atk.elev, cam_x, cam_y, zoom) - (40 * zoom);
    var _tx = iso_to_screen_x(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom);
    var _ty = iso_to_screen_y(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom) - (40 * zoom);

    var _dist = calculate_distance(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
    var _hit_chance = calculate_hit_chance(_atk, _def, _dist, _wpn);
    var _atk_is_veh_l = (string_copy(string(variable_struct_get(_atk, "mech_type") ?? ""), 1, 4) == "veh_");
    var _def_is_veh_l = (string_copy(string(variable_struct_get(_def, "mech_type") ?? ""), 1, 4) == "veh_");
    if (!_atk_is_veh_l && _def_is_veh_l) {
        _hit_chance = clamp(_hit_chance + 15, 5, 99);
    }
    if ((_def[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
        _hit_chance = 0;
    } else if ((variable_struct_get(_def, "spirit_mirage") ?? false) || (variable_struct_get(_def, "spirit_flash") ?? false)) {
        _hit_chance = 0;
        _def.spirit_mirage = false;
        _def.spirit_flash = false;
    } else if ((variable_struct_get(_atk, "spirit_bullseye") ?? false) || (variable_struct_get(_atk, "spirit_strike") ?? false)) {
        _hit_chance = 100;
        _atk.spirit_bullseye = false;
        _atk.spirit_strike = false;
    } else if (_atk.is_aimed_shot) {
        _hit_chance = max(10, _hit_chance - 15);
    }

    var _cb = method({ atk: _atk, def: _def, wpn: _wpn, hit_pct: _hit_chance, react: _def_reaction, cnt_w: _counter_wpn, allow_cnt: _allow_counter, mgr: id }, function() {
        mgr.resolve_combat_impact(atk, def, wpn, hit_pct, -1, 1.0, false, react, cnt_w, allow_cnt);
    });

    // Lead mech main projectile (with impact callback)
    var _proj = create_projectile(_wpn.proj_type, _sx, _sy, 0, _tx, _ty, 0, _cb);
    array_push(projectiles, _proj);
    scr_audio_play_weapon(_wpn.short_name);

    // Gihren's Greed 3-Mech Platoon Synchronized Volley
    if (_atk.squad_type == "PLATOON_3") {
        if (_atk.squad_members_count >= 2) {
            var _p2 = create_projectile(_wpn.proj_type, _sx - 18 * zoom, _sy - 10 * zoom, 0, _tx - 8 * zoom, _ty - 6 * zoom, 0, undefined);
            array_push(projectiles, _p2);
        }
        if (_atk.squad_members_count >= 3) {
            var _p3 = create_projectile(_wpn.proj_type, _sx - 18 * zoom, _sy + 10 * zoom, 0, _tx + 8 * zoom, _ty + 6 * zoom, 0, undefined);
            array_push(projectiles, _p3);
        }
    }
};

spawn_twin_non_duel_projectiles = function(_atk, _wing, _def, _wpn, _wing_wpn, _hit_chance, _combined_raw, _sp_cost = 35) {
    if (is_struct(_atk) && ((variable_struct_get(_atk, "spirit_bullseye") ?? false) || (variable_struct_get(_atk, "spirit_strike") ?? false))) {
        _hit_chance = 100;
        _atk.spirit_bullseye = false;
        _atk.spirit_strike = false;
        add_log("[SPIRIT: STRIKE] " + _atk.callsign + " locked firing solution (100% HIT)!");
    }
    if (is_struct(_def) && ((_def[$ "ace_perfect_evade_turns"] ?? 0) > 0)) {
        _hit_chance = 0;
        add_log("[PERFECT DODGE] " + _def.callsign + " phased through incoming volley!");
    } else if (is_struct(_def) && ((variable_struct_get(_def, "spirit_mirage") ?? false) || (variable_struct_get(_def, "spirit_flash") ?? false))) {
        _hit_chance = 0;
        _def.spirit_mirage = false;
        _def.spirit_flash = false;
        add_log("[SPIRIT: FLASH] " + _def.callsign + " triggered afterimage evasion (AUTO-DODGE)!");
    }

    var _sx1 = iso_to_screen_x(_atk.grid_c, _atk.grid_r, _atk.elev, cam_x, cam_y, zoom);
    var _sy1 = iso_to_screen_y(_atk.grid_c, _atk.grid_r, _atk.elev, cam_x, cam_y, zoom) - (40 * zoom);
    var _sx2 = iso_to_screen_x(_wing.grid_c, _wing.grid_r, _wing.elev, cam_x, cam_y, zoom);
    var _sy2 = iso_to_screen_y(_wing.grid_c, _wing.grid_r, _wing.elev, cam_x, cam_y, zoom) - (40 * zoom);
    var _tx  = iso_to_screen_x(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom);
    var _ty  = iso_to_screen_y(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom) - (40 * zoom);

    _wing.facing = iso_get_facing(_wing.grid_c, _wing.grid_r, _def.grid_c, _def.grid_r);
    _wing.anim_state = variable_struct_get(_wing_wpn, "anim_state") ?? "fire_rifle";
    _wing.anim_timer = 28;
    _wing.recoil_x = (_wing.facing == 0 || _wing.facing == 2) ? -10 : 10;

    var _cb_twin = method({ atk: _atk, def: _def, wpn: _wpn, hit_pct: _hit_chance, comb_raw: _combined_raw, mgr: id }, function() {
        mgr.resolve_combat_impact(atk, def, wpn, hit_pct, comb_raw, 0.65, true, "COUNTER", undefined, true);
    });

    var _p1 = create_projectile(_wpn.proj_type, _sx1, _sy1, 0, _tx, _ty, 0, _cb_twin);
    var _p2 = create_projectile(_wing_wpn.proj_type, _sx2, _sy2, 0, _tx - 6 * zoom, _ty - 4 * zoom, 0, undefined);
    array_push(projectiles, _p1);
    array_push(projectiles, _p2);
    scr_audio_play_weapon(_wpn.short_name);
    scr_audio_play_weapon(_wing_wpn.short_name);
    add_log("[TWIN COMBO // MAP] " + _atk.callsign + " & " + _wing.callsign + " launched synchronized strike (-" + string(_sp_cost) + " SP, 1.65x DMG, 35% Armor Pierce)!");
};

// 13. Resolve Impact, Front Mission Modular Limb Damage & Platoon Attrition
resolve_combat_impact = function(_atk, _def, _wpn, _hit_chance, _raw_dmg_override = -1, _armor_mult = 1.0, _is_twin = false, _def_reaction = "COUNTER", _counter_wpn_override = undefined, _allow_counter = true) {
    if (!is_struct(_def) || (_def[$ "is_destroyed"] ?? false)) return;
    var _used_bullseye_r = false;
    if (is_struct(_atk) && ((variable_struct_get(_atk, "spirit_bullseye") ?? false) || (variable_struct_get(_atk, "spirit_strike") ?? false))) {
        _hit_chance = 100;
        _atk.spirit_bullseye = false;
        _atk.spirit_strike = false;
        _used_bullseye_r = true;
        add_log("[SPIRIT: STRIKE] " + _atk.callsign + " locked firing solution (100% HIT)!");
    }
    var _perfect_dodged = (is_struct(_def) && (_def[$ "ace_perfect_evade_turns"] ?? 0) > 0);
    if (!_perfect_dodged && is_struct(_def) && ((variable_struct_get(_def, "spirit_mirage") ?? false) || (variable_struct_get(_def, "spirit_flash") ?? false))) {
        _perfect_dodged = true;
        _def.spirit_mirage = false;
        _def.spirit_flash = false;
        add_log("[SPIRIT: FLASH] " + _def.callsign + " triggered afterimage evasion (AUTO-DODGE)!");
    }
    if (_perfect_dodged) _hit_chance = 0;
    else if (_def_reaction == "EVADE" && !_used_bullseye_r) {
        _hit_chance = clamp(floor(_hit_chance * 0.50), 5, 95);
    }
    var _roll = irandom_range(1, 100);
    var _hit = (!_perfect_dodged) && (_used_bullseye_r || (_roll <= _hit_chance));

    var _def_sx = iso_to_screen_x(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom);
    var _def_sy = iso_to_screen_y(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom) - (40 * zoom);

    if (_hit) {
        var _atk_aura = get_unit_ace_aura_mods(_atk);
        var _def_aura = get_unit_ace_aura_mods(_def);
        screen_shake = max(screen_shake, 7.0);
        _def.recoil_shake = 8.0;
        _def.anim_state = "hit";
        _def.anim_timer = 25;

        // Single Unified HP Bar (Gihren's Greed / SRW style): all hits damage the unit's main hull
        var _hit_part = "torso";

        var _limb = _def.components[$ _hit_part];

        // Platoon Volley Scaling: 100% at 3/3 grunts, 75% at 2/3, 50% at 1/3
        var _squad_mult = 1.0;
        if (_atk.squad_type == "PLATOON_3") {
            _squad_mult = (_atk.squad_members_count == 3) ? 1.0 : ((_atk.squad_members_count == 2) ? 0.75 : 0.50);
        }
        var _raw_dmg = (_raw_dmg_override >= 0) ? _raw_dmg_override : floor((_wpn.damage + irandom_range(-15, 20)) * _squad_mult);

        // Directional Facing Damage Multipliers (Goal F: Flanking & Rear Ambush)
        var _inc_dir = iso_get_facing(_def.grid_c, _def.grid_r, _atk.grid_c, _atk.grid_r);
        var _is_rear = (_inc_dir == (_def.facing + 2) % 4);
        var _is_flank = (_inc_dir == (_def.facing + 1) % 4 || _inc_dir == (_def.facing + 3) % 4);
        if (_is_rear) {
            _raw_dmg = floor(_raw_dmg * 1.40);
            add_log("[REAR CORE HIT +40%]");
        } else if (_is_flank) {
            _raw_dmg = floor(_raw_dmg * 1.20);
            add_log("[FLANKING ANGLE +20%]");
        }

        // High Ground Elevation Velocity Bonus (Goal F)
        var _elev_diff = _atk.elev - _def.elev;
        if (_elev_diff > 0) {
            _raw_dmg = floor(_raw_dmg * (1.0 + (_elev_diff * 0.15)));
            add_log("[HIGH GROUND +" + string(_elev_diff * 15) + "% VELOCITY]");
        } else if (_elev_diff < 0) {
            _raw_dmg = floor(_raw_dmg * 0.85);
            add_log("[UPHILL -15% KINETIC]");
        }

        // Researched Weapon Multipliers (Allied Attacker)
    if (_atk.team == "ALLIED") {
        if (_wpn.proj_type == "KINETIC" || _wpn.proj_type == "ROTARY_VULCAN") {
            _raw_dmg = floor(_raw_dmg * (1.0 + scr_research_get_bonus("kinetic_dmg")));
        } else if (_wpn.proj_type == "BEAM" || _wpn.proj_type == "ENERGY") {
            _raw_dmg = floor(_raw_dmg * (1.0 + scr_research_get_bonus("beam_dmg")));
        } else if (_wpn.proj_type == "MISSILE") {
            _raw_dmg = floor(_raw_dmg * (1.0 + scr_research_get_bonus("missile_dmg")));
        } else if (_wpn.proj_type == "MELEE") {
            _raw_dmg = floor(_raw_dmg * (1.0 + scr_research_get_bonus("melee_pen")));
        }
    }
    var _r_wtype = string_upper(string(_wpn[$ "type"] ?? (_wpn[$ "dmg_type"] ?? "BALLISTIC")));
    var _r_ptype = string_upper(string(_wpn[$ "proj_type"] ?? ""));
    var _r_is_beam = (_r_wtype == "ENERGY" || _r_wtype == "BEAM" || _r_wtype == "PLASMA" || string_pos("BEAM", _r_ptype) > 0 || string_pos("PLASMA", _r_ptype) > 0 || string_pos("TACHYON", _r_ptype) > 0);
    var _r_is_melee = (_r_wtype == "MELEE" || string_pos("MELEE", _r_wtype) > 0 || _r_ptype == "MELEE");
    var _r_is_ballistic = (_r_wtype == "BALLISTIC" || _r_wtype == "KINETIC" || _r_wtype == "ORDNANCE" || _r_ptype == "KINETIC_CANNON" || _r_ptype == "ROTARY_VULCAN" || _r_ptype == "MICRO_MISSILE" || _r_ptype == "MISSILE" || _r_ptype == "RAILGUN_SLUG");

    if (_r_is_beam && (grid_terrain[_atk.grid_c][_atk.grid_r] == 3 || grid_terrain[_def.grid_c][_def.grid_r] == 3)) {
        _raw_dmg = floor(_raw_dmg * 0.75);
    }
    var _r_atk_alloy = variable_struct_exists(_atk, "alloy_id") ? _atk.alloy_id : "";
    if ((_r_atk_alloy == "alloy_hyperion_matrix" || _r_atk_alloy == "alloy_tachyon_superalloy") && _r_is_beam) {
        _raw_dmg = floor(_raw_dmg * 1.15);
    } else if ((_r_atk_alloy == "alloy_depleted_actinide" || _r_atk_alloy == "alloy_solar_crimson") && (_r_is_ballistic || _r_is_melee)) {
        _raw_dmg = floor(_raw_dmg * 1.15);
    }
    var _r_mun_id = variable_struct_exists(_atk, "munition_id") ? _atk.munition_id : "STD";
    if (_r_mun_id != "STD") {
        var _r_mun = scr_loadout_get_def(scr_loadout_get_munitions(), _r_mun_id);
        _raw_dmg = floor(_raw_dmg * _r_mun.dmg_mult);
    }
    _raw_dmg = floor(_raw_dmg * (1.0 + (_atk[$ "wpn_dmg_bonus"] ?? 0) + (_r_is_beam ? (_atk[$ "beam_dmg_bonus"] ?? 0) : 0)));
    if (variable_struct_exists(_atk, "skill_dmg_buff") && _atk.skill_dmg_buff > 0) {
        _raw_dmg = floor(_raw_dmg * (1.0 + _atk.skill_dmg_buff));
    }
    if (variable_struct_get(_atk, "spirit_valor") ?? false) {
        _raw_dmg = floor(_raw_dmg * 2.0);
        _atk.spirit_valor = false;
        add_log("[SPIRIT: VALOR] " + _atk.callsign + " unleashed 2.0x Full-Power Strike!");
    }
    var _will_dmg_mult_r = clamp((_atk[$ "will"] ?? 100) / 100.0, 0.75, 1.50);
    var _will_def_mult_r = clamp(100.0 / max(80.0, (_def[$ "will"] ?? 100)), 0.72, 1.15);
    _raw_dmg = floor(_raw_dmg * _will_dmg_mult_r * _will_def_mult_r);
    var _r_aura_dmg_pct = _atk_aura.dmg_pct + (_r_is_beam ? _atk_aura.beam_dmg_pct : 0) + (_r_is_melee ? _atk_aura.melee_dmg_pct : 0);
    var _r_dist = calculate_distance(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
    var _r_doc_aura = get_unit_doctrine_aura_mods(_atk);
    var _r_doc_dmg_pct = (_r_doc_aura.dmg_pct / 100.0);
    if (_r_dist <= 2) _r_doc_dmg_pct += (_atk[$ "doc_cqb_dmg_pct"] ?? 0.0);
    if (_r_dist >= 4) _r_doc_dmg_pct += (_atk[$ "doc_sniper_t3_dmg_pct"] ?? 0.0);
    if (_elev_diff > 0) _r_doc_dmg_pct += (_atk[$ "doc_high_ground_dmg_pct"] ?? 0.0);
    if (_is_flank || _is_rear) _r_doc_dmg_pct += (_atk[$ "doc_flank_dmg_pct"] ?? 0.0);
    if ((_def[$ "ew_lock_stacks"] ?? 0) > 0) _r_doc_dmg_pct += (_atk[$ "doc_vs_ew_locked_dmg_pct"] ?? 0.0);
    var _r_def_heavy_or_br = (_def[$ "braced"] ?? false) || (_def[$ "is_objective_depot"] ?? false) || (_def[$ "is_boss"] ?? false) || ((_def[$ "mech_class"] ?? "") == "HEAVY");
    if (_r_def_heavy_or_br) _r_doc_dmg_pct += (_atk[$ "doc_vs_braced_heavy_dmg_pct"] ?? 0.0);
    _raw_dmg = floor(_raw_dmg * max(0.25, 1.0 + (_r_aura_dmg_pct / 100.0) + _r_doc_dmg_pct));
    if ((_atk[$ "ace_overdrive_turns"] ?? 0) > 0) {
        _raw_dmg = floor(_raw_dmg * (_atk[$ "ace_overdrive_dmg_mult"] ?? 1.0));
    }
    var _r_fr_fac = variable_struct_get(_atk, "former_rival_faction") ?? "";
    if ((variable_struct_get(_atk, "is_former_rival") ?? false) && _r_fr_fac != "") {
        var _r_dfac_n = scr_normalize_faction_key(variable_struct_get(_def, "faction_id") ?? "");
        if (_r_dfac_n == _r_fr_fac) {
            _raw_dmg = floor(_raw_dmg * 1.12);
        }
    }
    if (variable_instance_exists(id, "grid_hazards") && _def.grid_c >= 0 && _def.grid_c < grid_cols && _def.grid_r >= 0 && _def.grid_r < grid_rows) {
        if (grid_hazards[_def.grid_c][_def.grid_r] == 2) {
            _raw_dmg = floor(_raw_dmg * 0.80);
        }
    }
    var _r_atk_is_veh = (string_copy(string(variable_struct_get(_atk, "mech_type") ?? ""), 1, 4) == "veh_");
    var _r_def_is_veh = (string_copy(string(variable_struct_get(_def, "mech_type") ?? ""), 1, 4) == "veh_");
    var _r_is_ricochet = false;
    if (!_r_atk_is_veh && _r_def_is_veh) {
        _raw_dmg = floor(_raw_dmg * 1.85);
    } else if (_r_atk_is_veh && !_r_def_is_veh) {
        var _r_def_elite = (variable_struct_get(_def, "is_masterwork") ?? false) || (_def.components.torso.max >= 650);
        var _r_rico_b = variable_struct_get(_def, "ricochet_bonus") ?? 0;
        if ((_r_def_elite || _r_rico_b > 0) && irandom(99) < min(85, (_r_def_elite ? 55 : 0) + _r_rico_b)) {
            _r_is_ricochet = true;
            _raw_dmg = 0;
        } else {
            _raw_dmg = max(12, floor(_raw_dmg * 0.40));
        }
    } else if (!_r_def_is_veh && _r_is_ballistic) {
        var _r_rico_ms = variable_struct_get(_def, "ricochet_bonus") ?? 0;
        if (_r_rico_ms > 0 && irandom(99) < _r_rico_ms) {
            _r_is_ricochet = true;
            _raw_dmg = 0;
        }
    }
    if (_r_is_ricochet) {
        scr_audio_play_sfx(snd_impact_armor, 1.0, 0.08);
        _def.anim_state = "guard";
        _def.anim_timer = 22;
        var _r_atk_sx = is_struct(_atk) ? iso_to_screen_x(_atk.grid_c, _atk.grid_r, _atk.elev, cam_x, cam_y, zoom) : (_def_sx - 64);
        var _r_atk_sy = is_struct(_atk) ? (iso_to_screen_y(_atk.grid_c, _atk.grid_r, _atk.elev, cam_x, cam_y, zoom) - (40 * zoom)) : _def_sy;
        var _r_back_dir = point_direction(_def_sx, _def_sy, _r_atk_sx, _r_atk_sy);
        var _r_sign_up = (lengthdir_x(1, _r_back_dir) >= 0) ? 1 : -1;
        for (var _rfi = 0; _rfi < 3; _rfi++) {
            var _r_deg = irandom_range(35, 65);
            var _r_ang = (_r_sign_up < 0) ? (180 - _r_deg) : _r_deg;
            _r_dist = random_range(18, 42) * zoom;
            array_push(combat_fx, {
                sprite: spr_fx_spark,
                x: _def_sx + lengthdir_x(_r_dist, _r_ang),
                y: _def_sy + lengthdir_y(_r_dist, _r_ang),
                frame: 0.0,
                speed: 0.42,
                scale: (0.95 + _rfi * 0.15) * zoom
            });
            if (_rfi < 2) {
                var _r_tr_len = random_range(110, 175) * zoom;
                var _r_tr = create_projectile("TRACER", _def_sx, _def_sy, 8, _def_sx + lengthdir_x(_r_tr_len, _r_ang), _def_sy + lengthdir_y(_r_tr_len, _r_ang), 18, undefined);
                array_push(projectiles, _r_tr);
            }
        }
        add_floating_text(_def_sx, _def_sy - 30, "RICOCHET!", make_color_rgb(100, 240, 255));
        add_log("[ARMOR RICOCHET!] Fire deflected off " + _def.callsign + " armor (0 DMG)!");
        return;
    }
    var _r_form = variable_instance_exists(id, "active_squad_formation") ? active_squad_formation : "NONE";
    var _r_is_kin = (_r_wtype == "BALLISTIC" || _r_wtype == "KINETIC" || _r_wtype == "ORDNANCE" || _r_ptype == "KINETIC_CANNON" || _r_ptype == "ROTARY_VULCAN" || _r_ptype == "RAILGUN_SLUG");
    if (_atk.team == "ALLIED") {
        if (_r_form == "SPEARHEAD_WEDGE" && (variable_struct_get(_atk, "formation_role_idx") ?? 0) == 0) {
            _raw_dmg = floor(_raw_dmg * 1.12);
        } else if (_r_form == "SKIRMISH_ECW" && _r_is_kin) {
            _raw_dmg = floor(_raw_dmg * 0.92);
        }
    }
    var _def_shred_f_r = max(0.25, 1.0 - ((_def[$ "ace_armor_shred_pct"] ?? 0) / 100.0));
    var _def_aura_arm_f_r = max(0.25, 1.0 + (_def_aura.armor_pct / 100.0));
    var _r_arm_doc_mult = _atk[$ "doc_armor_ignore_mult"] ?? 1.0;
    var _eff_limb_armor = floor(_limb.armor * _armor_mult * _r_arm_doc_mult * _def_shred_f_r * _def_aura_arm_f_r);
    if (_is_twin) {
        add_floating_text(_def_sx, _def_sy - 54, "TWIN COMBO! 1.65x", make_color_rgb(255, 220, 75));
    }
    if (_atk.team == "HOSTILE" && _def.team == "ALLIED" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "blueprint_weakness_bonuses") && is_struct(obj_GameManager.blueprint_weakness_bonuses)) {
        var _wkb_id_r = variable_struct_get(_def, "blueprint_id") ?? "";
        if (_wkb_id_r != "" && variable_struct_exists(obj_GameManager.blueprint_weakness_bonuses, _wkb_id_r)) {
            _eff_limb_armor = floor(_eff_limb_armor * 0.80);
            _raw_dmg = floor(_raw_dmg * 1.15);
        }
    }
    var _mitigated_dmg = max(15, _raw_dmg - _eff_limb_armor);
    var _r_def_alloy = variable_struct_exists(_def, "alloy_id") ? _def.alloy_id : "";
    if ((_r_def_alloy == "alloy_chobham_reactive" || _r_def_alloy == "alloy_adamantine_carbide") && _r_is_ballistic) {
        _mitigated_dmg = max(10, floor(_mitigated_dmg * 0.80));
    } else if (_r_def_alloy == "alloy_vanguard_comp" || _r_def_alloy == "alloy_scrapper_slag") {
        _mitigated_dmg = max(10, _mitigated_dmg - 12);
    }
    if (variable_struct_exists(_def, "braced") && _def.braced) {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.50));
    }
    if (_def[$ "spirit_iron_wall"] ?? false) {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.50));
    }
    if (_def.team == "ALLIED" && _r_form == "AEGIS_PHALANX" && (variable_struct_get(_def, "power_output") ?? 12) >= 10) {
        var _r_adj_ally = false;
        for (var _rai = 0; _rai < array_length(units); _rai++) {
            var _rau = units[_rai];
            if (_rau != _def && _rau.team == "ALLIED" && !_rau.is_destroyed && calculate_distance(_rau.grid_c, _rau.grid_r, _def.grid_c, _def.grid_r) <= 1) {
                _r_adj_ally = true;
                break;
            }
        }
        if (_r_adj_ally) _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.88));
    }
    var _r_def_cover = grid_cover[_def.grid_c][_def.grid_r];
    if (_r_def_cover == 2) _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.70));
    else if (_r_def_cover == 1) _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.85));
    if (variable_instance_exists(id, "carrier_overwatch_turns") && carrier_overwatch_turns > 0 && _atk.team == "HOSTILE" && (_wpn.proj_type == "MICRO_MISSILE" || string_pos("MISSILE", string_upper(_wpn.proj_type)) > 0)) {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.55));
        scr_audio_play_sfx(snd_weapon_vulcan, 0.9, 0.08);
        add_log("[OVERWATCH CIWS] Hephaestus flak intercepted hostile missile volley (-45% DMG)!");
    }
    // Researched Shield / Barrier Multipliers (Allied Defender)
    if (_def.team == "ALLIED") {
        if (_wpn.proj_type == "BEAM" || _wpn.proj_type == "ENERGY") {
            _mitigated_dmg = floor(_mitigated_dmg * (1.0 - scr_research_get_bonus("beam_resist")));
        }
        _mitigated_dmg = floor(_mitigated_dmg * (1.0 - scr_research_get_bonus("barrier_absorb")));
        _mitigated_dmg = max(5, _mitigated_dmg);
    }
    if ((_def[$ "ace_bastion_turns"] ?? 0) > 0) {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * max(0.10, 1.0 - ((_def[$ "ace_bastion_dmg_red_pct"] ?? 0) / 100.0))));
    }
    _mitigated_dmg = max(5, floor(_mitigated_dmg * (_def[$ "doc_incoming_hull_dmg_mult"] ?? 1.0)));
    if (_def_reaction == "DEFEND") {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.50));
        _def.anim_state = "guard";
        _def.anim_timer = 24;
        add_log("[DEFEND REACTION] " + _def.callsign + " raised shield guard (0.50x incoming DMG)!");
    }
    var _r_od_crit = ((_atk[$ "ace_overdrive_turns"] ?? 0) > 0) ? (_atk[$ "ace_overdrive_crit_pct"] ?? 0) : 0;
    var _r_crit_c = 5 + (_atk[$ "crit_chance"] ?? 0) + _atk_aura.crit_pct + _r_od_crit;
    if (irandom(99) < _r_crit_c) {
        var _r_crit_mult = 1.5 + (_atk[$ "doc_crit_mult_bonus"] ?? 0.0);
        _mitigated_dmg = floor(_mitigated_dmg * _r_crit_mult);
    }
        scr_audio_play_impact("kinetic", (_mitigated_dmg > 50));

        // Destructible Cover Degradation (Pass L + Breacher T2 Cover Shatter)
        if (_wpn.proj_type == "KINETIC_CANNON" || _wpn.proj_type == "MICRO_MISSILE" || _wpn.proj_type == "RAILGUN_SLUG" || _wpn.proj_type == "MISSILE") {
            var _r_cov_dmg = _raw_dmg + (((_atk[$ "doc_vs_braced_heavy_dmg_pct"] ?? 0) > 0) ? 25 : 0);
            damage_tile_cover(_def.grid_c, _def.grid_r, _r_cov_dmg, false);
        }

        // Wingman Support Defense (Pass K + R2 Bond Synergy)
        if (_def.team == "ALLIED" && (_def.components.torso.cur - _mitigated_dmg <= floor(_def.components.torso.max * 0.20) || _def.components.torso.cur - _mitigated_dmg <= 0)) {
            var _guard_r = undefined;
            for (var _gir = 0; _gir < array_length(units); _gir++) {
                var _cgr = units[_gir];
                if (_cgr == _def || _cgr.team != "ALLIED" || _cgr.is_destroyed) continue;
                if (variable_struct_get(_cgr, "support_def_used") ?? false) continue;
                if (calculate_distance(_cgr.grid_c, _cgr.grid_r, _def.grid_c, _def.grid_r) > 1) continue;
                var _gb_r = variable_struct_get(_cgr, "bond_rank") ?? 0;
                var _gw_r = variable_struct_get(_cgr, "wingman_id") ?? "";
                var _dp_r = variable_struct_get(_def, "pilot_id") ?? (variable_struct_get(_def, "character_id") ?? "__none__");
                var _dw_r = variable_struct_get(_def, "wingman_id") ?? "";
                var _gp_r = variable_struct_get(_cgr, "pilot_id") ?? (variable_struct_get(_cgr, "character_id") ?? "__none2__");
                if (_gb_r >= 1 || (_gw_r != "" && _gw_r == _dp_r) || (_dw_r != "" && _dw_r == _gp_r)) {
                    _guard_r = _cgr;
                    break;
                }
            }
            if (!is_undefined(_guard_r)) {
                _guard_r.support_def_used = true;
                var _hr_r = ((variable_struct_get(_guard_r, "alloy_trait") ?? "") == "KINETIC_RICOCHET") || ((variable_struct_get(_guard_r, "ricochet_bonus") ?? 0) > 0);
                _mitigated_dmg = max(5, floor(_mitigated_dmg * (_hr_r ? 0.50 : 0.65)));
                if (is_struct(_def[$ "pilot_struct"]) && is_struct(_guard_r[$ "pilot_struct"])) {
                    var _wb_r = scr_pilot_get_wingman_bond_tier(_def.pilot_struct, _guard_r.pilot_struct);
                    if (_wb_r.guard_dmg_red_pct > 0) {
                        _mitigated_dmg = max(5, floor(_mitigated_dmg * max(0.35, 1.0 - _wb_r.guard_dmg_red_pct)));
                    }
                    scr_pilot_record_wingman_bond_action(_def.pilot_struct, _guard_r.pilot_struct, "SUPPORT_DEFENSE");
                }
                _guard_r.will = min(variable_struct_get(_guard_r, "max_will") ?? 150, (variable_struct_get(_guard_r, "will") ?? 100) + 8);
                _def.will = min(variable_struct_get(_def, "max_will") ?? 150, (variable_struct_get(_def, "will") ?? 100) + 8);
                trigger_srw_cutin(_guard_r, "WINGMAN // SUPPORT GUARD", "I've got your six - putting my shields in the firing lane!", false);
                support_guard_vfx = { active: true, timer: 45, max_timer: 45, gc: _guard_r.grid_c, gr: _guard_r.grid_r, tc: _def.grid_c, tr: _def.grid_r };
                add_log("[WINGMAN // SUPPORT GUARD] " + _guard_r.callsign + " intercepted lethal fire for " + _def.callsign + "!");
                _def = _guard_r;
                if ((_def[$ "ace_bastion_turns"] ?? 0) > 0) {
                    _mitigated_dmg = max(5, floor(_mitigated_dmg * max(0.10, 1.0 - ((_def[$ "ace_bastion_dmg_red_pct"] ?? 0) / 100.0))));
                }
                _limb = _def.components[$ _hit_part];
                _def_sx = iso_to_screen_x(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom);
                _def_sy = iso_to_screen_y(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom) - (40 * zoom);
            }
        }

        // Phase Barrier Absorption (Goal G)
        if (variable_struct_exists(_def, "barrier_cur") && _def.barrier_cur > 0) {
            var _abs = min(_mitigated_dmg, _def.barrier_cur);
            _def.barrier_cur -= _abs;
            _mitigated_dmg -= _abs;
            add_log("[PHASE BARRIER ABSORBED] Phase Barrier absorbed " + string(_abs) + " damage! (" + string(_def.barrier_cur) + " remaining)");
            if (_def.barrier_cur <= 0) {
                add_log("[BARRIER SHATTERED] Phase Barrier Emitter overloaded!");
            }
        }
        // Tutorial Power-Fantasy Survival Floor (A-082 / A-121): ALLIED units cannot be shot down during is_prologue or is_boarding_defense
        if (_def.team == "ALLIED" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context) && ((variable_struct_get(obj_GameManager.active_combat_context, "is_prologue") == true) || (variable_struct_get(obj_GameManager.active_combat_context, "is_boarding_defense") == true))) {
            var _pro_floor = max(1, floor(_def.components.torso.max * 0.25));
            if (_def.components.torso.cur - _mitigated_dmg < _pro_floor) {
                _mitigated_dmg = max(0, _def.components.torso.cur - _pro_floor);
            }
        }

        _limb.cur = max(0, _limb.cur - _mitigated_dmg);
        try_apply_breacher_endure(_def, _hit_part, _limb);
        if (is_struct(_atk)) apply_srw_will_gain(_atk, 2, "HIT");

        array_push(combat_fx, {
            sprite: spr_fx_explosion,
            x: _def_sx,
            y: _def_sy,
            frame: 0.0,
            speed: 0.25,
            scale: 1.2 * zoom
        });

        add_floating_text(_def_sx, _def_sy - 30, "-" + string(_mitigated_dmg) + " " + string_upper(_limb.name) + "!", c_yellow);
        add_log("[HIT] " + _atk.callsign + " struck " + _def.callsign + " " + _limb.name + " for " + string(_mitigated_dmg) + " damage!");

        // Tactical Radio Duel Bark (Doc 52 / Doc 53)
        if (irandom_range(1, 100) <= 35 && !(_atk[$ "pilot_is_player"] ?? false)) {
            var _atk_name = _atk.pilot_name + " [" + _atk.callsign + "]";
            var _atk_spr = resolve_unit_pilot_portrait(_atk.pilot_name, _atk);
            var _bark_col = (_atk.team == "ALLIED") ? make_color_rgb(100, 220, 255) : make_color_rgb(255, 100, 100);
            var _bark_txt = "Target locked! Kinetic impact confirmed!";
            if (_atk.team == "ALLIED") {
                var _ab = ["Target locked and hammered! Keep the pressure on!", "Kinetic penetration confirmed! Pushing through their line!", "Good hit! Their actuators are smoking!"];
                _bark_txt = _ab[irandom(array_length(_ab) - 1)];
            } else {
                var _eb = ["Contract target struck! Kinetic bill itemized.", "Organic telemetry fading. Clean kinetic delivery.", "That armor won't save you from our volley!"];
                _bark_txt = _eb[irandom(array_length(_eb) - 1)];
            }
            scr_vn_trigger_combat_intercom(_atk_name, _atk_spr, _bark_txt, 150, _bark_col, undefined, (_atk[$ "pilot_is_player"] ?? false));
        }

        // Platoon Squad Member Casualty Attrition
        if (_def.squad_type == "PLATOON_3") {
            var _hp_ratio = _def.components.torso.cur / _def.components.torso.max;
            if (_hp_ratio < 0.33 && _def.squad_members_count > 1) {
                _def.squad_members_count = 1;
                add_floating_text(_def_sx, _def_sy - 65, "WINGMAN DESTROYED! [1/3 REMAINING]", make_color_rgb(255, 120, 60));
                add_log("[SQUAD CASUALTY] " + _def.callsign + " Wingman 2 destroyed! Only squad leader operational.");
                array_push(combat_fx, { sprite: spr_fx_explosion, x: _def_sx - 22 * zoom, y: _def_sy, frame: 0.0, speed: 0.3, scale: 1.0 * zoom });
            } else if (_hp_ratio < 0.66 && _def.squad_members_count > 2) {
                _def.squad_members_count = 2;
                add_floating_text(_def_sx, _def_sy - 65, "WINGMAN CASUALTY! [2/3 REMAINING]", make_color_rgb(255, 160, 60));
                add_log("[SQUAD CASUALTY] " + _def.callsign + " Wingman 1 destroyed! 2/3 operational.");
                array_push(combat_fx, { sprite: spr_fx_explosion, x: _def_sx + 22 * zoom, y: _def_sy, frame: 0.0, speed: 0.3, scale: 1.0 * zoom });
            }
        }

        // Front Mission Component Destruction Debuffs
        if (_limb.cur <= 0 && (_limb.intact || (_hit_part == "torso" && !_def.is_destroyed))) {
            _limb.intact = false;
            add_floating_text(_def_sx, _def_sy - 55, "COMPONENT DESTROYED: " + string_upper(_limb.name), c_red);
            add_log("[CRITICAL BREACH] " + _def.callsign + " " + _limb.name + " HAS BEEN SEVERED!");

            if (_hit_part == "torso") {
                trigger_unit_destruction_fx(_def);
                if (is_struct(_atk)) {
                    apply_srw_will_gain(_atk, 5, "KILL");
                    _atk.kills = (_atk[$ "kills"] ?? 0) + 1;
                    for (var _awi_r = 0; _awi_r < array_length(units); _awi_r++) {
                        var _awu_r = units[_awi_r];
                        if (is_struct(_awu_r) && _awu_r != _atk && _awu_r.team == _atk.team && !(_awu_r[$ "is_destroyed"] ?? false)) {
                            apply_srw_will_gain(_awu_r, 1, "ALLY_KILL");
                        }
                    }
                }
                add_floating_text(_def_sx, _def_sy - 80, "REACTOR DETONATION // CHASSIS DESTROYED", c_red);
                add_log("[CATASTROPHIC KILL] " + _def.callsign + " REACTOR BREACH! Unit neutralized.");

                // Intercom Ejection Bark (Doc 53)
                var _def_name = _def.pilot_name + " [" + _def.callsign + "]";
                var _def_spr = resolve_unit_pilot_portrait(_def.pilot_name, _def);
                var _ej_bark = (_def.team == "HOSTILE") ? "Core containment breached! Ejecting flight recorder--!" : "Mayday! Reactor redline! Punching out!";
                if (!(_def[$ "pilot_is_player"] ?? false)) {
                    scr_vn_trigger_combat_intercom(_def_name, _def_spr, _ej_bark, 180, make_color_rgb(255, 60, 60), undefined, (_def[$ "pilot_is_player"] ?? false));
                }

                // Mobile Suit Global Attrition & Service Record Hook (docs/35)
                if (instance_exists(obj_BlueprintManager)) {
                    var _vic_chassis = _def[$ "chassis_id"] ?? (_def[$ "mech_type"] ?? "ironclad");
                    var _atk_chassis = _atk[$ "chassis_id"] ?? (_atk[$ "mech_type"] ?? "ironclad");
                    obj_BlueprintManager.record_suit_casualty(_vic_chassis, _atk_chassis);
                }

                // Living Pilot Kill XP & Merciful-First Permadeath / POW Capture Resolution
                if (is_struct(_atk) && variable_struct_exists(_atk, "pilot_struct") && is_struct(_atk.pilot_struct)) {
                    _atk.battle_kills = (variable_struct_get(_atk, "battle_kills") ?? 0) + 1;
                    var _atk_lbl = (_atk.team == "ALLIED") ? "PMC" : "Hostile";
                    var _xp_res = scr_pilot_award_xp(_atk.pilot_struct, 80, 1, _atk_lbl);
                    if (_xp_res.promoted) {
                        add_log("[RANK UP!] " + _atk.pilot_name + " promoted to " + string_upper(_xp_res.new_rank) + "!");
                    }
                }
                if (variable_struct_exists(_def, "pilot_struct") && is_struct(_def.pilot_struct)) {
                    var _ovk = max(0, -_limb.cur) / max(1, _limb.max);
                    var _k_id = (is_struct(_atk)) ? (variable_struct_get(_atk, "character_id") ?? "player") : "player";
                    var _ctx_sec = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) ? (variable_struct_get(obj_GameManager.active_combat_context, "sector_name") ?? "Combat Zone") : "Combat Zone";
                    var _dest_res = scr_pilot_resolve_destruction(_def.pilot_struct, (_def.team == "ALLIED"), _ovk, _k_id, _ctx_sec);
                    add_log("[PILOT FATE] " + _def.pilot_name + ": " + _dest_res.summary);
                } else if (instance_exists(obj_NemesisManager)) {
                    var _vic_id = _def[$ "character_id"] ?? _def[$ "pilot_name"] ?? _def.id;
                    var _atk_id = _atk[$ "character_id"] ?? _atk[$ "pilot_name"] ?? "player";
                    scr_nemesis_event_dispatch(_vic_id, _atk_id, "combat_kill");
                }
                if (state != COMBAT_STATE.ATTACK_EXECUTION) check_combat_resolution();
            } else if (_hit_part == "legs") {
                _def.suppression_move_pen = (_def[$ "suppression_move_pen"] ?? 0) + 2;
                _def.evasion = 0;
                add_log("[MOBILITY KILL] " + _def.callsign + " hydraulic bipedal limbs crippled! Evasion 0%, Move penalized.");
            } else if (_hit_part == "arm_left" || _hit_part == "arm_right") {
                _def.accuracy = max(20, _def.accuracy - 25);
                add_log("[DISARMED] " + _def.callsign + " " + _limb.name + " severed! Accuracy penalized -25%.");
            } else if (_hit_part == "head") {
                _def.accuracy = max(10, _def.accuracy - 40);
                add_log("[SENSORS BLINDED] " + _def.callsign + " head sensor array destroyed! Accuracy -40%.");
            }
        }
    } else {
        if (is_struct(_def)) apply_srw_will_gain(_def, 1, "EVADE");
        array_push(combat_fx, {
            sprite: spr_fx_spark,
            x: _def_sx + irandom_range(-20, 20),
            y: _def_sy + irandom_range(-20, 20),
            frame: 0.0,
            speed: 0.35,
            scale: 1.0 * zoom
        });
        add_floating_text(_def_sx, _def_sy - 25, _perfect_dodged ? "EVADED // MIRAGE" : "DEFLECTED // GLANCING", c_aqua);
        add_log(_perfect_dodged ? ("[PERFECT DODGE] " + _def.callsign + " phased through attack!") : ("[DEFLECTION] Attack glanced off " + _def.callsign + " armor!"));

        // Deflection / Glancing Intercom Bark (Doc 53)
        if (irandom_range(1, 100) <= 25 && !(_def[$ "pilot_is_player"] ?? false)) {
            var _def_name = _def.pilot_name + " [" + _def.callsign + "]";
            var _def_spr = resolve_unit_pilot_portrait(_def.pilot_name, _def);
            var _db = ["Armor deflection confirmed! Is that the best you can hit?", "Kinetic dispersion held! Returning fire!", "Glancing blow! Hull integrity intact!"];
            var _def_bark = _db[irandom(array_length(_db) - 1)];
            scr_vn_trigger_combat_intercom(_def_name, _def_spr, _def_bark, 140, make_color_rgb(120, 255, 200), undefined, (_def[$ "pilot_is_player"] ?? false));
        }
    }

    // Non-animated Counterattack Resolution (Animation OFF / Tactical Map Fire)
    if (_allow_counter && _def_reaction == "COUNTER" && is_struct(_def) && !(_def[$ "is_destroyed"] ?? false) && !(_def[$ "braced"] ?? false) && is_struct(_atk) && !(_atk[$ "is_destroyed"] ?? false)) {
        var _cnt_dist_r = calculate_distance(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
        var _cnt_w_r = undefined;
        if (is_struct(_counter_wpn_override) && can_unit_use_weapon(_def, _counter_wpn_override, _cnt_dist_r, _atk, true).ok) {
            _cnt_w_r = _counter_wpn_override;
        } else {
            var _cnt_opts_r = get_valid_counter_options(_atk, _def, _cnt_dist_r);
            if (array_length(_cnt_opts_r) > 0) _cnt_w_r = _cnt_opts_r[0];
        }
        if (is_struct(_cnt_w_r)) {
            consume_unit_weapon_resources(_def, _cnt_w_r, true);
            _def.facing = iso_get_facing(_def.grid_c, _def.grid_r, _atk.grid_c, _atk.grid_r);
            _def.anim_state = _cnt_w_r.anim_state;
            _def.anim_timer = 24;
            add_log("[COUNTER FIRE] " + _def.callsign + " returns fire with " + _cnt_w_r.short_name + "!");
            legacy_spawn_combat_projectile(_def, _atk, _cnt_w_r, "COUNTER", undefined, false);
        }
    }
};


// =========================================================================
// GOAL G: APEX CRISIS BOSS ENGINE & ORBITAL BOMBARDMENT
// =========================================================================
is_crisis_boss_battle = false;
crisis_defeated = false;

setup_apex_crisis_boss = function() {
    var _boss = {
        id: "apex_boss_ouroboros",
        callsign: "DEUS-MACHINA: OUROBOROS PRIME",
        pilot_name: "ARCHEOTECH SINGULARITY AI",
        squad_type: "SUPER_ACE",
        squad_members_count: 1,
        squad_max_count: 1,
        team: "HOSTILE",
        grid_c: 9,
        grid_r: 9,
        elev: 2,
        facing: 3,
        is_aircraft: false,
        move_type: "hover",
        space_adapted: true,
        move_range: 5,
        formation_slot: 0,
        max_ap: 8,
        current_ap: 8,
        accuracy: 95,
        evasion: 25,
        crit_chance: 15,
        braced: false,
        is_suppressed: false,
        out_of_supply: false,
        support_fire_used: false,
        support_def_used: false,
        ew_lock_stacks: 0,
        hits_taken_this_turn: 0,
        skill_acc_buff: 0,
        skill_dmg_buff: 0,
        skill_eva_buff: 0,
        skill_used: false,
        nemesis_target_id: "",
        will: 100,
        max_will: 150,
        sp_cur: 55,
        sp_max: 55,
        spirit_bullseye: false,
        spirit_mirage: false,
        spirit_valor: false,
        spirit_discount: 0,
        targeted_limb: "body",
        is_aimed_shot: false,
        is_pilot_ace: false,
        is_custom_ace: false,
        is_former_rival: false,
        pilot_id: "",
        character_id: "",
        wingman_id: "",
        bond_rank: 0,
        power_output: 12,
        kills: 0,
        alloy_trait: "ARCHEOTECH",
        ace_skill_used: false,
        ace_perfect_evade_turns: 0,
        ace_double_turn_ready: false,
        ace_character_id: "",
        ace_livery_color: c_white,
        ace_bastion_turns: 0,
        ace_bastion_dmg_red_pct: 0,
        ace_bastion_counter_mult: 1.0,
        ace_perfect_evade_counter_mult: 1.0,
        ace_overdrive_turns: 0,
        ace_overdrive_dmg_mult: 1.0,
        ace_overdrive_crit_pct: 0,
        ace_overdrive_evasion_pct: 0,
        ace_armor_shred_pct: 0,
        ace_salvage_bonus_pct: 0,
        is_boss: true,
        is_apex_boss: true,
        is_destroyed: false,
        mech_type: "chronos",
        sprite_asset: spr_ms_chronos_idle,
        visual_x: iso_to_screen_x(9, 9, 2, cam_x, cam_y, zoom),
        visual_y: iso_to_screen_y(9, 9, 2, cam_x, cam_y, zoom),
        recoil_x: 0,
        recoil_y: 0,
        recoil_shake: 0,
        anim_state: "idle",
        anim_frame: 0.0,
        anim_speed: 0.18,
        anim_timer: 0,
        image_blend: make_color_rgb(255, 85, 115),
        current_heat: 0,
        max_heat: 100,
        heat_dissipation: 25,
        barrier_cur: 800,
        barrier_max: 800,
        barrier_regen: 150,
        components: {
            torso:    { name: "Archeotech Singularity Core", cur: 2500, max: 2500, armor: 65, intact: true },
            head:     { name: "Quantum Cognition Array",     cur: 800,  max: 800,  armor: 45, intact: true },
            arm_left: { name: "Twin Particle Lance",         cur: 1200, max: 1200, armor: 55, intact: true },
            arm_right:{ name: "Super-Heavy Plasma Annihilator", cur: 1200, max: 1200, armor: 55, intact: true },
            legs:     { name: "Hover-Graviton Skirt Array",  cur: 1500, max: 1500, armor: 50, intact: true },
            backpack: { name: "Phase Barrier Emitter",       cur: 1000, max: 1000, armor: 40, intact: true }
        },
        weapons: [
            { name: "Super-Heavy Plasma Annihilator", short_name: "PLASMA", damage: 320, ap_cost: 3, heat_cost: 20, range_min: 1, range_max: 6, proj_type: "TACHYON_BEAM", anim_state: "fire" },
            { name: "Quantum Disruption Pulse", short_name: "Q-PULSE", damage: 180, ap_cost: 2, heat_cost: 15, range_min: 1, range_max: 4, proj_type: "BEAM_PULSE", anim_state: "fire" },
            { name: "Nanite Swarm Micro-Missiles", short_name: "NANITES", damage: 220, ap_cost: 3, heat_cost: 10, range_min: 2, range_max: 7, proj_type: "MICRO_MISSILE", anim_state: "fire" }
        ],
        damaged_parts: { head: false, torso: false, arm_left: false, arm_right: false, legs: false, backpack: false }
    };
    ensure_srw_unit_fields(_boss);
    var _replaced_boss = false;
    for (var _bi_ax = 0; _bi_ax < array_length(units); _bi_ax++) {
        if (is_struct(units[_bi_ax]) && units[_bi_ax].team == "HOSTILE") {
            units[_bi_ax] = _boss;
            _replaced_boss = true;
            break;
        }
    }
    if (!_replaced_boss) {
        array_push(units, _boss);
    }
    add_log("[CRISIS INVASION] ANOMALOUS DREADNOUGHT SIGNATURE: " + _boss.callsign + " deployed!");
};

call_flagship_orbital_strike = function(_target_c, _target_r) {
    if (!orbital_support_in_range) {
        scr_audio_play_ui("cancel");
        add_log("[ORBITAL OFFLINE] Fly USN-X Hephaestus within 1 hop of this sector on the War Map for Orbital Fire Support!");
        return false;
    }
    if (orbital_charges_left <= 0) {
        scr_audio_play_ui("cancel");
        add_log("[ORBITAL DEPLETED] USN-X Hephaestus Mass-Driver capacitors recharging until next sortie!");
        return false;
    }
    orbital_charges_left--;
    var _wt_lvl = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.flagship, "upgrades")) ? (obj_GameManager.flagship.upgrades.weapons_tier ?? 1) : 1;
    var _strike_dmg = 220 + (_wt_lvl * 60);

    orbital_fx.active = true;
    orbital_fx.c = _target_c;
    orbital_fx.r = _target_r;
    orbital_fx.timer = orbital_fx.max_timer;

    add_log("[ORBITAL STRIKE] USN-X Hephaestus firing 600mm Mass-Driver Lance (" + string(_strike_dmg) + " AoE DMG) at (" + string(_target_c) + ", " + string(_target_r) + ")!");
    screen_shake = max(screen_shake, 26.0);
    scr_audio_duck_bgm(0.35, 55);
    scr_audio_play_sfx(snd_weapon_railgun, 1.0, 0.04);
    scr_audio_play_sfx(snd_explosion_large, 0.95, 0.06);

    // Trigger Flagship Bridge Cut-In Flash!
    srw_cutin.active = true;
    srw_cutin.is_dual = false;
    srw_cutin.timer = srw_cutin.max_timer;
    srw_cutin.pilot_name = "USN-X HEPHAESTUS // CIC";
    srw_cutin.callsign = "600MM MASS DRIVER";
    srw_cutin.perk_tag = "ORBITAL FIRE SUPPORT // LV." + string(_wt_lvl);
    srw_cutin.shout = "ORBITAL FIRING SOLUTION LOCKED - CLEARING THE GRID!";
    srw_cutin.char_ref = undefined;
    srw_cutin.partner_name = "";
    srw_cutin.partner_callsign = "";
    srw_cutin.partner_char_ref = undefined;
    srw_cutin.partner_shout = "";
    srw_cutin.is_allied = true;
    srw_cutin.accent_col = make_color_rgb(90, 235, 255);

    var _tgx_s = iso_to_screen_x(_target_c, _target_r, grid_elev[_target_c][_target_r], cam_x, cam_y, zoom);
    var _tgy_s = iso_to_screen_y(_target_c, _target_r, grid_elev[_target_c][_target_r], cam_x, cam_y, zoom);
    var _orb_off = [
        { dx: 0, dy: -8, f: 0.0, sc: 1.75 },
        { dx: -22, dy: -16, f: -1.3, sc: 1.45 },
        { dx: 20, dy: 6, f: -2.6, sc: 1.55 }
    ];
    for (var _oi = 0; _oi < array_length(_orb_off); _oi++) {
        var _oo = _orb_off[_oi];
        array_push(combat_fx, {
            sprite: spr_fx_explosion,
            x: _tgx_s + (_oo.dx * zoom),
            y: _tgy_s + (_oo.dy * zoom),
            frame: _oo.f,
            speed: 0.28,
            scale: _oo.sc * zoom
        });
    }

    var _hits_landed = 0;
    for (var u = 0; u < array_length(units); u++) {
        var _un = units[u];
        if (!_un.is_destroyed && _un.team == "HOSTILE" && calculate_distance(_un.grid_c, _un.grid_r, _target_c, _target_r) <= 1) {
            _hits_landed++;
            var _ux_s = iso_to_screen_x(_un.grid_c, _un.grid_r, _un.elev, cam_x, cam_y, zoom);
            var _uy_s = iso_to_screen_y(_un.grid_c, _un.grid_r, _un.elev, cam_x, cam_y, zoom);
            array_push(combat_fx, {
                sprite: spr_fx_explosion,
                x: _ux_s,
                y: _uy_s - (10 * zoom),
                frame: 0.0,
                speed: 0.30,
                scale: 1.45 * zoom
            });
            if (variable_struct_exists(_un, "barrier_cur") && _un.barrier_cur > 0) {
                _un.barrier_cur = 0;
                add_log("[BARRIER SHATTERED] " + _un.callsign + "'s Phase Barrier overloaded by orbital bombardment!");
            }
            if (variable_struct_exists(_un, "components") && variable_struct_exists(_un.components, "torso")) {
                _un.components.torso.cur = max(0, _un.components.torso.cur - _strike_dmg);
                if (variable_struct_exists(_un, "hp")) _un.hp = _un.components.torso.cur;
                add_floating_text(_ux_s, _uy_s - 48, "ORBITAL -" + string(_strike_dmg) + "!", make_color_rgb(90, 240, 255));
                if (_un.components.torso.cur <= 0) {
                    trigger_unit_destruction_fx(_un);
                    if (_un.id == "apex_boss_ouroboros" || _un.id == "BOSS_OUROBOROS" || (_un[$ "is_apex_boss"] ?? false)) {
                        crisis_defeated = true;
                        if (instance_exists(obj_GameManager)) obj_GameManager.crisis_defeated = true;
                    }
                    add_log("[ORBITAL KILL] " + _un.callsign + " vaporized by USN-X Hephaestus Mass-Driver!");
                    add_floating_text(_ux_s, _uy_s - 66, "VAPORIZED!", make_color_rgb(255, 215, 65));
                }
            }
            damage_tile_cover(_un.grid_c, _un.grid_r, _strike_dmg, true);
        }
    }
    damage_tile_cover(_target_c, _target_r, _strike_dmg, true);
    if (_hits_landed == 0) {
        add_floating_text(_tgx_s, _tgy_s - 44, "ORBITAL IMPACT!", make_color_rgb(90, 240, 255));
    }
    check_combat_resolution();
    return true;
};

// Check if crisis boss battle is active
if (instance_exists(obj_GameManager) && ((variable_instance_exists(obj_GameManager, "active_crisis_boss_sortie") && obj_GameManager.active_crisis_boss_sortie) || (variable_instance_exists(obj_GameManager, "launch_crisis_boss_sortie") && obj_GameManager.launch_crisis_boss_sortie))) {
    is_crisis_boss_battle = true;
    if (variable_instance_exists(obj_GameManager, "active_crisis_boss_sortie")) obj_GameManager.active_crisis_boss_sortie = false;
    if (variable_instance_exists(obj_GameManager, "launch_crisis_boss_sortie")) obj_GameManager.launch_crisis_boss_sortie = false;
    setup_apex_crisis_boss();
} else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context) && (variable_struct_get(obj_GameManager.active_combat_context, "endless_mode") ?? "") == "VOID_ANOMALY") {
    var _v_phase = variable_struct_get(obj_GameManager.active_combat_context, "boss_phase") ?? 1;
    setup_apex_crisis_boss();
    var _v_boss = undefined;
    for (var _vbi = 0; _vbi < array_length(units); _vbi++) {
        if (is_struct(units[_vbi]) && (units[_vbi].id == "apex_boss_ouroboros" || (units[_vbi][$ "is_apex_boss"] ?? false))) {
            _v_boss = units[_vbi];
            break;
        }
    }
    if (!is_undefined(_v_boss)) {
        _v_boss.callsign = "VOID ANOMALY: OUROBOROS REMNANT P" + string(_v_phase);
        _v_boss.components.torso.max = floor(2500 * (0.85 + 0.25 * _v_phase));
        _v_boss.components.torso.cur = _v_boss.components.torso.max;
        _v_boss.barrier_max = 600 + (_v_phase * 200);
        _v_boss.barrier_cur = _v_boss.barrier_max;
    }
}

// =========================================================================
// GIHREN'S GREED + FRONT MISSION BATTLEGROUP STACK & COMMAND BUS STATE
// =========================================================================
stack_drawer_open = false; // Start collapsed for maximum clean tactical map visibility (click tab on right edge to expand)
stack_drawer_w = clamp(floor(display_get_gui_width() * 0.24), 260, 310);
stack_drawer_x = display_get_gui_width() - 8;
stack_drawer_target_x = stack_drawer_x;

split_mode_active = false;
split_selected_units = {};
reorg_mode_active = false;

find_free_hull_hex = function(_pref_c, _pref_r) {
    var _pc = clamp(_pref_c, 0, grid_cols - 1);
    var _pr = clamp(_pref_r, 0, grid_rows - 1);
    var _best_c = _pc;
    var _best_r = _pr;
    var _best_d = 999999;
    for (var _fc = 0; _fc < grid_cols; _fc++) {
        for (var _fr = 0; _fr < grid_rows; _fr++) {
            if (grid_terrain[_fc][_fr] == 4) continue;
            var _occ = false;
            for (var _fu = 0; _fu < array_length(units); _fu++) {
                var _fchk = units[_fu];
                if (is_struct(_fchk) && !(_fchk[$ "is_destroyed"] ?? false) && _fchk.grid_c == _fc && _fchk.grid_r == _fr) {
                    _occ = true;
                    break;
                }
            }
            if (_occ) continue;
            var _fd = iso_distance(_pc, _pr, _fc, _fr);
            if (_fd < _best_d) {
                _best_d = _fd;
                _best_c = _fc;
                _best_r = _fr;
            }
        }
    }
    if (_best_d >= 999999) {
        for (var _fc2 = 0; _fc2 < grid_cols; _fc2++) {
            for (var _fr2 = 0; _fr2 < grid_rows; _fr2++) {
                if (grid_terrain[_fc2][_fr2] == 4) continue;
                var _fd2 = iso_distance(_pc, _pr, _fc2, _fr2);
                if (_fd2 < _best_d) {
                    _best_d = _fd2;
                    _best_c = _fc2;
                    _best_r = _fr2;
                }
            }
        }
    }
    return { c: _best_c, r: _best_r };
};

spawn_flagship_siege_wave = function(_wave) {
    if (_wave == 1) {
        for (var _wi = array_length(units) - 1; _wi >= 0; _wi--) {
            if (units[_wi].team == "HOSTILE") {
                array_delete(units, _wi, 1);
            }
        }
    }

    var _raw_fac = string_lower(string(siege_attacker_faction));
    var _fkey = "faction_a";
    if (_raw_fac == "faction_b" || string_pos("colony", _raw_fac) > 0 || string_pos("outer", _raw_fac) > 0) _fkey = "faction_b";
    else if (_raw_fac == "faction_c" || string_pos("syndicate", _raw_fac) > 0) _fkey = "faction_c";
    else if (_raw_fac == "faction_d" || string_pos("zaibatsu", _raw_fac) > 0 || string_pos("kuroda", _raw_fac) > 0) _fkey = "faction_d";
    else if (_raw_fac == "faction_e" || string_pos("sidereal", _raw_fac) > 0) _fkey = "faction_e";
    else if (_raw_fac == "faction_f" || string_pos("mars", _raw_fac) > 0 || string_pos("martian", _raw_fac) > 0) _fkey = "faction_f";

    var _fac_norm = (_fkey == "faction_f") ? "faction_mars" : ((_fkey == "faction_e") ? "faction_e" : scr_normalize_faction_key(_fkey));
    var _livery = make_color_rgb(130, 185, 255);
    if (_fkey == "faction_b") _livery = make_color_rgb(120, 235, 195);
    else if (_fkey == "faction_c") _livery = make_color_rgb(245, 165, 85);
    else if (_fkey == "faction_d") _livery = make_color_rgb(195, 145, 255);
    else if (_fkey == "faction_e") _livery = make_color_rgb(180, 230, 255);
    else if (_fkey == "faction_f") _livery = make_color_rgb(255, 110, 95);

    var _era = 1;
    var _diff_prof = { enemy_hp_mult: 1.0, enemy_armor_mult: 1.0, enemy_dmg_mult: 1.0, enemy_acc_mod: 0, enemy_crit_add: 0 };
    if (instance_exists(obj_GameManager)) {
        _era = max(1, variable_instance_exists(obj_GameManager, "timeline_era") ? obj_GameManager.timeline_era : 1);
        if (variable_instance_exists(obj_GameManager, "get_difficulty_profile")) {
            _diff_prof = obj_GameManager.get_difficulty_profile();
        }
    }
    var _hp_m = ((_era <= 1) ? 0.85 : ((_era == 2) ? 1.15 : ((_era == 3) ? 1.35 : 1.60))) * _diff_prof.enemy_hp_mult;
    var _arm_m = ((_era <= 1) ? 0.90 : ((_era == 2) ? 1.15 : ((_era == 3) ? 1.30 : 1.50))) * _diff_prof.enemy_armor_mult;
    var _dmg_m = _diff_prof.enemy_dmg_mult;
    var _dmg_add = (_era <= 1) ? 0 : ((_era == 2) ? 10 : ((_era == 3) ? 22 : 35));
    var _acc_add = ((_era <= 1) ? 0 : ((_era == 2) ? 5 : ((_era == 3) ? 10 : 15))) + _diff_prof.enemy_acc_mod;

    var _make_siege_unit = function(_uid, _csign, _pname, _mtype, _spr, _mv_type, _sq_type, _pc, _pr, _hp_t, _hp_a, _hp_l, _arm, _ap, _acc, _eva, _wpns, _col, _is_ace, _is_boss, _fac_id = "faction_a") {
        var _hex = find_free_hull_hex(_pc, _pr);
        var _ux = iso_to_screen_x(_hex.c, _hex.r, grid_elev[_hex.c][_hex.r], cam_x, cam_y, zoom);
        var _uy = iso_to_screen_y(_hex.c, _hex.r, grid_elev[_hex.c][_hex.r], cam_x, cam_y, zoom);
        var _nu = {
            id: _uid,
            callsign: _csign,
            pilot_name: _pname,
            team: "HOSTILE",
            faction_id: _fac_id,
            mech_type: _mtype,
            chassis_id: _mtype,
            sprite_asset: _spr,
            squad_type: _sq_type,
            squad_members_count: 1,
            squad_max_count: 1,
            move_type: _mv_type,
            space_adapted: true,
            is_aircraft: false,
            grid_c: _hex.c,
            grid_r: _hex.r,
            elev: grid_elev[_hex.c][_hex.r],
            visual_x: _ux,
            visual_y: _uy,
            facing: 3,
            max_ap: _ap,
            current_ap: _ap,
            move_range: (_mv_type == "hover" || _mv_type == "aero") ? 5 : 4,
            current_heat: 0,
            max_heat: 100,
            heat_dissipation: 28,
            accuracy: clamp(_acc, 45, 97),
            evasion: clamp(_eva, 10, 80),
            crit_chance: 5,
            braced: false,
            is_aimed_shot: false,
            support_fire_used: false,
            support_def_used: false,
            ew_lock_stacks: 0,
            hits_taken_this_turn: 0,
            is_suppressed: false,
            out_of_supply: false,
            skill_acc_buff: 0,
            skill_dmg_buff: 0,
            skill_eva_buff: 0,
            skill_used: false,
            will: 100,
            max_will: 150,
            sp_max: 55,
            sp_cur: 55,
            spirit_bullseye: false,
            spirit_mirage: false,
            spirit_valor: false,
            spirit_discount: 0,
            formation_slot: 0,
            damaged_parts: { head: false, torso: false, arm_left: false, arm_right: false, legs: false, backpack: false },
            components: create_components(_hp_t, _hp_a, _hp_l, floor(_hp_t * 0.4), floor(_hp_t * 0.45), _arm),
            weapons: _wpns,
            anim_state: "idle",
            anim_timer: 0,
            anim_frame: 0.0,
            anim_speed: 0.16,
            recoil_x: 0,
            recoil_y: 0,
            recoil_shake: 0,
            image_blend: _col,
            is_destroyed: false,
            is_pilot_ace: _is_ace,
            is_boss: _is_boss,
            is_named_rival: false,
            rival_id: "",
            pilot_id: _uid,
            character_id: "",
            wingman_id: "",
            bond_rank: 0,
            power_output: 12,
            kills: 0,
            nemesis_target_id: "",
            ace_skill_used: false,
            ace_perfect_evade_turns: 0,
            ace_double_turn_ready: false,
            ace_character_id: "",
            ace_livery_color: c_white,
            ace_bastion_turns: 0,
            ace_bastion_dmg_red_pct: 0,
            ace_bastion_counter_mult: 1.0,
            ace_perfect_evade_counter_mult: 1.0,
            ace_overdrive_turns: 0,
            ace_overdrive_dmg_mult: 1.0,
            ace_overdrive_crit_pct: 0,
            ace_overdrive_evasion_pct: 0,
            ace_armor_shred_pct: 0,
            ace_salvage_bonus_pct: 0
        };
        init_unit_ace_fantasy(_nu);
        ensure_srw_unit_fields(_nu);
        array_push(units, _nu);
        return _nu;
    };

    if (_wave == 1) {
        var _w1_pool = [
            { mt: "veh_terran_skyhammer", spr: spr_veh_terran_skyhammer_idle, nm: "UH-44 Skyhammer Gunship" },
            { mt: "veh_terran_sabre",     spr: spr_veh_terran_sabre_idle,     nm: "A-14 Sabre Breacher" },
            { mt: "veh_terran_skyhammer", spr: spr_veh_terran_skyhammer_idle, nm: "UH-44 Torpedo Skiff" }
        ];
        if (_fkey == "faction_b") {
            _w1_pool = [
                { mt: "veh_colony_gunship", spr: spr_veh_colony_gunship_idle, nm: "V-88 Colony Gunship" },
                { mt: "veh_colony_dart",    spr: spr_veh_colony_dart_idle,    nm: "S-10 Dart Breacher" },
                { mt: "veh_colony_gunship", spr: spr_veh_colony_gunship_idle, nm: "V-88 Torpedo Skiff" }
            ];
        } else if (_fkey == "faction_c") {
            _w1_pool = [
                { mt: "veh_syndicate_chopper", spr: spr_veh_syndicate_chopper_idle, nm: "H-09 Buzzsaw Gunship" },
                { mt: "veh_syndicate_bomber",  spr: spr_veh_syndicate_bomber_idle,  nm: "Scrap Torpedo Bomber" },
                { mt: "veh_syndicate_chopper", spr: spr_veh_syndicate_chopper_idle, nm: "H-09 Boarding Skiff" }
            ];
        } else if (_fkey == "faction_d") {
            _w1_pool = [
                { mt: "veh_zaibatsu_rotor",     spr: spr_veh_zaibatsu_rotor_idle,     nm: "Zaibatsu Assault Rotor" },
                { mt: "veh_zaibatsu_drone_jet", spr: spr_veh_zaibatsu_drone_jet_idle, nm: "Zaibatsu Torpedo Drone" },
                { mt: "veh_zaibatsu_rotor",     spr: spr_veh_zaibatsu_rotor_idle,     nm: "Zaibatsu Breacher Skiff" }
            ];
        } else if (_fkey == "faction_e") {
            _w1_pool = [
                { mt: "ms_colony_sylph_01", spr: spr_ms_zephyr_idle, nm: "AOD-01 Sylph Skiff" },
                { mt: "ms_colony_sylph_01", spr: spr_ms_zephyr_idle, nm: "Sidereal Breacher Wing" },
                { mt: "ms_colony_sylph_01", spr: spr_ms_zephyr_idle, nm: "AOD-01 Torpedo Escort" }
            ];
        } else if (_fkey == "faction_f") {
            _w1_pool = [
                { mt: "ms_martian_seeker_01", spr: spr_ms_martian_seeker_idle, nm: "Martian Breaching Skiff" },
                { mt: "ms_martian_seeker_01", spr: spr_ms_martian_seeker_idle, nm: "Tharsis Torpedo Wing" },
                { mt: "ms_martian_seeker_01", spr: spr_ms_martian_seeker_idle, nm: "Ares Interceptor Skiff" }
            ];
        }
        var _w1_coords = [[13, 3], [14, 9], [13, 16]];
        for (var _i1 = 0; _i1 < 3; _i1++) {
            var _spec1 = _w1_pool[_i1];
            var _w1_wpns = [
                { name: "Breaching Torpedo Rack", short_name: "TORPEDO",    proj_type: "MICRO_MISSILE",  dmg_type: "ORDNANCE", type: "ORDNANCE", ap_cost: 3, heat_cost: 14, range_min: 2, range_max: 6, damage: max(20, floor((115 + _dmg_add) * _dmg_m)), anim_state: "fire_missiles", desc: "Anti-hull boarding torpedo salvo." },
                { name: "30mm Hull Autocannon",   short_name: "AUTOCANNON", proj_type: "KINETIC_CANNON", dmg_type: "KINETIC",  type: "KINETIC",  ap_cost: 2, heat_cost: 8,  range_min: 1, range_max: 4, damage: max(15, floor((85 + _dmg_add) * _dmg_m)),  anim_state: "fire_rifle",    desc: "Rapid armor-piercing autocannon." }
            ];
            _make_siege_unit(
                "SIEGE_W1_" + string(_i1 + 1),
                _spec1.nm + " #" + string(_i1 + 1),
                "Boarding Flight " + string(_i1 + 1),
                _spec1.mt, _spec1.spr, "hover", "SOLO",
                _w1_coords[_i1][0], _w1_coords[_i1][1],
                max(120, floor(290 * _hp_m)), max(90, floor(180 * _hp_m)), max(100, floor(200 * _hp_m)),
                max(6, floor(14 * _arm_m)),
                6, 72 + _acc_add, 36,
                _w1_wpns, _livery, false, false, _fac_norm
            );
        }
        add_log("[OPERATION FORGE BREACH // WAVE 1] Enemy breaching torpedoes & gunships inbound on exterior hull!");
    } else if (_wave == 2) {
        var _w2_mt = "centurion";
        var _w2_spr = spr_ms_centurion_idle;
        var _w2_nm = "TH-C02 Centurion Shock";
        if (_fkey == "faction_b") { _w2_mt = "aether"; _w2_spr = spr_ms_aether_idle; _w2_nm = "OC-A01 Aether Striker"; }
        else if (_fkey == "faction_c") { _w2_mt = "gorgon"; _w2_spr = spr_ms_gorgon_idle; _w2_nm = "RS-G04 Gorgon Breacher"; }
        else if (_fkey == "faction_d") { _w2_mt = "ronin"; _w2_spr = spr_ms_ronin_idle; _w2_nm = "ZX-R04 Ronin Marine"; }
        else if (_fkey == "faction_e") { _w2_mt = "oberon"; _w2_spr = spr_ms_oberon_idle; _w2_nm = "OC-O08 Skyhook Guard"; }
        else if (_fkey == "faction_f") { _w2_mt = "martian_seeker"; _w2_spr = spr_ms_martian_seeker_idle; _w2_nm = "MS-04 Tharsis Shock"; }

        var _w2_coords = [[13, 5], [14, 9], [13, 14]];
        for (var _i2 = 0; _i2 < 3; _i2++) {
            var _w2_wpns = [
                { name: "Shock Assault Rifle",  short_name: "ASSAULT RIFLE", proj_type: "KINETIC_CANNON", dmg_type: "KINETIC", type: "KINETIC", ap_cost: 3, heat_cost: 14, range_min: 1, range_max: 5, damage: max(20, floor((145 + _dmg_add) * _dmg_m)), anim_state: "fire_rifle", desc: "Heavy marine breaching rifle." },
                { name: "Thermal Plasma Blade", short_name: "PLASMA BLADE",  proj_type: "MELEE",          dmg_type: "MELEE",   type: "MELEE",   ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 1, damage: max(25, floor((175 + _dmg_add) * _dmg_m)), anim_state: "melee",      desc: "Close-quarters hull cutter." }
            ];
            _make_siege_unit(
                "SIEGE_W2_" + string(_i2 + 1),
                _w2_nm + " #" + string(_i2 + 1),
                "Shock Marine " + string(_i2 + 1),
                _w2_mt, _w2_spr, "biped", "SOLO",
                _w2_coords[_i2][0], _w2_coords[_i2][1],
                max(220, floor(520 * _hp_m)), max(140, floor(320 * _hp_m)), max(160, floor(360 * _hp_m)),
                max(12, floor(24 * _arm_m)),
                6, 80 + _acc_add, 44,
                _w2_wpns, _livery, false, false, _fac_norm
            );
        }
        scr_audio_play_sfx(snd_alarm_critical, 0.9, 0.05);
        add_log("[OPERATION FORGE BREACH // WAVE 2] Marine Shock Mobile Suits landed on dorsal deck!");
    } else if (_wave == 3) {
        var _rv_fac = (_fkey == "faction_f") ? "faction_mars" : _fkey;
        var _named_rv = (_fkey == "faction_e") ? undefined : scr_nemesis_get_named_rival_for_faction(_rv_fac);

        var _c_pname = "Col. Vance-Prime";
        var _c_csign = "TH-X04 Titan Prime";
        var _c_mt = "titan";
        var _c_spr = spr_ms_titan_proto;
        var _c_pid = "SIEGE_CHAMP_A";
        var _c_pstruct = undefined;
        var _c_rvid = "";
        var _c_is_rv = false;

        if (_fkey == "faction_b") { _c_pname = "Cmdr. Solis"; _c_csign = "OC-X04 Chronos Sovereign"; _c_mt = "chronos"; _c_spr = spr_ms_chronos_idle; _c_pid = "SIEGE_CHAMP_B"; }
        else if (_fkey == "faction_c") { _c_pname = "Warlord Reaver"; _c_csign = "RS-R09 Iron Reaver"; _c_mt = "iron_reaver"; _c_spr = spr_ms_iron_reaver_idle; _c_pid = "SIEGE_CHAMP_C"; }
        else if (_fkey == "faction_d") { _c_pname = "Lord Takahashi"; _c_csign = "Takahashi Custom"; _c_mt = "takahashi_custom"; _c_spr = spr_ms_takahashi_custom_idle; _c_pid = "SIEGE_CHAMP_D"; }
        else if (_fkey == "faction_e") { _c_pname = "Archon Strategos"; _c_csign = "Archon Vanguard Prime"; _c_mt = "chronos"; _c_spr = spr_ms_chronos_idle; _c_pid = "SIEGE_CHAMP_E"; }
        else if (_fkey == "faction_f") { _c_pname = "Consensus Node 0"; _c_csign = "Node 0-Prime"; _c_mt = "martian_seeker"; _c_spr = spr_ms_martian_seeker_idle; _c_pid = "SIEGE_CHAMP_F"; }

        if (!is_undefined(_named_rv)) {
            _c_pname = _named_rv.name;
            var _rv_tiers = (variable_struct_exists(_named_rv, "signature_chassis_tiers") && is_array(_named_rv.signature_chassis_tiers) && array_length(_named_rv.signature_chassis_tiers) > 0) ? _named_rv.signature_chassis_tiers : [_c_csign];
            var _rv_idx = clamp(variable_struct_get(_named_rv, "era_tier") ?? 0, 0, array_length(_rv_tiers) - 1);
            _c_csign = _rv_tiers[_rv_idx] + " [" + _named_rv.callsign + "]";
            _c_pid = _named_rv.pilot_id;
            _c_rvid = _named_rv.rival_id;
            _c_is_rv = true;
            if (instance_exists(obj_NemesisManager)) {
                _c_pstruct = obj_NemesisManager.get_character(_named_rv.pilot_id);
            }
        }

        var _w3_wpns = [
            { name: "Flagship Sieging Cannon", short_name: "HEAVY CANNON", proj_type: "RAILGUN_SLUG", dmg_type: "ENERGY", type: "ENERGY", ap_cost: 3, heat_cost: 18, range_min: 1, range_max: 7, damage: max(30, floor((215 + _dmg_add) * _dmg_m)), anim_state: "fire_beam", desc: "High-output siege lance." },
            { name: "Champion Plasma Saber",   short_name: "PLASMA SABER", proj_type: "MELEE",        dmg_type: "MELEE",  type: "MELEE",  ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 1, damage: max(35, floor((250 + _dmg_add) * _dmg_m)), anim_state: "melee",     desc: "Overcharged ace close-combat blade." }
        ];
        var _champ = _make_siege_unit(
            "SIEGE_W3_CHAMP",
            _c_csign, _c_pname, _c_mt, _c_spr, "hover", "SUPER_ACE",
            15, 9,
            max(400, floor(920 * _hp_m)), max(250, floor(540 * _hp_m)), max(280, floor(600 * _hp_m)),
            max(18, floor(34 * _arm_m)),
            8, 90 + _acc_add, 54,
            _w3_wpns, _livery, true, true, _fac_norm
        );
        _champ.pilot_id = _c_pid;
        _champ.character_id = _c_pid;
        _champ.is_named_rival = _c_is_rv;
        _champ.rival_id = _c_rvid;
        if (!is_undefined(_c_pstruct)) _champ.pilot_struct = _c_pstruct;
        init_unit_ace_fantasy(_champ);

        // Escort Guard for Wave 3 Champion
        var _esc_wpns = [
            { name: "Escort Heavy Rifle", short_name: "HEAVY RIFLE", proj_type: "KINETIC_CANNON", dmg_type: "KINETIC", type: "KINETIC", ap_cost: 3, heat_cost: 14, range_min: 1, range_max: 5, damage: max(20, floor((150 + _dmg_add) * _dmg_m)), anim_state: "fire_rifle", desc: "Champion wingman rifle." },
            { name: "Escort Beam Saber",  short_name: "BEAM SABER",  proj_type: "MELEE",          dmg_type: "MELEE",   type: "MELEE",   ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 1, damage: max(25, floor((170 + _dmg_add) * _dmg_m)), anim_state: "melee",      desc: "Defensive close-range saber." }
        ];
        _make_siege_unit(
            "SIEGE_W3_ESCORT",
            "Champion Escort", "Vanguard Wingman",
            (_fkey == "faction_b" || _fkey == "faction_e") ? "aether" : ((_fkey == "faction_d") ? "ronin" : ((_fkey == "faction_c") ? "gorgon" : ((_fkey == "faction_f") ? "martian_seeker" : "centurion"))),
            (_fkey == "faction_b" || _fkey == "faction_e") ? spr_ms_aether_idle : ((_fkey == "faction_d") ? spr_ms_ronin_idle : ((_fkey == "faction_c") ? spr_ms_gorgon_idle : ((_fkey == "faction_f") ? spr_ms_martian_seeker_idle : spr_ms_centurion_idle))),
            "biped", "SOLO",
            14, 10,
            max(220, floor(500 * _hp_m)), max(140, floor(300 * _hp_m)), max(160, floor(340 * _hp_m)),
            max(12, floor(22 * _arm_m)),
            6, 80 + _acc_add, 44,
            _esc_wpns, _livery, false, false, _fac_norm
        );

        scr_audio_play_sfx(snd_alarm_critical, 1.0, 0.04);
        trigger_srw_cutin(_champ, "OPERATION FORGE BREACH // WAVE 3", "NO QUARTER - SEIZE THE HEPHAESTUS CORE!", false);
        add_log("[OPERATION FORGE BREACH // WAVE 3] " + _champ.pilot_name + " (" + _champ.callsign + ") spearheading final boarding wave!");
    }
};

if (is_flagship_siege_battle) {
    // Ensure all ALLIED units sit on safe non-vacuum hull tiles
    for (var _au_i = 0; _au_i < array_length(units); _au_i++) {
        var _au_chk = units[_au_i];
        if (_au_chk.team == "ALLIED" && !_au_chk.is_destroyed) {
            if (grid_terrain[_au_chk.grid_c][_au_chk.grid_r] == 4) {
                var _safe_h = find_free_hull_hex(_au_chk.grid_c, _au_chk.grid_r);
                _au_chk.grid_c = _safe_h.c;
                _au_chk.grid_r = _safe_h.r;
            }
            _au_chk.elev = grid_elev[_au_chk.grid_c][_au_chk.grid_r];
            _au_chk.visual_x = iso_to_screen_x(_au_chk.grid_c, _au_chk.grid_r, _au_chk.elev, cam_x, cam_y, zoom);
            _au_chk.visual_y = iso_to_screen_y(_au_chk.grid_c, _au_chk.grid_r, _au_chk.elev, cam_x, cam_y, zoom);
        }
    }
    spawn_flagship_siege_wave(1);
    mission_objective_type = "ELIMINATE";
}

// Initialize formation_slot and damaged_parts on all units + Apply Cyber-Newtype Crisis Buffs
for (var u = 0; u < array_length(units); u++) {
    if (!variable_struct_exists(units[u], "formation_slot")) {
        units[u].formation_slot = u % 6;
    }
    if (!variable_struct_exists(units[u], "damaged_parts")) {
        units[u].damaged_parts = { head: false, torso: false, arm_left: false, arm_right: false, legs: false, backpack: false };
    }
    if (instance_exists(obj_GameManager)) {
        if (units[u].team == "ALLIED" && variable_instance_exists(obj_GameManager, "cyber_pilots_unlocked") && obj_GameManager.cyber_pilots_unlocked) {
            units[u].sensor_acc_bonus = (variable_struct_get(units[u], "sensor_acc_bonus") ?? 0) + 12;
            units[u].sp_max = (variable_struct_get(units[u], "sp_max") ?? 55) + 15;
            units[u].sp_cur = units[u].sp_max;
        } else if (units[u].team == "HOSTILE") {
            var _c_fac = (variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) ? (obj_GameManager.active_combat_context[$ "controlling_faction"] ?? "") : "";
            if (variable_instance_exists(obj_GameManager, "cyber_vanguard_active") && obj_GameManager.cyber_vanguard_active && _c_fac == "faction_a") {
                units[u].wpn_dmg_bonus = (variable_struct_get(units[u], "wpn_dmg_bonus") ?? 0.0) + 0.35;
                units[u].evade_bonus = (variable_struct_get(units[u], "evade_bonus") ?? 0) + 25;
                if (string_pos("[CYBORG]", units[u].callsign) == 0) units[u].callsign = "[CYBORG] " + units[u].callsign;
            }
            // Scraping the Barrel Conscription Penalty (-15% rookie pilot accuracy!)
            if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "war_demographics") && variable_struct_exists(obj_FactionManager.war_demographics, _c_fac)) {
                if (variable_struct_get(obj_FactionManager.war_demographics, _c_fac).conscription_lvl >= 3) {
                    units[u].sensor_acc_bonus = (variable_struct_get(units[u], "sensor_acc_bonus") ?? 0) - 15;
                }
            }
        }
    }
    if (!variable_struct_exists(units[u], "braced")) units[u].braced = false;
    if (!variable_struct_exists(units[u], "support_fire_used")) units[u].support_fire_used = false;
    if (!variable_struct_exists(units[u], "support_def_used")) units[u].support_def_used = false;
    if (!variable_struct_exists(units[u], "ew_lock_stacks")) units[u].ew_lock_stacks = 0;
    if (!variable_struct_exists(units[u], "hits_taken_this_turn")) units[u].hits_taken_this_turn = 0;
    if (!variable_struct_exists(units[u], "is_suppressed")) units[u].is_suppressed = false;
    if (!variable_struct_exists(units[u], "out_of_supply")) units[u].out_of_supply = false;
    if (!variable_struct_exists(units[u], "skill_acc_buff")) units[u].skill_acc_buff = 0;
    if (!variable_struct_exists(units[u], "skill_dmg_buff")) units[u].skill_dmg_buff = 0;
    if (!variable_struct_exists(units[u], "skill_eva_buff")) units[u].skill_eva_buff = 0;
    if (!variable_struct_exists(units[u], "skill_used")) units[u].skill_used = false;
    if (!variable_struct_exists(units[u], "will")) units[u].will = 100;
    if (!variable_struct_exists(units[u], "max_will")) units[u].max_will = 150;
    if (!variable_struct_exists(units[u], "sp_cur")) units[u].sp_cur = 55;
    if (!variable_struct_exists(units[u], "sp_max")) units[u].sp_max = 55;
    if (!variable_struct_exists(units[u], "spirit_bullseye")) units[u].spirit_bullseye = false;
    if (!variable_struct_exists(units[u], "spirit_mirage")) units[u].spirit_mirage = false;
    if (!variable_struct_exists(units[u], "spirit_valor")) units[u].spirit_valor = false;
    if (!variable_struct_exists(units[u], "spirit_discount")) units[u].spirit_discount = 0;
    if (!variable_struct_exists(units[u], "crit_chance")) units[u].crit_chance = 5;
    if (!variable_struct_exists(units[u], "kills")) units[u].kills = 0;
    init_unit_ace_fantasy(units[u]);
    ensure_srw_unit_fields(units[u]);
}

get_stack_at_tile = function(_c, _r, _team = undefined) {
    var _stack = [];
    for (var u = 0; u < array_length(units); u++) {
        var _chk = units[u];
        if (!_chk.is_destroyed && _chk.grid_c == _c && _chk.grid_r == _r) {
            if (is_undefined(_team) || _chk.team == _team) {
                array_push(_stack, _chk);
            }
        }
    }
    // Sort stack: Vanguard (0..2) first, Support (3..5) second
    for (var i = 1; i < array_length(_stack); i++) {
        var _key = _stack[i];
        var j = i - 1;
        while (j >= 0 && _stack[j].formation_slot > _key.formation_slot) {
            _stack[j + 1] = _stack[j];
            j--;
        }
        _stack[j + 1] = _key;
    }
    return _stack;
};

reorganize_stack = function(_c, _r, _team) {
    var _stack = get_stack_at_tile(_c, _r, _team);
    if (array_length(_stack) <= 1) {
        add_log("[FORMATION] Need at least 2 units in stack to reorganize rows.");
        scr_audio_play_ui("cancel");
        return;
    }
    for (var s = 0; s < array_length(_stack); s++) {
        var _u = _stack[s];
        if (_u.formation_slot < 3) {
            _u.formation_slot += 3;
        } else {
            _u.formation_slot -= 3;
        }
    }
    scr_audio_play_ui("confirm");
    add_log("[FORMATION REORG] Battlegroup at (" + string(_c) + ", " + string(_r) + ") swapped Vanguard & Support rows!");
};

get_stack_max_firepower = function(_atk_stack, _def_target, _dist, _pref_unit = undefined, _pref_wpn = undefined) {
    var _firing_plan = [];
    var _total_min_dmg = 0;
    var _total_max_dmg = 0;

    for (var u = 0; u < array_length(_atk_stack); u++) {
        var _au = _atk_stack[u];
        if ((_au[$ "braced"] ?? false) || (_au[$ "current_ap"] ?? 0) < 2 || _au.is_destroyed) continue;

        var _has_manual = (variable_struct_exists(_au, "manual_weapon_idx") && _au.manual_weapon_idx >= 0 && _au.manual_weapon_idx < array_length(_au.weapons));
        var _best_w = undefined;
        var _best_dmg = -1;

        if (_au == _pref_unit && is_struct(_pref_wpn)) {
            if (can_unit_use_weapon(_au, _pref_wpn, _dist, _def_target, false).ok) {
                _best_w = _pref_wpn;
            }
        }

        if (is_undefined(_best_w) && _has_manual) {
            var _mw = _au.weapons[_au.manual_weapon_idx];
            if (can_unit_use_weapon(_au, _mw, _dist, _def_target, false).ok) {
                _best_w = _mw;
            }
        }

        if (is_undefined(_best_w)) {
            for (var w = 0; w < array_length(_au.weapons); w++) {
                var _cand_w = _au.weapons[w];
                if (can_unit_use_weapon(_au, _cand_w, _dist, _def_target, false).ok) {
                    if (_cand_w.damage > _best_dmg) {
                        _best_dmg = _cand_w.damage;
                        _best_w = _cand_w;
                    }
                }
            }
        }

        if (!is_undefined(_best_w)) {
            array_push(_firing_plan, { unit: _au, weapon: _best_w });
            var _est_lo = max(10, floor(_best_w.damage * 0.85) - 30);
            var _est_hi = max(15, floor(_best_w.damage * 1.15) - 20);
            _total_min_dmg += _est_lo;
            _total_max_dmg += _est_hi;
        }
    }

    return {
        plan: _firing_plan,
        min_dmg: _total_min_dmg,
        max_dmg: _total_max_dmg,
        unit_count: array_length(_firing_plan)
    };
};

execute_stack_volley = function(_atk_stack, _def_target, _dist, _pref_unit = undefined, _pref_wpn = undefined) {
    var _fp = get_stack_max_firepower(_atk_stack, _def_target, _dist, _pref_unit, _pref_wpn);
    if (_fp.unit_count == 0) {
        add_log("[NO WEAPONS IN RANGE] No units in battlegroup can engage target at " + string(_dist) + " tiles!");
        scr_audio_play_ui("cancel");
        return false;
    }

    var _lead_plan = _fp.plan[0];
    if (!is_undefined(_pref_unit)) {
        for (var lp = 0; lp < array_length(_fp.plan); lp++) {
            if (_fp.plan[lp].unit == _pref_unit) {
                _lead_plan = _fp.plan[lp];
                break;
            }
        }
    }
    var _lead_u = _lead_plan.unit;
    var _lead_w = _lead_plan.weapon;

    for (var p = 0; p < array_length(_fp.plan); p++) {
        var _item = _fp.plan[p];
        consume_unit_weapon_resources(_item.unit, _item.weapon, false);
        _item.unit.facing = iso_get_facing(_item.unit.grid_c, _item.unit.grid_r, _def_target.grid_c, _def_target.grid_r);
        _item.unit.anim_state = _item.weapon.anim_state;
        _item.unit.anim_timer = 28;
    }

    add_log("[BATTLEGROUP SALVO] " + string(_fp.unit_count) + " unit(s) unleashed Automated Maximum Firepower against " + _def_target.callsign + "!");

    var _def_stk = get_stack_at_tile(_def_target.grid_c, _def_target.grid_r, _def_target.team);
    battle_cinematic.clash_stance = "VOLLEY";
    battle_cinematic.def_reaction = (_def_target[$ "braced"] ?? false) ? "DEFEND" : "COUNTER";
    battle_cinematic.counter_weapon_override = undefined;
    var _play_sv_duel = should_play_srw_duel(_lead_u, _def_target, false);
    if (!_play_sv_duel) {
        for (var _svi = 0; _svi < array_length(_fp.plan); _svi++) {
            if (should_play_srw_duel(_fp.plan[_svi].unit, _def_target, false)) {
                _play_sv_duel = true;
                break;
            }
        }
    }
    if (cinematic_combat_enabled) {
        if (_play_sv_duel) {
            start_battle_cinematic(_lead_u, _def_target, _lead_w, COMBAT_STATE.PLAYER_PHASE, _atk_stack, _def_stk, _fp.plan);
            battle_cinematic.ap_heat_prepaid = true;
        }
    }
    if (!cinematic_combat_enabled || !_play_sv_duel) {
        var _sv_react = (_def_target[$ "braced"] ?? false) ? "DEFEND" : "COUNTER";
        for (var _p2 = 0; _p2 < array_length(_fp.plan); _p2++) {
            var _sp_it = _fp.plan[_p2];
            legacy_spawn_combat_projectile(_sp_it.unit, _def_target, _sp_it.weapon, _sv_react, undefined, (_sp_it.unit == _lead_u));
        }
    }
    state = (battle_cinematic.active || array_length(projectiles) > 0) ? COMBAT_STATE.ATTACK_EXECUTION : COMBAT_STATE.PLAYER_PHASE;
    return true;
};

execute_smart_attack = function(_atk, _def, _w, _dist, _atk_stack = undefined) {
    if (!is_struct(_atk) || !is_struct(_def)) return false;
    var _stk = is_array(_atk_stack) ? _atk_stack : get_stack_at_tile(_atk.grid_c, _atk.grid_r, _atk.team);
    if (twin_attack_armed && get_twin_attack_partner(_atk, _def).eligible) {
        twin_attack_armed = false;
        if (!is_struct(_w)) _w = select_smart_context_weapon(_atk, _def, _dist, weapon_override_mode);
        if (!is_struct(_w) || !can_unit_use_weapon(_atk, _w, _dist, _def, false).ok) {
            scr_audio_play_ui("cancel");
            return false;
        }
        battle_cinematic.clash_stance = "TWIN";
        battle_cinematic.def_reaction = (_def[$ "braced"] ?? false) ? "DEFEND" : "COUNTER";
        battle_cinematic.counter_weapon_override = undefined;
        _atk.facing = iso_get_facing(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
        consume_unit_weapon_resources(_atk, _w, false);
        _atk.anim_state = _w.anim_state;
        _atk.anim_timer = 28;
        _atk.recoil_x = (_atk.facing == 0 || _atk.facing == 2) ? -12 : 12;
        start_battle_cinematic(_atk, _def, _w, COMBAT_STATE.PLAYER_PHASE);
        battle_cinematic.ap_heat_prepaid = true;
        weapon_override_mode = "AUTO";
        state = (battle_cinematic.active || array_length(projectiles) > 0) ? COMBAT_STATE.ATTACK_EXECUTION : COMBAT_STATE.PLAYER_PHASE;
        return true;
    }

    if (array_length(_stk) > 1) {
        if (execute_stack_volley(_stk, _def, _dist, _atk, _w)) {
            weapon_override_mode = "AUTO";
            return true;
        }
        return false;
    }

    if (!is_struct(_w)) _w = select_smart_context_weapon(_atk, _def, _dist, weapon_override_mode);
    var _wchk = can_unit_use_weapon(_atk, _w, _dist, _def, false);
    if (!_wchk.ok) {
        add_log("[CANNOT FIRE] " + (is_struct(_w) ? _w.short_name : "WEAPON") + " unavailable (" + _wchk.reason + ")!");
        scr_audio_play_ui("cancel");
        return false;
    }
    battle_cinematic.clash_stance = "VOLLEY";
    battle_cinematic.def_reaction = (_def[$ "braced"] ?? false) ? "DEFEND" : "COUNTER";
    battle_cinematic.counter_weapon_override = undefined;
    _atk.facing = iso_get_facing(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
    consume_unit_weapon_resources(_atk, _w, false);
    _atk.anim_state = _w.anim_state;
    _atk.anim_timer = 28;
    _atk.recoil_x = (_atk.facing == 0 || _atk.facing == 2) ? -12 : 12;
    if (should_play_srw_duel(_atk, _def, false)) {
        start_battle_cinematic(_atk, _def, _w, COMBAT_STATE.PLAYER_PHASE);
        battle_cinematic.ap_heat_prepaid = true;
    } else {
        legacy_spawn_combat_projectile(_atk, _def, _w, (_def[$ "braced"] ?? false) ? "DEFEND" : "COUNTER", undefined, true);
    }
    weapon_override_mode = "AUTO";
    add_log("[ENGAGING TARGET] " + _atk.callsign + " fires " + _w.name + " at " + _def.callsign + "!");
    state = (battle_cinematic.active || array_length(projectiles) > 0) ? COMBAT_STATE.ATTACK_EXECUTION : COMBAT_STATE.PLAYER_PHASE;
    return true;
};

// =========================================================================
// GOAL FINAL: MODULAR COMBAT CLASH & DYNAMIC MECHA ANIMATION ENGINE
// =========================================================================
duel_mode = "ACE_BOSS";
if (variable_global_exists("game_settings") && is_struct(global.game_settings)) {
    if (variable_struct_exists(global.game_settings, "duel_mode")) {
        duel_mode = scr_normalize_duel_mode(global.game_settings.duel_mode, variable_struct_exists(global.game_settings, "duels_enabled") ? global.game_settings.duels_enabled : true);
    } else if (variable_struct_exists(global.game_settings, "duels_enabled") && !global.game_settings.duels_enabled) {
        duel_mode = "OFF";
    }
}
cinematic_combat_enabled = (duel_mode != "OFF");

is_featured_duel_unit = function(_u) {
    if (!is_struct(_u)) return false;
    if (variable_struct_get(_u, "pilot_is_player") ?? false) return true;
    if (variable_struct_get(_u, "is_pilot_ace") ?? false) return true;
    if (variable_struct_get(_u, "is_custom_ace") ?? false) return true;
    if (variable_struct_get(_u, "is_ace") ?? false) return true;
    if (variable_struct_get(_u, "is_named_rival") ?? false) return true;
    if (variable_struct_get(_u, "is_nemesis") ?? false) return true;
    if (variable_struct_get(_u, "is_boss") ?? false) return true;
    if (variable_struct_get(_u, "is_apex_boss") ?? false) return true;
    var _aid = string(variable_struct_get(_u, "ace_id") ?? "");
    if (_aid != "") return true;
    var _uid = string_upper(string(variable_struct_get(_u, "id") ?? ""));
    if (string_pos("BOSS", _uid) > 0) return true;
    return false;
};

should_play_srw_duel = function(_atk, _def, _is_twin = false) {
    if (!cinematic_combat_enabled || duel_mode == "OFF") return false;
    if (duel_mode == "ALL") return true;
    if (_is_twin || (variable_struct_exists(battle_cinematic, "clash_stance") && battle_cinematic.clash_stance == "TWIN")) return true;
    return (is_featured_duel_unit(_atk) || is_featured_duel_unit(_def));
};

get_duel_mode_label = function(_short = false) {
    if (duel_mode == "ALL") return "ALL";
    if (duel_mode == "OFF") return "OFF";
    return _short ? "ACE" : "ACE & BOSS";
};

toggle_duel_animations = function() {
    if (duel_mode == "ACE_BOSS") duel_mode = "ALL";
    else if (duel_mode == "ALL") duel_mode = "OFF";
    else duel_mode = "ACE_BOSS";
    cinematic_combat_enabled = (duel_mode != "OFF");
    scr_save_settings({ duel_mode: duel_mode, duels_enabled: cinematic_combat_enabled });
    scr_audio_play_ui("tab");
    add_log("[CONFIG] Battle Animation Mode: " + get_duel_mode_label(false));
};
combat_speed = (variable_global_exists("game_settings") && is_struct(global.game_settings) && variable_struct_exists(global.game_settings, "combat_speed")) ? global.game_settings.combat_speed : 1.0;
cinematic_speed_accum = 0.0;

resolve_unit_entry_choreography = function(_u) {
    if (!is_struct(_u)) return "EARLY_GROUND";
    if ((_u[$ "is_aircraft"] ?? false)) return "ADVANCED_FLIGHT";
    var _mvt = string_lower(string(variable_struct_get(_u, "move_type") ?? ""));
    if (_mvt == "aero" || _mvt == "hover") return "ADVANCED_FLIGHT";
    var _prop = string_lower(string(variable_struct_get(_u, "propulsion_id") ?? ""));
    var _sub  = string_lower(string(variable_struct_get(_u, "subsystem_id") ?? ""));
    var _prop_blob = _prop + " " + _sub;
    if (string_pos("vernier", _prop_blob) > 0 || string_pos("space", _prop_blob) > 0 || string_pos("hydro", _prop_blob) > 0 || string_pos("hover", _prop_blob) > 0 || string_pos("jet", _prop_blob) > 0 || string_pos("flight", _prop_blob) > 0) {
        return "ADVANCED_FLIGHT";
    }
    var _u_era = variable_struct_get(_u, "era_tier");
    if (is_numeric(_u_era) && _u_era >= 2) {
        return "ADVANCED_FLIGHT";
    }
    var _mt = string_lower(string(variable_struct_get(_u, "mech_type") ?? ""));
    var _cid = string_lower(string(variable_struct_get(_u, "chassis_id") ?? ""));
    var _blob = _mt + " " + _cid;
    var _adv_tokens = ["stratos", "aether", "kepler", "sylph", "zephyr", "oberon", "chronos", "cassian", "kamaitachi", "muramasa", "takahashi", "kage", "ronin", "tessen", "titan", "hephaestus", "skyhammer", "sabre", "gunship", "dart", "stiletto", "chopper", "bomber", "rotor", "drone_jet", "custom_aero", "custom_hover", "ouroboros"];
    for (var _ai = 0; _ai < array_length(_adv_tokens); _ai++) {
        if (string_pos(_adv_tokens[_ai], _blob) > 0) return "ADVANCED_FLIGHT";
    }
    var _al = string_lower(string(variable_struct_get(_u, "alloy_id") ?? ""));
    if (_al == "alloy_aerosteel_flux" || _al == "alloy_hyperion_matrix" || _al == "alloy_tachyon_superalloy" || _al == "alloy_lunar_aerogel") {
        return "ADVANCED_FLIGHT";
    }
    var _era_now = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "timeline_era")) ? obj_GameManager.timeline_era : 1;
    if (_era_now >= 2 && (string_pos("aegis", _blob) > 0) && (_u[$ "space_adapted"] ?? false)) {
        return "ADVANCED_FLIGHT";
    }
    return "EARLY_GROUND";
};

battle_cinematic = {
    active: false,
    clash_stance: "VOLLEY",
    def_reaction: "COUNTER",
    counter_weapon_override: undefined,
    ap_heat_prepaid: false,
    preserve_atk_action: false,
    is_twin_attack: false,
    twin_wingman: undefined,
    twin_weapon: undefined,
    twin_anim_state: "idle",
    twin_anim_timer: 0,
    twin_dash_x: 0.0,
    twin_recoil_x: 0.0,
    twin_recoil_y: 0.0,
    twin_muzzle_flash_timer: 0,
    twin_muzzle_x: 0,
    twin_muzzle_y: 0,
    twin_muzzle_col: make_color_rgb(255, 225, 110),
    atk_side: -1,
    def_side: 1,
    fire_dir: 1,
    ctr_dir: -1,
    left_unit: undefined,
    right_unit: undefined,
    player_display_hp: 0,
    enemy_display_hp: 0,
    left_display_hp: 0,
    right_display_hp: 0,
    phase: 0,
    timer: 0,
    is_condensed: false,
    theater: "EARTH_SURFACE",
    terrain: 0,
    return_state: COMBAT_STATE.PLAYER_PHASE,
    attacker: undefined,
    defender: undefined,
    attacker_stack: [],
    defender_stack: [],
    weapon: undefined,
    weapon_class: "BALLISTIC",
    raw_damage: 0,
    mitigated_dmg: 0,
    hit_chance: 0,
    is_hit: false,
    is_ricochet: false,
    is_crushing: false,
    hit_part: "torso",
    flank_tag: "",
    elev_tag: "",
    is_space: false,
    is_water: false,
    is_slag: false,
    map_id: 0,
    duel_theater: "EARTH_BADLANDS",
    is_air_atk: false,
    is_air_def: false,
    has_counter: false,
    counter_weapon: undefined,
    counter_hit_chance: 0,
    counter_is_hit: false,
    counter_hit_part: "torso",
    counter_damage: 0,
    applied_primary: false,
    applied_counter: false,
    atk_portrait: spr_portrait_commander_silhouette,
    def_portrait: spr_portrait_vance,
    def_death_timer: 0,
    atk_death_timer: 0,
    def_death_alpha: 1.0,
    atk_death_alpha: 1.0,
    atk_expr: "NEUTRAL",
    def_expr: "DEFENDING",
    atk_radio_bark: "Engaging target.",
    def_radio_bark: "Incoming fire!",
    limb_flash_timer: 0,
    limb_flash_part: "",
    hitstop_frames: 0,
    hit_flash_def: 0,
    hit_flash_atk: 0,
    atk_evade_ghost_timer: 0,
    melee_cleave_timer: 0,
    melee_cleave_x: 1026,
    melee_cleave_y: 435,
    melee_cleave_target: 1,
    shutter_y: 0,
    screen_shake: 0,
    flash_alpha: 0,
    atk_dash_x: 0,
    atk_recoil_x: 0,
    atk_recoil_y: 0,
    atk_recoil_vel: 0.0,
    atk_evade_y: 0.0,
    atk_evade_y_target: 0.0,
    def_recoil_x: 0,
    def_recoil_y: 0,
    def_recoil_vel: 0.0,
    def_evade_y: 0.0,
    def_evade_y_target: 0.0,
    stage_zoom: 1.0,
    stage_focus_x: 683.0,
    stage_focus_y: 420.0,
    duel_cut: "CUT_ATK",
    pan_scroll_x: 0.0,
    fast_forward_2x: false,
    crit_chance: 0,
    counter_crit_chance: 0,
    atk_entry_mode: "EARLY_GROUND",
    def_entry_mode: "EARLY_GROUND",
    atk_entry_x: 0.0,
    atk_entry_y: 0.0,
    atk_entry_tilt: 0.0,
    def_entry_x: 0.0,
    def_entry_y: 0.0,
    def_entry_tilt: 0.0,
    atk_entry_done: false,
    def_entry_done: false,
    is_ace_signature: false,
    entry_dust_puffs: [],
    entry_afterimages: [],
    atk_wing1_recoil_x: 0,
    atk_wing1_recoil_y: 0,
    atk_wing2_recoil_x: 0,
    atk_wing2_recoil_y: 0,
    def_wing1_recoil_x: 0,
    def_wing1_recoil_y: 0,
    def_wing2_recoil_x: 0,
    def_wing2_recoil_y: 0,
    atk_anim_state: "idle",
    def_anim_state: "idle",
    atk_anim_timer: 0,
    def_anim_timer: 0,
    def_dash_x: 0.0,
    counter_weapon_class: "BALLISTIC",
    twin_entry_mode: "EARLY_GROUND",
    muzzle_flash_timer: 0,
    muzzle_x: 0,
    muzzle_y: 0,
    muzzle_col: make_color_rgb(255, 225, 110),
    evade_ghost_timer: 0,
    speedlines_alpha: 0.0,
    impact_rings: [],
    projectiles: [],
    casings: [],
    particles: [],
    popups: []
};

open_weapon_picker = function() {
    if (selected_unit_idx < 0 || selected_unit_idx >= array_length(units)) return false;
    var _cur_u = units[selected_unit_idx];
    if (!is_struct(_cur_u) || (_cur_u[$ "is_destroyed"] ?? false)) return false;
    if (_cur_u[$ "has_acted"] ?? false) {
        scr_audio_play_ui("cancel");
        add_log("[ACTION EXPENDED] " + _cur_u.callsign + " has already acted this turn!");
        return false;
    }
    weapon_picker_hover = -1;
    if (is_array(_cur_u.weapons) && array_length(_cur_u.weapons) > 0) {
        var _cur_w = (selected_weapon >= 0 && selected_weapon < array_length(_cur_u.weapons)) ? _cur_u.weapons[selected_weapon] : undefined;
        if (!can_unit_use_weapon(_cur_u, _cur_w, -1, undefined, false).ok) {
            for (var _wi = 0; _wi < array_length(_cur_u.weapons); _wi++) {
                if (can_unit_use_weapon(_cur_u, _cur_u.weapons[_wi], -1, undefined, false).ok) {
                    selected_weapon = _wi;
                    break;
                }
            }
        }
    }
    state = COMBAT_STATE.WEAPON_PICKER;
    scr_audio_play_ui("tab");
    return true;
};

get_valid_counter_options = function(_atk, _def, _dist) {
    var _opts = [];
    if (!is_struct(_def) || (_def[$ "is_destroyed"] ?? false) || !is_array(_def[$ "weapons"])) return _opts;
    if (_def[$ "braced"] ?? false) return _opts;
    if (_dist <= 1) {
        for (var _i = 0; _i < array_length(_def.weapons); _i++) {
            var _wm = _def.weapons[_i];
            if (!is_struct(_wm)) continue;
            var _wn = string_lower(_wm.name);
            var _wp = string_upper(string(_wm[$ "proj_type"] ?? ""));
            var _is_m = ((_wm[$ "range_max"] ?? 1) <= 1 || _wp == "MELEE" || string_pos("melee", _wn) > 0 || string_pos("mace", _wn) > 0 || string_pos("gladius", _wn) > 0 || string_pos("saber", _wn) > 0 || string_pos("blade", _wn) > 0 || string_pos("axe", _wn) > 0);
            if (_is_m && can_unit_use_weapon(_def, _wm, _dist, _atk, true).ok) {
                array_push(_opts, _wm);
            }
        }
    }
    for (var _j = 0; _j < array_length(_def.weapons); _j++) {
        var _w = _def.weapons[_j];
        if (!is_struct(_w)) continue;
        var _dup = false;
        for (var _k = 0; _k < array_length(_opts); _k++) {
            if (_opts[_k] == _w) { _dup = true; break; }
        }
        if (!_dup && can_unit_use_weapon(_def, _w, _dist, _atk, true).ok) {
            array_push(_opts, _w);
        }
    }
    return _opts;
};

calc_forecast_preview = function(_atk, _def, _wpn, _dist, _is_twin = false, _def_reaction = "COUNTER") {
    if (!is_struct(_atk) || !is_struct(_def) || !is_struct(_wpn)) {
        return { hit_pct: 0, crit_pct: 0, dmg: 0 };
    }
    var _hit = calculate_hit_chance(_atk, _def, _dist, _wpn);
    var _atk_is_v = (string_copy(string(_atk[$ "mech_type"] ?? ""), 1, 4) == "veh_");
    var _def_is_v = (string_copy(string(_def[$ "mech_type"] ?? ""), 1, 4) == "veh_");
    if (!_atk_is_v && _def_is_v) _hit = clamp(_hit + 15, 5, 99);
    if ((_atk[$ "spirit_bullseye"] ?? false) || (_atk[$ "spirit_strike"] ?? false)) _hit = 100;
    else if ((_def[$ "ace_perfect_evade_turns"] ?? 0) > 0 || (_def[$ "spirit_mirage"] ?? false) || (_def[$ "spirit_flash"] ?? false)) _hit = 0;
    else if (_def_reaction == "EVADE") _hit = clamp(floor(_hit * 0.50), 5, 95);

    var _sq_m = (_atk.squad_type == "PLATOON_3") ? ((_atk.squad_members_count == 3) ? 1.0 : ((_atk.squad_members_count == 2) ? 0.75 : 0.50)) : 1.0;
    var _raw = floor((_wpn[$ "damage"] ?? 100) * _sq_m);
    if (_is_twin) _raw = floor(_raw * 2.15);
    var _inc_d = iso_get_facing(_def.grid_c, _def.grid_r, _atk.grid_c, _atk.grid_r);
    if (_inc_d == (_def.facing + 2) % 4) _raw = floor(_raw * 1.40);
    else if (_inc_d == (_def.facing + 1) % 4 || _inc_d == (_def.facing + 3) % 4) _raw = floor(_raw * 1.20);
    var _ed = _atk.elev - _def.elev;
    if (_ed > 0) _raw = floor(_raw * (1.0 + _ed * 0.15));
    else if (_ed < 0) _raw = floor(_raw * 0.85);
    if (_atk[$ "spirit_valor"] ?? false) _raw = floor(_raw * 2.0);
    var _w_m = clamp((_atk[$ "will"] ?? 100) / 100.0, 0.75, 1.50);
    var _wd_m = clamp(100.0 / max(80.0, (_def[$ "will"] ?? 100)), 0.72, 1.15);
    _raw = floor(_raw * _w_m * _wd_m);
    if (!_atk_is_v && _def_is_v) _raw = floor(_raw * 1.85);
    else if (_atk_is_v && !_def_is_v) _raw = max(12, floor(_raw * 0.40));
    var _arm = _def.components.torso.armor;
    if (_is_twin) _arm = floor(_arm * 0.65);
    var _dmg = max(15, _raw - _arm);
    if (_def[$ "braced"] ?? false) _dmg = max(10, floor(_dmg * 0.60));
    if (_def[$ "spirit_iron_wall"] ?? false) _dmg = max(5, floor(_dmg * 0.50));
    if (_def_reaction == "DEFEND") _dmg = max(5, floor(_dmg * 0.50));
    var _cov = grid_cover[_def.grid_c][_def.grid_r];
    if (_cov == 2) _dmg = max(5, floor(_dmg * 0.70));
    else if (_cov == 1) _dmg = max(5, floor(_dmg * 0.85));
    var _crit = clamp(5 + (_atk[$ "crit_chance"] ?? 0) + (_wpn[$ "crit_bonus"] ?? 0) + get_unit_ace_aura_mods(_atk).crit_pct, 0, 99);
    return { hit_pct: _hit, crit_pct: _crit, dmg: _dmg };
};

open_player_forecast = function(_atk, _def, _wpn, _dist, _atk_stack) {
    var _cnt_opts = get_valid_counter_options(_atk, _def, _dist);
    battle_forecast.active = true;
    battle_forecast.is_enemy_phase = false;
    battle_forecast.attacker = _atk;
    battle_forecast.defender = _def;
    battle_forecast.weapon = _wpn;
    battle_forecast.dist = _dist;
    battle_forecast.atk_stack = _atk_stack;
    battle_forecast.counter_options = _cnt_opts;
    battle_forecast.counter_sel_idx = (array_length(_cnt_opts) > 0) ? 0 : -1;
    battle_forecast.reaction_mode = "COUNTER";
    battle_forecast.just_opened = true;
    state = COMBAT_STATE.BATTLE_FORECAST;
    scr_audio_play_ui("tab");
};

open_enemy_phase_forecast = function(_atk, _def, _wpn, _dist) {
    var _cnt_opts = get_valid_counter_options(_atk, _def, _dist);
    battle_forecast.active = true;
    battle_forecast.is_enemy_phase = true;
    battle_forecast.attacker = _atk;
    battle_forecast.defender = _def;
    battle_forecast.weapon = _wpn;
    battle_forecast.dist = _dist;
    battle_forecast.atk_stack = [_atk];
    battle_forecast.counter_options = _cnt_opts;
    battle_forecast.counter_sel_idx = (array_length(_cnt_opts) > 0) ? 0 : -1;
    battle_forecast.reaction_mode = (array_length(_cnt_opts) > 0) ? "COUNTER" : "DEFEND";
    battle_forecast.just_opened = true;
    state = COMBAT_STATE.BATTLE_FORECAST;
    scr_audio_play_ui("tab");
};

resolve_battle_forecast = function(_mode_override = "") {
    if (!battle_forecast.active) return;
    var _is_ep = battle_forecast.is_enemy_phase;
    var _atk = battle_forecast.attacker;
    var _def = battle_forecast.defender;
    var _w = battle_forecast.weapon;
    var _dist = battle_forecast.dist;
    var _stk = battle_forecast.atk_stack;
    var _react = (_mode_override == "COUNTER" || _mode_override == "EVADE" || _mode_override == "DEFEND") ? _mode_override : battle_forecast.reaction_mode;
    var _cnt_opts = battle_forecast.counter_options;
    var _cnt_idx = battle_forecast.counter_sel_idx;

    if (!_is_ep && _mode_override == "CANCEL") {
        battle_forecast.active = false;
        twin_attack_armed = false;
        state = COMBAT_STATE.TARGET_MODE;
        scr_audio_play_ui("cancel");
        return;
    }

    if (_is_ep && _react == "COUNTER" && array_length(_cnt_opts) <= 0) {
        scr_audio_play_ui("cancel");
        return;
    }

    battle_forecast.active = false;
    var _ret_st = _is_ep ? COMBAT_STATE.AI_PHASE : COMBAT_STATE.PLAYER_PHASE;
    state_timer = _is_ep ? 1 : 0;

    var _cnt_wpn_sel = (_is_ep && _react == "COUNTER" && _cnt_idx >= 0 && _cnt_idx < array_length(_cnt_opts)) ? _cnt_opts[_cnt_idx] : undefined;
    battle_cinematic.def_reaction = _is_ep ? _react : "COUNTER";
    battle_cinematic.counter_weapon_override = _cnt_wpn_sel;

    if (!_is_ep && _mode_override == "TWIN") {
        twin_attack_armed = false;
        var _twin_chk = get_twin_attack_partner(_atk, _def);
        var _tw_wchk = can_unit_use_weapon(_atk, _w, _dist, _def, false);
        if (_twin_chk.eligible && _tw_wchk.ok) {
            battle_cinematic.clash_stance = "TWIN";
            _atk.facing = iso_get_facing(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
            consume_unit_weapon_resources(_atk, _w, false);
            _atk.anim_state = _w.anim_state;
            _atk.anim_timer = 28;
            _atk.recoil_x = (_atk.facing == 0 || _atk.facing == 2) ? -12 : 12;
            start_battle_cinematic(_atk, _def, _w, _ret_st);
            battle_cinematic.ap_heat_prepaid = true;
            add_log("[TWIN COMBO] " + _atk.callsign + " & " + _twin_chk.partner.callsign + " synchronized strike on " + _def.callsign + "!");
            state = (battle_cinematic.active || array_length(projectiles) > 0) ? COMBAT_STATE.ATTACK_EXECUTION : _ret_st;
        } else {
            battle_cinematic.clash_stance = "VOLLEY";
            scr_audio_play_ui("cancel");
            state = COMBAT_STATE.PLAYER_PHASE;
        }
        return;
    }

    twin_attack_armed = false;
    battle_cinematic.clash_stance = "VOLLEY";

    if (!_is_ep && is_array(_stk) && array_length(_stk) > 1) {
        if (!execute_stack_volley(_stk, _def, _dist, _atk, _w)) {
            state = COMBAT_STATE.PLAYER_PHASE;
        }
        return;
    }

    if (!_is_ep) {
        var _w_chk_f = can_unit_use_weapon(_atk, _w, _dist, _def, false);
        if (!_w_chk_f.ok) {
            add_log("[CANNOT FIRE] " + _w.short_name + " unavailable (" + _w_chk_f.reason + ")!");
            scr_audio_play_ui("cancel");
            state = COMBAT_STATE.PLAYER_PHASE;
            return;
        }
    }

    _atk.facing = iso_get_facing(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
    consume_unit_weapon_resources(_atk, _w);
    _atk.anim_state = _w.anim_state;
    _atk.anim_timer = 28;
    _atk.recoil_x = (_atk.facing == 0 || _atk.facing == 2) ? -12 : 12;

    if (should_play_srw_duel(_atk, _def, false)) {
        start_battle_cinematic(_atk, _def, _w, _ret_st);
        battle_cinematic.ap_heat_prepaid = true;
    } else {
        legacy_spawn_combat_projectile(_atk, _def, _w, _is_ep ? _react : "COUNTER", _cnt_wpn_sel, true);
    }
    add_log((_is_ep ? "[ENEMY ENGAGEMENT // " + _react + "] " : "[ENGAGING TARGET] ") + _atk.callsign + " fires " + _w.name + " at " + _def.callsign + "!");
    state = COMBAT_STATE.ATTACK_EXECUTION;
};

open_clash_prompt = function(_atk, _def, _wpn, _dist, _atk_stack) {
    clash_prompt.active = true;
    clash_prompt.attacker = _atk;
    clash_prompt.defender = _def;
    clash_prompt.weapon = _wpn;
    clash_prompt.dist = _dist;
    clash_prompt.atk_stack = _atk_stack;
    clash_prompt.stance = "VOLLEY";
    state = COMBAT_STATE.CLASH_PROMPT;
    scr_audio_play_ui("tab");
};

resolve_clash_prompt = function(_stance) {
    if (!clash_prompt.active) return;
    clash_prompt.active = false;
    twin_attack_armed = false;
    if (_stance == "RETREAT") {
        add_log("[DISENGAGED] Engagement aborted before clash.");
        scr_audio_play_ui("cancel");
        state = COMBAT_STATE.PLAYER_PHASE;
        return;
    }
    battle_cinematic.clash_stance = _stance;
    var _cur_u = clash_prompt.attacker;
    var _target = clash_prompt.defender;
    var _w = clash_prompt.weapon;
    var _dist = clash_prompt.dist;

    // Check _stance == "TWIN" BEFORE stack volley so hex-stacked units with an adjacent bonded wingman execute Twin Attack!
    if (_stance == "TWIN") {
        var _twin_chk = get_twin_attack_partner(_cur_u, _target);
        var _tw_wchk = can_unit_use_weapon(_cur_u, _w, _dist, _target, false);
        if (_twin_chk.eligible && _tw_wchk.ok) {
            _cur_u.facing = iso_get_facing(_cur_u.grid_c, _cur_u.grid_r, _target.grid_c, _target.grid_r);
            consume_unit_weapon_resources(_cur_u, _w);
            _cur_u.has_acted = true;
            _cur_u.anim_state = _w.anim_state;
            _cur_u.anim_timer = 28;
            _cur_u.recoil_x = (_cur_u.facing == 0 || _cur_u.facing == 2) ? -12 : 12;

            start_battle_cinematic(_cur_u, _target, _w, COMBAT_STATE.PLAYER_PHASE);
            add_log("[TWIN COMBO] " + _cur_u.callsign + " & " + _twin_chk.partner.callsign + " synchronized strike on " + _target.callsign + "!");
            state = COMBAT_STATE.ATTACK_EXECUTION;
        } else {
            battle_cinematic.clash_stance = "VOLLEY";
    battle_cinematic.def_reaction = "COUNTER";
    battle_cinematic.counter_weapon_override = undefined;
            var _tw_fail_msg = !_twin_chk.eligible ? (_twin_chk.reason != "" ? _twin_chk.reason : "Ineligible") : (_tw_wchk.reason + " for " + _w.short_name);
            add_log("[TWIN ATTACK] Unavailable: " + _tw_fail_msg + ".");
            scr_audio_play_ui("cancel");
            state = COMBAT_STATE.PLAYER_PHASE;
        }
        return;
    }

    var _friendly_stack = clash_prompt.atk_stack;
    if (array_length(_friendly_stack) > 1) {
        if (!execute_stack_volley(_friendly_stack, _target, _dist)) {
            state = COMBAT_STATE.PLAYER_PHASE;
        }
    } else {
        var _w_chk_rc = can_unit_use_weapon(_cur_u, _w, _dist, _target, false);
        if (_w_chk_rc.ok) {
            _cur_u.facing = iso_get_facing(_cur_u.grid_c, _cur_u.grid_r, _target.grid_c, _target.grid_r);
            consume_unit_weapon_resources(_cur_u, _w);
            _cur_u.has_acted = true;
            _cur_u.anim_state = _w.anim_state;
            _cur_u.anim_timer = 28;
            var _recoil_dir = (_cur_u.facing == 0 || _cur_u.facing == 2) ? -12 : 12;
            _cur_u.recoil_x = _recoil_dir;

            if (should_play_srw_duel(_cur_u, _target, false)) {
                start_battle_cinematic(_cur_u, _target, _w, COMBAT_STATE.PLAYER_PHASE);
                battle_cinematic.ap_heat_prepaid = true;
            } else {
                legacy_spawn_combat_projectile(_cur_u, _target, _w);
            }
            add_log("[FIRING SALVO // " + _stance + "] " + _cur_u.callsign + " engaged " + _target.callsign + " with " + _w.name + "!");
            state = COMBAT_STATE.ATTACK_EXECUTION;
        } else {
            add_log("[CANNOT FIRE] " + _w.short_name + " unavailable (" + _w_chk_rc.reason + ")!");
            state = COMBAT_STATE.PLAYER_PHASE;
        }
    }
};

spawn_combat_projectile = function(_atk, _def, _wpn) {
    if (should_play_srw_duel(_atk, _def, false) && state != COMBAT_STATE.AUTO_SIM) {
        var _ret_st = (_atk.team == "ALLIED") ? COMBAT_STATE.PLAYER_PHASE : COMBAT_STATE.AI_PHASE;
        start_battle_cinematic(_atk, _def, _wpn, _ret_st);
    } else {
        legacy_spawn_combat_projectile(_atk, _def, _wpn);
    }
};

calc_stackmate_salvo_hit = function(_sm_u, _def, _sm_w, _dist, _stance, _def_reaction, _used_mirage, _used_ace_dodge, _is_rear, _is_flank, _elev_diff, _eff_limb_armor, _weak_crit, _def_cover) {
    if (!is_struct(_sm_u) || !is_struct(_def) || !is_struct(_sm_w)) {
        return { hit: false, ricochet: false, raw: 0, mitigated: 0 };
    }
    var _sm_hit_c = calculate_hit_chance(_sm_u, _def, _dist, _sm_w);
    if (_sm_u.team == "ALLIED" && _stance == "CHARGE") _sm_hit_c = clamp(_sm_hit_c + 10, 5, 99);
    var _sm_bull = false;
    if ((variable_struct_get(_sm_u, "spirit_strike") ?? false) || (variable_struct_get(_sm_u, "spirit_bullseye") ?? false)) {
        _sm_hit_c = 100;
        _sm_u.spirit_bullseye = false;
        _sm_u.spirit_strike = false;
        _sm_bull = true;
    }
    if (_used_mirage || _used_ace_dodge || (_def[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
        _sm_hit_c = 0;
    } else if (_def_reaction == "EVADE" && !_sm_bull) {
        _sm_hit_c = clamp(floor(_sm_hit_c * 0.50), 5, 95);
    }
    var _sm_is_hit = (!_used_mirage && !_used_ace_dodge && _sm_hit_c > 0) && (_sm_bull || (irandom_range(1, 100) <= _sm_hit_c));
    if (!_sm_is_hit) {
        return { hit: false, ricochet: false, raw: 0, mitigated: 0 };
    }

    var _sm_sq = (_sm_u.squad_type == "PLATOON_3") ? ((_sm_u.squad_members_count == 3) ? 1.0 : ((_sm_u.squad_members_count == 2) ? 0.75 : 0.50)) : 1.0;
    var _sm_raw = floor((_sm_w.damage + irandom_range(-15, 20)) * _sm_sq);
    if (_sm_u.team == "ALLIED") {
        if (_stance == "CHARGE") _sm_raw = floor(_sm_raw * 1.20);
        else if (_stance == "DEFEND") _sm_raw = floor(_sm_raw * 0.80);
    }
    if (_is_rear) _sm_raw = floor(_sm_raw * 1.40);
    else if (_is_flank) _sm_raw = floor(_sm_raw * 1.20);
    if (_elev_diff > 0) _sm_raw = floor(_sm_raw * (1.0 + (_elev_diff * 0.15)));

    var _sm_wtype = variable_struct_exists(_sm_w, "type") ? string_upper(_sm_w.type) : "BALLISTIC";
    var _sm_ptype = string_upper(string(_sm_w[$ "proj_type"] ?? ""));
    var _sm_is_beam = (_sm_wtype == "ENERGY" || _sm_wtype == "BEAM" || _sm_wtype == "PLASMA" || string_pos("BEAM", _sm_ptype) > 0 || string_pos("PLASMA", _sm_ptype) > 0 || string_pos("TACHYON", _sm_ptype) > 0);
    var _sm_is_melee = (_sm_wtype == "MELEE" || string_pos("MELEE", _sm_wtype) > 0 || _sm_ptype == "MELEE");
    if (_sm_is_beam && (grid_terrain[_sm_u.grid_c][_sm_u.grid_r] == 3 || grid_terrain[_def.grid_c][_def.grid_r] == 3)) {
        _sm_raw = floor(_sm_raw * 0.75);
    }
    var _sm_alloy = variable_struct_exists(_sm_u, "alloy_id") ? _sm_u.alloy_id : "";
    if ((_sm_alloy == "alloy_hyperion_matrix" || _sm_alloy == "alloy_tachyon_superalloy") && _sm_is_beam) {
        _sm_raw = floor(_sm_raw * 1.15);
    } else if ((_sm_alloy == "alloy_depleted_actinide" || _sm_alloy == "alloy_solar_crimson") && (_sm_wtype == "BALLISTIC" || _sm_wtype == "MELEE" || _sm_wtype == "ORDNANCE")) {
        _sm_raw = floor(_sm_raw * 1.15);
    }
    var _sm_mun_id = variable_struct_exists(_sm_u, "munition_id") ? _sm_u.munition_id : "STD";
    if (_sm_mun_id != "STD") {
        var _sm_mun = scr_loadout_get_def(scr_loadout_get_munitions(), _sm_mun_id);
        _sm_raw = floor(_sm_raw * _sm_mun.dmg_mult);
    }
    _sm_raw = floor(_sm_raw * (1.0 + (_sm_u[$ "wpn_dmg_bonus"] ?? 0) + (_sm_is_beam ? (_sm_u[$ "beam_dmg_bonus"] ?? 0) : 0)));
    if (variable_struct_exists(_sm_u, "skill_dmg_buff") && _sm_u.skill_dmg_buff > 0) {
        _sm_raw = floor(_sm_raw * (1.0 + _sm_u.skill_dmg_buff));
    }
    if (variable_struct_get(_sm_u, "spirit_valor") ?? false) {
        _sm_raw = floor(_sm_raw * 2.0);
        _sm_u.spirit_valor = false;
    }
    var _sm_wm = clamp((_sm_u[$ "will"] ?? 100) / 100.0, 0.75, 1.50);
    var _sm_wd = clamp(100.0 / max(80.0, (_def[$ "will"] ?? 100)), 0.72, 1.15);
    _sm_raw = floor(_sm_raw * _sm_wm * _sm_wd);

    var _sm_aura = get_unit_ace_aura_mods(_sm_u);
    var _sm_doc_aura = get_unit_doctrine_aura_mods(_sm_u);
    var _sm_aura_pct = _sm_aura.dmg_pct + (_sm_is_beam ? _sm_aura.beam_dmg_pct : 0) + (_sm_is_melee ? _sm_aura.melee_dmg_pct : 0);
    var _sm_doc_pct = (_sm_doc_aura.dmg_pct / 100.0);
    if (_dist <= 2) _sm_doc_pct += (_sm_u[$ "doc_cqb_dmg_pct"] ?? 0.0);
    if (_dist >= 4) _sm_doc_pct += (_sm_u[$ "doc_sniper_t3_dmg_pct"] ?? 0.0);
    if (_elev_diff > 0) _sm_doc_pct += (_sm_u[$ "doc_high_ground_dmg_pct"] ?? 0.0);
    if (_is_flank || _is_rear) _sm_doc_pct += (_sm_u[$ "doc_flank_dmg_pct"] ?? 0.0);
    if ((_def[$ "ew_lock_stacks"] ?? 0) > 0) _sm_doc_pct += (_sm_u[$ "doc_vs_ew_locked_dmg_pct"] ?? 0.0);
    var _sm_def_heavy = (_def[$ "braced"] ?? false) || (_def[$ "is_objective_depot"] ?? false) || (_def[$ "is_boss"] ?? false) || ((_def[$ "mech_class"] ?? "") == "HEAVY");
    if (_sm_def_heavy) _sm_doc_pct += (_sm_u[$ "doc_vs_braced_heavy_dmg_pct"] ?? 0.0);
    _sm_raw = floor(_sm_raw * max(0.25, 1.0 + (_sm_aura_pct / 100.0) + _sm_doc_pct));
    if ((_sm_u[$ "ace_overdrive_turns"] ?? 0) > 0) {
        _sm_raw = floor(_sm_raw * (_sm_u[$ "ace_overdrive_dmg_mult"] ?? 1.0));
    }
    var _sm_fr = variable_struct_get(_sm_u, "former_rival_faction") ?? "";
    if ((variable_struct_get(_sm_u, "is_former_rival") ?? false) && _sm_fr != "") {
        if (scr_normalize_faction_key(variable_struct_get(_def, "faction_id") ?? "") == _sm_fr) {
            _sm_raw = floor(_sm_raw * 1.12);
        }
    }
    if (variable_instance_exists(id, "grid_hazards") && _def.grid_c >= 0 && _def.grid_c < grid_cols && _def.grid_r >= 0 && _def.grid_r < grid_rows) {
        if (grid_hazards[_def.grid_c][_def.grid_r] == 2) _sm_raw = floor(_sm_raw * 0.80);
    }

    var _sm_is_veh = (string_copy(string(variable_struct_get(_sm_u, "mech_type") ?? ""), 1, 4) == "veh_");
    var _def_is_veh = (string_copy(string(variable_struct_get(_def, "mech_type") ?? ""), 1, 4) == "veh_");
    var _sm_rico = false;
    if (!_sm_is_veh && _def_is_veh) {
        _sm_raw = floor(_sm_raw * 1.85);
    } else if (_sm_is_veh && !_def_is_veh) {
        var _def_elite = (variable_struct_get(_def, "is_masterwork") ?? false) || (_def.components.torso.max >= 650);
        var _rico_b = variable_struct_get(_def, "ricochet_bonus") ?? 0;
        if ((_def_elite || _rico_b > 0) && irandom(99) < min(85, (_def_elite ? 55 : 0) + _rico_b)) {
            _sm_rico = true;
            _sm_raw = 0;
        } else {
            _sm_raw = max(12, floor(_sm_raw * 0.40));
        }
    } else if (!_def_is_veh && (_sm_wtype == "BALLISTIC" || _sm_wtype == "ORDNANCE")) {
        var _rico_ms = variable_struct_get(_def, "ricochet_bonus") ?? 0;
        if (_rico_ms > 0 && irandom(99) < _rico_ms) {
            _sm_rico = true;
            _sm_raw = 0;
        }
    }
    if (_sm_rico) {
        return { hit: true, ricochet: true, raw: 0, mitigated: 0 };
    }

    var _cur_form = variable_instance_exists(id, "active_squad_formation") ? active_squad_formation : "NONE";
    var _sm_is_kin = (_sm_wtype == "BALLISTIC" || _sm_wtype == "KINETIC" || _sm_wtype == "ORDNANCE" || _sm_ptype == "KINETIC_CANNON" || _sm_ptype == "ROTARY_VULCAN" || _sm_ptype == "RAILGUN_SLUG");
    if (_sm_u.team == "ALLIED") {
        if (_cur_form == "SPEARHEAD_WEDGE" && (variable_struct_get(_sm_u, "formation_role_idx") ?? 0) == 0) _sm_raw = floor(_sm_raw * 1.12);
        else if (_cur_form == "SKIRMISH_ECW" && _sm_is_kin) _sm_raw = floor(_sm_raw * 0.92);
        var _anti_ship = scr_research_get_bonus("anti_ship_dmg");
        var _def_heavy_t = (variable_struct_exists(_def, "is_boss") && _def.is_boss)
            || (variable_struct_exists(_def, "mech_class") && (_def.mech_class == "HEAVY" || _def.mech_class == "ORBITAL" || _def.mech_class == "TURRET"))
            || (variable_struct_exists(_def, "is_objective_depot") && _def.is_objective_depot);
        if (_anti_ship > 0 && _def_heavy_t) _sm_raw = floor(_sm_raw * (1.0 + _anti_ship));
    }

    var _sm_arm_ign = _sm_u[$ "doc_armor_ignore_mult"] ?? 1.0;
    var _sm_eff_arm = floor(_eff_limb_armor * _sm_arm_ign);
    var _sm_mit = max(15, _sm_raw - _sm_eff_arm);
    var _def_al = variable_struct_exists(_def, "alloy_id") ? _def.alloy_id : "";
    if ((_def_al == "alloy_chobham_reactive" || _def_al == "alloy_adamantine_carbide") && (_sm_wtype == "BALLISTIC" || _sm_wtype == "ORDNANCE")) {
        _sm_mit = max(10, floor(_sm_mit * 0.80));
    } else if (_def_al == "alloy_vanguard_comp" || _def_al == "alloy_scrapper_slag") {
        _sm_mit = max(10, _sm_mit - 12);
    }
    if (variable_struct_exists(_def, "braced") && _def.braced) _sm_mit = max(10, floor(_sm_mit * 0.50));
    if (_def[$ "spirit_iron_wall"] ?? false) _sm_mit = max(5, floor(_sm_mit * 0.50));
    if ((_def[$ "ace_bastion_turns"] ?? 0) > 0) _sm_mit = max(5, floor(_sm_mit * max(0.10, 1.0 - ((_def[$ "ace_bastion_dmg_red_pct"] ?? 0) / 100.0))));
    _sm_mit = max(5, floor(_sm_mit * (_def[$ "doc_incoming_hull_dmg_mult"] ?? 1.0)));
    if (_def_reaction == "DEFEND") _sm_mit = max(5, floor(_sm_mit * 0.50));
    if (_def_cover == 2) _sm_mit = max(5, floor(_sm_mit * 0.70));
    else if (_def_cover == 1) _sm_mit = max(5, floor(_sm_mit * 0.85));

    var _sm_crit = 5 + (_is_rear ? 20 : (_is_flank ? 10 : 0)) + _weak_crit + _sm_aura.crit_pct + (((_sm_u[$ "ace_overdrive_turns"] ?? 0) > 0) ? (_sm_u[$ "ace_overdrive_crit_pct"] ?? 0) : 0);
    if (_sm_u.team == "ALLIED") {
        _sm_crit += ((variable_struct_get(_def, "ew_lock_stacks") ?? 0) * 10);
        if (_cur_form == "SPEARHEAD_WEDGE" && (variable_struct_get(_sm_u, "formation_role_idx") ?? 0) == 0) _sm_crit += 15;
    }
    if (variable_struct_exists(_sm_u, "crit_chance")) _sm_crit += _sm_u.crit_chance;
    if (variable_struct_exists(_sm_u, "mutated_traits") && is_array(_sm_u.mutated_traits) && array_contains(_sm_u.mutated_traits, "Ace Predator")) _sm_crit += 12;
    if (irandom(100) < _sm_crit) {
        var _sm_cmult = 1.5 + (_sm_u[$ "doc_crit_mult_bonus"] ?? 0.0);
        if (variable_struct_exists(_sm_u, "mutated_traits") && is_array(_sm_u.mutated_traits) && array_contains(_sm_u.mutated_traits, "Ace Predator")) _sm_cmult += 0.12;
        _sm_mit = floor(_sm_mit * _sm_cmult);
    }
    return { hit: true, ricochet: false, raw: _sm_raw, mitigated: _sm_mit };
};

start_battle_cinematic = function(_atk, _def, _wpn, _return_state = COMBAT_STATE.PLAYER_PHASE, _atk_stack_override = undefined, _def_stack_override = undefined, _atk_plan_override = undefined) {
    try_trigger_cross_character_banter(_atk, _def, true);
    var _def_reaction = variable_struct_exists(battle_cinematic, "def_reaction") ? battle_cinematic.def_reaction : "COUNTER";
    var _counter_wpn_ovr = variable_struct_exists(battle_cinematic, "counter_weapon_override") ? battle_cinematic.counter_weapon_override : undefined;
    // Reset Twin Attack & accumulator state at start of every cinematic invocation
    battle_cinematic.ap_heat_prepaid = false;
    battle_cinematic.preserve_atk_action = false;
    battle_cinematic.is_twin_attack = false;
    battle_cinematic.twin_wingman = undefined;
    battle_cinematic.twin_weapon = undefined;
    battle_cinematic.twin_anim_state = "idle";
    battle_cinematic.twin_anim_timer = 0;
    battle_cinematic.twin_dash_x = 0.0;
    battle_cinematic.twin_recoil_x = 0.0;
    battle_cinematic.twin_recoil_y = 0.0;
    battle_cinematic.twin_muzzle_flash_timer = 0;
    cinematic_speed_accum = 0.0;

    var _stance = variable_struct_exists(battle_cinematic, "clash_stance") ? battle_cinematic.clash_stance : "VOLLEY";
    var _is_twin_exec = false;
    var _twin_wing = undefined;
    var _twin_wpn = undefined;
    var _tw_sp_cost = 35;
    var _tw_bond_tier = { tier: 0, twin_dmg_pct: 0.0, twin_hit_pct: 0, guard_dmg_red_pct: 0.0 };

    if (_stance == "TWIN" && is_struct(_atk) && is_struct(_def)) {
        var _twin_info = get_twin_attack_partner(_atk, _def);
        if (_twin_info.eligible) {
            _is_twin_exec = true;
            _twin_wing = _twin_info.partner;
            _tw_sp_cost = _twin_info[$ "sp_cost"] ?? 35;
            _twin_wpn = _wpn;
            if (is_array(_twin_wing.weapons) && array_length(_twin_wing.weapons) > 0) {
                _twin_wpn = _twin_wing.weapons[0];
                for (var _twi = 1; _twi < array_length(_twin_wing.weapons); _twi++) {
                    if ((variable_struct_get(_twin_wing.weapons[_twi], "damage") ?? 0) > (variable_struct_get(_twin_wpn, "damage") ?? 0)) {
                        _twin_wpn = _twin_wing.weapons[_twi];
                    }
                }
            }
            _atk.sp_cur = max(0, (variable_struct_get(_atk, "sp_cur") ?? 55) - _tw_sp_cost);
            if (is_struct(_atk[$ "pilot_struct"]) && is_struct(_twin_wing[$ "pilot_struct"])) {
                _tw_bond_tier = scr_pilot_get_wingman_bond_tier(_atk.pilot_struct, _twin_wing.pilot_struct);
                scr_pilot_record_wingman_bond_action(_atk.pilot_struct, _twin_wing.pilot_struct, "TWIN_ATTACK");
            }
            if (is_array(_twin_wing.weapons) && array_length(_twin_wing.weapons) > 0) {
                var _tw_pick_w = undefined;
                var _tw_best_d = -1;
                for (var _twi2 = 0; _twi2 < array_length(_twin_wing.weapons); _twi2++) {
                    var _cand_tw = _twin_wing.weapons[_twi2];
                    if (can_unit_use_weapon(_twin_wing, _cand_tw, -1, _def, false).ok && (_cand_tw[$ "damage"] ?? 0) > _tw_best_d) {
                        _tw_best_d = _cand_tw[$ "damage"] ?? 0;
                        _tw_pick_w = _cand_tw;
                    }
                }
                if (is_struct(_tw_pick_w)) _twin_wpn = _tw_pick_w;
            }
            consume_unit_weapon_resources(_twin_wing, _twin_wpn);
            trigger_dual_srw_cutin(_atk, _twin_wing, "TWIN COMBO // SYNCHRONIZED STRIKE");
        } else {
            _stance = "VOLLEY";
            battle_cinematic.clash_stance = "VOLLEY";
    battle_cinematic.def_reaction = "COUNTER";
    battle_cinematic.counter_weapon_override = undefined;
        }
    }

    if (!cinematic_combat_enabled) {
        if (_is_twin_exec && !is_undefined(_twin_wing) && !is_undefined(_twin_wpn)) {
            var _dist_nd = calculate_distance(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
            var _hit_nd = clamp(calculate_hit_chance(_atk, _def, _dist_nd, _wpn) + _tw_bond_tier.twin_hit_pct, 5, 99);
            if ((variable_struct_get(_atk, "spirit_bullseye") ?? false) || (variable_struct_get(_twin_wing, "spirit_bullseye") ?? false)) {
                _hit_nd = 100;
                _atk.spirit_bullseye = false;
                _twin_wing.spirit_bullseye = false;
                add_log("[SPIRIT: BULLSEYE] " + _atk.callsign + " locked firing solution (100% HIT)!");
            }
            if ((_def[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
                _hit_nd = 0;
                add_log("[PERFECT DODGE] " + _def.callsign + " phased through incoming volley!");
            } else if (variable_struct_get(_def, "spirit_mirage") ?? false) {
                _hit_nd = 0;
                _def.spirit_mirage = false;
                add_log("[SPIRIT: MIRAGE] " + _def.callsign + " triggered afterimage evasion (AUTO-DODGE)!");
            }
            var _atk_sq_nd = (_atk.squad_type == "PLATOON_3") ? ((_atk.squad_members_count == 3) ? 1.0 : ((_atk.squad_members_count == 2) ? 0.75 : 0.50)) : 1.0;
            var _wing_sq_nd = (_twin_wing.squad_type == "PLATOON_3") ? ((_twin_wing.squad_members_count == 3) ? 1.0 : ((_twin_wing.squad_members_count == 2) ? 0.75 : 0.50)) : 1.0;
            var _atk_raw_nd = floor((_wpn.damage + irandom_range(-15, 20)) * _atk_sq_nd);
            var _wing_raw_nd = floor((_twin_wpn.damage + irandom_range(-15, 20)) * _wing_sq_nd);
            var _comb_raw_nd = floor((_atk_raw_nd + _wing_raw_nd) * 1.65);
            if (_tw_bond_tier.twin_dmg_pct > 0) {
                _comb_raw_nd = floor(_comb_raw_nd * (1.0 + _tw_bond_tier.twin_dmg_pct));
            }
            spawn_twin_non_duel_projectiles(_atk, _twin_wing, _def, _wpn, _twin_wpn, _hit_nd, _comb_raw_nd, _tw_sp_cost);
        } else if (is_array(_atk_stack_override) && array_length(_atk_stack_override) > 1) {
            var _dist_nd = calculate_distance(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
            var _spawned_lead_nd = false;
            for (var _nsi = 0; _nsi < array_length(_atk_stack_override); _nsi++) {
                var _ns_u = _atk_stack_override[_nsi];
                if (!is_struct(_ns_u) || (_ns_u[$ "is_destroyed"] ?? false) || (_ns_u[$ "braced"] ?? false)) continue;
                var _ns_w = (_ns_u == _atk) ? _wpn : select_smart_context_weapon(_ns_u, _def, _dist_nd, "AUTO");
                if (is_struct(_ns_w) && (_ns_u == _atk || can_unit_use_weapon(_ns_u, _ns_w, _dist_nd, _def, false).ok)) {
                    legacy_spawn_combat_projectile(_ns_u, _def, _ns_w, _def_reaction, _counter_wpn_ovr, (_ns_u == _atk));
                    if (_ns_u == _atk) _spawned_lead_nd = true;
                }
            }
            if (!_spawned_lead_nd) legacy_spawn_combat_projectile(_atk, _def, _wpn, _def_reaction, _counter_wpn_ovr, true);
        } else {
            legacy_spawn_combat_projectile(_atk, _def, _wpn, _def_reaction, _counter_wpn_ovr, true);
        }
        battle_cinematic.clash_stance = "VOLLEY";
        battle_cinematic.def_reaction = "COUNTER";
        battle_cinematic.counter_weapon_override = undefined;
        return;
    }
    var _should_duel_sc = should_play_srw_duel(_atk, _def, _is_twin_exec);
    if (!_should_duel_sc && is_array(_atk_plan_override)) {
        for (var _dpi = 0; _dpi < array_length(_atk_plan_override); _dpi++) {
            var _dpu = _atk_plan_override[_dpi].unit;
            if (should_play_srw_duel(_dpu, _def, _is_twin_exec)) {
                _should_duel_sc = true;
                break;
            }
        }
    } else if (!_should_duel_sc && is_array(_atk_stack_override)) {
        for (var _dsi = 0; _dsi < array_length(_atk_stack_override); _dsi++) {
            if (should_play_srw_duel(_atk_stack_override[_dsi], _def, _is_twin_exec)) {
                _should_duel_sc = true;
                break;
            }
        }
    }
    if (!_should_duel_sc) {
        if (is_array(_atk_stack_override) && array_length(_atk_stack_override) > 1) {
            var _dist_nd2 = calculate_distance(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
            var _spawned_lead_nd2 = false;
            for (var _nsi2 = 0; _nsi2 < array_length(_atk_stack_override); _nsi2++) {
                var _ns_u2 = _atk_stack_override[_nsi2];
                if (!is_struct(_ns_u2) || (_ns_u2[$ "is_destroyed"] ?? false) || (_ns_u2[$ "braced"] ?? false)) continue;
                var _ns_w2 = (_ns_u2 == _atk) ? _wpn : select_smart_context_weapon(_ns_u2, _def, _dist_nd2, "AUTO");
                if (is_struct(_ns_w2) && (_ns_u2 == _atk || can_unit_use_weapon(_ns_u2, _ns_w2, _dist_nd2, _def, false).ok)) {
                    legacy_spawn_combat_projectile(_ns_u2, _def, _ns_w2, _def_reaction, _counter_wpn_ovr, (_ns_u2 == _atk));
                    if (_ns_u2 == _atk) _spawned_lead_nd2 = true;
                }
            }
            if (!_spawned_lead_nd2) legacy_spawn_combat_projectile(_atk, _def, _wpn, _def_reaction, _counter_wpn_ovr, true);
        } else {
            legacy_spawn_combat_projectile(_atk, _def, _wpn, _def_reaction, _counter_wpn_ovr, true);
        }
        battle_cinematic.clash_stance = "VOLLEY";
        battle_cinematic.def_reaction = "COUNTER";
        battle_cinematic.counter_weapon_override = undefined;
        return;
    }

    // Trigger SRW-style Cut-In Flash strictly for Rival / Named Ace / Boss clashes (regular grunts stay portrait-free)
    if (!_is_twin_exec && is_struct(_atk)) {
        var _is_ace_atk = (variable_struct_get(_atk, "is_pilot_ace") ?? false) || (variable_struct_get(_atk, "is_custom_ace") ?? false) || ((_atk[$ "will"] ?? 100) >= 130) || ((_atk[$ "ace_overdrive_turns"] ?? 0) > 0);
        var _is_rival_atk = (variable_struct_get(_atk, "is_named_rival") ?? false) || (variable_struct_get(_atk, "is_nemesis") ?? false);
        var _is_boss_atk = (variable_struct_get(_atk, "is_boss") ?? false);
        if (_is_ace_atk || _is_rival_atk || _is_boss_atk) {
            var _ci_tag = _is_boss_atk ? "BOSS ENGAGEMENT" : (_is_rival_atk ? "NEMESIS RIVAL" : "ACE CUT-IN");
            trigger_srw_cutin(_atk, _ci_tag, "");
        }
    }

    var _dist = calculate_distance(_atk.grid_c, _atk.grid_r, _def.grid_c, _def.grid_r);
    var _hit_chance = calculate_hit_chance(_atk, _def, _dist, _wpn);
    if (_is_twin_exec && _tw_bond_tier.twin_hit_pct > 0) {
        _hit_chance = clamp(_hit_chance + _tw_bond_tier.twin_hit_pct, 5, 99);
    }
    if (_atk.team == "ALLIED") {
        if (_stance == "CHARGE") _hit_chance = clamp(_hit_chance + 10, 5, 99);
    }

    // SRW Spirit Commands: BULLSEYE (100% Hit), MIRAGE (Auto-Dodge) & Ace Perfect Dodge
    var _used_bullseye = false;
    var _used_mirage = false;
    var _used_ace_dodge = false;
    if (variable_struct_get(_atk, "spirit_strike") ?? (variable_struct_get(_atk, "spirit_bullseye") ?? false)) {
        _hit_chance = 100;
        _atk.spirit_bullseye = false;
        _atk.spirit_strike = false;
        _used_bullseye = true;
        add_log("[SPIRIT: STRIKE] " + _atk.callsign + " locked firing solution (100% HIT)!");
    }
    if ((_def[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
        _hit_chance = 0;
        _used_ace_dodge = true;
        add_log("[PERFECT DODGE] " + _def.callsign + " phased through incoming volley!");
    } else if ((variable_struct_get(_def, "spirit_flash") ?? false) || (variable_struct_get(_def, "spirit_mirage") ?? false)) {
        _hit_chance = 0;
        _def.spirit_mirage = false;
        _def.spirit_flash = false;
        _used_mirage = true;
        add_log("[SPIRIT: FLASH] " + _def.callsign + " triggered afterimage evasion (AUTO-DODGE)!");
    }

    var _roll = irandom_range(1, 100);
    if (_def_reaction == "EVADE" && !_used_bullseye && !_used_mirage && !_used_ace_dodge) {
        _hit_chance = clamp(floor(_hit_chance * 0.50), 5, 95);
    }
    var _is_hit = (_used_mirage || _used_ace_dodge) ? false : (_used_bullseye ? true : (_roll <= _hit_chance));
    var _atk_aura = get_unit_ace_aura_mods(_atk);
    var _def_aura = get_unit_ace_aura_mods(_def);

    // Single Unified HP Bar: all hits route to main hull ("torso")
    var _hit_part = "torso";

    // Platoon Volley Scaling: 100% at 3/3, 75% at 2/3, 50% at 1/3
    var _squad_mult = 1.0;
    if (_atk.squad_type == "PLATOON_3") {
        _squad_mult = (_atk.squad_members_count == 3) ? 1.0 : ((_atk.squad_members_count == 2) ? 0.75 : 0.50);
    }
    var _raw_dmg = floor((_wpn.damage + irandom_range(-15, 20)) * _squad_mult);
    if (_is_twin_exec && !is_undefined(_twin_wing) && !is_undefined(_twin_wpn)) {
        var _wing_sq_m = (_twin_wing.squad_type == "PLATOON_3") ? ((_twin_wing.squad_members_count == 3) ? 1.0 : ((_twin_wing.squad_members_count == 2) ? 0.75 : 0.50)) : 1.0;
        var _wing_raw = floor((_twin_wpn.damage + irandom_range(-15, 20)) * _wing_sq_m);
        _raw_dmg = floor((_raw_dmg + _wing_raw) * 1.65);
        if (_tw_bond_tier.twin_dmg_pct > 0) {
            _raw_dmg = floor(_raw_dmg * (1.0 + _tw_bond_tier.twin_dmg_pct));
        }
    }
    if (_atk.team == "ALLIED") {
        if (_stance == "CHARGE") _raw_dmg = floor(_raw_dmg * 1.20);
        else if (_stance == "DEFEND") _raw_dmg = floor(_raw_dmg * 0.80);
    }

    // Directional Facing Damage Multipliers (Goal F: Flanking & Rear Ambush)
    var _inc_dir = iso_get_facing(_def.grid_c, _def.grid_r, _atk.grid_c, _atk.grid_r);
    var _is_rear = (_inc_dir == (_def.facing + 2) % 4);
    var _is_flank = (_inc_dir == (_def.facing + 1) % 4 || _inc_dir == (_def.facing + 3) % 4);
    var _flank_tag = "";
    if (_is_rear) {
        _raw_dmg = floor(_raw_dmg * 1.40);
        _flank_tag = "[REAR AMBUSH +40%]";
    } else if (_is_flank) {
        _raw_dmg = floor(_raw_dmg * 1.20);
        _flank_tag = "[FLANK SHOT +20%]";
    }

    // High Ground Elevation Damage Bonus (+15% per tier above defender)
    var _elev_diff = _atk.elev - _def.elev;
    var _elev_tag = "";
    if (_elev_diff > 0) {
        _raw_dmg = floor(_raw_dmg * (1.0 + (_elev_diff * 0.15)));
        _elev_tag = "[HIGH GROUND +" + string(_elev_diff * 15) + "%]";
    }

    // Pillar 2: Sintered Alloy Combat Passives & Water Beam Attenuation
    var _wpn_type = (is_struct(_wpn) && variable_struct_exists(_wpn, "type")) ? string_upper(_wpn.type) : "BALLISTIC";
    if ((_wpn_type == "ENERGY" || _wpn_type == "BEAM" || _wpn_type == "PLASMA") && (grid_terrain[_atk.grid_c][_atk.grid_r] == 3 || grid_terrain[_def.grid_c][_def.grid_r] == 3)) {
        _raw_dmg = floor(_raw_dmg * 0.75);
        add_log("[WATER DISPERSION] Beam/Energy attenuated -25% by aquatic vapor!");
    }
    var _atk_alloy = variable_struct_exists(_atk, "alloy_id") ? _atk.alloy_id : "";
    if ((_atk_alloy == "alloy_hyperion_matrix" || _atk_alloy == "alloy_tachyon_superalloy") && (_wpn_type == "ENERGY" || _wpn_type == "BEAM" || _wpn_type == "PLASMA")) {
        _raw_dmg = floor(_raw_dmg * 1.15);
    } else if ((_atk_alloy == "alloy_depleted_actinide" || _atk_alloy == "alloy_solar_crimson") && (_wpn_type == "BALLISTIC" || _wpn_type == "MELEE" || _wpn_type == "ORDNANCE")) {
        _raw_dmg = floor(_raw_dmg * 1.15);
    }
    var _atk_mun_id = variable_struct_exists(_atk, "munition_id") ? _atk.munition_id : "STD";
    if (_atk_mun_id != "STD") {
        var _atk_mun = scr_loadout_get_def(scr_loadout_get_munitions(), _atk_mun_id);
        _raw_dmg = floor(_raw_dmg * _atk_mun.dmg_mult);
    }
    var _s_ptype = string_upper(string(_wpn[$ "proj_type"] ?? ""));
    var _s_is_beam = (_wpn_type == "ENERGY" || _wpn_type == "BEAM" || _wpn_type == "PLASMA" || string_pos("BEAM", _s_ptype) > 0 || string_pos("PLASMA", _s_ptype) > 0 || string_pos("TACHYON", _s_ptype) > 0);
    var _s_is_melee = (_wpn_type == "MELEE" || string_pos("MELEE", _wpn_type) > 0 || _s_ptype == "MELEE");
    _raw_dmg = floor(_raw_dmg * (1.0 + (_atk[$ "wpn_dmg_bonus"] ?? 0) + (_s_is_beam ? (_atk[$ "beam_dmg_bonus"] ?? 0) : 0)));
    if (variable_struct_exists(_atk, "skill_dmg_buff") && _atk.skill_dmg_buff > 0) {
        _raw_dmg = floor(_raw_dmg * (1.0 + _atk.skill_dmg_buff));
    }
    // SRW Spirit Command: VALOR (1.5x Damage) & 130+ Will Overdrive (+15% Damage)
    if (variable_struct_get(_atk, "spirit_valor") ?? false) {
        _raw_dmg = floor(_raw_dmg * 2.0);
        _atk.spirit_valor = false;
        add_log("[SPIRIT: VALOR] " + _atk.callsign + " unleashed 2.0x Full-Power Strike!");
    }
    var _will_dmg_mult_r = clamp((_atk[$ "will"] ?? 100) / 100.0, 0.75, 1.50);
    var _will_def_mult_r = clamp(100.0 / max(80.0, (_def[$ "will"] ?? 100)), 0.72, 1.15);
    _raw_dmg = floor(_raw_dmg * _will_dmg_mult_r * _will_def_mult_r);
    var _s_aura_dmg_pct = _atk_aura.dmg_pct + (_s_is_beam ? _atk_aura.beam_dmg_pct : 0) + (_s_is_melee ? _atk_aura.melee_dmg_pct : 0);
    var _s_doc_aura = get_unit_doctrine_aura_mods(_atk);
    var _s_doc_dmg_pct = (_s_doc_aura.dmg_pct / 100.0);
    if (_dist <= 2) _s_doc_dmg_pct += (_atk[$ "doc_cqb_dmg_pct"] ?? 0.0);
    if (_dist >= 4) _s_doc_dmg_pct += (_atk[$ "doc_sniper_t3_dmg_pct"] ?? 0.0);
    if (_elev_diff > 0) _s_doc_dmg_pct += (_atk[$ "doc_high_ground_dmg_pct"] ?? 0.0);
    if (_is_flank || _is_rear) _s_doc_dmg_pct += (_atk[$ "doc_flank_dmg_pct"] ?? 0.0);
    if ((_def[$ "ew_lock_stacks"] ?? 0) > 0) _s_doc_dmg_pct += (_atk[$ "doc_vs_ew_locked_dmg_pct"] ?? 0.0);
    var _s_def_heavy_or_br = (_def[$ "braced"] ?? false) || (_def[$ "is_objective_depot"] ?? false) || (_def[$ "is_boss"] ?? false) || ((_def[$ "mech_class"] ?? "") == "HEAVY");
    if (_s_def_heavy_or_br) _s_doc_dmg_pct += (_atk[$ "doc_vs_braced_heavy_dmg_pct"] ?? 0.0);
    _raw_dmg = floor(_raw_dmg * max(0.25, 1.0 + (_s_aura_dmg_pct / 100.0) + _s_doc_dmg_pct));
    if ((_atk[$ "ace_overdrive_turns"] ?? 0) > 0) {
        _raw_dmg = floor(_raw_dmg * (_atk[$ "ace_overdrive_dmg_mult"] ?? 1.0));
    }
    // Pass B: [FORMER RIVAL] Brig-Recruited Ace deals +12% DMG vs. their former faction
    var _atk_fr_fac = variable_struct_get(_atk, "former_rival_faction") ?? "";
    if ((variable_struct_get(_atk, "is_former_rival") ?? false) && _atk_fr_fac != "") {
        var _def_fac_n = scr_normalize_faction_key(variable_struct_get(_def, "faction_id") ?? "");
        if (_def_fac_n == _atk_fr_fac) {
            _raw_dmg = floor(_raw_dmg * 1.12);
        }
    }
    // Pass F: Crater Cover Hazard (-20% Incoming DMG)
    if (variable_instance_exists(id, "grid_hazards") && _def.grid_c >= 0 && _def.grid_c < grid_cols && _def.grid_r >= 0 && _def.grid_r < grid_rows) {
        if (grid_hazards[_def.grid_c][_def.grid_r] == 2) {
            _raw_dmg = floor(_raw_dmg * 0.80);
        }
    }
    // Pass F: Adjacent Wingman Support Fire (+25% follow-up once per wingman per turn)
    if (_atk.team == "ALLIED" && _def.team == "HOSTILE") {
        for (var wgi = 0; wgi < array_length(units); wgi++) {
            var _wgu = units[wgi];
            if (_wgu != _atk && _wgu.team == "ALLIED" && !_wgu.is_destroyed && !(variable_struct_get(_wgu, "support_fire_used") ?? false)) {
                var _wg_d = abs(_wgu.grid_c - _atk.grid_c) + abs(_wgu.grid_r - _atk.grid_r);
                if (_wg_d <= 2) {
                    _wgu.support_fire_used = true;
                    _raw_dmg = floor(_raw_dmg * 1.25);
                    add_log("[WINGMAN SUPPORT] " + _wgu.callsign + " synced follow-up fire (+25% DMG)!");
                    break;
                }
            }
        }
    }

    // Gihren's Greed Mobile Suit Supremacy + S/A-Tier Armor Ricochet vs Era-0 Conventional Vehicles!
    var _atk_is_veh = (string_copy(string(variable_struct_get(_atk, "mech_type") ?? ""), 1, 4) == "veh_");
    var _def_is_veh = (string_copy(string(variable_struct_get(_def, "mech_type") ?? ""), 1, 4) == "veh_");
    var _is_ricochet = false;
    if (!_atk_is_veh && _def_is_veh) {
        _raw_dmg = floor(_raw_dmg * 1.85);
        _hit_chance = clamp(_hit_chance + 15, 5, 99);
    } else if (_atk_is_veh && !_def_is_veh) {
        var _def_is_elite_armor = (variable_struct_get(_def, "is_masterwork") ?? false) || (_def.components.torso.max >= 650);
        var _rico_b = variable_struct_get(_def, "ricochet_bonus") ?? 0;
        if (_is_hit && (_def_is_elite_armor || _rico_b > 0) && irandom(99) < min(85, (_def_is_elite_armor ? 55 : 0) + _rico_b)) {
            _is_ricochet = true;
            _raw_dmg = 0;
        } else {
            _raw_dmg = max(12, floor(_raw_dmg * 0.40));
        }
    } else if (!_def_is_veh && _is_hit && (_wpn_type == "BALLISTIC" || _wpn_type == "ORDNANCE")) {
        // Custom Crucible KINETIC_RICOCHET Alloy Trait: deflects ballistic rounds even from rival Mobile Suits!
        var _rico_ms = variable_struct_get(_def, "ricochet_bonus") ?? 0;
        if (_rico_ms > 0 && irandom(99) < _rico_ms) {
            _is_ricochet = true;
            _raw_dmg = 0;
        }
    }
    // Wave 2 Pass K: Squadron Formation Damage Modifiers
    var _cur_form_sb = variable_instance_exists(id, "active_squad_formation") ? active_squad_formation : "NONE";
    var _w_proj_up = variable_struct_exists(_wpn, "proj_type") ? string_upper(_wpn.proj_type) : "";
    var _is_kin_wpn = (_wpn_type == "BALLISTIC" || _wpn_type == "KINETIC" || _wpn_type == "ORDNANCE" || _w_proj_up == "KINETIC_CANNON" || _w_proj_up == "ROTARY_VULCAN" || _w_proj_up == "RAILGUN_SLUG");
    if (_atk.team == "ALLIED") {
        if (_cur_form_sb == "SPEARHEAD_WEDGE" && (variable_struct_get(_atk, "formation_role_idx") ?? 0) == 0) {
            _raw_dmg = floor(_raw_dmg * 1.12);
        } else if (_cur_form_sb == "SKIRMISH_ECW" && _is_kin_wpn) {
            _raw_dmg = floor(_raw_dmg * 0.92);
        }
    }

    // Anti-Ship & Fortified Ordnance Research Hook (tech_wpn_anti_ship_torpedo)
    if (_atk.team == "ALLIED") {
        var _anti_ship = scr_research_get_bonus("anti_ship_dmg");
        var _def_is_heavy = (variable_struct_exists(_def, "is_boss") && _def.is_boss)
            || (variable_struct_exists(_def, "mech_class") && (_def.mech_class == "HEAVY" || _def.mech_class == "ORBITAL" || _def.mech_class == "TURRET"))
            || (variable_struct_exists(_def, "is_objective_depot") && _def.is_objective_depot);
        if (_anti_ship > 0 && _def_is_heavy) {
            _raw_dmg = floor(_raw_dmg * (1.0 + _anti_ship));
        }
    }

    // Mitigation Calculation with Brace Stance, Blueprint Weakness Intel & Vanguard Screening (Refined Combat System)
    var _limb = variable_struct_get(_def.components, _hit_part);
    var _is_braced = variable_struct_exists(_def, "braced") && _def.braced;
    var _def_shred_f_s = max(0.25, 1.0 - ((_def[$ "ace_armor_shred_pct"] ?? 0) / 100.0));
    var _def_aura_arm_f_s = max(0.25, 1.0 + (_def_aura.armor_pct / 100.0));
    var _s_arm_doc_mult = _atk[$ "doc_armor_ignore_mult"] ?? 1.0;
    var _eff_limb_armor = floor(_limb.armor * _s_arm_doc_mult * _def_shred_f_s * _def_aura_arm_f_s);
    var _weak_crit = 0;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "blueprint_weakness_bonuses") && is_struct(obj_GameManager.blueprint_weakness_bonuses)) {
        if (_atk.team == "HOSTILE" && _def.team == "ALLIED") {
            var _def_bpid = variable_struct_get(_def, "blueprint_id") ?? "";
            if (_def_bpid != "" && variable_struct_exists(obj_GameManager.blueprint_weakness_bonuses, _def_bpid)) {
                _eff_limb_armor = floor(_eff_limb_armor * 0.80); // +20% AP
                _weak_crit = 15;                                 // +15% Crit
                add_log("[WEAKNESS INTEL] Hostiles exploited leaked telemetry on " + _def.callsign + " (+15% Crit, +20% AP)!");
            }
        } else if (_atk.team == "ALLIED" && _def.team == "HOSTILE") {
            var _wkb_id_a = variable_struct_get(_def, "knockoff_source_id") ?? (variable_struct_get(_def, "blueprint_id") ?? "");
            if (_wkb_id_a != "" && variable_struct_exists(obj_GameManager.blueprint_weakness_bonuses, _wkb_id_a)) {
                _eff_limb_armor = floor(_eff_limb_armor * 0.80);
                _weak_crit = 15;
            }
        }
    }
    var _mitigated_dmg = _is_ricochet ? 0 : max(15, _raw_dmg - (_is_twin_exec ? floor(_eff_limb_armor * 0.65) : _eff_limb_armor));
    var _def_alloy = variable_struct_exists(_def, "alloy_id") ? _def.alloy_id : "";
    if ((_def_alloy == "alloy_chobham_reactive" || _def_alloy == "alloy_adamantine_carbide") && (_wpn_type == "BALLISTIC" || _wpn_type == "ORDNANCE")) {
        _mitigated_dmg = max(10, floor(_mitigated_dmg * 0.80));
    } else if (_def_alloy == "alloy_vanguard_comp" || _def_alloy == "alloy_scrapper_slag") {
        _mitigated_dmg = max(10, _mitigated_dmg - 12);
    }
    if (_is_braced) {
        _mitigated_dmg = max(10, floor(_mitigated_dmg * 0.50));
    }
    if (_def[$ "spirit_iron_wall"] ?? false) {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.50));
    }
    if ((_def[$ "ace_bastion_turns"] ?? 0) > 0) {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * max(0.10, 1.0 - ((_def[$ "ace_bastion_dmg_red_pct"] ?? 0) / 100.0))));
    }
    _mitigated_dmg = max(5, floor(_mitigated_dmg * (_def[$ "doc_incoming_hull_dmg_mult"] ?? 1.0)));
    if (_def_reaction == "DEFEND") {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.50));
    }
    // Wave 2 Pass K: AEGIS_PHALANX (+12% Armor DMG reduction when adjacent to ally & power_output >= 10)
    if (_def.team == "ALLIED" && _cur_form_sb == "AEGIS_PHALANX" && (variable_struct_get(_def, "power_output") ?? 12) >= 10) {
        var _has_adj_ally = false;
        for (var _ai_f = 0; _ai_f < array_length(units); _ai_f++) {
            var _au_f = units[_ai_f];
            if (_au_f != _def && _au_f.team == "ALLIED" && !_au_f.is_destroyed && calculate_distance(_au_f.grid_c, _au_f.grid_r, _def.grid_c, _def.grid_r) <= 1) {
                _has_adj_ally = true;
                break;
            }
        }
        if (_has_adj_ally) {
            _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.88));
        }
    }
    // Wave 2 Pass K: Carrier Overwatch CIWS (-45% hostile MICRO_MISSILE damage)
    if (variable_instance_exists(id, "carrier_overwatch_turns") && carrier_overwatch_turns > 0 && _atk.team == "HOSTILE" && (_w_proj_up == "MICRO_MISSILE" || string_pos("MISSILE", _w_proj_up) > 0)) {
        _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.55));
        scr_audio_play_sfx(snd_weapon_vulcan, 0.9, 0.08);
        var _cx_f = iso_to_screen_x(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom);
        var _cy_f = iso_to_screen_y(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom);
        array_push(ciws_flak_fx, { tx: _cx_f, ty: _cy_f, timer: 28, max_timer: 28 });
        add_log("[OVERWATCH CIWS] Hephaestus flak curtain shredded hostile missiles (-45% DMG)!");
    }

    // Vanguard Screening & Interception:
    // Direct fire (non-artillery/missiles) aimed at rear support line is intercepted by frontline Vanguard!
    var _is_artillery_or_missile = (_wpn.range_max >= 4 || _wpn.proj_type == "MICRO_MISSILE" || _wpn.proj_type == "MISSILE");
    var _def_stk_check = !is_undefined(_def_stack_override) ? _def_stack_override : get_stack_at_tile(_def.grid_c, _def.grid_r, _def.team);
    if (!_is_artillery_or_missile && variable_struct_exists(_def, "formation_slot") && _def.formation_slot >= 3) {
        for (var vi = 0; vi < array_length(_def_stk_check); vi++) {
            var _vu = _def_stk_check[vi];
            if (!_vu.is_destroyed && variable_struct_exists(_vu, "formation_slot") && _vu.formation_slot < 3) {
                _def = _vu;
                _limb = variable_struct_get(_def.components, _hit_part);
                _def_aura = get_unit_ace_aura_mods(_def);
                var _eff_v_armor = floor((_is_twin_exec ? floor(_limb.armor * 0.65) : _limb.armor) * _s_arm_doc_mult * max(0.25, 1.0 - ((_def[$ "ace_armor_shred_pct"] ?? 0) / 100.0)) * max(0.25, 1.0 + (_def_aura.armor_pct / 100.0)));
                _mitigated_dmg = max(15, _raw_dmg - _eff_v_armor);
                if (variable_struct_exists(_def, "braced") && _def.braced) {
                    _mitigated_dmg = max(10, floor(_mitigated_dmg * 0.60));
                }
                if ((_def[$ "ace_bastion_turns"] ?? 0) > 0) {
                    _mitigated_dmg = max(5, floor(_mitigated_dmg * max(0.10, 1.0 - ((_def[$ "ace_bastion_dmg_red_pct"] ?? 0) / 100.0))));
                }
                _mitigated_dmg = max(5, floor(_mitigated_dmg * (_def[$ "doc_incoming_hull_dmg_mult"] ?? 1.0)));
                add_log("[VANGUARD SCREEN] " + _vu.callsign + " intercepted incoming fire aimed at rear support line!");
                break;
            }
        }
    }

    // Cover Mitigation
    var _def_cover = grid_cover[_def.grid_c][_def.grid_r];
    if (_def_cover == 2) _mitigated_dmg = floor(_mitigated_dmg * 0.70);
    else if (_def_cover == 1) _mitigated_dmg = floor(_mitigated_dmg * 0.85);

    // Critical Hit Roll (5% base + 15% if flank/rear + EW Lock + Spearhead + Weakness Intel + Ace Aura/Overdrive)
    var _crit_chance = 5 + (_is_rear ? 20 : (_is_flank ? 10 : 0)) + _weak_crit + _atk_aura.crit_pct + (((_atk[$ "ace_overdrive_turns"] ?? 0) > 0) ? (_atk[$ "ace_overdrive_crit_pct"] ?? 0) : 0);
    if (_atk.team == "ALLIED") {
        _crit_chance += ((variable_struct_get(_def, "ew_lock_stacks") ?? 0) * 10);
        if (_cur_form_sb == "SPEARHEAD_WEDGE" && (variable_struct_get(_atk, "formation_role_idx") ?? 0) == 0) {
            _crit_chance += 15;
        }
    }
    if (variable_struct_exists(_atk, "crit_chance")) _crit_chance += _atk.crit_chance;
    if (variable_struct_exists(_atk, "mutated_traits") && is_array(_atk.mutated_traits)) {
        if (array_contains(_atk.mutated_traits, "Ace Predator")) {
            _crit_chance += 12;
        }
    }
    if (_atk.team == "HOSTILE" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_difficulty_profile")) {
        _crit_chance = max(0, _crit_chance + obj_GameManager.get_difficulty_profile().enemy_crit_add);
    }
    var _is_crushing = (irandom(100) < _crit_chance);
    if (_is_crushing) {
        var _s_crit_mult = 1.5 + (_atk[$ "doc_crit_mult_bonus"] ?? 0.0);
        if (variable_struct_exists(_atk, "mutated_traits") && is_array(_atk.mutated_traits) && array_contains(_atk.mutated_traits, "Ace Predator")) {
            _s_crit_mult += 0.12;
        }
        _mitigated_dmg = floor(_mitigated_dmg * _s_crit_mult);
    }

    // A-153: Aggregate stackmate salvo damage in 2D duels for VOLLEY stacks
    if (!_is_twin_exec) {
        var _salvo_mates = [];
        if (is_array(_atk_plan_override) && array_length(_atk_plan_override) > 1) {
            for (var _spi = 0; _spi < array_length(_atk_plan_override); _spi++) {
                var _sp_entry = _atk_plan_override[_spi];
                if (is_struct(_sp_entry) && is_struct(_sp_entry[$ "unit"]) && _sp_entry.unit != _atk && is_struct(_sp_entry[$ "weapon"])) {
                    array_push(_salvo_mates, _sp_entry);
                }
            }
        } else if (is_array(_atk_stack_override) && array_length(_atk_stack_override) > 1) {
            for (var _ssi = 0; _ssi < array_length(_atk_stack_override); _ssi++) {
                var _ss_u = _atk_stack_override[_ssi];
                if (!is_struct(_ss_u) || _ss_u == _atk || (_ss_u[$ "is_destroyed"] ?? false) || (_ss_u[$ "braced"] ?? false)) continue;
                var _ss_w = select_smart_context_weapon(_ss_u, _def, _dist, "AUTO");
                if (is_struct(_ss_w)) {
                    array_push(_salvo_mates, { unit: _ss_u, weapon: _ss_w });
                }
            }
        }
        if (array_length(_salvo_mates) > 0) {
            var _salvo_extra_raw = 0;
            var _salvo_extra_mit = 0;
            var _salvo_hits = 0;
            var _base_arm_for_mates = floor(_limb.armor * _def_shred_f_s * _def_aura_arm_f_s);
            for (var _smi = 0; _smi < array_length(_salvo_mates); _smi++) {
                var _sm_it = _salvo_mates[_smi];
                var _sm_res = calc_stackmate_salvo_hit(_sm_it.unit, _def, _sm_it.weapon, _dist, _stance, _def_reaction, _used_mirage, _used_ace_dodge, _is_rear, _is_flank, _elev_diff, _base_arm_for_mates, _weak_crit, _def_cover);
                if (_sm_res.hit && !_sm_res.ricochet && _sm_res.mitigated > 0) {
                    _salvo_extra_raw += _sm_res.raw;
                    _salvo_extra_mit += _sm_res.mitigated;
                    _salvo_hits++;
                }
            }
            if (_salvo_hits > 0) {
                if (!_is_hit || _is_ricochet) {
                    _raw_dmg = _salvo_extra_raw;
                    _mitigated_dmg = _salvo_extra_mit;
                    _is_hit = true;
                    _is_ricochet = false;
                } else {
                    _raw_dmg += _salvo_extra_raw;
                    _mitigated_dmg += _salvo_extra_mit;
                }
                add_log("[STACK SALVO] +" + string(_salvo_hits) + " stackmate hit(s) added +" + string(_salvo_extra_mit) + " DMG to 2D duel salvo!");
            }
        }
    }

    // Wingman Support Defense (Pass K + R2 Bond Synergy)
    if (_is_hit && !_is_ricochet && _def.team == "ALLIED" && (_def.components.torso.cur - _mitigated_dmg <= floor(_def.components.torso.max * 0.20) || _def.components.torso.cur - _mitigated_dmg <= 0)) {
        var _guard = undefined;
        for (var _gi = 0; _gi < array_length(units); _gi++) {
            var _cand_g = units[_gi];
            if (_cand_g == _def || _cand_g.team != "ALLIED" || _cand_g.is_destroyed) continue;
            if (variable_struct_get(_cand_g, "support_def_used") ?? false) continue;
            if (calculate_distance(_cand_g.grid_c, _cand_g.grid_r, _def.grid_c, _def.grid_r) > 1) continue;
            var _g_bond = variable_struct_get(_cand_g, "bond_rank") ?? 0;
            var _g_wm   = variable_struct_get(_cand_g, "wingman_id") ?? "";
            var _d_pid  = variable_struct_get(_def, "pilot_id") ?? (variable_struct_get(_def, "character_id") ?? "__none__");
            var _d_wm   = variable_struct_get(_def, "wingman_id") ?? "";
            var _g_pid  = variable_struct_get(_cand_g, "pilot_id") ?? (variable_struct_get(_cand_g, "character_id") ?? "__none2__");
            if (_g_bond >= 1 || (_g_wm != "" && _g_wm == _d_pid) || (_d_wm != "" && _d_wm == _g_pid)) {
                _guard = _cand_g;
                break;
            }
        }
        if (!is_undefined(_guard)) {
            _guard.support_def_used = true;
            var _has_rico = ((variable_struct_get(_guard, "alloy_trait") ?? "") == "KINETIC_RICOCHET") || ((variable_struct_get(_guard, "ricochet_bonus") ?? 0) > 0);
            var _sd_mult = _has_rico ? 0.50 : 0.65;
            _mitigated_dmg = max(5, floor(_mitigated_dmg * _sd_mult));
            if (is_struct(_def[$ "pilot_struct"]) && is_struct(_guard[$ "pilot_struct"])) {
                var _wb_s = scr_pilot_get_wingman_bond_tier(_def.pilot_struct, _guard.pilot_struct);
                if (_wb_s.guard_dmg_red_pct > 0) {
                    _mitigated_dmg = max(5, floor(_mitigated_dmg * max(0.35, 1.0 - _wb_s.guard_dmg_red_pct)));
                }
                scr_pilot_record_wingman_bond_action(_def.pilot_struct, _guard.pilot_struct, "SUPPORT_DEFENSE");
            }
            if (variable_struct_get(_guard, "braced") ?? false) {
                _mitigated_dmg = max(5, floor(_mitigated_dmg * 0.60));
            }
            _guard.will = min(variable_struct_get(_guard, "max_will") ?? 150, (variable_struct_get(_guard, "will") ?? 100) + 8);
            _def.will   = min(variable_struct_get(_def, "max_will") ?? 150, (variable_struct_get(_def, "will") ?? 100) + 8);
            srw_cutin.active = false;
            trigger_srw_cutin(_guard, "WINGMAN // SUPPORT GUARD", "I've got your six - putting my shields in the firing lane!", false);
            support_guard_vfx = { active: true, timer: 45, max_timer: 45, gc: _guard.grid_c, gr: _guard.grid_r, tc: _def.grid_c, tr: _def.grid_r };
            add_log("[WINGMAN // SUPPORT GUARD] " + _guard.callsign + " intercepted lethal hit for " + _def.callsign + " (" + string(_has_rico ? 50 : 65) + "% DMG, +8 Will each)!");
            _def = _guard;
            _def_aura = get_unit_ace_aura_mods(_def);
            if ((_def[$ "ace_bastion_turns"] ?? 0) > 0) {
                _mitigated_dmg = max(5, floor(_mitigated_dmg * max(0.10, 1.0 - ((_def[$ "ace_bastion_dmg_red_pct"] ?? 0) / 100.0))));
            }
            _mitigated_dmg = max(5, floor(_mitigated_dmg * (_def[$ "doc_incoming_hull_dmg_mult"] ?? 1.0)));
            _limb = variable_struct_get(_def.components, _hit_part);
            _is_braced = variable_struct_exists(_def, "braced") && _def.braced;
        }
    }

    // Counter-Attack Readiness Evaluation (Braced units forfeit counter; uses EN/Ammo/Will/[P] counter check)
    var _has_counter = false;
    var _counter_w = undefined;
    var _counter_hit_chance = 0;
    var _counter_is_hit = false;
    var _counter_hit_part = "torso";
    var _counter_dmg = 0;

    var _survives = (!_is_hit || (_hit_part != "torso" && _limb.cur > _mitigated_dmg) || (_hit_part == "torso" && _limb.cur > _mitigated_dmg));
    if (_survives && !_is_braced && _def_reaction == "COUNTER" && array_length(_def.weapons) > 0) {
        if (is_struct(_counter_wpn_ovr) && can_unit_use_weapon(_def, _counter_wpn_ovr, _dist, _atk, true).ok) {
            _has_counter = true;
            _counter_w = _counter_wpn_ovr;
        }
        // When engaged at melee range (_dist <= 1), prioritize a melee weapon for counter-attack
        if (!_has_counter && _dist <= 1) {
            for (var w = 0; w < array_length(_def.weapons); w++) {
                var _cw_m = _def.weapons[w];
                var _cw_name = string_lower(_cw_m.name);
                var _cw_proj = variable_struct_exists(_cw_m, "proj_type") ? string_upper(_cw_m.proj_type) : "";
                var _is_m = (_cw_m.range_max <= 1 || _cw_proj == "MELEE" || string_pos("melee", _cw_name) > 0 || string_pos("mace", _cw_name) > 0 || string_pos("gladius", _cw_name) > 0 || string_pos("saber", _cw_name) > 0 || string_pos("blade", _cw_name) > 0 || string_pos("axe", _cw_name) > 0);
                if (_is_m && can_unit_use_weapon(_def, _cw_m, _dist, _atk, true).ok) {
                    _has_counter = true;
                    _counter_w = _cw_m;
                    break;
                }
            }
        }
        if (!_has_counter) {
            for (var w = 0; w < array_length(_def.weapons); w++) {
                var _cw = _def.weapons[w];
                if (can_unit_use_weapon(_def, _cw, _dist, _atk, true).ok) {
                    _has_counter = true;
                    _counter_w = _cw;
                    break;
                }
            }
        }
        if (_has_counter && !is_undefined(_counter_w)) {
            _counter_hit_chance = calculate_hit_chance(_def, _atk, _dist, _counter_w);
            _counter_hit_chance = clamp(_counter_hit_chance + (_def[$ "doc_counter_hit_pct"] ?? 0), 5, 99);
            if (_atk.team == "ALLIED" && _stance == "DEFEND") _counter_hit_chance = clamp(_counter_hit_chance - 15, 5, 95);
            if ((_atk[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
                _counter_hit_chance = 0;
                add_log("[PERFECT DODGE] " + _atk.callsign + " phased through counter-fire!");
            } else if ((variable_struct_get(_atk, "spirit_mirage") ?? false) || (variable_struct_get(_atk, "spirit_flash") ?? false)) {
                _counter_hit_chance = 0;
                _atk.spirit_mirage = false;
                _atk.spirit_flash = false;
                add_log("[SPIRIT: FLASH] " + _atk.callsign + " evaded counter-fire with afterimage!");
            }
            _counter_is_hit = (_counter_hit_chance > 0) && (irandom_range(1, 100) <= _counter_hit_chance);
            // Unified Simple Hull HP: all counter-hits route cleanly to main Hull ("torso")
            _counter_hit_part = "torso";

            var _catk_armor = variable_struct_get(_atk.components, _counter_hit_part).armor;
            var _catk_eff_arm = floor(_catk_armor * max(0.25, 1.0 - ((_atk[$ "ace_armor_shred_pct"] ?? 0) / 100.0)) * max(0.25, 1.0 + (_atk_aura.armor_pct / 100.0)));
            _counter_dmg = max(1, _counter_w.damage - floor(_catk_eff_arm * 0.5));
            if (_def_is_veh && !_atk_is_veh) {
                _counter_dmg = max(5, floor(_counter_dmg * 0.40));
            }
            if (_atk.team == "ALLIED") {
                if (_stance == "CHARGE") _counter_dmg = floor(_counter_dmg * 1.15);
                else if (_stance == "DEFEND") _counter_dmg = max(1, floor(_counter_dmg * 0.65));
            }
            var _cw_will_m = clamp((_def[$ "will"] ?? 100) / 100.0, 0.75, 1.50);
            var _cw_def_m = clamp(100.0 / max(80.0, (_atk[$ "will"] ?? 100)), 0.72, 1.15);
            _counter_dmg = floor(_counter_dmg * _cw_will_m * _cw_def_m * max(0.5, 1.0 + (_def_aura.counter_dmg_pct / 100.0) + (_def[$ "doc_counter_dmg_pct"] ?? 0.0)));
            _counter_dmg = max(5, floor(_counter_dmg * (_atk[$ "doc_incoming_hull_dmg_mult"] ?? 1.0)));
            if (_atk[$ "spirit_iron_wall"] ?? false) {
                _counter_dmg = max(5, floor(_counter_dmg * 0.50));
            }
            if ((_def[$ "ace_bastion_turns"] ?? 0) > 0) {
                _counter_dmg = floor(_counter_dmg * (_def[$ "ace_bastion_counter_mult"] ?? 1.0));
            }
            if ((_def[$ "ace_perfect_evade_turns"] ?? 0) > 0) {
                _counter_dmg = floor(_counter_dmg * (_def[$ "ace_perfect_evade_counter_mult"] ?? 1.0));
            }
            if ((_atk[$ "ace_bastion_turns"] ?? 0) > 0) {
                _counter_dmg = max(5, floor(_counter_dmg * max(0.10, 1.0 - ((_atk[$ "ace_bastion_dmg_red_pct"] ?? 0) / 100.0))));
            }
        }
    }

    // Environmental Theater and Terrain Resolution
    var _terr = grid_terrain[_def.grid_c][_def.grid_r];
    var _cur_map = map_definitions[current_map_id];
    var _duel_th_hud = resolve_arena_theater(_terr);
    var _theater = string_upper(string(variable_struct_get(_cur_map, "theater") ?? "EARTH"));
    if (_duel_th_hud == "MARS_SLAG") _theater = "MARS";
    else if (_duel_th_hud == "DEEP_SPACE" || _duel_th_hud == "HEPHAESTUS_HULL") _theater = "SPACE";
    else if (_theater == "EARTH_SURFACE") _theater = "EARTH";
    var _is_space = (_theater == "SPACE" || _terr == 4);
    var _is_water = (_terr == 3);
    var _is_slag = (_terr == 5);
    var _is_air_atk = (variable_struct_exists(_atk, "is_aircraft") && _atk.is_aircraft) || (variable_struct_get(_atk, "move_type") == "aero");
    var _is_air_def = (variable_struct_exists(_def, "is_aircraft") && _def.is_aircraft) || (variable_struct_get(_def, "move_type") == "aero");

    // Resolve Weapon Class and Pilot Profiles (Goal Final Modular Combat Engine)
    _wpn_type = variable_struct_exists(_wpn, "proj_type") ? _wpn.proj_type : "KINETIC_CANNON";
    var _wpn_class = "BALLISTIC";
    if (string_pos("BEAM", _wpn_type) > 0 || string_pos("PLASMA", _wpn_type) > 0 || string_pos("TACHYON", _wpn_type) > 0 || string_pos("LASER", _wpn_type) > 0) {
        _wpn_class = "ENERGY";
    } else if (string_pos("MISSILE", _wpn_type) > 0 || string_pos("ROCKET", _wpn_type) > 0 || string_pos("HOWITZER", _wpn_type) > 0) {
        _wpn_class = "ORDNANCE";
    } else if (string_pos("BLADE", _wpn_type) > 0 || string_pos("MELEE", _wpn_type) > 0 || string_pos("SABER", _wpn_type) > 0 || string_pos("CLAW", _wpn_type) > 0 || string_pos("PILE", _wpn_type) > 0) {
        _wpn_class = "MELEE";
    }

    var _resolve_pilot_portrait = resolve_unit_pilot_portrait;

    if (!variable_struct_exists(_atk, "damaged_parts")) _atk.damaged_parts = { head: false, torso: false, arm_left: false, arm_right: false, legs: false, backpack: false };
    if (!variable_struct_exists(_def, "damaged_parts")) _def.damaged_parts = { head: false, torso: false, arm_left: false, arm_right: false, legs: false, backpack: false };

    // Dynamic Cinematic Pacing: Rival/Ace/Boss & Incursions get full cutscene; grunts run fast condensed clash
    var _is_ace_clash = (
        _atk.squad_type == "SUPER_ACE" || _def.squad_type == "SUPER_ACE" ||
        state == COMBAT_STATE.NEMESIS_INCURSION ||
        (_atk[$ "is_named_rival"] ?? false) || (_def[$ "is_named_rival"] ?? false) ||
        (_atk[$ "is_nemesis"] ?? false) || (_def[$ "is_nemesis"] ?? false) ||
        (_atk[$ "is_pilot_ace"] ?? false) || (_def[$ "is_pilot_ace"] ?? false) ||
        (_atk[$ "is_custom_ace"] ?? false) || (_def[$ "is_custom_ace"] ?? false) ||
        (_atk[$ "is_boss"] ?? false) || (_def[$ "is_boss"] ?? false)
    );

    // Populate Cinematic State (Default Player Left 430 +1, Enemy Right 936 -1; match overview if |dx| >= 8)
    var _atk_side = (_atk.team == "ALLIED") ? -1 : 1;
    if (variable_struct_exists(_atk, "grid_c") && variable_struct_exists(_atk, "grid_r") && variable_struct_exists(_def, "grid_c") && variable_struct_exists(_def, "grid_r")) {
        var _atk_ov_x = iso_to_screen_x(_atk.grid_c, _atk.grid_r, _atk[$ "elev"] ?? 0, cam_x, cam_y, zoom);
        var _def_ov_x = iso_to_screen_x(_def.grid_c, _def.grid_r, _def[$ "elev"] ?? 0, cam_x, cam_y, zoom);
        if (abs(_def_ov_x - _atk_ov_x) >= 8) {
            _atk_side = (_atk_ov_x < _def_ov_x) ? -1 : 1;
        }
    }
    var _def_side = -_atk_side;
    var _fire_dir = -_atk_side;
    var _ctr_dir = -_def_side;
    battle_cinematic.atk_side = _atk_side;
    battle_cinematic.def_side = _def_side;
    battle_cinematic.fire_dir = _fire_dir;
    battle_cinematic.ctr_dir = _ctr_dir;
    battle_cinematic.left_unit = (_atk_side < 0) ? _atk : _def;
    battle_cinematic.right_unit = (_atk_side < 0) ? _def : _atk;
    battle_cinematic.left_display_hp = is_struct(battle_cinematic.left_unit) ? max(0, battle_cinematic.left_unit.components.torso.cur) : 0;
    battle_cinematic.right_display_hp = is_struct(battle_cinematic.right_unit) ? max(0, battle_cinematic.right_unit.components.torso.cur) : 0;
    battle_cinematic.enemy_display_hp = (is_struct(battle_cinematic.left_unit) && battle_cinematic.left_unit.team == "HOSTILE") ? battle_cinematic.left_display_hp : battle_cinematic.right_display_hp;
    battle_cinematic.player_display_hp = (is_struct(battle_cinematic.left_unit) && battle_cinematic.left_unit.team == "ALLIED") ? battle_cinematic.left_display_hp : battle_cinematic.right_display_hp;

    battle_cinematic.active = true;
    battle_cinematic.phase = 0;
    battle_cinematic.timer = 0;
    battle_cinematic.return_state = _return_state;
    battle_cinematic.attacker = _atk;
    battle_cinematic.defender = _def;
    battle_cinematic.attacker_stack = !is_undefined(_atk_stack_override) ? _atk_stack_override : get_stack_at_tile(_atk.grid_c, _atk.grid_r, _atk.team);
    battle_cinematic.defender_stack = !is_undefined(_def_stack_override) ? _def_stack_override : get_stack_at_tile(_def.grid_c, _def.grid_r, _def.team);
    battle_cinematic.weapon = _wpn;
    battle_cinematic.weapon_class = _wpn_class;
    battle_cinematic.atk_dash_x = 0.0;
    battle_cinematic.def_dash_x = 0.0;
    battle_cinematic.melee_cleave_timer = 0;
    battle_cinematic.melee_cleave_x = (_def_side > 0) ? 936 : 430;
    battle_cinematic.melee_cleave_y = 435;
    battle_cinematic.melee_cleave_target = 1;
    battle_cinematic.counter_weapon = _counter_w;
    var _c_wpn_cls = "BALLISTIC";
    if (!is_undefined(_counter_w)) {
        var _cwn = string_lower(_counter_w.name);
        var _cwp = variable_struct_exists(_counter_w, "proj_type") ? string_upper(_counter_w.proj_type) : "";
        if (_counter_w.range_max <= 1 || _cwp == "MELEE" || string_pos("melee", _cwn) > 0 || string_pos("mace", _cwn) > 0 || string_pos("gladius", _cwn) > 0 || string_pos("saber", _cwn) > 0 || string_pos("blade", _cwn) > 0 || string_pos("axe", _cwn) > 0) {
            _c_wpn_cls = "MELEE";
        } else if (string_pos("BEAM", _cwp) > 0 || string_pos("LASER", _cwp) > 0) {
            _c_wpn_cls = "ENERGY";
        } else if (string_pos("MISSILE", _cwp) > 0 || string_pos("ROCKET", _cwp) > 0) {
            _c_wpn_cls = "ORDNANCE";
        }
    }
    battle_cinematic.counter_weapon_class = _c_wpn_cls;
    battle_cinematic.flank_tag = _flank_tag;
    battle_cinematic.elev_tag = _elev_tag;
    battle_cinematic.has_counter = _has_counter;

    battle_cinematic.atk_portrait = _resolve_pilot_portrait(_atk.pilot_name, _atk);
    battle_cinematic.def_portrait = _resolve_pilot_portrait(_def.pilot_name, _def);
    battle_cinematic.def_death_timer = 0;
    battle_cinematic.atk_death_timer = 0;
    battle_cinematic.def_death_alpha = 1.0;
    battle_cinematic.atk_death_alpha = 1.0;
    if (is_struct(_atk) && !_atk.is_destroyed) _atk.death_alpha = 1.0;
    if (is_struct(_def) && !_def.is_destroyed) _def.death_alpha = 1.0;
    battle_cinematic.atk_expr = "NEUTRAL";
    battle_cinematic.def_expr = "DEFENDING";
    var _atk_is_plr_c = (variable_struct_get(_atk, "pilot_is_player") ?? false);
    var _def_is_plr_c = (variable_struct_get(_def, "pilot_is_player") ?? false);
    battle_cinematic.atk_radio_bark = _atk_is_plr_c ? "" : ("Target acquired. Engaging with " + string_upper(_wpn.name) + "!");
    battle_cinematic.def_radio_bark = _def_is_plr_c ? "" : "Hostile vector detected! Reinforcing kinetic louvers!";

    battle_cinematic.atk_anim_state = "idle";
    battle_cinematic.def_anim_state = "idle";
    battle_cinematic.atk_anim_timer = 0;
    battle_cinematic.def_anim_timer = 0;
    battle_cinematic.atk_recoil_x = 0;
    battle_cinematic.atk_recoil_y = 0;
    battle_cinematic.atk_recoil_vel = 0.0;
    battle_cinematic.atk_evade_y = 0.0;
    battle_cinematic.atk_evade_y_target = 0.0;
    battle_cinematic.def_recoil_x = 0;
    battle_cinematic.def_recoil_y = 0;
    battle_cinematic.def_recoil_vel = 0.0;
    battle_cinematic.def_evade_y = 0.0;
    battle_cinematic.def_evade_y_target = 0.0;
    battle_cinematic.stage_zoom = 1.0;
    battle_cinematic.stage_focus_x = 683.0;
    battle_cinematic.stage_focus_y = 420.0;
    battle_cinematic.duel_cut = "CUT_ATK";
    battle_cinematic.pan_scroll_x = 0.0;
    battle_cinematic.fast_forward_2x = false;
    battle_cinematic.crit_chance = clamp(_crit_chance, 0, 100);
    battle_cinematic.counter_crit_chance = _has_counter ? 5 : 0;
    battle_cinematic.def_dash_x = 0.0;
    battle_cinematic.atk_entry_mode = resolve_unit_entry_choreography(_atk);
    battle_cinematic.def_entry_mode = resolve_unit_entry_choreography(_def);
    battle_cinematic.twin_entry_mode = (_is_twin_exec && !is_undefined(_twin_wing)) ? resolve_unit_entry_choreography(_twin_wing) : battle_cinematic.atk_entry_mode;
    battle_cinematic.atk_entry_x = -220.0 * _fire_dir;
    battle_cinematic.def_entry_x = 0.0;
    battle_cinematic.atk_entry_y = (battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT" && !_is_air_atk) ? -55.0 : 0.0;
    battle_cinematic.def_entry_y = (battle_cinematic.def_entry_mode == "ADVANCED_FLIGHT" && !_is_air_def) ? -55.0 : 0.0;
    battle_cinematic.atk_entry_tilt = 0.0;
    battle_cinematic.def_entry_tilt = 0.0;
    battle_cinematic.atk_entry_done = false;
    battle_cinematic.def_entry_done = false;
    battle_cinematic.is_ace_signature = (_is_twin_exec || (_atk[$ "is_pilot_ace"] ?? false) || (_atk[$ "is_custom_ace"] ?? false) || ((_atk[$ "will"] ?? 100) >= 130) || ((_atk[$ "ace_overdrive_turns"] ?? 0) > 0));
    battle_cinematic.entry_dust_puffs = [];
    battle_cinematic.entry_afterimages = [];

    battle_cinematic.atk_wing1_recoil_x = 0; battle_cinematic.atk_wing1_recoil_y = 0;
    battle_cinematic.atk_wing2_recoil_x = 0; battle_cinematic.atk_wing2_recoil_y = 0;
    battle_cinematic.def_wing1_recoil_x = 0; battle_cinematic.def_wing1_recoil_y = 0;
    battle_cinematic.def_wing2_recoil_x = 0; battle_cinematic.def_wing2_recoil_y = 0;

    battle_cinematic.def_reaction = _def_reaction;
    battle_cinematic.counter_weapon_override = _counter_wpn_ovr;
    battle_cinematic.hit_chance = _hit_chance;
    battle_cinematic.is_hit = _is_hit;
    battle_cinematic.is_ricochet = _is_ricochet;
    battle_cinematic.hit_part = _hit_part;
    battle_cinematic.raw_damage = _raw_dmg;
    battle_cinematic.mitigated_dmg = _is_ricochet ? 0 : _mitigated_dmg;
    battle_cinematic.is_crushing = _is_crushing;
    battle_cinematic.is_suppression = false;
    battle_cinematic.applied_primary = false;
    battle_cinematic.limb_flash_part = "";
    battle_cinematic.limb_flash_timer = 0;
    battle_cinematic.hitstop_frames = 0;
    battle_cinematic.hit_flash_def = 0;
    battle_cinematic.hit_flash_atk = 0;
    battle_cinematic.muzzle_flash_timer = 0;
    battle_cinematic.evade_ghost_timer = 0;
    battle_cinematic.atk_evade_ghost_timer = 0;
    battle_cinematic.speedlines_alpha = 0.0;
    battle_cinematic.impact_rings = [];

    battle_cinematic.counter_hit_chance = _counter_hit_chance;
    battle_cinematic.counter_is_hit = _counter_is_hit;
    battle_cinematic.counter_hit_part = _counter_hit_part;
    battle_cinematic.counter_damage = _counter_dmg;
    battle_cinematic.applied_counter = false;

    battle_cinematic.shutter_y = 0.0;
    battle_cinematic.screen_shake = 0.0;
    battle_cinematic.flash_alpha = 0.0;
    battle_cinematic.ap_heat_prepaid = _is_twin_exec;
    battle_cinematic.is_twin_attack = _is_twin_exec;
    battle_cinematic.twin_wingman = _twin_wing;
    battle_cinematic.twin_weapon = _twin_wpn;
    battle_cinematic.twin_anim_state = "idle";
    battle_cinematic.twin_anim_timer = 0;
    battle_cinematic.twin_dash_x = 0.0;
    battle_cinematic.twin_recoil_x = 0.0;
    battle_cinematic.twin_recoil_y = 0.0;
    battle_cinematic.twin_muzzle_flash_timer = 0;
    battle_cinematic.is_condensed = _is_twin_exec ? false : !_is_ace_clash;
    if (_is_twin_exec && !is_undefined(_twin_wing) && !_atk_is_plr_c) {
        battle_cinematic.atk_radio_bark = "Twin Combo synced with " + _twin_wing.callsign + "!";
    }
    battle_cinematic.theater = _theater;
    battle_cinematic.terrain = _terr;
    battle_cinematic.is_space = _is_space;
    battle_cinematic.is_water = _is_water;
    battle_cinematic.is_slag = _is_slag;
    battle_cinematic.map_id = current_map_id;
    battle_cinematic.duel_theater = resolve_arena_theater(_terr);
    battle_cinematic.is_air_atk = _is_air_atk;
    battle_cinematic.is_air_def = _is_air_def;

    battle_cinematic.projectiles = [];
    battle_cinematic.particles = [];
    battle_cinematic.casings = [];
    battle_cinematic.popups = [];

    scr_audio_play_ui("confirm");
};

// 2. Update Battle Cinematic State & Choreography (Safe Integer Sub-Step Accumulator)
update_battle_cinematic = function() {
    if (!battle_cinematic.active) return;

    // [ENTER / ESC] skips immediately; [SPACE / CLICK] toggles 2x fast-forward first, second press skips
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_escape)) {
        skip_battle_cinematic();
        return;
    }
    if (keyboard_check_pressed(vk_space) || mouse_check_button_pressed(mb_left)) {
        if (!(battle_cinematic[$ "fast_forward_2x"] ?? false)) {
            battle_cinematic.fast_forward_2x = true;
            scr_audio_play_ui("select");
        } else {
            skip_battle_cinematic();
            return;
        }
    }

    // Tactile Juice: Impact Hitstop Freeze (3 frames normal, 6 frames crit/kill)
    if (variable_struct_exists(battle_cinematic, "hitstop_frames") && battle_cinematic.hitstop_frames > 0) {
        battle_cinematic.hitstop_frames--;
        return;
    }

    var _spd = variable_instance_exists(id, "combat_speed") ? clamp(combat_speed, 1.0, 2.0) : 1.0;
    var _ff_mult = (battle_cinematic[$ "fast_forward_2x"] ?? false) ? 2.0 : 1.0;
    var _is_cond = (variable_struct_exists(battle_cinematic, "is_condensed") && battle_cinematic.is_condensed);
    var _cond_wcls = variable_struct_exists(battle_cinematic, "weapon_class") ? battle_cinematic.weapon_class : "";
    var _cond_mult = _is_cond ? ((_cond_wcls == "MELEE") ? 1.4 : 2.0) : 1.0;
    var _step_rate = max(_spd * _cond_mult, _ff_mult * _cond_mult);
    if (!variable_instance_exists(id, "cinematic_speed_accum")) cinematic_speed_accum = 0.0;
    cinematic_speed_accum += _step_rate;

    while (cinematic_speed_accum >= 1.0 && battle_cinematic.active && battle_cinematic.hitstop_frames <= 0) {
        cinematic_speed_accum -= 1.0;
        step_battle_cinematic_tick();
    }
};

step_battle_cinematic_tick = function() {
    if (!battle_cinematic.active) return;

    battle_cinematic.timer += 1;
    var _t = battle_cinematic.timer;
    var _atk_side = battle_cinematic[$ "atk_side"] ?? ((is_struct(battle_cinematic.attacker) && battle_cinematic.attacker.team == "ALLIED") ? -1 : 1);
    var _def_side = -_atk_side;
    var _fdir = battle_cinematic[$ "fire_dir"] ?? (-_atk_side);
    var _cdir = battle_cinematic[$ "ctr_dir"] ?? (-_def_side);
    var _atk_home_x = (_atk_side > 0) ? 936 : 430;
    var _def_home_x = (_def_side > 0) ? 936 : 430;
    var _atk_fac = -_atk_side;
    var _def_fac = -_def_side;
    var _proj_end_atk = (_fdir > 0) ? 1440 : -80;
    var _proj_end_ctr = (_cdir > 0) ? 1440 : -80;

    if (is_struct(battle_cinematic[$ "left_unit"])) {
        var _lu_cur = max(0, battle_cinematic.left_unit.components.torso.cur);
        battle_cinematic.left_display_hp = lerp(battle_cinematic[$ "left_display_hp"] ?? _lu_cur, _lu_cur, 0.14);
        if (battle_cinematic.left_unit.team == "ALLIED") {
            battle_cinematic.player_display_hp = battle_cinematic.left_display_hp;
        } else {
            battle_cinematic.enemy_display_hp = battle_cinematic.left_display_hp;
        }
    }
    if (is_struct(battle_cinematic[$ "right_unit"])) {
        var _ru_cur = max(0, battle_cinematic.right_unit.components.torso.cur);
        battle_cinematic.right_display_hp = lerp(battle_cinematic[$ "right_display_hp"] ?? _ru_cur, _ru_cur, 0.14);
        if (battle_cinematic.right_unit.team == "ALLIED") {
            battle_cinematic.player_display_hp = battle_cinematic.right_display_hp;
        } else {
            battle_cinematic.enemy_display_hp = battle_cinematic.right_display_hp;
        }
    }

    // Screen Shake & Flash Decay
    if (battle_cinematic.screen_shake > 0) battle_cinematic.screen_shake = max(0, battle_cinematic.screen_shake - 0.7);
    if (battle_cinematic.flash_alpha > 0) battle_cinematic.flash_alpha = max(0, battle_cinematic.flash_alpha - 0.06);
    if (battle_cinematic.limb_flash_timer > 0) battle_cinematic.limb_flash_timer--;
    if (battle_cinematic.melee_cleave_timer > 0) battle_cinematic.melee_cleave_timer--;
    if (battle_cinematic.hit_flash_def > 0) battle_cinematic.hit_flash_def--;
    if (battle_cinematic.hit_flash_atk > 0) battle_cinematic.hit_flash_atk--;
    if (battle_cinematic.muzzle_flash_timer > 0) battle_cinematic.muzzle_flash_timer--;
    if (battle_cinematic.twin_muzzle_flash_timer > 0) battle_cinematic.twin_muzzle_flash_timer--;
    if (battle_cinematic.evade_ghost_timer > 0) battle_cinematic.evade_ghost_timer--;
    if (battle_cinematic.atk_evade_ghost_timer > 0) battle_cinematic.atk_evade_ghost_timer--;
    if (battle_cinematic.speedlines_alpha > 0) battle_cinematic.speedlines_alpha = max(0, battle_cinematic.speedlines_alpha - 0.035);
    if (battle_cinematic.def_death_timer > 0) {
        battle_cinematic.def_death_timer++;
        battle_cinematic.def_death_alpha = clamp(1.0 - (battle_cinematic.def_death_timer / 40.0), 0.0, 1.0);
        if (is_struct(battle_cinematic.defender)) {
            battle_cinematic.defender.death_alpha = battle_cinematic.def_death_alpha;
        }
        if (battle_cinematic.def_death_timer >= 40) {
            battle_cinematic.def_death_alpha = 0.0;
            if (is_struct(battle_cinematic.defender)) battle_cinematic.defender.death_alpha = 0.0;
        }
    }
    if (battle_cinematic.atk_death_timer > 0) {
        battle_cinematic.atk_death_timer++;
        battle_cinematic.atk_death_alpha = clamp(1.0 - (battle_cinematic.atk_death_timer / 40.0), 0.0, 1.0);
        if (is_struct(battle_cinematic.attacker)) {
            battle_cinematic.attacker.death_alpha = battle_cinematic.atk_death_alpha;
        }
        if (battle_cinematic.atk_death_timer >= 40) {
            battle_cinematic.atk_death_alpha = 0.0;
            if (is_struct(battle_cinematic.attacker)) battle_cinematic.attacker.death_alpha = 0.0;
        }
    }

    // Update Expanding GBA-SRW Impact & Ricochet Shockwave Rings
    for (var i = array_length(battle_cinematic.impact_rings) - 1; i >= 0; i--) {
        var _rg = battle_cinematic.impact_rings[i];
        _rg.radius += _rg.grow;
        _rg.life--;
        _rg.alpha = clamp(_rg.life / max(1, _rg.max_life), 0, 1);
        if (_rg.life <= 0) array_delete(battle_cinematic.impact_rings, i, 1);
    }

    // Update Casings Physics (tight drop near firing unit's foot plane, never straying off-stage)
    for (var i = array_length(battle_cinematic.casings) - 1; i >= 0; i--) {
        var _c = battle_cinematic.casings[i];
        _c.x += _c.vx;
        _c.y += _c.vy;
        _c.vy += 0.45;
        _c.angle += _c.spin;
        var _c_floor = variable_struct_exists(_c, "floor_y") ? _c.floor_y : 482;
        if (_c.y >= _c_floor) {
            _c.y = _c_floor;
            _c.vy = -_c.vy * 0.40;
            _c.vx *= 0.65;
            if (abs(_c.vy) < 1.0) _c.vy = 0;
        }
        _c.life--;
        if (_c.life <= 0) array_delete(battle_cinematic.casings, i, 1);
    }

    // Update Particles
    for (var i = array_length(battle_cinematic.particles) - 1; i >= 0; i--) {
        var _p = battle_cinematic.particles[i];
        if (variable_struct_exists(_p, "vx")) {
            _p.x += _p.vx;
            _p.y += _p.vy;
            if (!(_p[$ "no_gravity"] ?? false)) _p.vy += 0.35;
        }
        if (variable_struct_exists(_p, "life")) {
            _p.life--;
            if (_p.life <= 0) {
                array_delete(battle_cinematic.particles, i, 1);
                continue;
            }
        }
        _p.frame += _p.speed;
        if (is_numeric(_p.sprite) && _p.sprite != noone && sprite_exists(_p.sprite) && _p.frame >= sprite_get_number(_p.sprite)) {
            array_delete(battle_cinematic.particles, i, 1);
        }
    }

    // Update Popups
    for (var i = array_length(battle_cinematic.popups) - 1; i >= 0; i--) {
        var _pop = battle_cinematic.popups[i];
        _pop.y -= 0.6;
        _pop.timer--;
        if (_pop.timer <= 15) _pop.alpha = max(0, _pop.timer / 15.0);
        if (_pop.timer <= 0) array_delete(battle_cinematic.popups, i, 1);
    }

    // Update EARLY_GROUND Cotton Dust Puffs & ADVANCED_FLIGHT Afterimages
    for (var i = array_length(battle_cinematic.entry_dust_puffs) - 1; i >= 0; i--) {
        var _dp = battle_cinematic.entry_dust_puffs[i];
        _dp.x += _dp.vx;
        _dp.y += _dp.vy;
        _dp.r += 0.35;
        _dp.life--;
        _dp.alpha = clamp(_dp.life / max(1, _dp.max_life), 0.0, 0.85);
        if (_dp.life <= 0) array_delete(battle_cinematic.entry_dust_puffs, i, 1);
    }

    // Damped Harmonic Recoil Springs (Stiffness 0.22, Damping 0.72)
    battle_cinematic.atk_anim_timer++;
    battle_cinematic.def_anim_timer++;
    battle_cinematic.twin_anim_timer++;
    battle_cinematic.atk_recoil_vel = (battle_cinematic.atk_recoil_vel - battle_cinematic.atk_recoil_x * 0.22) * 0.72;
    battle_cinematic.atk_recoil_x += battle_cinematic.atk_recoil_vel;
    if (abs(battle_cinematic.atk_recoil_x) < 0.05 && abs(battle_cinematic.atk_recoil_vel) < 0.05) {
        battle_cinematic.atk_recoil_x = 0.0;
        battle_cinematic.atk_recoil_vel = 0.0;
    }
    battle_cinematic.atk_recoil_y *= 0.86;
    battle_cinematic.def_recoil_vel = (battle_cinematic.def_recoil_vel - battle_cinematic.def_recoil_x * 0.22) * 0.72;
    battle_cinematic.def_recoil_x += battle_cinematic.def_recoil_vel;
    if (abs(battle_cinematic.def_recoil_x) < 0.05 && abs(battle_cinematic.def_recoil_vel) < 0.05) {
        battle_cinematic.def_recoil_x = 0.0;
        battle_cinematic.def_recoil_vel = 0.0;
    }
    battle_cinematic.def_recoil_y *= 0.86;
    var _dev_tgt = battle_cinematic[$ "def_evade_y_target"] ?? 0.0;
    if (_t >= 113 && _t <= 145) _dev_tgt = 0.0;
    battle_cinematic.def_evade_y_target = _dev_tgt;
    battle_cinematic.def_evade_y = lerp(battle_cinematic[$ "def_evade_y"] ?? 0.0, _dev_tgt, (_dev_tgt == 0.0) ? 0.22 : 0.30);
    if (_dev_tgt == 0.0 && abs(battle_cinematic.def_evade_y) < 0.5) battle_cinematic.def_evade_y = 0.0;
    var _aev_tgt = battle_cinematic[$ "atk_evade_y_target"] ?? 0.0;
    if (_t >= 216) _aev_tgt = 0.0;
    battle_cinematic.atk_evade_y_target = _aev_tgt;
    battle_cinematic.atk_evade_y = lerp(battle_cinematic[$ "atk_evade_y"] ?? 0.0, _aev_tgt, (_aev_tgt == 0.0) ? 0.22 : 0.30);
    if (_aev_tgt == 0.0 && abs(battle_cinematic.atk_evade_y) < 0.5) battle_cinematic.atk_evade_y = 0.0;
    battle_cinematic.twin_recoil_x *= 0.88;
    battle_cinematic.twin_recoil_y *= 0.88;
    battle_cinematic.atk_wing1_recoil_x *= 0.88;
    battle_cinematic.atk_wing2_recoil_x *= 0.88;
    battle_cinematic.def_wing1_recoil_x *= 0.88;
    battle_cinematic.def_wing2_recoil_x *= 0.88;

    // GBA SRW OG1 True 3-Scene Separate-Screen Cut Progression (Cut 1 Solo Attacker -> Cut 2 Pan -> Cut 3 Solo Defender -> Counter 3-Cut)
    if (_t <= 44) {
        battle_cinematic.duel_cut = "CUT_ATK";
    } else if (_t <= 66) {
        battle_cinematic.duel_cut = "CUT_PAN";
        battle_cinematic.pan_scroll_x += 42.0 * _fdir;
    } else if (_t <= 145) {
        battle_cinematic.duel_cut = "CUT_DEF";
    } else if (battle_cinematic.has_counter && _t <= 170) {
        battle_cinematic.duel_cut = "CUT_CTR_ATK";
    } else if (battle_cinematic.has_counter && _t <= 186) {
        battle_cinematic.duel_cut = "CUT_CTR_PAN";
        battle_cinematic.pan_scroll_x += 42.0 * _cdir;
    } else if (battle_cinematic.has_counter) {
        battle_cinematic.duel_cut = "CUT_CTR_DEF";
    } else {
        battle_cinematic.duel_cut = "CUT_DEF";
    }

    var _twin_wcls = "BALLISTIC";
    if (battle_cinematic.is_twin_attack && is_struct(battle_cinematic.twin_weapon)) {
        var _tw_pt = string_upper(string(variable_struct_get(battle_cinematic.twin_weapon, "proj_type") ?? ""));
        if (string_pos("BEAM", _tw_pt) > 0 || string_pos("PLASMA", _tw_pt) > 0 || string_pos("TACHYON", _tw_pt) > 0 || string_pos("LASER", _tw_pt) > 0) _twin_wcls = "ENERGY";
        else if (string_pos("MISSILE", _tw_pt) > 0 || string_pos("ROCKET", _tw_pt) > 0 || string_pos("HOWITZER", _tw_pt) > 0) _twin_wcls = "ORDNANCE";
        else if (string_pos("BLADE", _tw_pt) > 0 || string_pos("MELEE", _tw_pt) > 0 || string_pos("SABER", _tw_pt) > 0 || string_pos("CLAW", _tw_pt) > 0 || string_pos("PILE", _tw_pt) > 0) _twin_wcls = "MELEE";
    }

    // --- PHASE 0: Letterbox In, Entry Choreography & Weapon Raise Windup (Frames 0 to 20) ---
    if (_t <= 20) {
        battle_cinematic.phase = 0;
        battle_cinematic.shutter_y = min(115.0, (_t / 8.0) * 115.0);
        if (_t <= 14) {
            var _ep = clamp(_t / 14.0, 0.0, 1.0);
            var _ease = 1.0 - power(1.0 - _ep, 3);
            battle_cinematic.atk_entry_x = lerp(-220.0 * _fdir, 0.0, _ease);
            battle_cinematic.def_entry_x = 0.0;
            if (battle_cinematic.atk_entry_mode == "EARLY_GROUND") {
                battle_cinematic.atk_entry_y = 0.0;
                battle_cinematic.atk_entry_tilt = -6.0 * (1.0 - _ep) * _fdir;
                if (_t mod 3 == 0) {
                    var _adx = _atk_home_x + battle_cinematic.atk_entry_x;
                    array_push(battle_cinematic.entry_dust_puffs, { x: _adx - 24 * _fdir, y: 546, vx: -1.8 * _fdir, vy: -0.7, r: 10.0, alpha: 0.8, life: 16, max_life: 16 });
                }
            } else {
                battle_cinematic.atk_entry_y = battle_cinematic.is_air_atk ? 0.0 : lerp(-55.0, 0.0, _ease);
                battle_cinematic.atk_entry_tilt = -4.0 * (1.0 - _ep) * _fdir;
            }
            if (battle_cinematic.def_entry_mode == "EARLY_GROUND") {
                battle_cinematic.def_entry_y = 0.0;
                battle_cinematic.def_entry_tilt = 0.0;
            } else {
                battle_cinematic.def_entry_y = 0.0;
                battle_cinematic.def_entry_tilt = 0.0;
            }
        }
        if (_t == 14 && !battle_cinematic.atk_entry_done) {
            battle_cinematic.atk_entry_done = true;
            battle_cinematic.def_entry_done = true;
            battle_cinematic.atk_entry_x = 0.0;
            battle_cinematic.atk_entry_y = 0.0;
            battle_cinematic.atk_entry_tilt = 0.0;
            battle_cinematic.def_entry_x = 0.0;
            battle_cinematic.def_entry_y = 0.0;
            battle_cinematic.def_entry_tilt = 0.0;
            if (battle_cinematic.atk_entry_mode == "EARLY_GROUND") {
                if (settings_screen_shake) battle_cinematic.screen_shake = max(battle_cinematic.screen_shake, 4.0);
                scr_audio_play_sfx(snd_mech_step, 0.85, 0.05);
            } else {
                scr_audio_play_sfx(snd_mech_boost, 0.78, 0.05);
            }
        }
        if (_t == 15) {
            var _atk_use_ace = false;
            if (battle_cinematic.is_ace_signature) {
                if (battle_cinematic.weapon_class == "MELEE") {
                    _atk_use_ace = true;
                } else {
                    var _atk_sig_spr = get_unit_sprite(battle_cinematic.attacker, "fire_signature");
                    if (_atk_sig_spr != -1 && sprite_exists(_atk_sig_spr) && string_pos("_fire_signature", string_lower(sprite_get_name(_atk_sig_spr))) > 0) {
                        _atk_use_ace = true;
                    }
                }
            }
            battle_cinematic.atk_anim_state = _atk_use_ace ? ((battle_cinematic.weapon_class == "MELEE") ? "attack_ace" : "fire_signature") : ((battle_cinematic.weapon_class == "MELEE") ? "melee" : "fire");
            battle_cinematic.atk_anim_timer = 0;
            battle_cinematic.atk_expr = "ATTACKING";
            if (battle_cinematic.is_twin_attack) {
                var _tw_use_ace = false;
                if (_twin_wcls == "MELEE" && !is_undefined(battle_cinematic.twin_wingman)) {
                    var _tw_u_chk = battle_cinematic.twin_wingman;
                    _tw_use_ace = ((_tw_u_chk[$ "is_pilot_ace"] ?? false) || (_tw_u_chk[$ "is_custom_ace"] ?? false) || ((_tw_u_chk[$ "will"] ?? 100) >= 130) || ((_tw_u_chk[$ "ace_overdrive_turns"] ?? 0) > 0));
                }
                battle_cinematic.twin_anim_state = _tw_use_ace ? "attack_ace" : ((_twin_wcls == "MELEE") ? "melee" : "fire");
                battle_cinematic.twin_anim_timer = 0;
            }
        }
        return;
    }

    // --- PHASE 1: Cut 1 Solo Attacker Salvo / Boost-Off & Cut 2 Transit Pan (Frames 21 to 66) ---
    if (_t > 20 && _t <= 66) {
        battle_cinematic.phase = (_t <= 44) ? 1 : 2;
        battle_cinematic.shutter_y = 115.0;

        // Frame 21: Solo Attacker (Enemy Left 430 +1 / Player Right 936 -1 @ 2.15x) Muzzle Blast & Projectile Launch
        if (_t == 21) {
            battle_cinematic.atk_recoil_x = -14 * _fdir;
            battle_cinematic.atk_recoil_vel = -11.0 * _fdir;
            battle_cinematic.atk_recoil_y = -4;
            battle_cinematic.speedlines_alpha = battle_cinematic.is_ace_signature ? 0.92 : 0.72;
            scr_audio_play_weapon(battle_cinematic.weapon.short_name);

            if (!(battle_cinematic.attacker[$ "pilot_is_player"] ?? false)) {
                if (battle_cinematic.weapon_class == "MELEE") {
                    battle_cinematic.atk_radio_bark = "Engaging vernier overdrive! Executing kinetic strike!";
                } else if (battle_cinematic.weapon_class == "ENERGY") {
                    battle_cinematic.atk_radio_bark = "Particle beam emitter locked! Discharging main array!";
                } else if (battle_cinematic.weapon_class == "ORDNANCE") {
                    battle_cinematic.atk_radio_bark = "Shoulder pod doors open! Salvo away!";
                } else {
                    battle_cinematic.atk_radio_bark = "Full rotary battery hot! Suppressing target position!";
                }
            }

            var _atk_sy_off = (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
            var _bm_sock = scr_get_mech_barrel_socket(battle_cinematic.attacker, _atk_home_x, 548 + _atk_sy_off, 2.15, _atk_fac);
            if (battle_cinematic.weapon_class == "BALLISTIC") {
                array_push(battle_cinematic.casings, {
                    x: _bm_sock.eject_x, y: _bm_sock.eject_y, vx: random_range(1.2, 2.6) * (-_fdir), vy: random_range(-4.5, -2.2),
                    floor_y: 550 + _atk_sy_off, angle: irandom(360), spin: random_range(-18, 18), life: 24
                });
            }

            if (battle_cinematic.weapon_class != "MELEE") {
                battle_cinematic.muzzle_flash_timer = 8;
                battle_cinematic.muzzle_x = _bm_sock.muzzle_x;
                battle_cinematic.muzzle_y = _bm_sock.muzzle_y;
                battle_cinematic.muzzle_col = (battle_cinematic.weapon_class == "ENERGY") ? make_color_rgb(80, 240, 255) : ((battle_cinematic.weapon_class == "ORDNANCE") ? make_color_rgb(255, 165, 65) : make_color_rgb(255, 235, 120));
                array_push(battle_cinematic.particles, {
                    sprite: spr_fx_spark, x: _bm_sock.muzzle_x, y: _bm_sock.muzzle_y,
                    frame: 0.0, speed: 0.45, scale: 1.9, alpha: 1.0
                });
                if (battle_cinematic.weapon_class == "ENERGY") {
                    array_push(battle_cinematic.impact_rings, {
                        x: _bm_sock.muzzle_x, y: _bm_sock.muzzle_y, radius: 6, grow: 4.5, life: 12, max_life: 12,
                        alpha: 1.0, col: make_color_rgb(90, 240, 255), width: 3.0
                    });
                }
                if (battle_cinematic.weapon_class == "ORDNANCE") {
                    for (var _msw = 0; _msw < 3; _msw++) {
                        array_push(battle_cinematic.projectiles, {
                            type: battle_cinematic.weapon.proj_type,
                            x1: _bm_sock.muzzle_x, y1: _bm_sock.muzzle_y + (_msw - 1) * 14, x2: _proj_end_atk, y2: _bm_sock.muzzle_y + (_msw - 1) * 26 - 10,
                            cur_x: _bm_sock.muzzle_x, cur_y: _bm_sock.muzzle_y + (_msw - 1) * 14, t: -(_msw * 0.10), speed: 0.085,
                            trail: battle_cinematic.weapon.proj_type
                        });
                    }
                } else {
                    array_push(battle_cinematic.projectiles, {
                        type: battle_cinematic.weapon.proj_type,
                        x1: _bm_sock.muzzle_x, y1: _bm_sock.muzzle_y, x2: _proj_end_atk, y2: _bm_sock.muzzle_y - 12,
                        cur_x: _bm_sock.muzzle_x, cur_y: _bm_sock.muzzle_y, t: 0.0, speed: (battle_cinematic.weapon_class == "ENERGY" ? 0.11 : 0.085),
                        trail: battle_cinematic.weapon.proj_type
                    });
                }
            }

            // Twin Attack Synchronized Wingman Salvo
            if (battle_cinematic.is_twin_attack && !is_undefined(battle_cinematic.twin_wingman) && !is_undefined(battle_cinematic.twin_weapon)) {
                battle_cinematic.twin_recoil_x = -14 * _fdir;
                battle_cinematic.twin_recoil_y = -3;
                scr_audio_play_weapon(battle_cinematic.twin_weapon.short_name);
                var _tw_sock_bx = (_atk_side > 0) ? 1101 : 265;
                var _tw_sock = scr_get_mech_barrel_socket(battle_cinematic.twin_wingman, _tw_sock_bx, 494 + _atk_sy_off, 1.85, _atk_fac);
                if (_twin_wcls != "MELEE") {
                    battle_cinematic.twin_muzzle_flash_timer = 8;
                    battle_cinematic.twin_muzzle_x = _tw_sock.muzzle_x;
                    battle_cinematic.twin_muzzle_y = _tw_sock.muzzle_y;
                    battle_cinematic.twin_muzzle_col = (_twin_wcls == "ENERGY") ? make_color_rgb(80, 240, 255) : ((_twin_wcls == "ORDNANCE") ? make_color_rgb(255, 165, 65) : make_color_rgb(255, 235, 120));
                    array_push(battle_cinematic.particles, {
                        sprite: spr_fx_spark, x: _tw_sock.muzzle_x, y: _tw_sock.muzzle_y,
                        frame: 0.0, speed: 0.45, scale: 1.7, alpha: 1.0
                    });
                    array_push(battle_cinematic.projectiles, {
                        type: battle_cinematic.twin_weapon.proj_type,
                        x1: _tw_sock.muzzle_x, y1: _tw_sock.muzzle_y, x2: _proj_end_atk, y2: _tw_sock.muzzle_y - 10,
                        cur_x: _tw_sock.muzzle_x, cur_y: _tw_sock.muzzle_y, t: 0.0, speed: (_twin_wcls == "ENERGY" ? 0.11 : 0.085),
                        trail: battle_cinematic.twin_weapon.proj_type
                    });
                }
            }
        }

        // Cut 1 Melee Boost-Off toward Target Edge
        if (_t <= 44 && battle_cinematic.weapon_class == "MELEE") {
            if (_t >= 26) {
                battle_cinematic.atk_dash_x = lerp(battle_cinematic.atk_dash_x, 1180.0 * _fdir, 0.16);
                battle_cinematic.speedlines_alpha = 0.90;
                if (_t == 27) scr_audio_play_sfx(snd_mech_boost, 0.85, 0.05);
            }
        }
        if (_t <= 44 && battle_cinematic.is_twin_attack && _twin_wcls == "MELEE") {
            if (_t >= 26) {
                battle_cinematic.twin_dash_x = lerp(battle_cinematic.twin_dash_x, 1220.0 * _fdir, 0.16);
            }
        }

        // Wingman 1 & 2 Synchronized Salvo in Cut 1
        if (_t == 26 && battle_cinematic.attacker.squad_type == "PLATOON_3" && battle_cinematic.attacker.squad_members_count >= 2) {
            battle_cinematic.atk_wing1_recoil_x = -12 * _fdir;
            scr_audio_play_weapon(battle_cinematic.weapon.short_name);
            var _w1_px = (_atk_side > 0) ? 1056 : 310;
            array_push(battle_cinematic.projectiles, {
                type: battle_cinematic.weapon.proj_type,
                x1: _w1_px, y1: 340, x2: _proj_end_atk, y2: 332,
                cur_x: _w1_px, cur_y: 340, t: 0.0, speed: 0.09,
                trail: battle_cinematic.weapon.proj_type
            });
        }
        if (_t == 31 && battle_cinematic.attacker.squad_type == "PLATOON_3" && battle_cinematic.attacker.squad_members_count >= 3) {
            battle_cinematic.atk_wing2_recoil_x = -12 * _fdir;
            scr_audio_play_weapon(battle_cinematic.weapon.short_name);
            var _w2_px = (_atk_side > 0) ? 1096 : 270;
            array_push(battle_cinematic.projectiles, {
                type: battle_cinematic.weapon.proj_type,
                x1: _w2_px, y1: 425, x2: _proj_end_atk, y2: 418,
                cur_x: _w2_px, cur_y: 425, t: 0.0, speed: 0.09,
                trail: battle_cinematic.weapon.proj_type
            });
        }

        // Rapid Vulcan Multi-Bullet Stream in Cut 1
        if (_t <= 44 && battle_cinematic.weapon.proj_type == "ROTARY_VULCAN" && (_t == 25 || _t == 29 || _t == 34 || _t == 39)) {
            battle_cinematic.atk_recoil_x = -8 * _fdir;
            scr_audio_play_weapon(battle_cinematic.weapon.short_name);
            var _v_sy_off = (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
            var _bm_vsock = scr_get_mech_barrel_socket(battle_cinematic.attacker, _atk_home_x, 548 + _v_sy_off, 2.15, _atk_fac);
            battle_cinematic.muzzle_flash_timer = 4;
            battle_cinematic.muzzle_x = _bm_vsock.muzzle_x;
            battle_cinematic.muzzle_y = _bm_vsock.muzzle_y;
            battle_cinematic.muzzle_col = make_color_rgb(255, 235, 130);
            array_push(battle_cinematic.projectiles, {
                type: "ROTARY_VULCAN",
                x1: _bm_vsock.muzzle_x, y1: _bm_vsock.muzzle_y + irandom_range(-6, 6), x2: _proj_end_atk, y2: _bm_vsock.muzzle_y + irandom_range(-12, 12),
                cur_x: _bm_vsock.muzzle_x, cur_y: _bm_vsock.muzzle_y, t: 0.0, speed: 0.11, trail: "tracer"
            });
        }

        // Cut 2 Transition (_t == 45): Clear Cut 1 debris and launch Cut 2 Projectile/Dash Pan (~0.35s)
        if (_t == 45) {
            battle_cinematic.projectiles = [];
            battle_cinematic.casings = [];
            battle_cinematic.entry_dust_puffs = [];
            battle_cinematic.muzzle_flash_timer = 0;
            battle_cinematic.twin_muzzle_flash_timer = 0;
            battle_cinematic.speedlines_alpha = 0.92;
            var _pan_boost_sfx = false;
            var _pan_x1 = (_fdir > 0) ? -40 : 1406;
            var _pan_x2 = (_fdir > 0) ? 1420 : -60;
            if (battle_cinematic.weapon_class == "MELEE") {
                battle_cinematic.atk_dash_x = -620.0 * _fdir;
                _pan_boost_sfx = true;
            } else {
                battle_cinematic.atk_anim_state = "idle";
                array_push(battle_cinematic.projectiles, {
                    type: battle_cinematic.weapon.proj_type,
                    x1: _pan_x1, y1: 386, x2: _pan_x2, y2: 386,
                    cur_x: _pan_x1, cur_y: 386, t: 0.0, speed: 0.055,
                    trail: battle_cinematic.weapon.proj_type
                });
            }
            if (battle_cinematic.is_twin_attack && !is_undefined(battle_cinematic.twin_wingman)) {
                var _tw_px1 = (_fdir > 0) ? -80 : 1446;
                if (_twin_wcls == "MELEE") {
                    battle_cinematic.twin_dash_x = -760.0 * _fdir;
                    _pan_boost_sfx = true;
                } else {
                    battle_cinematic.twin_anim_state = "idle";
                    if (!is_undefined(battle_cinematic.twin_weapon)) {
                        array_push(battle_cinematic.projectiles, {
                            type: battle_cinematic.twin_weapon.proj_type,
                            x1: _tw_px1, y1: 342, x2: _pan_x2, y2: 342,
                            cur_x: _tw_px1, cur_y: 342, t: 0.0, speed: 0.055,
                            trail: battle_cinematic.twin_weapon.proj_type
                        });
                    }
                }
            }
            if (_pan_boost_sfx) scr_audio_play_sfx(snd_mech_boost, 0.85, 0.04);
        }
        if (_t >= 45 && _t <= 66) {
            battle_cinematic.speedlines_alpha = max(battle_cinematic.speedlines_alpha, 0.85);
            if (battle_cinematic.weapon_class == "MELEE") {
                battle_cinematic.atk_dash_x = lerp(-620.0 * _fdir, 1180.0 * _fdir, clamp((_t - 45) / 21.0, 0.0, 1.0));
            } else if ((_t == 49 || _t == 54) && (battle_cinematic.weapon.proj_type == "ROTARY_VULCAN" || battle_cinematic.attacker.squad_type == "PLATOON_3")) {
                var _pan_x1b = (_fdir > 0) ? -40 : 1406;
                var _pan_x2b = (_fdir > 0) ? 1420 : -60;
                array_push(battle_cinematic.projectiles, {
                    type: battle_cinematic.weapon.proj_type,
                    x1: _pan_x1b, y1: 386 + ((_t == 49) ? -28 : 28), x2: _pan_x2b, y2: 386 + ((_t == 49) ? -28 : 28),
                    cur_x: _pan_x1b, cur_y: 386, t: 0.0, speed: 0.068,
                    trail: battle_cinematic.weapon.proj_type
                });
            }
            if (battle_cinematic.is_twin_attack && _twin_wcls == "MELEE") {
                battle_cinematic.twin_dash_x = lerp(-760.0 * _fdir, 1120.0 * _fdir, clamp((_t - 45) / 21.0, 0.0, 1.0));
            }
        }
        if (_t == 56) {
            if (battle_cinematic.weapon_class != "MELEE") battle_cinematic.atk_anim_state = "idle";
            if (battle_cinematic.is_twin_attack && _twin_wcls != "MELEE") battle_cinematic.twin_anim_state = "idle";
        }
    }

    // Bounded post-cleave melee recovery (Phase 1/2 only, preserves Phase 4 counter-attacks at _t 146+)
    if (_t >= 65 && _t <= 85 && battle_cinematic.melee_cleave_timer <= 0) {
        if (battle_cinematic.weapon_class != "MELEE" && (battle_cinematic.atk_anim_state == "melee" || battle_cinematic.atk_anim_state == "attack_ace")) battle_cinematic.atk_anim_state = "idle";
        if (battle_cinematic.is_twin_attack && _twin_wcls != "MELEE" && (battle_cinematic.twin_anim_state == "melee" || battle_cinematic.twin_anim_state == "attack_ace")) battle_cinematic.twin_anim_state = "idle";
    }

    // --- Update In-Flight Projectiles ---
    for (var i = array_length(battle_cinematic.projectiles) - 1; i >= 0; i--) {
        var _pj = battle_cinematic.projectiles[i];
        _pj.t += _pj.speed;
        _pj.cur_x = lerp(_pj.x1, _pj.x2, _pj.t);

        if (_pj.type == "KINETIC_CANNON" || _pj.type == "MICRO_MISSILE") {
            _pj.cur_y = lerp(_pj.y1, _pj.y2, _pj.t) - sin(_pj.t * pi) * 24.0;
        } else {
            _pj.cur_y = lerp(_pj.y1, _pj.y2, _pj.t);
        }

        if (_pj.t >= 1.0) {
            array_delete(battle_cinematic.projectiles, i, 1);
        }
    }

    // --- PHASE 2: Cut 3 Entry Setup & Defender Reaction (Frames 66 to 85) ---
    if (_t > 65) {
        if (_t >= 98 || battle_cinematic.weapon_class != "MELEE") {
            if (abs(battle_cinematic.atk_dash_x) > 0.5) {
                battle_cinematic.atk_dash_x = (abs(battle_cinematic.atk_dash_x) < 1.5) ? 0.0 : lerp(battle_cinematic.atk_dash_x, 0.0, 0.28);
            }
        }
        if (_t >= 98 || _twin_wcls != "MELEE") {
            if (abs(battle_cinematic.twin_dash_x) > 0.5) {
                battle_cinematic.twin_dash_x = (abs(battle_cinematic.twin_dash_x) < 1.5) ? 0.0 : lerp(battle_cinematic.twin_dash_x, 0.0, 0.28);
            }
        }
    }
    if (_t > 65 && _t <= 85) {
        battle_cinematic.phase = 2;

        // Cut 3 Start (_t == 67): Incoming projectile or melee dash toward Solo Defender
        var _c3_dash_start = (_def_home_x - _atk_home_x) - 1126.0 * _fdir;
        var _c3_dash_end = (_def_home_x - _atk_home_x) - 196.0 * _fdir;
        if (_t == 67) {
            battle_cinematic.projectiles = [];
            var _c3_def_sy = (battle_cinematic.is_air_def ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
            if (battle_cinematic.weapon_class == "MELEE") {
                if (_fdir > 0) battle_cinematic.atk_dash_x = -620.0;
                else battle_cinematic.atk_dash_x = _c3_dash_start;
                battle_cinematic.atk_anim_timer = 0;
            } else {
                battle_cinematic.atk_dash_x = 0.0;
                var _c3_px1 = (_fdir > 0) ? -60 : 1426;
                var _c3_px2 = _def_home_x - 16 * _fdir;
                array_push(battle_cinematic.projectiles, {
                    type: battle_cinematic.weapon.proj_type,
                    x1: _c3_px1, y1: 448 + _c3_def_sy, x2: _c3_px2, y2: 454 + _c3_def_sy,
                    cur_x: _c3_px1, cur_y: 448 + _c3_def_sy, t: 0.0, speed: 0.056,
                    trail: battle_cinematic.weapon.proj_type
                });
            }
            if (battle_cinematic.is_twin_attack) {
                if (_twin_wcls == "MELEE") {
                    battle_cinematic.twin_dash_x = (_def_home_x - ((_atk_side > 0) ? 1026 : 340)) - 1126.0 * _fdir;
                    battle_cinematic.twin_anim_timer = 0;
                } else {
                    battle_cinematic.twin_dash_x = 0.0;
                    if (!is_undefined(battle_cinematic.twin_weapon)) {
                        var _c3_tw_x1 = (_fdir > 0) ? -110 : 1476;
                        var _c3_tw_x2 = _def_home_x - 16 * _fdir;
                        array_push(battle_cinematic.projectiles, {
                            type: battle_cinematic.twin_weapon.proj_type,
                            x1: _c3_tw_x1, y1: 416 + _c3_def_sy, x2: _c3_tw_x2, y2: 430 + _c3_def_sy,
                            cur_x: _c3_tw_x1, cur_y: 416 + _c3_def_sy, t: 0.0, speed: 0.056,
                            trail: battle_cinematic.twin_weapon.proj_type
                        });
                    }
                }
            }
        }
        if (_t >= 68 && _t <= 84) {
            if (battle_cinematic.weapon_class == "MELEE") {
                battle_cinematic.atk_dash_x = lerp(battle_cinematic.atk_dash_x, _c3_dash_end, 0.24);
            }
            if (battle_cinematic.is_twin_attack && _twin_wcls == "MELEE") {
                var _tw_base_c3 = (_atk_side > 0) ? 1026 : 340;
                var _tw_end_c3 = (_def_home_x - _tw_base_c3) - 186.0 * _fdir;
                battle_cinematic.twin_dash_x = lerp(battle_cinematic.twin_dash_x, _tw_end_c3, 0.22);
            }
        }
        if (_t == 85 && (battle_cinematic.weapon_class == "MELEE" || (battle_cinematic.is_twin_attack && _twin_wcls == "MELEE"))) {
            if (battle_cinematic.weapon_class == "MELEE") {
                battle_cinematic.atk_anim_state = battle_cinematic.is_ace_signature ? "attack_ace" : "melee";
                battle_cinematic.atk_anim_timer = 0;
            }
            if (battle_cinematic.is_twin_attack && _twin_wcls == "MELEE") {
                var _tw_u_c3 = battle_cinematic.twin_wingman;
                var _tw_ace_c3 = (is_struct(_tw_u_c3) && ((_tw_u_c3[$ "is_pilot_ace"] ?? false) || (_tw_u_c3[$ "is_custom_ace"] ?? false) || ((_tw_u_c3[$ "will"] ?? 100) >= 130) || ((_tw_u_c3[$ "ace_overdrive_turns"] ?? 0) > 0)));
                battle_cinematic.twin_anim_state = _tw_ace_c3 ? "attack_ace" : "melee";
                battle_cinematic.twin_anim_timer = 0;
            }
            battle_cinematic.melee_cleave_timer = 24;
            battle_cinematic.melee_cleave_target = 1;
            battle_cinematic.melee_cleave_x = _def_home_x;
            battle_cinematic.melee_cleave_y = 450;
            battle_cinematic.screen_shake = 22.0;
            battle_cinematic.flash_alpha = 0.50;
            battle_cinematic.hitstop_frames = 4;
            array_push(battle_cinematic.impact_rings, {
                x: _def_home_x, y: 450, radius: 16, grow: 8.5, life: 16, max_life: 16,
                alpha: 1.0, col: make_color_rgb(80, 245, 255), width: 4.5
            });
            scr_audio_play_impact("kinetic", true);
            array_push(battle_cinematic.particles, {
                sprite: spr_fx_spark, x: _def_home_x, y: 450, frame: 0.0, speed: 0.40, scale: 2.2, alpha: 1.0
            });
        }

        // Defender Reaction Beat: Guard Brace / Evasive Thruster Dodge
        if (_t == 72) {
            var _tick_react = battle_cinematic[$ "def_reaction"] ?? "COUNTER";
            if (!battle_cinematic.is_hit) {
                var _def_mv_ev = is_struct(battle_cinematic.defender) ? string_lower(string(battle_cinematic.defender[$ "move_type"] ?? "biped")) : "biped";
                var _def_ev_up = !battle_cinematic.is_air_def && (_def_mv_ev == "aero" || _def_mv_ev == "hover" || ((battle_cinematic.hit_chance mod 2) == 0));
                battle_cinematic.def_evade_y_target = _def_ev_up ? -86.0 : 62.0;
                battle_cinematic.def_anim_state = "evade";
                battle_cinematic.def_anim_timer = 0;
                battle_cinematic.def_recoil_x = 34 * _fdir;
                battle_cinematic.def_recoil_vel = 13.0 * _fdir;
                battle_cinematic.evade_ghost_timer = 22;
                battle_cinematic.speedlines_alpha = 0.45;
                battle_cinematic.def_expr = "EVADED";
                if (is_struct(battle_cinematic.defender)) {
                    battle_cinematic.defender.anim_state = "evade";
                    if (!(battle_cinematic.defender[$ "pilot_is_player"] ?? false)) {
                        battle_cinematic.def_radio_bark = "Vernier burn successful! Impact vector cleared!";
                    }
                    apply_srw_will_gain(battle_cinematic.defender, 1, "EVADE");
                }
                scr_audio_play_sfx(snd_mech_boost, 1.0, 0.05);
                array_push(battle_cinematic.popups, {
                    text: "EVADED // +1 WILL",
                    x: _def_home_x, y: 410, color: make_color_rgb(80, 240, 255),
                    scale: 1.15, alpha: 1.0, timer: 50
                });
            } else if (_tick_react == "EVADE") {
                var _def_mv_ev2 = is_struct(battle_cinematic.defender) ? string_lower(string(battle_cinematic.defender[$ "move_type"] ?? "biped")) : "biped";
                var _def_ev_up2 = !battle_cinematic.is_air_def && (_def_mv_ev2 == "aero" || _def_mv_ev2 == "hover" || ((battle_cinematic.hit_chance mod 2) == 0));
                battle_cinematic.def_evade_y_target = _def_ev_up2 ? -86.0 : 62.0;
                battle_cinematic.def_anim_state = "evade";
                battle_cinematic.def_anim_timer = 0;
                battle_cinematic.def_recoil_x = 18 * _fdir;
                battle_cinematic.evade_ghost_timer = 10;
            } else if (_tick_react == "DEFEND" || (battle_cinematic[$ "is_ricochet"] ?? false) || (is_struct(battle_cinematic.defender) && (battle_cinematic.defender[$ "braced"] ?? false))) {
                battle_cinematic.def_anim_state = "guard";
                battle_cinematic.def_anim_timer = 0;
                if (is_struct(battle_cinematic.defender)) {
                    battle_cinematic.defender.anim_state = "guard";
                }
            }
        }
    }

    // --- PHASE 3: Impact & Front Mission Modular Damage Resolution (Frames 85 to 145) ---
    if (_t > 85 && _t <= 145) {
        battle_cinematic.phase = 3;

        if (_t == 86 && !battle_cinematic.applied_primary) {
            battle_cinematic.applied_primary = true;
            var _def = battle_cinematic.defender;
            var _atk = battle_cinematic.attacker;
            var _part = battle_cinematic.hit_part;
            var _dmg = battle_cinematic.mitigated_dmg;
            var _def_braced = (is_struct(_def) && (_def[$ "braced"] ?? false)) || ((battle_cinematic[$ "def_reaction"] ?? "COUNTER") == "DEFEND");

            if (battle_cinematic.is_hit && (battle_cinematic[$ "is_ricochet"] ?? false)) {
                // CLANG! Armor Ricochet -- Guard pose + angled ricochet tracers & metallic deflection spark streaks!
                battle_cinematic.screen_shake = 6.0;
                battle_cinematic.def_recoil_x = 8 * _fdir;
                battle_cinematic.hitstop_frames = 4;
                battle_cinematic.def_anim_state = "guard";
                battle_cinematic.def_anim_timer = 0;
                if (is_struct(_def)) _def.anim_state = "guard";

                var _ric_sy_off = (battle_cinematic.is_air_def ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
                var _ric_x = _def_home_x - 46 * _fdir;
                var _ric_y = 450 + _ric_sy_off;
                array_push(battle_cinematic.impact_rings, {
                    x: _ric_x, y: _ric_y, radius: 12, grow: 6.5, life: 14, max_life: 14,
                    alpha: 1.0, col: make_color_rgb(100, 245, 255), width: 3.5
                });
                scr_audio_play_sfx(snd_impact_armor, 1.0, 0.08);
                for (var _rtr = 0; _rtr < 3; _rtr++) {
                    var _r_ang = (_fdir > 0) ? (180 - irandom_range(35, 65)) : irandom_range(35, 65);
                    var _r_dist = random_range(240, 360);
                    array_push(battle_cinematic.projectiles, {
                        type: "RICOCHET_TRACER",
                        x1: _ric_x, y1: _ric_y,
                        x2: _ric_x + lengthdir_x(_r_dist, _r_ang),
                        y2: _ric_y + lengthdir_y(_r_dist, _r_ang),
                        cur_x: _ric_x, cur_y: _ric_y, t: 0.0,
                        speed: random_range(0.085, 0.125),
                        trail: "RICOCHET_TRACER"
                    });
                }
                for (var _rsk = 0; _rsk < 10; _rsk++) {
                    var _s_ang = (_fdir > 0) ? (180 - random_range(35, 65)) : random_range(35, 65);
                    var _s_spd = random_range(10.0, 20.0);
                    array_push(battle_cinematic.particles, {
                        sprite: -1, is_streak: true, no_gravity: true,
                        x: _ric_x + irandom_range(-4, 4), y: _ric_y + irandom_range(-8, 8),
                        vx: lengthdir_x(_s_spd, _s_ang), vy: lengthdir_y(_s_spd, _s_ang),
                        len: random_range(18, 32),
                        col: ((_rsk % 3) == 0) ? c_white : (((_rsk % 2) == 0) ? make_color_rgb(255, 225, 110) : make_color_rgb(100, 245, 255)),
                        frame: 0.0, speed: 0.0, scale: 1.0, alpha: 1.0,
                        life: irandom_range(10, 16), max_life: 16
                    });
                }
                array_push(battle_cinematic.popups, {
                    text: "* ARMOR RICOCHET! 0 DMG! *",
                    x: _def_home_x, y: 410, color: make_color_rgb(100, 240, 255),
                    scale: 1.30, alpha: 1.0, timer: 68
                });
                var _rx_hex = iso_to_screen_x(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom);
                var _ry_hex = iso_to_screen_y(_def.grid_c, _def.grid_r, _def.elev, cam_x, cam_y, zoom);
                add_floating_text(_rx_hex, _ry_hex - 54, "* RICOCHET! 0 DMG *", make_color_rgb(100, 240, 255));
                screen_shake = max(screen_shake, 7.0);
                add_log("[ARMOR RICOCHET!] Conventional round deflected cleanly off " + _def.callsign + "'s alloy glacis (0 DMG)!");
                if (!trial_bark_ricochet) {
                    trial_bark_ricochet = true;
                    scr_vn_trigger_combat_intercom("GEN. GREGORY BRIGGS [OBSERVER]", spr_portrait_briggs, "MY GOD! A direct heavy cannon round just bounced straight off its chest armor with ZERO penetration!", 220, make_color_rgb(110, 195, 255));
                }
            } else if (battle_cinematic.is_hit) {
                battle_cinematic.screen_shake = settings_screen_shake ? (_def_braced ? 10.0 : 16.0) : 0.0;
                battle_cinematic.flash_alpha = _def_braced ? 0.25 : 0.45;
                battle_cinematic.def_anim_state = _def_braced ? "guard" : "hit";
                battle_cinematic.def_anim_timer = 0;
                if (is_struct(_def)) _def.anim_state = _def_braced ? "guard" : "hit";
                battle_cinematic.def_expr = _def_braced ? "DEFENDING" : "TAKING_HIT";
                battle_cinematic.def_recoil_x = (_def_braced ? 12 : 26) * _fdir;
                battle_cinematic.def_recoil_vel = (_def_braced ? 8.0 : 15.0) * _fdir;
                battle_cinematic.def_recoil_y = _def_braced ? -2 : -7;
                battle_cinematic.limb_flash_part = _part;
                battle_cinematic.limb_flash_timer = 24;
                var _pre_limb = variable_struct_get(_def.components, _part);
                var _is_kill_hit = (_part == "torso" && _pre_limb.cur - _dmg <= 0);
                battle_cinematic.hitstop_frames = (battle_cinematic.is_crushing || _is_kill_hit) ? 6 : 4;
                battle_cinematic.hit_flash_def = 6;
                battle_cinematic.speedlines_alpha = max(battle_cinematic.speedlines_alpha, 0.72);
                var _imp_col = (_is_kill_hit || battle_cinematic.is_crushing) ? make_color_rgb(255, 230, 80) : ((battle_cinematic.weapon_class == "ENERGY") ? make_color_rgb(80, 240, 255) : make_color_rgb(255, 145, 65));
                array_push(battle_cinematic.impact_rings, {
                    x: _def_home_x, y: 450, radius: 18, grow: (_is_kill_hit ? 10.5 : 7.5), life: 18, max_life: 18,
                    alpha: 1.0, col: _imp_col, width: (_is_kill_hit ? 5.5 : 3.5)
                });
                array_push(battle_cinematic.impact_rings, {
                    x: _def_home_x, y: 450, radius: 8, grow: 4.5, life: 12, max_life: 12,
                    alpha: 1.0, col: c_white, width: 2.5
                });

                // K3: Damage-Type Tag & Braced/Crit Clash Popup
                var _wcls = variable_struct_exists(battle_cinematic, "weapon_class") ? string_upper(battle_cinematic.weapon_class) : "KINETIC";
                var _dtag_col = (_wcls == "ENERGY") ? make_color_rgb(90, 235, 255) : ((_wcls == "MELEE") ? make_color_rgb(255, 220, 70) : make_color_rgb(255, 165, 70));
                var _b_note = (variable_struct_exists(_def, "braced") && _def.braced) ? " [BRACED -40%]" : "";
                array_push(battle_cinematic.popups, {
                    text: "-" + string(_dmg) + " DMG [" + _wcls + "]" + _b_note,
                    x: _def_home_x, y: 422, color: _dtag_col,
                    scale: 1.15, alpha: 1.0, timer: 55
                });
                if (battle_cinematic.is_twin_attack) {
                    array_push(battle_cinematic.impact_rings, {
                        x: _def_home_x, y: 450, radius: 12, grow: 8.8, life: 20, max_life: 20,
                        alpha: 1.0, col: make_color_rgb(255, 220, 75), width: 4.5
                    });
                    array_push(battle_cinematic.popups, {
                        text: "TWIN COMBO! 1.65x",
                        x: _def_home_x, y: 366, color: make_color_rgb(255, 220, 75),
                        scale: 1.25, alpha: 1.0, timer: 62
                    });
                }

                scr_audio_play_impact("kinetic", (battle_cinematic.weapon.damage > 50));

                // Goal G: Boss Regenerative Phase Barrier Absorption
                if (variable_struct_exists(_def, "barrier_cur") && _def.barrier_cur > 0) {
                    var _absorbed = min(_def.barrier_cur, _dmg);
                    _def.barrier_cur -= _absorbed;
                    _dmg -= _absorbed;
                    battle_cinematic.mitigated_dmg = _dmg;
                    array_push(battle_cinematic.popups, {
                        text: "[PHASE BARRIER -" + string(_absorbed) + "]",
                        x: _def_home_x, y: 368, color: make_color_rgb(80, 220, 255),
                        scale: 1.15, alpha: 1.0, timer: 60
                    });
                    add_log("[BARRIER ABSORB] Ouroboros Prime Phase Barrier absorbed " + string(_absorbed) + " damage! (" + string(_def.barrier_cur) + " remaining)");
                }

                // Deduct modular limb damage (Unified Hull HP)
                var _limb = variable_struct_get(_def.components, _part);
                _limb.cur = max(0, _limb.cur - _dmg);
                if (is_struct(_atk)) apply_srw_will_gain(_atk, 2, "HIT");
                if (is_struct(_atk) && _atk.team == "ALLIED" && _dmg > trial_max_single_hit) trial_max_single_hit = _dmg;

                // Hex-Stack Splash Damage: A successful hit splashes ALL other units stacked on that hex (55% DMG, -15% with AEGIS_PHALANX)!
                var _def_hex_stk = get_stack_at_tile(_def.grid_c, _def.grid_r, _def.team);
                var _spl_dmg = max(10, floor(_dmg * 0.55));
                if (_def.team == "ALLIED" && variable_instance_exists(id, "active_squad_formation") && active_squad_formation == "AEGIS_PHALANX" && (variable_struct_get(_def, "power_output") ?? 12) >= 10) {
                    _spl_dmg = max(8, floor(_spl_dmg * 0.85));
                }
                var _spl_hits = 0;
                var _spl_kills = 0;
                for (var _si = 0; _si < array_length(_def_hex_stk); _si++) {
                    var _su_sp = _def_hex_stk[_si];
                    if (_su_sp == _def || _su_sp.is_destroyed) continue;
                    var _sp_u_dmg = max(5, floor(_spl_dmg * max(0.25, 1.0 + (get_unit_ace_aura_mods(_su_sp).splash_dmg_taken_pct / 100.0))));
                    _su_sp.components.torso.cur = max(0, _su_sp.components.torso.cur - _sp_u_dmg);
                    _spl_hits++;
                    if (_su_sp.components.torso.cur <= 0) {
                        trigger_unit_destruction_fx(_su_sp);
                        _spl_kills++;
                    }
                }
                if (_spl_hits > 0) {
                    add_log("[STACK SPLASH] Salvo splashed " + string(_spl_hits) + " stacked unit(s) for -" + string(_spl_dmg) + " HULL each" + (_spl_kills > 0 ? (" (" + string(_spl_kills) + " DESTROYED!)") : "!") );
                    array_push(battle_cinematic.popups, {
                        text: "SPLASH x" + string(_spl_hits) + " (-" + string(_spl_dmg) + ")",
                        x: _def_home_x, y: 394, color: make_color_rgb(255, 200, 75),
                        scale: 1.05, alpha: 1.0, timer: 55
                    });
                }

                // Destructible Cover Degradation on Primary Impact (Pass L + Breacher T2 Cover Shatter)
                var _wc_pt = (is_struct(battle_cinematic.weapon) && variable_struct_exists(battle_cinematic.weapon, "proj_type")) ? string_upper(battle_cinematic.weapon.proj_type) : "";
                if (_wc_pt == "KINETIC_CANNON" || _wc_pt == "MICRO_MISSILE" || _wc_pt == "RAILGUN_SLUG" || _wc_pt == "MISSILE") {
                    var _wc_cov_dmg = battle_cinematic.raw_damage + (((_atk[$ "doc_vs_braced_heavy_dmg_pct"] ?? 0) > 0) ? 25 : 0);
                    damage_tile_cover(_def.grid_c, _def.grid_r, _wc_cov_dmg, false);
                }

                try_apply_breacher_endure(_def, _part, _limb);
                // Goal Final: Limb Detachment & Persistent Battle Scars
                if (_limb.cur <= 0 && (_limb.intact || (_part == "torso" && !_def.is_destroyed))) {
                    _limb.intact = false;
                    variable_struct_set(_def.damaged_parts, _part, true);
                    battle_cinematic.def_expr = "CRIPPLED";
                    if (!(_def[$ "pilot_is_player"] ?? false)) {
                        battle_cinematic.def_radio_bark = "Warning! " + string_upper(_limb.name) + " destroyed!";
                    }

                    // Burst of socket explosions & sparks
                    array_push(battle_cinematic.particles, {
                        sprite: spr_fx_explosion, x: _def_home_x + irandom_range(-16, 16), y: 455 + irandom_range(-16, 16),
                        frame: 0.0, speed: 0.32, scale: 1.85, alpha: 1.0
                    });
                    array_push(battle_cinematic.particles, {
                        sprite: spr_fx_explosion, x: _def_home_x + irandom_range(-28, 28), y: 432 + irandom_range(-20, 14),
                        frame: -1.0, speed: 0.30, scale: 1.55, alpha: 1.0
                    });

                    // Burst of socket sparks
                    for (var sk = 0; sk < 3; sk++) {
                        array_push(battle_cinematic.particles, {
                            sprite: spr_fx_spark, x: _def_home_x + irandom_range(-18, 18), y: 455 + irandom_range(-22, 22),
                            frame: 0.0, speed: 0.35, scale: 1.9, alpha: 1.0
                        });
                    }

                    array_push(battle_cinematic.popups, {
                        text: "[HULL DESTROYED!]",
                        x: _def_home_x, y: 338, color: make_color_rgb(255, 60, 60),
                        scale: 1.25, alpha: 1.0, timer: 70
                    });

                    // Catastrophic Kill Check
                    if (_part == "torso") {
                        battle_cinematic.def_death_timer = 1;
                        trigger_unit_destruction_fx(_def);
                        if (is_struct(_atk)) {
                            apply_srw_will_gain(_atk, 5, "KILL");
                            for (var _awi_c = 0; _awi_c < array_length(units); _awi_c++) {
                                var _awu_c = units[_awi_c];
                                if (is_struct(_awu_c) && _awu_c != _atk && _awu_c.team == _atk.team && !(_awu_c[$ "is_destroyed"] ?? false)) {
                                    apply_srw_will_gain(_awu_c, 1, "ALLY_KILL");
                                }
                            }
                        }
                        add_log("[CATASTROPHIC KILL] " + _def.callsign + " REACTOR BREACH! Unit neutralized.");
                        var _is_tr_k = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && (obj_GameManager.active_combat_context[$ "is_proving_trial"] ?? false));
                        if (_is_tr_k && _atk.team == "ALLIED" && !trial_bark_kill) {
                            trial_bark_kill = true;
                            scr_vn_trigger_combat_intercom("DIR. KURODA [ZAIBATSU OBSERVER]", spr_portrait_kuroda, "Unbelievable! One salvo vaporized the target wing... Every conventional tank in our fleet is now obsolete. Prepare a blank check!", 230, make_color_rgb(205, 155, 255));
                        }

                        grid_cover[_def.grid_c][_def.grid_r] = 2;
                        grid_cover_hp[_def.grid_c][_def.grid_r] = 220;
                        add_log("[FIELD WRECKAGE] Smoldering chassis created tactical cover on tile (" + string(_def.grid_c) + ", " + string(_def.grid_r) + ")");

                        var _ej_roll = irandom_range(1, 100);
                        if (variable_struct_exists(_atk, "kills")) _atk.kills++; else _atk.kills = 1;

                        if (is_struct(_atk) && variable_struct_exists(_atk, "pilot_struct") && is_struct(_atk.pilot_struct)) {
                            _atk.battle_kills = (variable_struct_get(_atk, "battle_kills") ?? 0) + 1;
                            var _atk_lbl_u = (_atk.team == "ALLIED") ? "PMC" : "Hostile";
                            var _xp_res_u = scr_pilot_award_xp(_atk.pilot_struct, 80, 1, _atk_lbl_u);
                            if (_xp_res_u.promoted) {
                                add_log("[RANK UP!] " + _atk.pilot_name + " promoted to " + string_upper(_xp_res_u.new_rank) + "!");
                            }
                        }
                        if (_atk.team == "ALLIED" && instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                            for (var ap = 0; ap < array_length(obj_GameManager.facilities.roster_pilots); ap++) {
                                var _aplt = obj_GameManager.facilities.roster_pilots[ap];
                                if (_aplt.name == _atk.pilot_name || string_pos(_atk.pilot_name, _aplt.name) > 0) {
                                    _aplt.kills = (variable_struct_exists(_aplt, "kills") ? _aplt.kills : 0) + 1;
                                    if (_aplt.kills >= 5) {
                                        obj_GameManager.mutate_pilot_trait(ap, "Ace Predator");
                                    }
                                    break;
                                }
                            }
                        }

                        if (variable_struct_exists(_def, "pilot_struct") && is_struct(_def.pilot_struct)) {
                            var _ovk_u = max(0, -_limb.cur) / max(1, _limb.max);
                            var _k_id_u = (is_struct(_atk)) ? (variable_struct_get(_atk, "character_id") ?? "player") : "player";
                            var _ctx_sec_u = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) ? (variable_struct_get(obj_GameManager.active_combat_context, "sector_name") ?? "Combat Zone") : "Combat Zone";
                            var _dest_res_u = scr_pilot_resolve_destruction(_def.pilot_struct, (_def.team == "ALLIED"), _ovk_u, _k_id_u, _ctx_sec_u);
                            add_log("[PILOT FATE] " + _def.pilot_name + ": " + _dest_res_u.summary);
                        } else if (_def.team == "HOSTILE" && _ej_roll <= 35) {
                            var _pow_id = "pow_" + string(irandom(99999));
                            var _pow_pilot = {
                                id: _pow_id,
                                name: _def.pilot_name,
                                callsign: _def.callsign,
                                tier: 2,
                                current_faction_id: "faction_c",
                                is_imprisoned: true,
                                combat_stat: irandom_range(6, 9),
                                tactics_stat: irandom_range(6, 8),
                                accuracy: irandom_range(75, 88),
                                reflexes: irandom_range(72, 85),
                                affinity: _def.mech_type,
                                rank_perks: ["Deadly Aim"]
                            };
                            array_push(captured_pows, _pow_pilot);
                            add_log("[POW CAPTURED] " + _def.pilot_name + " escape pod intercepted! Transferred to Base Brig.");
                        } else if (_def.team == "ALLIED" && instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                            for (var p = 0; p < array_length(obj_GameManager.facilities.roster_pilots); p++) {
                                var _plt = obj_GameManager.facilities.roster_pilots[p];
                                if (_plt.name == _def.pilot_name || string_pos(_def.pilot_name, _plt.name) > 0) {
                                    _plt.fatigue = min(100, (variable_struct_exists(_plt, "fatigue") ? _plt.fatigue : 0) + 40);
                                    _plt.status = "HOSPITALIZED";
                                    _plt.recovery_days_left = (_ej_roll <= 80) ? 2 : 4;
                                    add_log("[EJECTION SUCCESS] " + _def.pilot_name + " admitted to ICU (" + string(_plt.recovery_days_left) + " turns).");
                                    obj_GameManager.mutate_pilot_trait(p, "Iron Survivor");
                                    break;
                                }
                            }
                        } else {
                            if (_ej_roll <= 65) add_log("[EJECTION SUCCESS] Pilot ejected safely via escape pod.");
                            else if (_ej_roll <= 88) add_log("[PILOT INJURED] Escape pod damaged during ejection; pilot hospitalized for 3 campaign turns.");
                            else add_log("[KIA] Catastrophic cockpit breach; pilot lost in action.");
                        }

                        if (variable_struct_get(_def, "is_named_rival") ?? false) {
                            var _atk_pid_rv = variable_struct_get(_atk, "character_id") ?? (variable_struct_get(_atk, "id") ?? "");
                            var _atk_pnm_rv = variable_struct_get(_atk, "pilot_name") ?? _atk.callsign;
                            var _rv_upd = scr_nemesis_record_rival_clash(_def.rival_id, _atk_pid_rv, _atk_pnm_rv, "DEFEATED");
                            if (!is_undefined(_rv_upd)) {
                                if (_rv_upd.status == "IMPRISONED") {
                                    add_log("[RIVAL CAPTURED!] " + _rv_upd.name + " ejected after 3rd defeat and was hauled to the PMC Brig!");
                                } else {
                                    var _ret_line = scr_nemesis_format_rival_bark(_rv_upd.retreat_bark, _atk_pnm_rv);
                                    add_log("[RIVAL SCARRED RETREAT] " + _rv_upd.name + ": \"" + _ret_line + "\" -> Escalated to " + _rv_upd.signature_chassis_tiers[_rv_upd.era_tier]);
                                }
                                if (instance_exists(obj_GameManager)) {
                                    obj_GameManager.last_rival_aar_note = _rv_upd.post_battle_quip;
                                    if (variable_instance_exists(obj_GameManager, "record_ace_part_salvage")) {
                                        var _ap_salv = obj_GameManager.record_ace_part_salvage(_rv_upd.name, _rv_upd.faction_id, _rv_upd.signature_chassis_tiers[_rv_upd.era_tier]);
                                        add_log("[ACE SALVAGE] Recovered " + _ap_salv.name + " (" + _ap_salv.bonus_lbl + ") for Mech Builder!");
                                    }
                                }
                            }
                        } else if (variable_struct_exists(_def, "character_id") || (variable_struct_exists(_def, "is_nemesis") && _def.is_nemesis)) {
                            if (instance_exists(obj_NemesisManager)) {
                                var _def_cid = variable_struct_get(_def, "character_id") ?? _def.id;
                                obj_NemesisManager.add_prisoner(_def_cid, _def.pilot_name ?? _def.callsign);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.funds += 150000;
                                add_log("[NEMESIS BOUNTY] +150,000 Cr bounty awarded for neutralising rival ace!");
                                if ((variable_struct_get(_def, "is_pilot_ace") ?? false) && variable_instance_exists(obj_GameManager, "record_ace_part_salvage")) {
                                    var _ap_salv2 = obj_GameManager.record_ace_part_salvage(_def.pilot_name ?? _def.callsign, variable_struct_get(_def, "faction_id") ?? "independent", _def.callsign);
                                    add_log("[ACE SALVAGE] Recovered " + _ap_salv2.name + " (" + _ap_salv2.bonus_lbl + ")!");
                                }
                            }
                            scr_research_award_salvage_intel("WEAPONS", 25);
                        }

                        if (_def.team == "HOSTILE" && instance_exists(obj_GameManager)) {
                            var _is_prol_salv = (variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context) && ((variable_struct_get(obj_GameManager.active_combat_context, "is_prologue") ?? false) || (variable_struct_get(obj_GameManager.active_combat_context, "is_boarding_defense") ?? false)));
                            if (!_is_prol_salv) {
                                var _scarcity_pk = (variable_instance_exists(obj_GameManager, "active_mutators") && is_array(obj_GameManager.active_mutators) && array_get_index(obj_GameManager.active_mutators, "SCARCITY_PROTOCOL") != -1);
                                var _liq_pk = (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "salvage_double_active") && obj_FactionManager.salvage_double_active) ? 2 : 1;
                                var _salv_tung = (_scarcity_pk ? 4 : 3) * _liq_pk;
                                var _salv_sil  = (_scarcity_pk ? 2 : 1) * _liq_pk;
                                obj_GameManager.add_raw_material("mat_tungsten", _salv_tung);
                                obj_GameManager.add_raw_material("mat_silica_carb", _salv_sil);
                                if (variable_instance_exists(obj_GameManager, "record_chassis_salvage")) {
                                    var _def_chassis = variable_struct_exists(_def, "chassis_id") ? _def.chassis_id : (variable_struct_exists(_def, "mech_type") ? _def.mech_type : "ironclad");
                                    var _salv = obj_GameManager.record_chassis_salvage(_def_chassis, _def.callsign);
                                    add_log("[SALVAGE] +" + string(_salv_tung) + " Tungsten, +" + string(_salv_sil) + " Silica | " + string_upper(_def_chassis) + " Wreck Core (" + string(_salv.count) + "/3)");
                                    if (_salv.newly_unlocked) {
                                        add_log("[FOUNDRY UNLOCK] " + string_upper(_def_chassis) + " chassis reverse-engineered for Foundry fabrication!");
                                    }
                                }
                            }
                        }

                        if (variable_struct_exists(_def, "is_boss") && _def.is_boss && ((variable_instance_exists(id, "is_crisis_boss_battle") && is_crisis_boss_battle) || _def.id == "BOSS_OUROBOROS")) {
                            crisis_defeated = true;
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.crisis_defeated = true;
                                obj_GameManager.evaluate_campaign_victory();
                            }
                        }
                    }
                } else if (_dmg > 80) {
                    battle_cinematic.atk_expr = "CRITICAL_SUCCESS";
                    if (!(_atk[$ "pilot_is_player"] ?? false)) {
                        battle_cinematic.atk_radio_bark = "Direct armor breach confirmed! Target integrity failing!";
                    }
                }

                // Explosions on Defender Lead
                array_push(battle_cinematic.particles, {
                    sprite: spr_fx_explosion, x: _def_home_x + irandom_range(-16, 16), y: 455 + irandom_range(-20, 20),
                    frame: 0.0, speed: 0.35, scale: 1.95, alpha: 1.0
                });

                // Damage Popup
                array_push(battle_cinematic.popups, {
                    text: "-" + string(_dmg) + (battle_cinematic.is_crushing ? " CRIT!" : " HULL"),
                    x: _def_home_x, y: 452, color: battle_cinematic.is_crushing ? make_color_rgb(255, 220, 50) : make_color_rgb(255, 120, 80),
                    scale: battle_cinematic.is_crushing ? 1.35 : 1.15, alpha: 1.0, timer: 65
                });
            }
        }
    }

    // --- PHASE 4: Counter-Attack Salvo (Reverse 3-Cut Sequence: Frames 145 to 225) ---
    if (battle_cinematic.has_counter && _t > 145 && _t <= 225) {
        battle_cinematic.phase = 4;
        var _is_cnt_melee = (battle_cinematic.counter_weapon_class == "MELEE");

        if (_t == 146) {
            battle_cinematic.projectiles = [];
            battle_cinematic.casings = [];
            battle_cinematic.def_anim_state = "idle";
            battle_cinematic.def_anim_timer = 0;
            battle_cinematic.def_recoil_x = 0.0;
            battle_cinematic.def_evade_y = 0.0;
            battle_cinematic.def_evade_y_target = 0.0;
            battle_cinematic.def_dash_x = 0.0;
            battle_cinematic.atk_anim_state = "idle";
            battle_cinematic.atk_recoil_x = 0.0;
            battle_cinematic.atk_evade_y = 0.0;
            battle_cinematic.atk_evade_y_target = 0.0;
        }

        // Counter Cut 1 (_t == 150): Counter Attacker (_def) on _def_home_x fires in _cdir
        if (_t == 150 && !battle_cinematic.applied_counter) {
            battle_cinematic.applied_counter = true;
            battle_cinematic.def_anim_timer = 0;
            if (_is_cnt_melee) {
                var _def_c_ace = (is_struct(battle_cinematic.defender) && ((battle_cinematic.defender[$ "is_pilot_ace"] ?? false) || (battle_cinematic.defender[$ "is_custom_ace"] ?? false) || ((battle_cinematic.defender[$ "will"] ?? 100) >= 130) || ((battle_cinematic.defender[$ "ace_overdrive_turns"] ?? 0) > 0)));
                battle_cinematic.def_anim_state = _def_c_ace ? "attack_ace" : "melee";
                scr_audio_play_weapon("blade");
            } else {
                battle_cinematic.def_anim_state = "fire";
                battle_cinematic.def_recoil_x = -14 * _cdir;
                scr_audio_play_weapon(battle_cinematic.counter_weapon.short_name);

                var _c_def_sy = (battle_cinematic.is_air_def ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
                var _def_sock = scr_get_mech_barrel_socket(battle_cinematic.defender, _def_home_x, 548 + _c_def_sy, 2.15, _def_fac);
                battle_cinematic.muzzle_flash_timer = 7;
                battle_cinematic.muzzle_x = _def_sock.muzzle_x;
                battle_cinematic.muzzle_y = _def_sock.muzzle_y;
                battle_cinematic.muzzle_col = (battle_cinematic.counter_weapon_class == "ENERGY") ? make_color_rgb(80, 240, 255) : make_color_rgb(255, 220, 110);
                array_push(battle_cinematic.particles, {
                    sprite: spr_fx_spark, x: _def_sock.muzzle_x, y: _def_sock.muzzle_y,
                    frame: 0.0, speed: 0.45, scale: 1.8, alpha: 1.0
                });
                array_push(battle_cinematic.projectiles, {
                    type: battle_cinematic.counter_weapon.proj_type,
                    x1: _def_sock.muzzle_x, y1: _def_sock.muzzle_y, x2: _proj_end_ctr, y2: _def_sock.muzzle_y - 10,
                    cur_x: _def_sock.muzzle_x, cur_y: _def_sock.muzzle_y, t: 0.0, speed: 0.09,
                    trail: battle_cinematic.counter_weapon.proj_type
                });
            }
        }
        if (_t >= 154 && _t <= 170 && _is_cnt_melee) {
            battle_cinematic.def_dash_x = lerp(battle_cinematic.def_dash_x, 1180.0 * _cdir, 0.18);
            battle_cinematic.speedlines_alpha = 0.85;
        }

        // Counter Cut 2 (_t == 171..186): Counter Projectile / Dash Pan
        if (_t == 171) {
            battle_cinematic.projectiles = [];
            battle_cinematic.muzzle_flash_timer = 0;
            battle_cinematic.speedlines_alpha = 0.90;
            if (_is_cnt_melee) {
                battle_cinematic.def_dash_x = -620.0 * _cdir;
                scr_audio_play_sfx(snd_mech_boost, 0.85, 0.04);
            } else {
                battle_cinematic.def_anim_state = "idle";
                var _cpan_x1 = (_cdir > 0) ? -40 : 1406;
                var _cpan_x2 = (_cdir > 0) ? 1420 : -60;
                array_push(battle_cinematic.projectiles, {
                    type: battle_cinematic.counter_weapon.proj_type,
                    x1: _cpan_x1, y1: 386, x2: _cpan_x2, y2: 386,
                    cur_x: _cpan_x1, cur_y: 386, t: 0.0, speed: 0.072,
                    trail: battle_cinematic.counter_weapon.proj_type
                });
            }
        }
        if (_t >= 171 && _t <= 186) {
            battle_cinematic.speedlines_alpha = max(battle_cinematic.speedlines_alpha, 0.85);
            if (_is_cnt_melee) {
                battle_cinematic.def_dash_x = lerp(-620.0 * _cdir, 1180.0 * _cdir, clamp((_t - 171) / 15.0, 0.0, 1.0));
            }
        }

        // Counter Cut 3 (_t == 187..225): Counter Defender (_atk) on _atk_home_x
        var _c_dash_start = (_atk_home_x - _def_home_x) - 1126.0 * _cdir;
        var _c_dash_end = (_atk_home_x - _def_home_x) - 196.0 * _cdir;
        if (_t == 187) {
            battle_cinematic.projectiles = [];
            var _c3_atk_sy = (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
            if (_is_cnt_melee) {
                if (_cdir > 0) battle_cinematic.def_dash_x = -620.0;
                else battle_cinematic.def_dash_x = _c_dash_start;
                battle_cinematic.def_anim_timer = 0;
            } else {
                battle_cinematic.def_dash_x = 0.0;
                var _c3_cpx1 = (_cdir > 0) ? -60 : 1426;
                var _c3_cpx2 = _atk_home_x - 16 * _cdir;
                array_push(battle_cinematic.projectiles, {
                    type: battle_cinematic.counter_weapon.proj_type,
                    x1: _c3_cpx1, y1: 448 + _c3_atk_sy, x2: _c3_cpx2, y2: 454 + _c3_atk_sy,
                    cur_x: _c3_cpx1, cur_y: 448 + _c3_atk_sy, t: 0.0, speed: 0.125,
                    trail: battle_cinematic.counter_weapon.proj_type
                });
            }
        }
        if (_t >= 188 && _t <= 194 && _is_cnt_melee) {
            battle_cinematic.def_dash_x = lerp(battle_cinematic.def_dash_x, _c_dash_end, 0.32);
        }
        if (_is_cnt_melee && _t == 194) {
            battle_cinematic.def_anim_timer = 0;
            battle_cinematic.melee_cleave_timer = 24;
            battle_cinematic.melee_cleave_target = 0;
            battle_cinematic.melee_cleave_x = _atk_home_x;
            battle_cinematic.melee_cleave_y = 450;
            battle_cinematic.screen_shake = 18.0;
            scr_audio_play_impact("kinetic", true);
        }
        if (_t == 212 && battle_cinematic.def_anim_state != "idle") {
            battle_cinematic.def_anim_state = "idle";
        }

        // Counter Dodge Pre-Shift at frame 191 so suit clears incoming shot line cleanly
        if (_t == 191 && !battle_cinematic.counter_is_hit) {
            var _atk_mv_pre = is_struct(battle_cinematic.attacker) ? string_lower(string(battle_cinematic.attacker[$ "move_type"] ?? "biped")) : "biped";
            var _atk_ev_up_pre = !battle_cinematic.is_air_atk && (_atk_mv_pre == "aero" || _atk_mv_pre == "hover" || ((battle_cinematic.counter_hit_chance mod 2) == 0));
            battle_cinematic.atk_evade_y_target = _atk_ev_up_pre ? -86.0 : 62.0;
            battle_cinematic.atk_anim_state = "evade";
            battle_cinematic.atk_anim_timer = 0;
        }

        // Counter Impact at frame 195
        if (_t == 195) {
            var _atk = battle_cinematic.attacker;
            var _atk_braced = (is_struct(_atk) && (_atk[$ "braced"] ?? false));
            if (battle_cinematic.counter_is_hit) {
                battle_cinematic.atk_anim_state = _atk_braced ? "guard" : "hit";
                battle_cinematic.atk_anim_timer = 0;
                if (is_struct(_atk)) _atk.anim_state = _atk_braced ? "guard" : "hit";
                battle_cinematic.atk_expr = _atk_braced ? "DEFENDING" : "TAKING_HIT";
                battle_cinematic.atk_recoil_x = (_atk_braced ? 10 : 22) * _cdir;
                battle_cinematic.atk_recoil_vel = (_atk_braced ? 7.0 : 13.0) * _cdir;
                battle_cinematic.screen_shake = settings_screen_shake ? (_atk_braced ? 7.0 : 12.0) : 0.0;
                battle_cinematic.hitstop_frames = _atk_braced ? 3 : 4;
                battle_cinematic.hit_flash_atk = 4;
                scr_audio_play_impact("kinetic", false);

                var _cpart = battle_cinematic.counter_hit_part;
                var _cdmg = battle_cinematic.counter_damage;
                var _climb = variable_struct_get(_atk.components, _cpart);
                _climb.cur = max(0, _climb.cur - _cdmg);
                if (is_struct(battle_cinematic.defender)) apply_srw_will_gain(battle_cinematic.defender, 2, "COUNTER_HIT");
                try_apply_breacher_endure(_atk, _cpart, _climb);
                if (_climb.cur <= 0 && (_climb.intact || (_cpart == "torso" && !_atk.is_destroyed))) {
                    _climb.intact = false;
                    variable_struct_set(_atk.damaged_parts, _cpart, true);
                    if (_cpart == "torso") {
                        battle_cinematic.atk_death_timer = 1;
                        trigger_unit_destruction_fx(_atk);
                        if (is_struct(battle_cinematic.defender)) {
                            apply_srw_will_gain(battle_cinematic.defender, 5, "COUNTER_KILL");
                            for (var _cwi = 0; _cwi < array_length(units); _cwi++) {
                                var _cwu = units[_cwi];
                                if (is_struct(_cwu) && _cwu != battle_cinematic.defender && _cwu.team == battle_cinematic.defender.team && !(_cwu[$ "is_destroyed"] ?? false)) {
                                    apply_srw_will_gain(_cwu, 1, "ALLY_KILL");
                                }
                            }
                        }
                        battle_cinematic.atk_expr = "CRIPPLED";
                        if (!(_atk[$ "pilot_is_player"] ?? false)) {
                            battle_cinematic.atk_radio_bark = "Mayday! Reactor breach! Ejecting!";
                        }
                        add_log("[CATASTROPHIC KILL] " + _atk.callsign + " destroyed by counter-fire!");
                    }
                }

                array_push(battle_cinematic.particles, {
                    sprite: spr_fx_explosion, x: _atk_home_x + irandom_range(-16, 16), y: 455 + irandom_range(-20, 20),
                    frame: 0.0, speed: 0.35, scale: 1.85, alpha: 1.0
                });
                array_push(battle_cinematic.popups, {
                    text: "[COUNTER] -" + string(_cdmg) + " HULL",
                    x: _atk_home_x, y: 422, color: make_color_rgb(255, 120, 80),
                    scale: 1.15, alpha: 1.0, timer: 55
                });
            } else {
                if (is_struct(_atk)) apply_srw_will_gain(_atk, 1, "EVADE");
                var _atk_mv_ev = is_struct(_atk) ? string_lower(string(_atk[$ "move_type"] ?? "biped")) : "biped";
                var _atk_ev_up = !battle_cinematic.is_air_atk && (_atk_mv_ev == "aero" || _atk_mv_ev == "hover" || ((battle_cinematic.counter_hit_chance mod 2) == 0));
                if ((battle_cinematic[$ "atk_evade_y_target"] ?? 0.0) == 0.0) {
                    battle_cinematic.atk_evade_y_target = _atk_ev_up ? -86.0 : 62.0;
                }
                battle_cinematic.atk_anim_state = "evade";
                battle_cinematic.atk_anim_timer = 0;
                battle_cinematic.atk_evade_ghost_timer = 22;
                battle_cinematic.atk_recoil_x = 32 * _cdir;
                battle_cinematic.atk_recoil_vel = 12.0 * _cdir;
                if (is_struct(_atk)) _atk.anim_state = "evade";
                scr_audio_play_sfx(snd_mech_boost, 1.0, 0.05);
                array_push(battle_cinematic.popups, {
                    text: "EVADED // +1 WILL",
                    x: _atk_home_x, y: 410, color: make_color_rgb(80, 240, 255),
                    scale: 1.15, alpha: 1.0, timer: 50
                });
            }
        }
    }

    // --- PHASE 5: Shutter Retraction & Exit to Isometric Map ---
    var _p5_start = battle_cinematic.has_counter ? 225 : 145;
    if (_t > _p5_start) {
        battle_cinematic.phase = 5;
        var _out_t = (_t - _p5_start) / 20.0;
        battle_cinematic.shutter_y = max(0.0, (1.0 - _out_t) * 115.0);

        if (_t >= _p5_start + 20) {
            skip_battle_cinematic();
        }
    }
};

// 3. Skip Battle Cinematic (Instant Resolution)
skip_battle_cinematic = function() {
    if (!battle_cinematic.active) return;

    var _atk = battle_cinematic.attacker;
    var _def = battle_cinematic.defender;
    var _part = battle_cinematic.hit_part;
    var _dmg = battle_cinematic.mitigated_dmg;

    if (!variable_struct_exists(_atk, "damaged_parts")) _atk.damaged_parts = { head: false, torso: false, arm_left: false, arm_right: false, legs: false, backpack: false };
    if (!variable_struct_exists(_def, "damaged_parts")) _def.damaged_parts = { head: false, torso: false, arm_left: false, arm_right: false, legs: false, backpack: false };

    // Apply primary damage if not applied yet
    if (!battle_cinematic.applied_primary) {
        battle_cinematic.applied_primary = true;
        if (battle_cinematic.is_hit) {
            // Goal G: Boss Phase Barrier Absorption on Skip
            if (variable_struct_exists(_def, "barrier_cur") && _def.barrier_cur > 0) {
                var _absorbed = min(_def.barrier_cur, _dmg);
                _def.barrier_cur -= _absorbed;
                _dmg -= _absorbed;
                add_log("[BARRIER ABSORB] Ouroboros Prime Phase Barrier absorbed " + string(_absorbed) + " damage!");
            }

            var _limb = variable_struct_get(_def.components, _part);
            _limb.cur = max(0, _limb.cur - _dmg);
            if (is_struct(_atk)) apply_srw_will_gain(_atk, 2, "HIT");
            if (is_struct(_atk) && _atk.team == "ALLIED" && _dmg > trial_max_single_hit) trial_max_single_hit = _dmg;
            add_log("[HIT] " + _atk.callsign + " struck " + _def.callsign + " for " + string(_dmg) + " HULL damage!");

            // Hex-Stack Splash Damage on Skip (55% DMG, -15% with AEGIS_PHALANX)
            var _sk_hex_stk = get_stack_at_tile(_def.grid_c, _def.grid_r, _def.team);
            var _sk_spl = max(10, floor(_dmg * 0.55));
            if (_def.team == "ALLIED" && variable_instance_exists(id, "active_squad_formation") && active_squad_formation == "AEGIS_PHALANX" && (variable_struct_get(_def, "power_output") ?? 12) >= 10) {
                _sk_spl = max(8, floor(_sk_spl * 0.85));
            }
            var _sk_hits = 0;
            for (var _ski = 0; _ski < array_length(_sk_hex_stk); _ski++) {
                var _su_sk = _sk_hex_stk[_ski];
                if (_su_sk == _def || _su_sk.is_destroyed) continue;
                var _sk_u_dmg = max(5, floor(_sk_spl * max(0.25, 1.0 + (get_unit_ace_aura_mods(_su_sk).splash_dmg_taken_pct / 100.0))));
                _su_sk.components.torso.cur = max(0, _su_sk.components.torso.cur - _sk_u_dmg);
                _sk_hits++;
                if (_su_sk.components.torso.cur <= 0) {
                    trigger_unit_destruction_fx(_su_sk);
                }
            }
            if (_sk_hits > 0) add_log("[STACK SPLASH] Salvo splashed " + string(_sk_hits) + " stacked unit(s) for -" + string(_sk_spl) + " HULL each!");

            // Goal F: Suppression & Cover Degradation on Skip
            if (!variable_struct_exists(_def, "hits_taken_this_turn")) _def.hits_taken_this_turn = 0;
            _def.hits_taken_this_turn++;
            var _is_supp_wpn_sk = (battle_cinematic.weapon.proj_type == "ROTARY_VULCAN" || string_pos("VULCAN", string_upper(battle_cinematic.weapon.name)) > 0 || string_pos("GATLING", string_upper(battle_cinematic.weapon.name)) > 0 || string_pos("AUTOCANNON", string_upper(battle_cinematic.weapon.name)) > 0 || string_pos("SUPPRESS", string_upper(battle_cinematic.weapon.name)) > 0);
            if (_is_supp_wpn_sk || _def.hits_taken_this_turn >= 2) {
                _def.is_suppressed = true;
                add_log("[CROSSFIRE PIN] " + _def.callsign + " pinned down by sustained suppressive fire!");
            }
            var _sk_wc_pt = (is_struct(battle_cinematic.weapon) && variable_struct_exists(battle_cinematic.weapon, "proj_type")) ? string_upper(battle_cinematic.weapon.proj_type) : "";
            if (_sk_wc_pt == "KINETIC_CANNON" || _sk_wc_pt == "MICRO_MISSILE" || _sk_wc_pt == "RAILGUN_SLUG" || _sk_wc_pt == "MISSILE") {
                var _sk_cov_dmg = battle_cinematic.raw_damage + (((_atk[$ "doc_vs_braced_heavy_dmg_pct"] ?? 0) > 0) ? 25 : 0);
                damage_tile_cover(_def.grid_c, _def.grid_r, _sk_cov_dmg, false);
            }

            if (_def.squad_type == "PLATOON_3") {
                var _hp_r = _def.components.torso.cur / _def.components.torso.max;
                if (_hp_r < 0.33) _def.squad_members_count = 1;
                else if (_hp_r < 0.66 && _def.squad_members_count > 2) _def.squad_members_count = 2;
            }

            try_apply_breacher_endure(_def, _part, _limb);
            if (_limb.cur <= 0 && (_limb.intact || (_part == "torso" && !_def.is_destroyed))) {
                _limb.intact = false;
                variable_struct_set(_def.damaged_parts, _part, true);
                add_log("[CRITICAL BREACH] " + _def.callsign + " " + _limb.name + " HAS BEEN SEVERED!");
                if (_part == "backpack" && (_def.id == "BOSS_OUROBOROS" || (variable_struct_exists(_def, "is_apex_boss") && _def.is_apex_boss))) {
                    _def.barrier_cur = 0;
                    add_log("[PHASE SHIELD COLLAPSE] Phase Barrier Emitter severed! Boss shields permanently offline!");
                }
                if (_part == "torso") {
                    trigger_unit_destruction_fx(_def);
                    if (is_struct(_atk)) {
                        apply_srw_will_gain(_atk, 5, "KILL");
                        _atk.kills = (_atk[$ "kills"] ?? 0) + 1;
                        for (var _awi_s = 0; _awi_s < array_length(units); _awi_s++) {
                            var _awu_s = units[_awi_s];
                            if (is_struct(_awu_s) && _awu_s != _atk && _awu_s.team == _atk.team && !(_awu_s[$ "is_destroyed"] ?? false)) {
                                apply_srw_will_gain(_awu_s, 1, "ALLY_KILL");
                            }
                        }
                    }
                    add_log("[CATASTROPHIC KILL] " + _def.callsign + " REACTOR BREACH! Unit neutralized.");

                    // 1. Tactical Battlefield Wreckage Cover (+20% cover on tile, 220 HP)
                    grid_cover[_def.grid_c][_def.grid_r] = 2;
                    grid_cover_hp[_def.grid_c][_def.grid_r] = 220;
                    add_log("[FIELD WRECKAGE] Smoldering chassis created tactical cover on tile (" + string(_def.grid_c) + ", " + string(_def.grid_r) + ")");

                    // 2. Living Pilot Kill XP & Merciful-First Permadeath / POW Capture
                    if (is_struct(_atk) && variable_struct_exists(_atk, "pilot_struct") && is_struct(_atk.pilot_struct)) {
                        _atk.battle_kills = (variable_struct_get(_atk, "battle_kills") ?? 0) + 1;
                        var _atk_lbl2 = (_atk.team == "ALLIED") ? "PMC" : "Hostile";
                        var _xp_res2 = scr_pilot_award_xp(_atk.pilot_struct, 80, 1, _atk_lbl2);
                        if (_xp_res2.promoted) {
                            add_log("[RANK UP!] " + _atk.pilot_name + " promoted to " + string_upper(_xp_res2.new_rank) + "!");
                        }
                    }
                    if (variable_struct_exists(_def, "pilot_struct") && is_struct(_def.pilot_struct)) {
                        var _ovk2 = max(0, -_limb.cur) / max(1, _limb.max);
                        var _k_id2 = (is_struct(_atk)) ? (variable_struct_get(_atk, "character_id") ?? "player") : "player";
                        var _ctx_sec2 = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) ? (variable_struct_get(obj_GameManager.active_combat_context, "sector_name") ?? "Combat Zone") : "Combat Zone";
                        var _dest_res2 = scr_pilot_resolve_destruction(_def.pilot_struct, (_def.team == "ALLIED"), _ovk2, _k_id2, _ctx_sec2);
                        add_log("[PILOT FATE] " + _def.pilot_name + ": " + _dest_res2.summary);
                    } else {
                        var _ej_roll = irandom_range(1, 100);
                        if (_ej_roll <= 65) add_log("[EJECTION SUCCESS] Pilot ejected safely via escape pod.");
                        else if (_ej_roll <= 88) add_log("[PILOT INJURED] Escape pod damaged during ejection; pilot hospitalized for 3 campaign turns.");
                        else add_log("[KIA] Catastrophic cockpit breach; pilot lost in action.");
                    }

                    // Goal G: Apex Crisis Boss Defeat & Campaign Victory Path 4
                    if (_def.id == "BOSS_OUROBOROS" || (variable_struct_exists(_def, "is_apex_boss") && _def.is_apex_boss) || (variable_struct_exists(_def, "is_boss") && _def.is_boss && variable_instance_exists(id, "is_crisis_boss_battle") && is_crisis_boss_battle)) {
                        if (instance_exists(obj_GameManager)) {
                            obj_GameManager.crisis_defeated = true;
                            obj_GameManager.funds += 500000;
                            obj_GameManager.evaluate_campaign_victory();
                        }
                        scr_research_award_salvage_intel(choose("WEAPONS", "REACTORS", "SHIELDS", "UPGRADES"), 1.00);
                        add_log("[APEX CRISIS DEFEATED] DEUS-MACHINA: OUROBOROS PRIME CORE DESTROYED! Sol System Saved!");
                        if (instance_exists(obj_HQTerminal)) {
                            obj_HQTerminal.show_toast("APEX CRISIS VANQUISHED! SOL SYSTEM SAVED! +500,000 Cr & Eureka Tech!", c_lime);
                        }
                    }

                    if (instance_exists(obj_BlueprintManager)) {
                        var _vic_c = variable_struct_get(_def, "chassis_id") ?? (variable_struct_get(_def, "mech_type") ?? "ironclad");
                        var _atk_c = variable_struct_get(_atk, "chassis_id") ?? (variable_struct_get(_atk, "mech_type") ?? "ironclad");
                        obj_BlueprintManager.record_suit_casualty(_vic_c, _atk_c);
                    }
                    if (_def.team == "HOSTILE" && instance_exists(obj_GameManager)) {
                        var _is_prol_salv_sk = (variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context) && ((variable_struct_get(obj_GameManager.active_combat_context, "is_prologue") ?? false) || (variable_struct_get(obj_GameManager.active_combat_context, "is_boarding_defense") ?? false)));
                        if (!_is_prol_salv_sk) {
                            var _scarcity_sk = (variable_instance_exists(obj_GameManager, "active_mutators") && is_array(obj_GameManager.active_mutators) && array_get_index(obj_GameManager.active_mutators, "SCARCITY_PROTOCOL") != -1);
                            var _liq_sk = (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "salvage_double_active") && obj_FactionManager.salvage_double_active) ? 2 : 1;
                            var _salv_sk_t = (_scarcity_sk ? 4 : 3) * _liq_sk;
                            var _salv_sk_s = (_scarcity_sk ? 2 : 1) * _liq_sk;
                            obj_GameManager.add_raw_material("mat_tungsten", _salv_sk_t);
                            obj_GameManager.add_raw_material("mat_silica_carb", _salv_sk_s);
                            if (variable_instance_exists(obj_GameManager, "record_chassis_salvage")) {
                                var _def_chassis_2 = variable_struct_exists(_def, "chassis_id") ? _def.chassis_id : (variable_struct_exists(_def, "mech_type") ? _def.mech_type : "ironclad");
                                var _salv_2 = obj_GameManager.record_chassis_salvage(_def_chassis_2, _def.callsign);
                                add_log("[SALVAGE] +" + string(_salv_sk_t) + " Tungsten, +" + string(_salv_sk_s) + " Silica | " + string_upper(_def_chassis_2) + " Wreck Core (" + string(_salv_2.count) + "/3)");
                                if (_salv_2.newly_unlocked) {
                                    add_log("[FOUNDRY UNLOCK] " + string_upper(_def_chassis_2) + " chassis reverse-engineered for Foundry fabrication!");
                                }
                            }
                        }
                    }
                    if (instance_exists(obj_NemesisManager)) {
                        var _vic_id = variable_struct_get(_def, "character_id") ?? variable_struct_get(_def, "pilot_name") ?? _def.id;
                        var _atk_id = variable_struct_get(_atk, "character_id") ?? variable_struct_get(_atk, "pilot_name") ?? "player";
                        scr_nemesis_event_dispatch(_vic_id, _atk_id, "combat_kill");

                        if (variable_struct_get(_def, "is_nemesis") == true || string_pos("NEMESIS_", _def.id) > 0) {
                            var _bounty_cr = 150000;
                            if (instance_exists(obj_GameManager)) obj_GameManager.funds += _bounty_cr;
                            add_log("[NEMESIS TRIAGE] Rival Ace neutralized! Claimed +" + string(_bounty_cr) + " Cr contract bounty!");
                        }
                    }
                }
            }
        } else {
            if (is_struct(_def)) apply_srw_will_gain(_def, 1, "EVADE");
            add_log("[MISS] " + _atk.callsign + " volley missed " + _def.callsign + "!");
        }
    }

    // Apply counter-attack damage if not resolved
    if (battle_cinematic.has_counter && !battle_cinematic.applied_counter) {
        battle_cinematic.applied_counter = true;
        if (battle_cinematic.counter_is_hit) {
            var _cpart = battle_cinematic.counter_hit_part;
            var _cdmg = battle_cinematic.counter_damage;
            var _climb = variable_struct_get(_atk.components, _cpart);
            _climb.cur = max(0, _climb.cur - _cdmg);
            if (is_struct(_def)) apply_srw_will_gain(_def, 2, "COUNTER_HIT");
            try_apply_breacher_endure(_atk, _cpart, _climb);
            add_log("[COUNTER HIT] " + _def.callsign + " retaliated against " + _atk.callsign + " " + _climb.name + " for " + string(_cdmg) + " damage!");

            if (_climb.cur <= 0 && (_climb.intact || (_cpart == "torso" && !_atk.is_destroyed))) {
                _climb.intact = false;
                variable_struct_set(_atk.damaged_parts, _cpart, true);
                add_log("[CRITICAL BREACH] " + _atk.callsign + " " + _climb.name + " HAS BEEN SEVERED!");
                if (_cpart == "torso") {
                    trigger_unit_destruction_fx(_atk);
                    if (is_struct(_def)) {
                        apply_srw_will_gain(_def, 5, "COUNTER_KILL");
                        for (var _cwi_s = 0; _cwi_s < array_length(units); _cwi_s++) {
                            var _cwu_s = units[_cwi_s];
                            if (is_struct(_cwu_s) && _cwu_s != _def && _cwu_s.team == _def.team && !(_cwu_s[$ "is_destroyed"] ?? false)) {
                                apply_srw_will_gain(_cwu_s, 1, "ALLY_KILL");
                            }
                        }
                    }
                    add_log("[CATASTROPHIC KILL] " + _atk.callsign + " neutralized in combat!");
                }
            }
        } else {
            if (is_struct(_atk)) apply_srw_will_gain(_atk, 1, "EVADE");
        }
    }

    // Deduct EN & AP (guard undefined references & Twin Attack / Double-Turn preservation)
    if (!is_undefined(_atk) && !is_undefined(battle_cinematic.weapon)) {
        if (!(variable_struct_exists(battle_cinematic, "ap_heat_prepaid") && battle_cinematic.ap_heat_prepaid) && !(variable_struct_exists(battle_cinematic, "is_twin_attack") && battle_cinematic.is_twin_attack)) {
            consume_unit_weapon_resources(_atk, battle_cinematic.weapon, false);
            if (_atk.team == "HOSTILE" && !(battle_cinematic[$ "preserve_atk_action"] ?? false)) {
                _atk.has_acted = true;
            }
        }
    }
    if (battle_cinematic.has_counter && !is_undefined(_def) && !is_undefined(battle_cinematic.counter_weapon)) {
        consume_unit_weapon_resources(_def, battle_cinematic.counter_weapon, true);
    }

    battle_cinematic.active = false;
    battle_cinematic.timer = 0;
    battle_cinematic.shutter_y = 0;
    battle_cinematic.def_death_timer = 0;
    battle_cinematic.atk_death_timer = 0;
    battle_cinematic.def_death_alpha = 1.0;
    battle_cinematic.atk_death_alpha = 1.0;
    if (is_struct(_def)) {
        _def.death_alpha = (_def.is_destroyed && (_def[$ "death_fx_timer"] ?? 0) > 0) ? clamp(_def.death_fx_timer / 40.0, 0.0, 1.0) : 1.0;
        if (!_def.is_destroyed) _def.anim_state = "idle";
    }
    if (is_struct(_atk)) {
        _atk.death_alpha = (_atk.is_destroyed && (_atk[$ "death_fx_timer"] ?? 0) > 0) ? clamp(_atk.death_fx_timer / 40.0, 0.0, 1.0) : 1.0;
        if (!_atk.is_destroyed) _atk.anim_state = "idle";
    }
    battle_cinematic.atk_evade_ghost_timer = 0;
    battle_cinematic.ap_heat_prepaid = false;
    battle_cinematic.preserve_atk_action = false;
    battle_cinematic.is_twin_attack = false;
    battle_cinematic.twin_wingman = undefined;
    battle_cinematic.twin_weapon = undefined;
    battle_cinematic.twin_anim_state = "idle";
    battle_cinematic.twin_anim_timer = 0;
    battle_cinematic.twin_dash_x = 0.0;
    battle_cinematic.twin_recoil_x = 0.0;
    battle_cinematic.twin_recoil_y = 0.0;
    battle_cinematic.twin_muzzle_flash_timer = 0;
    battle_cinematic.clash_stance = "VOLLEY";
    battle_cinematic.def_reaction = "COUNTER";
    battle_cinematic.counter_weapon_override = undefined;
    battle_cinematic.stage_zoom = 1.48;
    battle_cinematic.stage_focus_x = 390.0;
    battle_cinematic.stage_focus_y = 415.0;
    battle_cinematic.atk_recoil_vel = 0.0;
    battle_cinematic.def_recoil_vel = 0.0;
    battle_cinematic.atk_entry_x = 0.0;
    battle_cinematic.atk_entry_y = 0.0;
    battle_cinematic.def_entry_x = 0.0;
    battle_cinematic.def_entry_y = 0.0;
    battle_cinematic.is_ace_signature = false;
    battle_cinematic.entry_dust_puffs = [];
    battle_cinematic.entry_afterimages = [];
    cinematic_speed_accum = 0.0;
    state = battle_cinematic.return_state;
    if (state == COMBAT_STATE.PLAYER_PHASE) recalculate_moves();

    // Check Turn & Victory Conditions
    if (!check_combat_resolution() && executing_queued_orders) {
        pop_and_execute_next_order();
    }
};

mission_objective_type = "ELIMINATE";
objective_target_turns = 4;

setup_mission_objectives = function() {
    var _is_pro = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && (obj_GameManager.active_combat_context[$ "is_prologue"] ?? false));
    if (_is_pro || is_flagship_siege_battle) {
        mission_objective_type = "ELIMINATE";
    } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && variable_struct_exists(obj_GameManager.active_combat_context, "mission_objective")) {
        mission_objective_type = obj_GameManager.active_combat_context.mission_objective;
    } else {
        var _obj_pool = ["ELIMINATE", "HOLD_LINE", "DEMOLITION", "ESCORT"];
        mission_objective_type = _obj_pool[current_map_id mod 4];
    }

    if (mission_objective_type == "DEMOLITION") {
        var _marked = 0;
        for (var u = array_length(units) - 1; u >= 0; u--) {
            if (units[u].team == "HOSTILE" && !units[u].is_destroyed) {
                units[u].is_objective_depot = true;
                units[u].callsign = "[DEPOT] " + units[u].callsign;
                _marked++;
                if (_marked >= 2) break;
            }
        }
        add_log("[MISSION OBJECTIVE: DEMOLITION] Destroy " + string(_marked) + " marked Hostile Supply Depots!");
    } else if (mission_objective_type == "HOLD_LINE") {
        add_log("[MISSION OBJECTIVE: HOLD THE LINE] Survive " + string(objective_target_turns) + " turns or neutralize all hostiles!");
    } else if (mission_objective_type == "ESCORT") {
        for (var u = 0; u < array_length(units); u++) {
            if (units[u].team == "ALLIED" && !units[u].is_destroyed) {
                units[u].is_escort_vip = true;
                add_log("[MISSION OBJECTIVE: ESCORT] Protect VIP " + units[u].callsign + " for " + string(objective_target_turns) + " turns!");
                break;
            }
        }
    }
};

get_unit_pilot_skill_name = function(_u) {
    if (is_undefined(_u)) return "SKILL";
    var _role = string_upper(_u[$ "role"] ?? _u[$ "mech_class"] ?? "");
    if (string_pos("SNIPER", _role) > 0 || string_pos("SUPPORT", _role) > 0) return "PINPOINT LOCK";
    if (string_pos("RECON", _role) > 0 || string_pos("SKIRMISH", _role) > 0 || string_pos("LIGHT", _role) > 0) return "ECM SMOKE";
    if (string_pos("COMMAND", _role) > 0 || string_pos("MEDIC", _role) > 0) return "FIELD PATCH";
    return "OVERDRIVE";
};

cast_spirit_command = function(_u, _cmd_id) {
    if (is_undefined(_u) || _u.is_destroyed) return false;
    if (!variable_struct_exists(_u, "sp_cur")) _u.sp_cur = 55;
    if (!variable_struct_exists(_u, "sp_max")) _u.sp_max = 55;
    if (!variable_struct_exists(_u, "will")) _u.will = 100;

    var _cmd = string_upper(string(_cmd_id));
    if (_cmd == "BULLSEYE") _cmd = "STRIKE";
    else if (_cmd == "MIRAGE") _cmd = "FLASH";
    else if (_cmd == "COOLANT") _cmd = "ACCELERATE";

    var _cost = 15;
    var _lbl = "STRIKE";
    if (_cmd == "STRIKE") { _cost = 15; _lbl = "STRIKE"; }
    else if (_cmd == "FLASH") { _cost = 15; _lbl = "FLASH"; }
    else if (_cmd == "VALOR") { _cost = 30; _lbl = "VALOR"; }
    else if (_cmd == "IRON_WALL") { _cost = 20; _lbl = "IRON WALL"; }
    else if (_cmd == "TRUST") { _cost = 20; _lbl = "TRUST"; }
    else if (_cmd == "ACCELERATE") { _cost = 10; _lbl = "ACCELERATE"; }
    var _sp_disc = variable_struct_get(_u, "spirit_discount") ?? 0;
    _cost = max(5, _cost - _sp_disc);

    if (_u.sp_cur < _cost) {
        scr_audio_play_ui("cancel");
        add_log("[SPIRIT] Need " + string(_cost) + " SP for " + _lbl + " (Have " + string(_u.sp_cur) + " SP).");
        return false;
    }

    if (_cmd == "STRIKE" && ((_u[$ "spirit_strike"] ?? false) || (_u[$ "spirit_bullseye"] ?? false))) {
        add_log("[SPIRIT] STRIKE already active on " + _u.callsign + "!");
        return false;
    }
    if (_cmd == "FLASH" && ((_u[$ "spirit_flash"] ?? false) || (_u[$ "spirit_mirage"] ?? false))) {
        add_log("[SPIRIT] FLASH already active on " + _u.callsign + "!");
        return false;
    }
    if (_cmd == "VALOR" && (_u[$ "spirit_valor"] ?? false)) {
        add_log("[SPIRIT] VALOR already active on " + _u.callsign + "!");
        return false;
    }
    if (_cmd == "IRON_WALL" && (_u[$ "spirit_iron_wall"] ?? false)) {
        add_log("[SPIRIT] IRON WALL already active on " + _u.callsign + "!");
        return false;
    }
    if (_cmd == "ACCELERATE" && (_u[$ "spirit_accelerate"] ?? false)) {
        add_log("[SPIRIT] ACCELERATE already active on " + _u.callsign + "!");
        return false;
    }

    var _trust_tgt = undefined;
    if (_cmd == "TRUST") {
        var _worst_pct = 1.0;
        for (var _ti = 0; _ti < array_length(units); _ti++) {
            var _tu = units[_ti];
            if (!is_struct(_tu) || _tu.team != _u.team || (_tu[$ "is_destroyed"] ?? false)) continue;
            var _pct = _tu.components.torso.cur / max(1, _tu.components.torso.max);
            if (_pct < 1.0 && _pct < _worst_pct) {
                _worst_pct = _pct;
                _trust_tgt = _tu;
            }
        }
        if (is_undefined(_trust_tgt)) {
            scr_audio_play_ui("cancel");
            add_log("[SPIRIT: TRUST] All allied units are already at 100% Hull HP!");
            return false;
        }
    }

    _u.sp_cur = max(0, _u.sp_cur - _cost);
    if (_cmd == "STRIKE") {
        _u.spirit_strike = true;
        _u.spirit_bullseye = true;
        add_log("[SPIRIT: STRIKE] " + _u.callsign + " next attack is 100% GUARANTEED HIT! (-" + string(_cost) + " SP)");
    } else if (_cmd == "FLASH") {
        _u.spirit_flash = true;
        _u.spirit_mirage = true;
        add_log("[SPIRIT: FLASH] " + _u.callsign + " will AUTO-DODGE next incoming attack! (-" + string(_cost) + " SP)");
    } else if (_cmd == "VALOR") {
        _u.spirit_valor = true;
        add_log("[SPIRIT: VALOR] " + _u.callsign + " next attack deals 2.0x DAMAGE! (-" + string(_cost) + " SP)");
    } else if (_cmd == "IRON_WALL") {
        _u.spirit_iron_wall = true;
        add_log("[SPIRIT: IRON WALL] " + _u.callsign + " braced behind 0.5x incoming damage barrier! (-" + string(_cost) + " SP)");
    } else if (_cmd == "TRUST") {
        var _heal_amt = max(150, floor(_trust_tgt.components.torso.max * 0.40));
        _trust_tgt.components.torso.cur = min(_trust_tgt.components.torso.max, _trust_tgt.components.torso.cur + _heal_amt);
        if (variable_struct_exists(_trust_tgt, "hp")) _trust_tgt.hp = _trust_tgt.components.torso.cur;
        var _tx_h = iso_to_screen_x(_trust_tgt.grid_c, _trust_tgt.grid_r, _trust_tgt.elev, cam_x, cam_y, zoom);
        var _ty_h = iso_to_screen_y(_trust_tgt.grid_c, _trust_tgt.grid_r, _trust_tgt.elev, cam_x, cam_y, zoom);
        add_floating_text(_tx_h, _ty_h - 46, "+" + string(_heal_amt) + " HP [TRUST]", c_lime);
        add_log("[SPIRIT: TRUST] " + _u.callsign + " repaired " + _trust_tgt.callsign + " for +" + string(_heal_amt) + " HP! (-" + string(_cost) + " SP)");
    } else if (_cmd == "ACCELERATE") {
        _u.spirit_accelerate = true;
        _u.current_ap = (_u[$ "current_ap"] ?? _u.max_ap) + 3;
        if (_u.team == "ALLIED" && selected_unit_idx >= 0 && selected_unit_idx < array_length(units) && units[selected_unit_idx] == _u) {
            recalculate_moves();
        }
        add_log("[SPIRIT: ACCELERATE] " + _u.callsign + " gained +3 AP / Move Range this turn! (-" + string(_cost) + " SP)");
    }

    var _sp_sx = iso_to_screen_x(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
    var _sp_sy = iso_to_screen_y(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
    add_floating_text(_sp_sx, _sp_sy - 52, "SPIRIT: " + _lbl + "!", make_color_rgb(255, 220, 90));
    var _is_plr_sp = (_u[$ "pilot_is_player"] ?? false);
    if (_cmd == "VALOR") {
        trigger_srw_cutin(_u, "SPIRIT // VALOR 2.0x", _is_plr_sp ? "" : "FULL REACTOR OUTPUT - DON'T BLINK!", false);
    } else if (_cmd == "STRIKE") {
        trigger_srw_cutin(_u, "SPIRIT // STRIKE 100%", _is_plr_sp ? "" : "TARGETING LOCKED - ZERO MISS!", false);
    } else if (_cmd == "FLASH") {
        trigger_srw_cutin(_u, "SPIRIT // FLASH", _is_plr_sp ? "" : "TRY HITTING MY AFTERIMAGE!", false);
    } else {
        scr_audio_play_ui("confirm");
    }
    spirit_tray_open = false;
    recalculate_moves();
    return true;
};

trigger_unit_pilot_skill = function(_u) {
    if (is_undefined(_u) || _u.is_destroyed) return false;
    if (_u[$ "skill_used"] ?? false) {
        add_log("[PILOT SKILL] " + _u.callsign + " tactical ability already expended this sortie.");
        return false;
    }
    if (_u[$ "has_acted"] ?? false) {
        add_log("[PILOT SKILL] Unit has already acted this turn.");
        return false;
    }
    _u.skill_used = true;
    var _sname = get_unit_pilot_skill_name(_u);
    var _m_en = _u[$ "max_en"] ?? 160;
    if (_sname == "PINPOINT LOCK") {
        _u.skill_acc_buff = 30;
        _u.crit_chance = (_u[$ "crit_chance"] ?? 5) + 20;
        add_log("[PILOT SKILL: PINPOINT LOCK] " + _u.callsign + " (+30% Accuracy, +20% Crit this turn)!");
    } else if (_sname == "ECM SMOKE") {
        _u.skill_eva_buff = 40;
        _u.braced = true;
        add_log("[PILOT SKILL: ECM SMOKE] " + _u.callsign + " deployed chaff (+40% Evasion + Braced)!");
    } else if (_sname == "FIELD PATCH") {
        var _fp_heal = max(120, floor(_u.components.torso.max * 0.30));
        _u.components.torso.cur = min(_u.components.torso.max, _u.components.torso.cur + _fp_heal);
        if (variable_struct_exists(_u, "hp")) _u.hp = _u.components.torso.cur;
        _u.en = min(_m_en, (_u[$ "en"] ?? _m_en) + 30);
        add_log("[PILOT SKILL: FIELD PATCH] " + _u.callsign + " (+" + string(_fp_heal) + " Hull HP, +30 EN)!");
    } else {
        _u.en = min(_m_en, (_u[$ "en"] ?? _m_en) + 25);
        _u.skill_dmg_buff = 0.25;
        add_log("[PILOT SKILL: OVERDRIVE] " + _u.callsign + " (+25 EN, +25% DMG this turn)!");
    }
    var _sk_sx = iso_to_screen_x(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
    var _sk_sy = iso_to_screen_y(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
    add_floating_text(_sk_sx, _sk_sy - 48, _sname + "!", c_aqua);
    scr_audio_play_ui("confirm");
    recalculate_moves();
    return true;
};

check_combat_resolution = function() {
    for (var u = 0; u < array_length(units); u++) {
        if (variable_struct_exists(units[u], "components") && variable_struct_exists(units[u].components, "torso")) {
            if (units[u].components.torso.cur <= 0 && !units[u].is_destroyed) {
                units[u].components.torso.intact = false;
                trigger_unit_destruction_fx(units[u]);
            }
        }
    }
    var _any_hostile = false;
    var _any_allied = false;
    var _any_depot = false;
    var _vip_lost = false;
    for (var u = 0; u < array_length(units); u++) {
        if (!units[u].is_destroyed) {
            if (units[u].team == "HOSTILE") {
                _any_hostile = true;
                if (units[u][$ "is_objective_depot"] ?? false) _any_depot = true;
            } else if (units[u].team == "ALLIED") {
                _any_allied = true;
            }
        } else if (mission_objective_type == "ESCORT" && (units[u][$ "is_escort_vip"] ?? false)) {
            _vip_lost = true;
        }
    }

    if (!_any_hostile || (mission_objective_type == "DEMOLITION" && !_any_depot)) {
        if (is_flagship_siege_battle && siege_wave < siege_max_waves) {
            siege_wave++;
            spawn_flagship_siege_wave(siege_wave);
            recalculate_moves();
            return false;
        }
        state = COMBAT_STATE.VICTORY_AAR;
        scr_audio_play_location_bgm("victory");
        add_log(mission_objective_type == "DEMOLITION" ? "[DEMOLITION COMPLETE] All Hostile Supply Depots destroyed!" : "[SECTOR SECURED] ALL HOSTILE FORCES NEUTRALIZED! Mission accomplished.");
        return true;
    }

    if ((mission_objective_type == "HOLD_LINE" || mission_objective_type == "ESCORT") && turn_number > objective_target_turns) {
        state = COMBAT_STATE.VICTORY_AAR;
        scr_audio_play_location_bgm("victory");
        add_log("[OBJECTIVE COMPLETE] Perimeter held for " + string(objective_target_turns) + " turns! Extraction achieved.");
        return true;
    }

    if (!_any_allied || _vip_lost) {
        state = COMBAT_STATE.DEFEAT_AAR;
        scr_audio_play_location_bgm("defeat");
        add_log(_vip_lost ? "[MISSION FAILED] Escort VIP Mobile Suit destroyed!" : "[CRITICAL FAILURE] ALL ALLIED MOBILE SUITS DESTROYED!");
        return true;
    }

    recalculate_moves();
    return false;
};

process_flagship_siege_turn_step = function() {
    if (!is_flagship_siege_battle) return false;

    var _pre_living_h = 0;
    for (var _hi0 = 0; _hi0 < array_length(units); _hi0++) {
        if (units[_hi0].team == "HOSTILE" && !units[_hi0].is_destroyed) {
            _pre_living_h++;
        }
    }

    if (siege_wave == 1 && (_pre_living_h == 0 || ((_pre_living_h <= 1 && turn_number >= 3) || turn_number >= 5))) {
        siege_wave = 2;
        spawn_flagship_siege_wave(2);
    } else if (siege_wave == 2 && (_pre_living_h == 0 || ((_pre_living_h <= 1 && turn_number >= 6) || turn_number >= 8))) {
        siege_wave = 3;
        spawn_flagship_siege_wave(3);
    }

    var _def_tier = 1;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && variable_struct_exists(obj_GameManager.flagship, "upgrades") && variable_struct_exists(obj_GameManager.flagship.upgrades, "defense_tier")) {
        _def_tier = obj_GameManager.flagship.upgrades.defense_tier;
    }
    var _flak_dmg = 18 + (_def_tier * 8);
    var _living_h = [];
    for (var _hi = 0; _hi < array_length(units); _hi++) {
        if (units[_hi].team == "HOSTILE" && !units[_hi].is_destroyed) {
            array_push(_living_h, units[_hi]);
        }
    }
    if (array_length(_living_h) > 0) {
        var _num_hits = min(array_length(_living_h), irandom_range(1, 2));
        for (var _k = 0; _k < _num_hits; _k++) {
            var _pick_idx = irandom(array_length(_living_h) - 1);
            var _hu = _living_h[_pick_idx];
            array_delete(_living_h, _pick_idx, 1);
            if (variable_struct_exists(_hu, "components") && variable_struct_exists(_hu.components, "torso")) {
                _hu.components.torso.cur = max(0, _hu.components.torso.cur - _flak_dmg);
                if (variable_struct_exists(_hu, "hp")) _hu.hp = _hu.components.torso.cur;
                var _fx_x = iso_to_screen_x(_hu.grid_c, _hu.grid_r, _hu.elev, cam_x, cam_y, zoom);
                var _fx_y = iso_to_screen_y(_hu.grid_c, _hu.grid_r, _hu.elev, cam_x, cam_y, zoom);
                array_push(ciws_flak_fx, { tx: _fx_x, ty: _fx_y, timer: 28, max_timer: 28 });
                add_floating_text(_fx_x, _fx_y - 42, "PD FLAK! -" + string(_flak_dmg), make_color_rgb(255, 220, 100));
                add_log("[HEPHAESTUS PD FLAK] Dorsal turrets hit " + _hu.callsign + " for -" + string(_flak_dmg) + " HULL!");
                if (_hu.components.torso.cur <= 0) {
                    trigger_unit_destruction_fx(_hu);
                    add_log("[PD FLAK KILL] " + _hu.callsign + " shredded by Hephaestus point-defense!");
                }
            }
        }
        scr_audio_play_sfx(snd_weapon_vulcan, 0.85, 0.08);
        if (check_combat_resolution()) return true;
    }
    return false;
};

// 4. Draw Battle Cinematic Stage (True 3-Scene GBA SRW OG1 Full-Screen Duel)
draw_battle_cinematic_stage = function() {
    if (!battle_cinematic.active) return;

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _shut = battle_cinematic.shutter_y;
    var _top_y = _shut;
    var _bot_y = _gh - _shut;

    var _shake_x = (battle_cinematic.screen_shake > 0) ? random_range(-battle_cinematic.screen_shake, battle_cinematic.screen_shake) : 0;
    var _shake_y = (battle_cinematic.screen_shake > 0) ? random_range(-battle_cinematic.screen_shake, battle_cinematic.screen_shake) : 0;

    var _cut = battle_cinematic[$ "duel_cut"] ?? "CUT_ATK";
    var _is_pan_cut = (_cut == "CUT_PAN" || _cut == "CUT_CTR_PAN");

    // ---------------------------------------------------------------------
    // A. PANORAMIC ENVIRONMENTAL BACKDROP (CRISP 1:1 FULL-SCREEN, SCROLLS IN PAN CUTS)
    // ---------------------------------------------------------------------
    var _d_th = variable_struct_exists(battle_cinematic, "duel_theater") ? battle_cinematic.duel_theater : (battle_cinematic.is_space ? "DEEP_SPACE" : (battle_cinematic.is_water ? "COASTAL_WATER" : (battle_cinematic.is_slag ? "MARS_SLAG" : "EARTH_BADLANDS")));
    var _d_spr = spr_bg_duel_earth_badlands;
    if (_d_th == "HEPHAESTUS_HULL") _d_spr = spr_bg_duel_hephaestus_hull;
    else if (_d_th == "DEEP_SPACE") _d_spr = spr_bg_duel_deep_space;
    else if (_d_th == "MARS_SLAG") _d_spr = spr_bg_duel_mars_slag;
    else if (_d_th == "COASTAL_WATER") _d_spr = spr_bg_duel_coastal_water;

    if (_d_th == "DEEP_SPACE" || _d_th == "HEPHAESTUS_HULL") {
        draw_rectangle_color(0, _top_y, _gw, _bot_y, make_color_rgb(4, 7, 16), make_color_rgb(4, 7, 16), make_color_rgb(14, 22, 42), make_color_rgb(14, 22, 42), false);
    } else if (_d_th == "COASTAL_WATER") {
        draw_rectangle_color(0, _top_y, _gw, _bot_y, make_color_rgb(10, 28, 48), make_color_rgb(14, 38, 64), make_color_rgb(6, 18, 32), make_color_rgb(8, 22, 38), false);
    } else if (_d_th == "MARS_SLAG") {
        draw_rectangle_color(0, _top_y, _gw, _bot_y, make_color_rgb(28, 12, 14), make_color_rgb(38, 18, 18), make_color_rgb(16, 8, 10), make_color_rgb(22, 10, 12), false);
    } else {
        draw_rectangle_color(0, _top_y, _gw, _bot_y, make_color_rgb(22, 16, 26), make_color_rgb(32, 24, 38), make_color_rgb(14, 10, 18), make_color_rgb(18, 12, 22), false);
    }

    var _has_duel_spr = sprite_exists(_d_spr);
    if (_has_duel_spr) {
        if (_is_pan_cut) {
            var _pan_raw = (battle_cinematic[$ "pan_scroll_x"] ?? 0.0) mod _gw;
            if (_pan_raw < 0) _pan_raw += _gw;
            var _pan_x = -_pan_raw;
            if (_pan_x + _shake_x > 0) {
                draw_sprite_stretched_ext(_d_spr, 0, _pan_x - _gw + _shake_x, -16 + _shake_y, _gw + 2, _gh + 32, c_white, 1.0);
            }
            draw_sprite_stretched_ext(_d_spr, 0, _pan_x + _shake_x, -16 + _shake_y, _gw + 2, _gh + 32, c_white, 1.0);
            draw_sprite_stretched_ext(_d_spr, 0, _pan_x + _gw + _shake_x, -16 + _shake_y, _gw + 2, _gh + 32, c_white, 1.0);
        } else {
            draw_sprite_stretched_ext(_d_spr, 0, -16 + _shake_x, -16 + _shake_y, _gw + 32, _gh + 32, c_white, 1.0);
        }
    } else if (_d_th == "COASTAL_WATER") {
        draw_set_color(make_color_rgb(18, 55, 92));
        draw_rectangle(0, 520, _gw, _bot_y, false);
    } else if (_d_th != "DEEP_SPACE" && _d_th != "HEPHAESTUS_HULL") {
        draw_set_color((_d_th == "MARS_SLAG") ? make_color_rgb(44, 22, 18) : make_color_rgb(38, 28, 36));
        draw_rectangle(0, 515, _gw, _bot_y, false);
    }

    // Subtle Per-Theater GML Ambient FX (with horizontal streak scroll in Pan Cuts)
    var _pan_fx_off = _is_pan_cut ? (-(battle_cinematic[$ "pan_scroll_x"] ?? 0.0) * 1.4) : 0.0;
    if (_d_th == "DEEP_SPACE" || _d_th == "HEPHAESTUS_HULL") {
        if (!_has_duel_spr && _d_th == "DEEP_SPACE" && !_is_pan_cut) {
            draw_set_color(make_color_rgb(10, 36, 70));
            draw_circle(_gw * 0.72, _gh * 1.05, 420, false);
            draw_set_color(make_color_rgb(50, 160, 255));
            draw_set_alpha(0.35);
            draw_circle(_gw * 0.72, _gh * 1.05, 425, true);
            draw_circle(_gw * 0.72, _gh * 1.05, 432, true);
            draw_set_alpha(1.0);
        }
        var _d_star_lim = (_d_th == "HEPHAESTUS_HULL" && !_is_pan_cut) ? 392 : _bot_y;
        for (var _dsi = 0; _dsi < 70; _dsi++) {
            var _dsx = ((_dsi * 197 + 53 + floor(_shake_x * 0.5 + _pan_fx_off)) % _gw + _gw) % _gw;
            var _dsy = _top_y + ((_dsi * 131 + 29) % max(1, _d_star_lim - _top_y));
            var _dtw = 0.30 + 0.60 * abs(sin((current_time * 0.002) + _dsi));
            draw_set_color((_dsi % 5 == 0) ? make_color_rgb(160, 220, 255) : c_white);
            draw_set_alpha(_has_duel_spr ? (_dtw * 0.65) : _dtw);
            if (_is_pan_cut) {
                draw_line_width(_dsx, _dsy, _dsx + 28 + (_dsi mod 3) * 14, _dsy, 1.5);
            } else {
                draw_point(_dsx, _dsy);
                if (_dsi % 6 == 0) draw_circle(_dsx, _dsy, 1.1, false);
            }
        }
        if (_d_th == "HEPHAESTUS_HULL" && !_is_pan_cut) {
            for (var _dbi = 0; _dbi < 6; _dbi++) {
                var _dbx = 130 + _dbi * 220 + _shake_x;
                var _dby = 404 + _shake_y;
                var _db_p = 0.25 + 0.75 * max(0.0, sin(current_time * 0.0045 + _dbi * 1.1));
                draw_set_alpha(_db_p * 0.55);
                draw_set_color((_dbi % 2 == 0) ? make_color_rgb(255, 185, 55) : make_color_rgb(80, 225, 255));
                draw_circle(_dbx, _dby, 3.5, false);
                draw_set_alpha(_db_p * 0.20);
                draw_circle(_dbx, _dby, 9.0, false);
            }
        }
        draw_set_alpha(1.0);
    } else if (_d_th == "MARS_SLAG") {
        for (var _mei = 0; _mei < 28; _mei++) {
            var _me_spd = 18.0 + (_mei % 5) * 6.0;
            var _me_prog = ((current_time * 0.001 * _me_spd) + _mei * 37) % 340;
            var _mex = (((_mei * 173 + 41 + floor(_pan_fx_off)) % _gw) + _gw) % _gw + sin(current_time * 0.002 + _mei) * 14.0 + _shake_x;
            var _mey = _bot_y - _me_prog + _shake_y;
            if (_mey > _top_y && _mey < _bot_y) {
                var _me_a = clamp(1.0 - (_me_prog / 340.0), 0.10, 0.85) * 0.72;
                draw_set_alpha(_me_a);
                draw_set_color((_mei % 3 == 0) ? make_color_rgb(255, 215, 95) : make_color_rgb(255, 110, 40));
                draw_circle(_mex, _mey, (_mei % 4 == 0) ? 2.0 : 1.3, false);
            }
        }
        draw_set_alpha(1.0);
    } else if (_d_th == "COASTAL_WATER") {
        for (var _wri = 0; _wri < 18; _wri++) {
            var _wry = 450 + (_wri * 11) + _shake_y;
            if (_wry < _bot_y) {
                var _wrx = ((_wri * 223 + floor(_pan_fx_off + current_time * 0.045 * ((_wri % 2 == 0) ? 1 : -1))) % _gw + _gw) % _gw;
                var _wrw = (_is_pan_cut ? 56 : 24) + (_wri % 4) * 14;
                var _wra = 0.14 + 0.16 * abs(sin(current_time * 0.003 + _wri * 0.8));
                draw_set_alpha(_wra);
                draw_set_color(make_color_rgb(130, 215, 255));
                draw_line_width(_wrx, _wry, _wrx + _wrw, _wry, 1.5);
            }
        }
        draw_set_alpha(1.0);
    } else {
        for (var _edi = 0; _edi < 22; _edi++) {
            var _edx = (((_edi * 211 + floor(_pan_fx_off + current_time * 0.025 * (1 + (_edi % 3)))) % _gw) + _gw) % _gw + _shake_x;
            var _edy = _top_y + 30 + ((_edi * 97) % max(40, _bot_y - _top_y - 60)) + sin(current_time * 0.0018 + _edi) * 6.0;
            var _eda = 0.14 + 0.16 * abs(sin(current_time * 0.002 + _edi * 0.9));
            draw_set_alpha(_eda);
            draw_set_color((_edi % 3 == 0) ? make_color_rgb(215, 190, 150) : make_color_rgb(165, 150, 135));
            draw_line_width(_edx, _edy, _edx + (_is_pan_cut ? 46 : 10) + (_edi % 3) * 6, _edy, 1.2);
        }
        draw_set_alpha(1.0);
    }

    // CRT Scanline Authenticity Pass
    if (sprite_exists(spr_snes_crt_scanline)) {
        draw_sprite_tiled_ext(spr_snes_crt_scanline, 0, 0, _top_y, 1.0, 1.0, c_white, 0.12);
    }

    // 1979-Anime Horizontal & Diagonal Speed-Lines (Intensified in Cut 2 Pan & Salvo/Impact Beats)
    var _sl_eff_a = _is_pan_cut ? max(battle_cinematic.speedlines_alpha, 0.85) : battle_cinematic.speedlines_alpha;
    if (_sl_eff_a > 0.02) {
        var _sl_col = (battle_cinematic.weapon_class == "ENERGY") ? make_color_rgb(90, 240, 255) : ((battle_cinematic.weapon_class == "MELEE") ? make_color_rgb(255, 235, 120) : make_color_rgb(255, 200, 120));
        var _sl_dir = (_cut == "CUT_CTR_ATK" || _cut == "CUT_CTR_PAN" || _cut == "CUT_CTR_DEF") ? (battle_cinematic[$ "ctr_dir"] ?? 1) : (battle_cinematic[$ "fire_dir"] ?? -1);
        var _sl_scroll = (_is_pan_cut ? (current_time * 2.8) : (current_time * 1.4)) * _sl_dir;
        var _sl_span = _gw + 320;
        var _sl_cnt = _is_pan_cut ? 26 : 16;
        for (var _sli = 0; _sli < _sl_cnt; _sli++) {
            var _sly = _top_y + 20 + ((_sli * 31) % max(40, (_bot_y - _top_y - 40)));
            var _slx = ((((_sli * 241 + _sl_scroll) % _sl_span) + _sl_span) % _sl_span) - 320;
            var _sllen = (_is_pan_cut ? 220 : 110) + ((_sli * 47) % 180);
            var _sl_dy = _is_pan_cut ? 0 : (-14 - ((_sli mod 3) * 8));
            draw_set_alpha(_sl_eff_a * (0.30 + 0.22 * ((_sli % 3) / 2.0)));
            draw_set_color((_sli % 4 == 0) ? c_white : _sl_col);
            draw_line_width(_slx, _sly, _slx + _sllen, _sly + _sl_dy, (_sli % 3 == 0) ? 2.5 : 1.5);
        }
        draw_set_alpha(1.0);
    }

    // ---------------------------------------------------------------------
    // B. MOBILE SUIT UNITS RENDERING (DEFAULT: PLAYER LEFT 430 +1, ENEMY RIGHT 936 -1; OVERVIEW-MATCHED @ 2.15x)
    // ---------------------------------------------------------------------
    var _atk = battle_cinematic.attacker;
    var _def = battle_cinematic.defender;
    var _atk_side = battle_cinematic[$ "atk_side"] ?? ((is_struct(_atk) && _atk.team == "ALLIED") ? -1 : 1);
    var _def_side = -_atk_side;
    var _fdir = battle_cinematic[$ "fire_dir"] ?? (-_atk_side);
    var _cdir = battle_cinematic[$ "ctr_dir"] ?? (-_def_side);
    var _atk_home_x = (_atk_side > 0) ? 936 : 430;
    var _def_home_x = (_def_side > 0) ? 936 : 430;
    var _atk_fac = -_atk_side;
    var _def_fac = -_def_side;
    var _left_u  = battle_cinematic[$ "left_unit"]  ?? ((_atk_side < 0) ? _atk : _def);
    var _right_u = battle_cinematic[$ "right_unit"] ?? ((_atk_side < 0) ? _def : _atk);

    var _ms_scale = 2.15;
    var _wing_scale = 1.85;
    var _base_ground_y = 548;
    var _sh_col = make_color_rgb(6, 10, 16);
    var _sh_base_a = (_d_th == "DEEP_SPACE") ? 0.25 : 0.45;
    var _shot_t = battle_cinematic.timer;
    var _is_melee_shot = (battle_cinematic.weapon_class == "MELEE");
    var _is_twin_melee = false;
    if (battle_cinematic.is_twin_attack && is_struct(battle_cinematic.twin_weapon)) {
        var _tw_pt_d = string_upper(string(variable_struct_get(battle_cinematic.twin_weapon, "proj_type") ?? ""));
        if (string_pos("BLADE", _tw_pt_d) > 0 || string_pos("MELEE", _tw_pt_d) > 0 || string_pos("SABER", _tw_pt_d) > 0 || string_pos("CLAW", _tw_pt_d) > 0 || string_pos("PILE", _tw_pt_d) > 0) {
            _is_twin_melee = true;
        }
    }
    var _is_cnt_melee_d = (battle_cinematic.counter_weapon_class == "MELEE");
    var _atk_entry_st = (battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT") ? "entry_flight" : "entry_charge";
    var _def_entry_st = (battle_cinematic.def_entry_mode == "ADVANCED_FLIGHT") ? "entry_flight" : "entry_charge";
    var _tw_entry_mode = battle_cinematic[$ "twin_entry_mode"] ?? battle_cinematic.atk_entry_mode;
    var _tw_entry_st = (_tw_entry_mode == "ADVANCED_FLIGHT") ? "entry_flight" : "entry_charge";

    // 1. CUT 1: SOLO ATTACKER (_atk_home_x, FACING _atk_fac, DEFENDER NOT DRAWN)
    if (_cut == "CUT_ATK") {
        var _atk_dying = (battle_cinematic.atk_death_timer > 0);
        var _ax = _atk_home_x + battle_cinematic.atk_entry_x + battle_cinematic.atk_recoil_x + _shake_x + battle_cinematic.atk_dash_x + (_atk_dying ? random_range(-5, 5) : 0);
        var _ay = _base_ground_y + battle_cinematic.atk_entry_y + battle_cinematic.atk_recoil_y + _shake_y + (_atk_dying ? random_range(-3, 3) : 0);
        if (battle_cinematic.is_air_atk) _ay -= (48 + sin(current_time * 0.004) * 6);
        if (battle_cinematic.is_water) _ay += 12;

        var _atk_draw_st = (battle_cinematic.timer <= 14)
            ? _atk_entry_st
            : ((_is_melee_shot && _shot_t >= 26) ? _atk_entry_st : battle_cinematic.atk_anim_state);
        var _atk_sub = (_atk_draw_st == "idle") ? -1 : ((battle_cinematic.timer <= 14) ? floor(battle_cinematic.timer / 4) : floor(battle_cinematic.atk_anim_timer / 8));

        var _ash_y = battle_cinematic.is_air_atk ? (_base_ground_y + _shake_y + (battle_cinematic.is_water ? 12 : 0)) : (_base_ground_y + _shake_y + (battle_cinematic.is_water ? 12 : 0) + 2);
        var _ash_rx = battle_cinematic.is_air_atk ? 68 : 88;
        var _ash_ry = battle_cinematic.is_air_atk ? 14 : 18;
        draw_set_color(_sh_col);
        draw_set_alpha((battle_cinematic.is_air_atk ? (_sh_base_a * 0.65) : _sh_base_a) * battle_cinematic.atk_death_alpha);
        draw_ellipse(_ax - _ash_rx, _ash_y - _ash_ry, _ax + _ash_rx, _ash_y + _ash_ry, false);
        if (_d_th == "COASTAL_WATER" && !battle_cinematic.is_air_atk) {
            draw_set_color(make_color_rgb(110, 200, 245));
            draw_set_alpha(0.28 * battle_cinematic.atk_death_alpha);
            draw_ellipse(_ax - _ash_rx - 6, _ash_y - _ash_ry - 2, _ax + _ash_rx + 6, _ash_y + _ash_ry + 2, true);
        }
        draw_set_alpha(1.0);

        if (battle_cinematic.timer <= 14 && battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT") {
            gpu_set_blendmode(bm_add);
            for (var _agi = 3; _agi >= 1; _agi--) {
                draw_set_alpha(0.32 - (_agi * 0.07));
                scr_draw_animated_mobile_suit(_atk, _ax - (_agi * 44) * _atk_fac, _ay - (_agi * 8), _ms_scale, _atk_fac, _atk_entry_st, _atk_sub, make_color_rgb(70, 225, 255), "front");
            }
            draw_set_alpha(0.80);
            draw_set_color(make_color_rgb(90, 235, 255));
            draw_triangle(_ax - 44 * _atk_fac, _ay - 115, _ax - 150 * _atk_fac, _ay - 102, _ax - 44 * _atk_fac, _ay - 89, false);
            draw_set_color(c_white);
            draw_triangle(_ax - 44 * _atk_fac, _ay - 108, _ax - 108 * _atk_fac, _ay - 102, _ax - 44 * _atk_fac, _ay - 96, false);
            gpu_set_blendmode(bm_normal);
            draw_set_alpha(1.0);
        }

        for (var _dpi = 0; _dpi < array_length(battle_cinematic.entry_dust_puffs); _dpi++) {
            var _dp_d = battle_cinematic.entry_dust_puffs[_dpi];
            draw_set_alpha(_dp_d.alpha);
            draw_set_color(make_color_rgb(185, 178, 165));
            draw_circle(_dp_d.x + _shake_x, _dp_d.y + _shake_y, _dp_d.r * 1.4, false);
            draw_set_color(make_color_rgb(235, 228, 215));
            draw_circle(_dp_d.x - 2 * _fdir + _shake_x, _dp_d.y - 2 + _shake_y, _dp_d.r * 0.85, false);
        }
        draw_set_alpha(1.0);

        if (abs(battle_cinematic.atk_dash_x) > 24 && _is_melee_shot) {
            gpu_set_blendmode(bm_add);
            var _dash_ghost_col = (battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT") ? make_color_rgb(70, 225, 255) : make_color_rgb(200, 180, 145);
            for (var _gi = 3; _gi >= 1; _gi--) {
                draw_set_alpha(0.32 - (_gi * 0.08));
                scr_draw_animated_mobile_suit(_atk, _ax - (_gi * 52) * _fdir, _ay, _ms_scale, _atk_fac, _atk_entry_st, _atk_sub, _dash_ghost_col, "front");
            }
            if (battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT") {
                draw_set_alpha(0.78);
                draw_set_color(make_color_rgb(90, 235, 255));
                draw_triangle(_ax - 46 * _fdir, _ay - 115, _ax - 170 * _fdir, _ay - 102, _ax - 46 * _fdir, _ay - 89, false);
                draw_set_color(c_white);
                draw_triangle(_ax - 46 * _fdir, _ay - 108, _ax - 122 * _fdir, _ay - 102, _ax - 46 * _fdir, _ay - 96, false);
            }
            gpu_set_blendmode(bm_normal);
            draw_set_alpha(1.0);
        }

        scr_draw_animated_mobile_suit(_atk, _ax, _ay, _ms_scale, _atk_fac, _atk_draw_st, _atk_sub, _atk.image_blend, "front");

        if (battle_cinematic.is_twin_attack && !is_undefined(battle_cinematic.twin_wingman)) {
            var _tw_u = battle_cinematic.twin_wingman;
            var _tw_x = ((_atk_side > 0) ? 1101 : 265) + battle_cinematic.atk_entry_x + battle_cinematic.twin_recoil_x + _shake_x + battle_cinematic.twin_dash_x;
            var _tw_y = (_base_ground_y - 54) + battle_cinematic.atk_entry_y + battle_cinematic.twin_recoil_y + _shake_y + (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
            var _tw_draw_st = (battle_cinematic.timer <= 14)
                ? _tw_entry_st
                : ((_is_twin_melee && _shot_t >= 26) ? _tw_entry_st : battle_cinematic.twin_anim_state);
            var _tw_sub = (_tw_draw_st == "idle") ? -1 : ((battle_cinematic.timer <= 14 || (_is_twin_melee && _shot_t >= 26)) ? floor(battle_cinematic.timer / 4) : floor(battle_cinematic.twin_anim_timer / 8));
            var _tw_sh_y = (_base_ground_y - 54) + _shake_y + (battle_cinematic.is_water ? 12 : 0) + (battle_cinematic.is_air_atk ? 0 : 2);
            draw_set_color(_sh_col);
            draw_set_alpha(battle_cinematic.is_air_atk ? (_sh_base_a * 0.65) : _sh_base_a);
            draw_ellipse(_tw_x - 68, _tw_sh_y - 14, _tw_x + 68, _tw_sh_y + 14, false);
            draw_set_alpha(1.0);
            scr_draw_animated_mobile_suit(_tw_u, _tw_x, _tw_y, _wing_scale, _atk_fac, _tw_draw_st, _tw_sub, _tw_u.image_blend, "front");
            if (battle_cinematic.twin_muzzle_flash_timer > 0) {
                var _tmf_t = battle_cinematic.twin_muzzle_flash_timer / 8.0;
                var _tmfx = battle_cinematic.twin_muzzle_x + battle_cinematic.twin_recoil_x + _shake_x;
                var _tmfy = battle_cinematic.twin_muzzle_y + battle_cinematic.twin_recoil_y + _shake_y;
                var _tmfr = 20 + (_tmf_t * 28);
                gpu_set_blendmode(bm_add);
                draw_set_alpha(_tmf_t * 0.9);
                draw_set_color(battle_cinematic.twin_muzzle_col);
                draw_circle(_tmfx, _tmfy, _tmfr * 0.55, false);
                draw_triangle(_tmfx - 4 * _fdir, _tmfy - _tmfr * 0.45, _tmfx + _tmfr * 1.8 * _fdir, _tmfy, _tmfx - 4 * _fdir, _tmfy + _tmfr * 0.45, false);
                draw_set_color(c_white);
                draw_circle(_tmfx + 4 * _fdir, _tmfy, _tmfr * 0.28, false);
                gpu_set_blendmode(bm_normal);
                draw_set_alpha(1.0);
            }
        }

        if (_atk.squad_type == "PLATOON_3") {
            if (_atk.squad_members_count >= 2) {
                var _w1x = ((_atk_side > 0) ? 1116 : 250) + battle_cinematic.atk_entry_x + battle_cinematic.atk_wing1_recoil_x + _shake_x;
                var _w1y = _base_ground_y - 64 + battle_cinematic.atk_entry_y + (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 10 : 0);
                var _w1_sh_y = _base_ground_y - 64 + _shake_y + (battle_cinematic.is_water ? 10 : 0) + (battle_cinematic.is_air_atk ? 0 : 2);
                draw_set_color(_sh_col);
                draw_set_alpha((battle_cinematic.is_air_atk ? (_sh_base_a * 0.65) : _sh_base_a) * battle_cinematic.atk_death_alpha);
                draw_ellipse(_w1x - 62, _w1_sh_y - 13, _w1x + 62, _w1_sh_y + 13, false);
                draw_set_alpha(1.0);
                scr_draw_animated_mobile_suit(_atk, _w1x, _w1y, _wing_scale, _atk_fac, _atk_draw_st, _atk_sub, _atk.image_blend, "front");
            }
            if (_atk.squad_members_count >= 3) {
                var _w2x = ((_atk_side > 0) ? 1161 : 205) + battle_cinematic.atk_entry_x + battle_cinematic.atk_wing2_recoil_x + _shake_x;
                var _w2y = _base_ground_y + 26 + battle_cinematic.atk_entry_y + (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 10 : 0);
                var _w2_sh_y = _base_ground_y + 26 + _shake_y + (battle_cinematic.is_water ? 10 : 0) + (battle_cinematic.is_air_atk ? 0 : 2);
                draw_set_color(_sh_col);
                draw_set_alpha((battle_cinematic.is_air_atk ? (_sh_base_a * 0.65) : _sh_base_a) * battle_cinematic.atk_death_alpha);
                draw_ellipse(_w2x - 62, _w2_sh_y - 13, _w2x + 62, _w2_sh_y + 13, false);
                draw_set_alpha(1.0);
                scr_draw_animated_mobile_suit(_atk, _w2x, _w2y, _wing_scale, _atk_fac, _atk_draw_st, _atk_sub, _atk.image_blend, "front");
            }
        }
    }

    // 2. CUT 2 & COUNTER CUT 2: PROJECTILE / DASH TRAVEL PAN (NO STATIONARY UNITS)
    if (_cut == "CUT_PAN" && (_is_melee_shot || (battle_cinematic.is_twin_attack && _is_twin_melee && !is_undefined(battle_cinematic.twin_wingman)))) {
        var _px_m = _atk_home_x + battle_cinematic.atk_dash_x + _shake_x;
        var _py_m = 490 + _shake_y + (battle_cinematic.is_air_atk ? -42 : 0);
        var _pan_sub = floor((_shot_t - 45) / 4);
        if (_is_melee_shot) {
            var _pan_ghost_col = (battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT") ? make_color_rgb(70, 225, 255) : make_color_rgb(200, 180, 145);
            gpu_set_blendmode(bm_add);
            for (var _pgi = 3; _pgi >= 1; _pgi--) {
                draw_set_alpha(0.35 - (_pgi * 0.08));
                scr_draw_animated_mobile_suit(_atk, _px_m - (_pgi * 58) * _fdir, _py_m, 2.05, _atk_fac, _atk_entry_st, _pan_sub, _pan_ghost_col, "front");
            }
            if (battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT") {
                draw_set_alpha(0.85);
                draw_set_color(make_color_rgb(90, 235, 255));
                draw_triangle(_px_m - 44 * _fdir, _py_m - 110, _px_m - 185 * _fdir, _py_m - 96, _px_m - 44 * _fdir, _py_m - 82, false);
                draw_set_color(c_white);
                draw_triangle(_px_m - 44 * _fdir, _py_m - 103, _px_m - 132 * _fdir, _py_m - 96, _px_m - 44 * _fdir, _py_m - 89, false);
            }
            gpu_set_blendmode(bm_normal);
            draw_set_alpha(1.0);
            scr_draw_animated_mobile_suit(_atk, _px_m, _py_m, 2.05, _atk_fac, _atk_entry_st, _pan_sub, _atk.image_blend, "front");
        }
        if (battle_cinematic.is_twin_attack && _is_twin_melee && !is_undefined(battle_cinematic.twin_wingman)) {
            var _ptw_x = _atk_home_x + battle_cinematic.twin_dash_x + _shake_x;
            var _ptw_y = _py_m - 64;
            var _ptw_ghost_col = (_tw_entry_mode == "ADVANCED_FLIGHT") ? make_color_rgb(70, 225, 255) : make_color_rgb(200, 180, 145);
            gpu_set_blendmode(bm_add);
            for (var _tpgi = 2; _tpgi >= 1; _tpgi--) {
                draw_set_alpha(0.30 - (_tpgi * 0.08));
                scr_draw_animated_mobile_suit(battle_cinematic.twin_wingman, _ptw_x - (_tpgi * 52) * _fdir, _ptw_y, 1.80, _atk_fac, _tw_entry_st, _pan_sub, _ptw_ghost_col, "front");
            }
            gpu_set_blendmode(bm_normal);
            draw_set_alpha(1.0);
            scr_draw_animated_mobile_suit(battle_cinematic.twin_wingman, _ptw_x, _ptw_y, 1.80, _atk_fac, _tw_entry_st, _pan_sub, battle_cinematic.twin_wingman.image_blend, "front");
        }
    } else if (_cut == "CUT_CTR_PAN" && _is_cnt_melee_d) {
        var _cpx_m = _def_home_x + battle_cinematic.def_dash_x + _shake_x;
        var _cpy_m = 490 + _shake_y + (battle_cinematic.is_air_def ? -42 : 0);
        var _cpan_ghost_col = (battle_cinematic.def_entry_mode == "ADVANCED_FLIGHT") ? make_color_rgb(255, 165, 70) : make_color_rgb(205, 175, 130);
        var _cpan_sub = floor((_shot_t - 171) / 4);
        gpu_set_blendmode(bm_add);
        for (var _cpgi = 3; _cpgi >= 1; _cpgi--) {
            draw_set_alpha(0.35 - (_cpgi * 0.08));
            scr_draw_animated_mobile_suit(_def, _cpx_m - (_cpgi * 58) * _cdir, _cpy_m, 2.05, _def_fac, _def_entry_st, _cpan_sub, _cpan_ghost_col, "front");
        }
        if (battle_cinematic.def_entry_mode == "ADVANCED_FLIGHT") {
            draw_set_alpha(0.80);
            draw_set_color(make_color_rgb(255, 175, 75));
            draw_triangle(_cpx_m - 44 * _cdir, _cpy_m - 110, _cpx_m - 185 * _cdir, _cpy_m - 96, _cpx_m - 44 * _cdir, _cpy_m - 82, false);
            draw_set_color(c_white);
            draw_triangle(_cpx_m - 44 * _cdir, _cpy_m - 103, _cpx_m - 132 * _cdir, _cpy_m - 96, _cpx_m - 44 * _cdir, _cpy_m - 89, false);
        }
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1.0);
        scr_draw_animated_mobile_suit(_def, _cpx_m, _cpy_m, 2.05, _def_fac, _def_entry_st, _cpan_sub, _def.image_blend, "front");
    }

    // 3. CUT 3: SOLO DEFENDER (_def_home_x, FACING _def_fac; MELEE ATTACKER DASHES IN TO SLASH)
    var _dx = _def_home_x;
    var _dy = _base_ground_y;
    if (_cut == "CUT_DEF") {
        var _def_dying = (battle_cinematic.def_death_timer > 0);
        _dx = _def_home_x + battle_cinematic.def_entry_x + battle_cinematic.def_recoil_x + _shake_x + (_def_dying ? random_range(-6, 6) : 0);
        _dy = _base_ground_y + battle_cinematic.def_entry_y + battle_cinematic.def_recoil_y + _shake_y + (_def_dying ? random_range(-4, 4) : 0);
        if (battle_cinematic.is_air_def) _dy -= (48 + sin(current_time * 0.004 + 1.2) * 6);
        if (battle_cinematic.is_water) _dy += 12;
        var _dy_home = _dy;
        var _def_ev_y = battle_cinematic[$ "def_evade_y"] ?? 0.0;
        _dy += _def_ev_y;

        var _def_draw_st = battle_cinematic.def_anim_state;
        var _def_sub = (_def_draw_st == "idle") ? -1 : floor(battle_cinematic.def_anim_timer / 8);

        var _dsh_y = _base_ground_y + _shake_y + (battle_cinematic.is_water ? 12 : 0) + 2;
        var _dsh_ev_sc = (_def_ev_y < -10) ? clamp(1.0 + (_def_ev_y / 220.0), 0.65, 1.0) : 1.0;
        var _dsh_rx = (battle_cinematic.is_air_def ? 68 : 88) * _dsh_ev_sc;
        var _dsh_ry = (battle_cinematic.is_air_def ? 14 : 18) * _dsh_ev_sc;
        draw_set_color(_sh_col);
        draw_set_alpha((battle_cinematic.is_air_def ? (_sh_base_a * 0.65) : _sh_base_a) * battle_cinematic.def_death_alpha);
        draw_ellipse(_dx - _dsh_rx, _dsh_y - _dsh_ry, _dx + _dsh_rx, _dsh_y + _dsh_ry, false);
        if (_d_th == "COASTAL_WATER" && !battle_cinematic.is_air_def) {
            draw_set_color(make_color_rgb(110, 200, 245));
            draw_set_alpha(0.28 * battle_cinematic.def_death_alpha);
            draw_ellipse(_dx - _dsh_rx - 6, _dsh_y - _dsh_ry - 2, _dx + _dsh_rx + 6, _dsh_y + _dsh_ry + 2, true);
        }
        draw_set_alpha(1.0);

        if (battle_cinematic.evade_ghost_timer > 0) {
            var _eg_a = (battle_cinematic.evade_ghost_timer / 22.0) * 0.48;
            gpu_set_blendmode(bm_add);
            draw_set_alpha(_eg_a);
            scr_draw_animated_mobile_suit(_def, _def_home_x + _shake_x, _dy_home, _ms_scale, _def_fac, "idle", -1, make_color_rgb(80, 240, 255), "front");
            gpu_set_blendmode(bm_normal);
            draw_set_alpha(1.0);
        }

        var _def_tint_d = _def_dying ? merge_color(_def.image_blend, ((battle_cinematic.def_death_timer mod 6) < 3) ? c_white : make_color_rgb(255, 140, 40), 0.72) : _def.image_blend;
        scr_draw_animated_mobile_suit(_def, _dx, _dy, _ms_scale, _def_fac, _def_draw_st, _def_sub, _def_tint_d, "front");
        if (battle_cinematic.hit_flash_def > 0 || (_def_dying && (battle_cinematic.def_death_timer mod 6) < 3)) {
            gpu_set_blendmode(bm_add);
            scr_draw_animated_mobile_suit(_def, _dx, _dy, _ms_scale, _def_fac, _def_draw_st, _def_sub, c_white, "front");
            gpu_set_blendmode(bm_normal);
        }

        if (_def.squad_type == "PLATOON_3") {
            if (_def.squad_members_count >= 2) {
                var _dw1x = ((_def_side > 0) ? 1116 : 250) + battle_cinematic.def_wing1_recoil_x + _shake_x;
                var _dw1y = _base_ground_y - 64 + (battle_cinematic.is_air_def ? -48 : 0) + (battle_cinematic.is_water ? 10 : 0);
                var _dw1_sh_y = battle_cinematic.is_air_def ? (_base_ground_y - 64 + (battle_cinematic.is_water ? 10 : 0)) : (_dw1y + 2);
                draw_set_color(_sh_col);
                draw_set_alpha((battle_cinematic.is_air_def ? (_sh_base_a * 0.65) : _sh_base_a) * battle_cinematic.def_death_alpha);
                draw_ellipse(_dw1x - 62, _dw1_sh_y - 13, _dw1x + 62, _dw1_sh_y + 13, false);
                draw_set_alpha(1.0);
                scr_draw_animated_mobile_suit(_def, _dw1x, _dw1y, _wing_scale, _def_fac, _def_draw_st, _def_sub, _def.image_blend, "front");
            }
            if (_def.squad_members_count >= 3) {
                var _dw2x = ((_def_side > 0) ? 1166 : 205) + battle_cinematic.def_wing2_recoil_x + _shake_x;
                var _dw2y = _base_ground_y + 26 + (battle_cinematic.is_air_def ? -48 : 0) + (battle_cinematic.is_water ? 10 : 0);
                var _dw2_sh_y = battle_cinematic.is_air_def ? (_base_ground_y + 26 + (battle_cinematic.is_water ? 10 : 0)) : (_dw2y + 2);
                draw_set_color(_sh_col);
                draw_set_alpha((battle_cinematic.is_air_def ? (_sh_base_a * 0.65) : _sh_base_a) * battle_cinematic.def_death_alpha);
                draw_ellipse(_dw2x - 62, _dw2_sh_y - 13, _dw2x + 62, _dw2_sh_y + 13, false);
                draw_set_alpha(1.0);
                scr_draw_animated_mobile_suit(_def, _dw2x, _dw2y, _wing_scale, _def_fac, _def_draw_st, _def_sub, _def.image_blend, "front");
            }
        }

        // Melee Only: Attacker & Melee Twin Wingman dash in to deliver slash on Solo Defender Cut
        if (_is_melee_shot && _shot_t >= 67 && _shot_t <= 112) {
            var _m_ax = _atk_home_x + battle_cinematic.atk_dash_x + _shake_x;
            var _m_ay = _base_ground_y + _shake_y + (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
            if (_m_ax > -220 && _m_ax < _gw + 220) {
                var _m_st = (_shot_t >= 85) ? (battle_cinematic.is_ace_signature ? "attack_ace" : "melee") : _atk_entry_st;
                var _m_sub = floor(battle_cinematic.atk_anim_timer / 6);
                scr_draw_animated_mobile_suit(_atk, _m_ax, _m_ay, _ms_scale, _atk_fac, _m_st, _m_sub, _atk.image_blend, "front");
            }
        }
        if (battle_cinematic.is_twin_attack && _is_twin_melee && !is_undefined(battle_cinematic.twin_wingman) && _shot_t >= 67 && _shot_t <= 112) {
            var _tw_m_u = battle_cinematic.twin_wingman;
            var _tw_bx_d3 = (_atk_side > 0) ? (_is_melee_shot ? 1026 : 956) : (_is_melee_shot ? 340 : 410);
            var _m_twx = _tw_bx_d3 + battle_cinematic.twin_dash_x + _shake_x;
            var _m_twy = (_base_ground_y - 54) + _shake_y + (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
            if (_m_twx > -220 && _m_twx < _gw + 220) {
                var _tw_ace_c = ((_tw_m_u[$ "is_pilot_ace"] ?? false) || (_tw_m_u[$ "is_custom_ace"] ?? false) || ((_tw_m_u[$ "will"] ?? 100) >= 130) || ((_tw_m_u[$ "ace_overdrive_turns"] ?? 0) > 0));
                var _m_tw_st = (_shot_t >= 85) ? (_tw_ace_c ? "attack_ace" : "melee") : _tw_entry_st;
                var _m_tw_sub = floor(battle_cinematic.twin_anim_timer / 6);
                scr_draw_animated_mobile_suit(_tw_m_u, _m_twx, _m_twy, _wing_scale, _atk_fac, _m_tw_st, _m_tw_sub, _tw_m_u.image_blend, "front");
            }
        }

        // Crisp GBA SRW Defender Callout Badges ("MISS!" / "GUARD!")
        if (_shot_t >= 72) {
            var _def_call_y = max(128, _dy - 220);
            draw_set_halign(fa_center);
            if (!battle_cinematic.is_hit) {
                draw_set_color(c_black);
                draw_text_transformed(_dx + 2, _def_call_y + 2, "MISS!", 1.55, 1.55, 0);
                draw_set_color(make_color_rgb(90, 240, 255));
                draw_text_transformed(_dx, _def_call_y, "MISS!", 1.55, 1.55, 0);
            } else if (_def_draw_st == "guard") {
                draw_set_color(c_black);
                draw_text_transformed(_dx + 2, _def_call_y + 2, "GUARD!", 1.50, 1.50, 0);
                draw_set_color(make_color_rgb(100, 245, 165));
                draw_text_transformed(_dx, _def_call_y, "GUARD!", 1.50, 1.50, 0);
            }
            draw_set_halign(fa_left);
        }
    }

    // 4. COUNTER CUT 1: COUNTER ATTACKER (_def) ON _def_home_x (FACING _def_fac)
    if (_cut == "CUT_CTR_ATK") {
        var _cax = _def_home_x + battle_cinematic.def_recoil_x + battle_cinematic.def_dash_x + _shake_x;
        var _cay = _base_ground_y + battle_cinematic.def_recoil_y + _shake_y + (battle_cinematic.is_air_def ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
        var _ca_st = (_is_cnt_melee_d && _shot_t >= 154) ? _def_entry_st : battle_cinematic.def_anim_state;
        var _ca_sub = (_ca_st == "idle") ? -1 : floor(battle_cinematic.def_anim_timer / 8);
        draw_set_color(_sh_col);
        draw_set_alpha((battle_cinematic.is_air_def ? (_sh_base_a * 0.65) : _sh_base_a) * battle_cinematic.def_death_alpha);
        draw_ellipse(_cax - 88, _base_ground_y + _shake_y - 16, _cax + 88, _base_ground_y + _shake_y + 18, false);
        draw_set_alpha(1.0);
        scr_draw_animated_mobile_suit(_def, _cax, _cay, _ms_scale, _def_fac, _ca_st, _ca_sub, _def.image_blend, "front");
    }

    // 5. COUNTER CUT 3: COUNTER DEFENDER (_atk) ON _atk_home_x (FACING _atk_fac)
    if (_cut == "CUT_CTR_DEF") {
        var _catk_dying = (battle_cinematic.atk_death_timer > 0);
        var _cdx = _atk_home_x + battle_cinematic.atk_recoil_x + _shake_x + (_catk_dying ? random_range(-6, 6) : 0);
        var _cdy_home = _base_ground_y + battle_cinematic.atk_recoil_y + _shake_y + (battle_cinematic.is_air_atk ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0) + (_catk_dying ? random_range(-4, 4) : 0);
        var _atk_ev_y = battle_cinematic[$ "atk_evade_y"] ?? 0.0;
        var _cdy = _cdy_home + _atk_ev_y;
        var _cd_sub = (battle_cinematic.atk_anim_state == "idle") ? -1 : floor(battle_cinematic.atk_anim_timer / 8);
        var _cd_sh_sc = (_atk_ev_y < -10) ? clamp(1.0 + (_atk_ev_y / 220.0), 0.65, 1.0) : 1.0;
        draw_set_color(_sh_col);
        draw_set_alpha((battle_cinematic.is_air_atk ? (_sh_base_a * 0.65) : _sh_base_a) * battle_cinematic.atk_death_alpha);
        draw_ellipse(_cdx - (88 * _cd_sh_sc), _base_ground_y + _shake_y - (16 * _cd_sh_sc), _cdx + (88 * _cd_sh_sc), _base_ground_y + _shake_y + (18 * _cd_sh_sc), false);
        draw_set_alpha(1.0);

        if (battle_cinematic.atk_evade_ghost_timer > 0) {
            var _ceg_a = (battle_cinematic.atk_evade_ghost_timer / 22.0) * 0.48;
            gpu_set_blendmode(bm_add);
            draw_set_alpha(_ceg_a);
            scr_draw_animated_mobile_suit(_atk, _atk_home_x + _shake_x, _cdy_home, _ms_scale, _atk_fac, "idle", -1, make_color_rgb(80, 240, 255), "front");
            gpu_set_blendmode(bm_normal);
            draw_set_alpha(1.0);
        }

        var _catk_tint = _catk_dying ? merge_color(_atk.image_blend, ((battle_cinematic.atk_death_timer mod 6) < 3) ? c_white : make_color_rgb(255, 140, 40), 0.72) : _atk.image_blend;
        scr_draw_animated_mobile_suit(_atk, _cdx, _cdy, _ms_scale, _atk_fac, battle_cinematic.atk_anim_state, _cd_sub, _catk_tint, "front");
        if (battle_cinematic.hit_flash_atk > 0 || (_catk_dying && (battle_cinematic.atk_death_timer mod 6) < 3)) {
            gpu_set_blendmode(bm_add);
            scr_draw_animated_mobile_suit(_atk, _cdx, _cdy, _ms_scale, _atk_fac, battle_cinematic.atk_anim_state, _cd_sub, c_white, "front");
            gpu_set_blendmode(bm_normal);
        }

        if (_is_cnt_melee_d && _shot_t >= 187 && _shot_t <= 214) {
            var _cm_x = _def_home_x + battle_cinematic.def_dash_x + _shake_x;
            var _cm_y = _base_ground_y + _shake_y + (battle_cinematic.is_air_def ? -48 : 0) + (battle_cinematic.is_water ? 12 : 0);
            if (_cm_x > -220 && _cm_x < _gw + 220) {
                var _def_is_ace_c = (is_struct(_def) && ((_def[$ "is_pilot_ace"] ?? false) || (_def[$ "is_custom_ace"] ?? false) || ((_def[$ "will"] ?? 100) >= 130) || ((_def[$ "ace_overdrive_turns"] ?? 0) > 0)));
                var _cm_st = (_shot_t >= 194) ? (_def_is_ace_c ? "attack_ace" : "melee") : _def_entry_st;
                scr_draw_animated_mobile_suit(_def, _cm_x, _cm_y, _ms_scale, _def_fac, _cm_st, floor(battle_cinematic.def_anim_timer / 6), _def.image_blend, "front");
            }
        }

        if (_shot_t >= 195 && !battle_cinematic.counter_is_hit) {
            var _catk_call_y = max(128, _cdy - 220);
            draw_set_halign(fa_center);
            draw_set_color(c_black);
            draw_text_transformed(_cdx + 2, _catk_call_y + 2, "MISS!", 1.55, 1.55, 0);
            draw_set_color(make_color_rgb(90, 240, 255));
            draw_text_transformed(_cdx, _catk_call_y, "MISS!", 1.55, 1.55, 0);
            draw_set_halign(fa_left);
        }
    }

    // GBA-SRW Directional Starburst Muzzle Flash (Cut 1 & Counter Cut 1)
    if (battle_cinematic.muzzle_flash_timer > 0 && (_cut == "CUT_ATK" || _cut == "CUT_CTR_ATK")) {
        var _mf_t = battle_cinematic.muzzle_flash_timer / 8.0;
        var _mf_dir = (_cut == "CUT_CTR_ATK") ? _cdir : _fdir;
        var _mfx = battle_cinematic.muzzle_x + ((_cut == "CUT_CTR_ATK") ? battle_cinematic.def_recoil_x : battle_cinematic.atk_recoil_x) + _shake_x;
        var _mfy = battle_cinematic.muzzle_y + ((_cut == "CUT_CTR_ATK") ? battle_cinematic.def_recoil_y : battle_cinematic.atk_recoil_y) + _shake_y;
        var _mfr = 22 + (_mf_t * 32);
        gpu_set_blendmode(bm_add);
        draw_set_alpha(_mf_t * 0.9);
        draw_set_color(battle_cinematic.muzzle_col);
        draw_circle(_mfx, _mfy, _mfr * 0.55, false);
        draw_triangle(_mfx - 4 * _mf_dir, _mfy - _mfr * 0.45, _mfx + _mfr * 1.9 * _mf_dir, _mfy, _mfx - 4 * _mf_dir, _mfy + _mfr * 0.45, false);
        draw_line_width(_mfx - _mfr * 0.6, _mfy - _mfr * 0.6, _mfx + _mfr * 0.6, _mfy + _mfr * 0.6, 3.0);
        draw_line_width(_mfx - _mfr * 0.6, _mfy + _mfr * 0.6, _mfx + _mfr * 0.6, _mfy - _mfr * 0.6, 3.0);
        draw_set_color(c_white);
        draw_circle(_mfx + 4 * _mf_dir, _mfy, _mfr * 0.28, false);
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1.0);
    }

    // Dynamic GBA-SRW Crescent Cleave Slash (Thermal amber for Axe/Mace/Claw, Plasma cyan for Saber/Katana)
    if (battle_cinematic.melee_cleave_timer > 0) {
        var _cleave_a = battle_cinematic.melee_cleave_timer / 24.0;
        var _cx = (((battle_cinematic[$ "melee_cleave_target"] ?? 1) == 0) ? (battle_cinematic[$ "melee_cleave_x"] ?? 936) : (battle_cinematic[$ "melee_cleave_x"] ?? 936)) + _shake_x;
        var _cy = (battle_cinematic[$ "melee_cleave_y"] ?? 450) + _shake_y;
        var _span = 88 + (1.0 - _cleave_a) * 38;
        var _is_ctr_cut_fx = (_cut == "CUT_CTR_ATK" || _cut == "CUT_CTR_PAN" || _cut == "CUT_CTR_DEF");
        var _cw_wpn = (_is_ctr_cut_fx && is_struct(battle_cinematic.counter_weapon)) ? battle_cinematic.counter_weapon : battle_cinematic.weapon;
        var _cw_n = (is_struct(_cw_wpn) && variable_struct_exists(_cw_wpn, "name")) ? string_upper(_cw_wpn.name) : "";
        var _is_thermal_cleave = (string_pos("AXE", _cw_n) > 0 || string_pos("MACE", _cw_n) > 0 || string_pos("CLAW", _cw_n) > 0 || string_pos("KNUCKLE", _cw_n) > 0);
        var _cleave_col = _is_thermal_cleave ? make_color_rgb(255, 165, 50) : make_color_rgb(0, 240, 255);
        gpu_set_blendmode(bm_add);
        draw_set_alpha(_cleave_a);
        draw_set_color(_cleave_col);
        draw_line_width(_cx - _span, _cy - _span * 0.9, _cx + _span, _cy + _span * 0.9, 12.0 * _cleave_a + 2.5);
        draw_line_width(_cx + _span * 0.7, _cy - _span * 0.8, _cx - _span * 0.7, _cy + _span * 0.6, 6.5 * _cleave_a + 2.0);
        draw_set_color(c_white);
        draw_line_width(_cx - _span * 0.9, _cy - _span * 0.8, _cx + _span * 0.9, _cy + _span * 0.8, 4.5 * _cleave_a + 1.5);
        draw_circle(_cx, _cy, 18 * _cleave_a, false);
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1.0);
    }

    // Expanding GBA-SRW Impact & Ricochet Shockwave Rings
    for (var i = 0; i < array_length(battle_cinematic.impact_rings); i++) {
        var _rg = battle_cinematic.impact_rings[i];
        gpu_set_blendmode(bm_add);
        draw_set_alpha(_rg.alpha * 0.85);
        draw_set_color(_rg.col);
        draw_circle(_rg.x + _shake_x, _rg.y + _shake_y, _rg.radius, true);
        if (_rg.width >= 3.5) {
            draw_circle(_rg.x + _shake_x, _rg.y + _shake_y, max(1, _rg.radius - 2), true);
            draw_circle(_rg.x + _shake_x, _rg.y + _shake_y, _rg.radius + 2, true);
        }
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1.0);
    }

    // --- 3. DRAW SPENT BRASS CASINGS ---
    for (var i = 0; i < array_length(battle_cinematic.casings); i++) {
        var _cs = battle_cinematic.casings[i];
        draw_set_alpha(clamp(_cs.life / 12.0, 0.0, 0.9));
        draw_set_color(make_color_rgb(205, 165, 55));
        draw_line_width(_cs.x, _cs.y, _cs.x + lengthdir_x(5.5, _cs.angle), _cs.y + lengthdir_y(5.5, _cs.angle), 2.5);
    }
    draw_set_alpha(1.0);

    // --- 4. DRAW IN-FLIGHT PROJECTILES & TRACERS ---
    var _pj_scale = _is_pan_cut ? 2.1 : 1.75;
    for (var i = 0; i < array_length(battle_cinematic.projectiles); i++) {
        var _pj = battle_cinematic.projectiles[i];
        if (_pj.t < 0) continue;
        if (_pj.type == "RICOCHET_TRACER") {
            var _rt_dir = point_direction(_pj.x1, _pj.y1, _pj.x2, _pj.y2);
            var _rt_tx = _pj.cur_x - lengthdir_x(34, _rt_dir);
            var _rt_ty = _pj.cur_y - lengthdir_y(34, _rt_dir);
            gpu_set_blendmode(bm_add);
            draw_set_color(make_color_rgb(255, 220, 95));
            draw_line_width(_rt_tx, _rt_ty, _pj.cur_x, _pj.cur_y, 4.0);
            draw_set_color(c_white);
            draw_line_width(_pj.cur_x - lengthdir_x(16, _rt_dir), _pj.cur_y - lengthdir_y(16, _rt_dir), _pj.cur_x, _pj.cur_y, 2.2);
            gpu_set_blendmode(bm_normal);
        } else if (_pj.type == "ROTARY_VULCAN") {
            draw_set_color(make_color_rgb(255, 240, 140));
            draw_line_width(_pj.cur_x - 26, _pj.cur_y, _pj.cur_x + 26, _pj.cur_y, 4.0);
            draw_set_color(c_white);
            draw_line_width(_pj.cur_x - 12, _pj.cur_y, _pj.cur_x + 12, _pj.cur_y, 2.0);
        } else if (_pj.type == "BEAM_PULSE" || _pj.type == "RAILGUN_SLUG" || string_pos("BEAM", _pj.type) > 0 || string_pos("LASER", _pj.type) > 0 || string_pos("PLASMA", _pj.type) > 0) {
            gpu_set_blendmode(bm_add);
            draw_set_color((_pj.type == "RAILGUN_SLUG") ? make_color_rgb(255, 90, 220) : make_color_rgb(0, 225, 255));
            draw_line_width(_pj.cur_x - 68, _pj.cur_y, _pj.cur_x + 68, _pj.cur_y, 9.0);
            draw_set_color(c_white);
            draw_line_width(_pj.cur_x - 46, _pj.cur_y, _pj.cur_x + 46, _pj.cur_y, 3.8);
            gpu_set_blendmode(bm_normal);
        } else if (_pj.type == "MICRO_MISSILE") {
            var _p_dir_s = (_pj.x2 >= _pj.x1) ? 1 : -1;
            draw_set_color(make_color_rgb(220, 225, 235));
            draw_set_alpha(0.5);
            draw_circle(_pj.cur_x - 16 * _p_dir_s, _pj.cur_y, 6.5, false);
            draw_circle(_pj.cur_x - 30 * _p_dir_s, _pj.cur_y, 9.0, false);
            draw_set_alpha(1.0);
            if (sprite_exists(spr_proj_missile)) {
                draw_sprite_ext(spr_proj_missile, 0, _pj.cur_x, _pj.cur_y, _pj_scale, _pj_scale, point_direction(_pj.x1, _pj.y1, _pj.x2, _pj.y2), c_white, 1.0);
            }
        } else {
            if (sprite_exists(spr_proj_cannon_120mm)) {
                draw_sprite_ext(spr_proj_cannon_120mm, 0, _pj.cur_x, _pj.cur_y, _pj_scale, _pj_scale, point_direction(_pj.x1, _pj.y1, _pj.x2, _pj.y2), c_white, 1.0);
            }
        }
    }

    // --- 5. DRAW EXPLOSION & SPARK PARTICLES ---
    for (var i = 0; i < array_length(battle_cinematic.particles); i++) {
        var _pt = battle_cinematic.particles[i];
        if (_pt[$ "is_streak"] ?? false) {
            var _st_a = clamp((_pt[$ "life"] ?? 1) / max(1, (_pt[$ "max_life"] ?? 12)), 0.0, 1.0);
            var _st_dir = point_direction(0, 0, _pt.vx, _pt.vy);
            var _st_len = _pt[$ "len"] ?? 20;
            var _sx0 = _pt.x + _shake_x;
            var _sy0 = _pt.y + _shake_y;
            var _sx1 = _sx0 - lengthdir_x(_st_len, _st_dir);
            var _sy1 = _sy0 - lengthdir_y(_st_len, _st_dir);
            gpu_set_blendmode(bm_add);
            draw_set_alpha(_st_a);
            draw_set_color(_pt[$ "col"] ?? make_color_rgb(255, 225, 110));
            draw_line_width(_sx1, _sy1, _sx0, _sy0, 2.8);
            draw_set_color(c_white);
            draw_line_width(_sx0 - lengthdir_x(_st_len * 0.45, _st_dir), _sy0 - lengthdir_y(_st_len * 0.45, _st_dir), _sx0, _sy0, 1.4);
            gpu_set_blendmode(bm_normal);
            draw_set_alpha(1.0);
        } else if (_pt.frame >= 0 && is_numeric(_pt.sprite) && _pt.sprite != noone && sprite_exists(_pt.sprite)) {
            draw_sprite_ext(_pt.sprite, floor(_pt.frame), _pt.x + _shake_x, _pt.y + _shake_y, _pt.scale, _pt.scale, 0, c_white, _pt.alpha);
        }
    }

    // --- 6. FLOATING DAMAGE POPUPS ---
    draw_set_halign(fa_center);
    for (var i = 0; i < array_length(battle_cinematic.popups); i++) {
        var _pop = battle_cinematic.popups[i];
        draw_set_alpha(_pop.alpha);
        draw_set_color(c_black);
        draw_text_transformed(_pop.x + 1, _pop.y + 1, _pop.text, _pop.scale, _pop.scale, 0);
        draw_set_color(_pop.color);
        draw_text_transformed(_pop.x, _pop.y, _pop.text, _pop.scale, _pop.scale, 0);
        draw_set_alpha(1.0);
    }
    draw_set_halign(fa_left);

    // ---------------------------------------------------------------------
    // C. CLASSIC GBA SRW DUEL HUD (TOP WEAPON BANNER & BOTTOM TELEMETRY)
    // ---------------------------------------------------------------------
    if (battle_cinematic.flash_alpha > 0) {
        draw_set_color(c_white);
        draw_set_alpha(battle_cinematic.flash_alpha);
        draw_rectangle(0, 0, _gw, _gh, false);
        draw_set_alpha(1.0);
    }

    // Top Letterbox Shutter
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _shut, false);
    draw_set_color(make_color_rgb(0, 200, 255));
    draw_line_width(0, _shut, _gw, _shut, 2.0);

    // Top GBA SRW Weapon-Name Banner + Phase Tag & Hit%/Crit% Telemetry
    var _is_ctr_cut = (_cut == "CUT_CTR_ATK" || _cut == "CUT_CTR_PAN" || _cut == "CUT_CTR_DEF");
    var _hud_wpn = (_is_ctr_cut && is_struct(battle_cinematic.counter_weapon)) ? battle_cinematic.counter_weapon : battle_cinematic.weapon;
    var _hud_wpn_nm = (is_struct(_hud_wpn) && variable_struct_exists(_hud_wpn, "name")) ? string_upper(_hud_wpn.name) : "MAIN WEAPON";
    var _hud_hit_v = _is_ctr_cut ? battle_cinematic.counter_hit_chance : battle_cinematic.hit_chance;
    var _hud_crit_v = _is_ctr_cut ? (battle_cinematic[$ "counter_crit_chance"] ?? 5) : (battle_cinematic[$ "crit_chance"] ?? 5);
    var _phase_tag_top = _is_ctr_cut ? "COUNTERATTACK" : ((is_struct(_atk) && _atk.team == "ALLIED") ? "PLAYER PHASE" : "ENEMY PHASE");
    if (_shut >= 40) {
        var _cut_lbl = "CUT 1/3 // ATTACK";
        if (_cut == "CUT_PAN") _cut_lbl = "CUT 2/3 // TRANSIT";
        else if (_cut == "CUT_DEF") _cut_lbl = "CUT 3/3 // IMPACT";
        else if (_cut == "CUT_CTR_ATK") _cut_lbl = "COUNTER 1/3 // FIRE";
        else if (_cut == "CUT_CTR_PAN") _cut_lbl = "COUNTER 2/3 // TRANSIT";
        else if (_cut == "CUT_CTR_DEF") _cut_lbl = "COUNTER 3/3 // IMPACT";

        draw_set_color(_is_ctr_cut ? make_color_rgb(255, 165, 85) : ((is_struct(_atk) && _atk.team == "ALLIED") ? make_color_rgb(90, 235, 255) : make_color_rgb(255, 95, 95)));
        draw_text_transformed(20, max(8, _shut - 34), _phase_tag_top + " // " + _cut_lbl, 0.84, 0.84, 0);

        // Centered SRW Gold-Framed Weapon-Name Banner
        var _wb_w = 520;
        var _wb_x = floor((_gw - _wb_w) * 0.5);
        var _wb_y = max(6, _shut - 52);
        var _wb_h = 42;
        if (_shut >= 64) {
            draw_set_color(make_color_rgb(12, 20, 34));
            draw_rectangle(_wb_x, _wb_y, _wb_x + _wb_w, _wb_y + _wb_h, false);
            draw_set_color(_is_ctr_cut ? make_color_rgb(255, 110, 80) : make_color_rgb(255, 215, 80));
            draw_rectangle(_wb_x, _wb_y, _wb_x + _wb_w, _wb_y + _wb_h, true);
            draw_set_halign(fa_center);
            var _wb_title = (_is_ctr_cut ? "COUNTER: " : (battle_cinematic.is_twin_attack ? "TWIN COMBO: " : "WEAPON: ")) + _hud_wpn_nm;
            var _wb_sc = min(0.95, (_wb_w - 24) / max(1, string_width(_wb_title)));
            draw_set_color(c_white);
            draw_text_transformed(_gw * 0.5, _wb_y + 5, _wb_title, _wb_sc, _wb_sc, 0);
            draw_set_color(make_color_rgb(110, 235, 255));
            draw_text_transformed(_gw * 0.5, _wb_y + 24, _phase_tag_top + "  |  HIT: " + string(_hud_hit_v) + "%  |  CRIT: " + string(_hud_crit_v) + "%", 0.76, 0.76, 0);
            draw_set_halign(fa_left);
        }

        var _ff_active = (battle_cinematic[$ "fast_forward_2x"] ?? false);
        draw_set_halign(fa_right);
        draw_set_color(_ff_active ? make_color_rgb(255, 220, 75) : make_color_rgb(160, 215, 245));
        draw_text_transformed(_gw - 20, max(8, _shut - 34), _ff_active ? "[2x SPEED] SPACE/CLICK: SKIP >>" : "[SPACE/CLICK] 2x  |  [ENTER] SKIP", 0.80, 0.80, 0);
        draw_set_halign(fa_left);
    }

    // Bottom Letterbox Shutter
    draw_set_color(c_black);
    draw_rectangle(0, _bot_y, _gw, _gh, false);
    draw_set_color(make_color_rgb(0, 200, 255));
    draw_line_width(0, _bot_y, _gw, _bot_y, 2.0);

    // Non-Overlapping 1366x768 Bottom Cinema HUD (Left: Enemy, Center: Active Speaker Portrait + Subtitle, Right: Player)
    if (_shut >= 106) {
        var _hud_h = 100;
        var _hud_y = _bot_y + 8;
        var _cursor = ((current_time / 250) % 2 >= 1) ? "_" : " ";

        var _fmt_clash_unit_name = function(_u_st) {
            var _raw = string(variable_struct_get(_u_st, "mech_type") ?? "");
            var _db_u = scr_ms_db_get_unit(_raw);
            if (is_undefined(_db_u)) _db_u = scr_ms_db_get_unit("ms_" + _raw);
            if (!is_undefined(_db_u) && variable_struct_exists(_db_u, "name")) return _db_u.name;
            var _low = string_lower(_raw);
            if (_low == "pmc_aegis_visor") return "GHA-00 Aegis Prototype";
            if (_low == "pmc_colossus_forge") return "Hephaestus Sentry Frame";
            if (_low == "ironclad") return "GHA-07 Ironclad";
            if (_low == "aether") return "OC-A01 Aether Striker";
            if (_low == "muramasa") return "ZX-M03 Muramasa";
            if (_low == "siegebreaker") return "TH-S01 Siegebreaker";
            if (_low == "hyena") return "RS-H12 Hyena";
            var _clean = string_replace_all(_raw, "_", " ");
            if (string_copy(_low, 1, 4) == "veh " || string_copy(_low, 1, 4) == "inf ") {
                _clean = string_delete(_clean, 1, 4);
            } else if (string_copy(_low, 1, 3) == "ms ") {
                _clean = string_delete(_clean, 1, 3);
            }
            var _words = string_split(_clean, " ");
            var _out = "";
            for (var _wi = 0; _wi < array_length(_words); _wi++) {
                var _wd = _words[_wi];
                if (_wd == "") continue;
                var _cap = string_upper(string_copy(_wd, 1, 1)) + string_lower(string_delete(_wd, 1, 1));
                _out += (_out == "" ? "" : " ") + _cap;
            }
            return (_out != "") ? _out : "Mobile Suit";
        };

        var _deck_w = min(360, floor((_gw - 48) * 0.28));
        var _l_px = 16;
        var _r_px = _gw - _deck_w - 16;
        var _cen_x = _l_px + _deck_w + 12;
        var _cen_w = max(260, _r_px - _cen_x - 12);

        // 1. LEFT DECK (SYNCED TO _left_u)
        var _l_is_ally = (is_struct(_left_u) && (_left_u[$ "team"] ?? "HOSTILE") == "ALLIED");
        scr_draw_snes_panel(_l_px, _hud_y, _deck_w, _hud_h, "", _l_is_ally ? make_color_rgb(75, 215, 255) : make_color_rgb(235, 75, 80), false, 0.04);
        var _l_disp_nm = _fmt_clash_unit_name(_left_u);
        var _l_title = string_upper(_left_u.callsign) + " | " + _l_disp_nm;
        var _l_t_sc = min(0.84, (_deck_w - 24) / max(1, string_width(_l_title)));
        draw_set_color(_l_is_ally ? make_color_rgb(100, 230, 255) : make_color_rgb(255, 115, 110));
        draw_text_transformed(_l_px + 12, _hud_y + 8, _l_title, _l_t_sc, _l_t_sc, 0);

        var _l_will = floor(_left_u[$ "will"] ?? 100);
        draw_set_color(_l_is_ally ? ((_l_will >= 130) ? make_color_rgb(255, 220, 75) : make_color_rgb(185, 215, 240)) : make_color_rgb(210, 185, 195));
        draw_text_transformed(_l_px + 12, _hud_y + 26, (_l_is_ally ? "PLAYER" : "ENEMY") + "  |  PILOT: " + _left_u.pilot_name + "  |  WILL: " + string(_l_will), 0.72, 0.72, 0);

        var _l_hp_c = max(0, floor(battle_cinematic[$ "left_display_hp"] ?? (_l_is_ally ? (battle_cinematic[$ "player_display_hp"] ?? _left_u.components.torso.cur) : (battle_cinematic[$ "enemy_display_hp"] ?? _left_u.components.torso.cur))));
        var _l_hp_m = max(1, floor(_left_u.components.torso.max));
        var _l_hp_r = clamp(_l_hp_c / _l_hp_m, 0.0, 1.0);
        var _l_hp_col = (_l_hp_r > 0.6) ? make_color_rgb(60, 240, 100) : ((_l_hp_r > 0.25) ? make_color_rgb(240, 200, 50) : make_color_rgb(255, 60, 60));
        if (_l_hp_c <= 0) _l_hp_col = make_color_rgb(80, 80, 80);
        if (battle_cinematic.limb_flash_timer > 0 && _left_u == _def && (battle_cinematic.limb_flash_timer % 4) < 2) _l_hp_col = c_white;

        var _l_bar_w = _deck_w - 24;
        draw_set_color(make_color_rgb(215, 225, 240));
        draw_text_transformed(_l_px + 12, _hud_y + 44, "HP: " + string(_l_hp_c) + " / " + string(_l_hp_m), 0.74, 0.74, 0);
        draw_set_color(make_color_rgb(20, 28, 40));
        draw_rectangle(_l_px + 12, _hud_y + 58, _l_px + 12 + _l_bar_w, _hud_y + 68, false);
        draw_set_color(_l_hp_col);
        draw_rectangle(_l_px + 12, _hud_y + 58, _l_px + 12 + (_l_bar_w * _l_hp_r), _hud_y + 68, false);
        draw_set_color(_l_is_ally ? make_color_rgb(65, 115, 145) : make_color_rgb(130, 75, 85));
        draw_rectangle(_l_px + 12, _hud_y + 58, _l_px + 12 + _l_bar_w, _hud_y + 68, true);

        var _l_en_c = max(0, floor(_left_u[$ "en"] ?? 140));
        var _l_en_m = max(1, floor(_left_u[$ "max_en"] ?? 140));
        var _l_en_r = clamp(_l_en_c / _l_en_m, 0.0, 1.0);
        draw_set_color(make_color_rgb(100, 225, 255));
        draw_text_transformed(_l_px + 12, _hud_y + 72, "EN: " + string(_l_en_c) + "/" + string(_l_en_m), 0.72, 0.72, 0);
        draw_set_color(make_color_rgb(20, 28, 40));
        draw_rectangle(_l_px + 12, _hud_y + 85, _l_px + 12 + _l_bar_w, _hud_y + 93, false);
        draw_set_color(make_color_rgb(65, 205, 255));
        draw_rectangle(_l_px + 12, _hud_y + 85, _l_px + 12 + (_l_bar_w * _l_en_r), _hud_y + 93, false);
        draw_set_color(make_color_rgb(60, 85, 115));
        draw_rectangle(_l_px + 12, _hud_y + 85, _l_px + 12 + _l_bar_w, _hud_y + 93, true);

        // 2. RIGHT DECK (SYNCED TO _right_u)
        var _r_is_ally = (is_struct(_right_u) && (_right_u[$ "team"] ?? "ALLIED") == "ALLIED");
        scr_draw_snes_panel(_r_px, _hud_y, _deck_w, _hud_h, "", _r_is_ally ? make_color_rgb(75, 215, 255) : make_color_rgb(235, 75, 80), false, 0.04);
        var _r_disp_nm = _fmt_clash_unit_name(_right_u);
        var _r_title = string_upper(_right_u.callsign) + " | " + _r_disp_nm;
        var _r_t_sc = min(0.84, (_deck_w - 24) / max(1, string_width(_r_title)));
        draw_set_color(_r_is_ally ? make_color_rgb(100, 230, 255) : make_color_rgb(255, 115, 110));
        draw_text_transformed(_r_px + 12, _hud_y + 8, _r_title, _r_t_sc, _r_t_sc, 0);

        var _r_will = floor(_right_u[$ "will"] ?? 100);
        draw_set_color(_r_is_ally ? ((_r_will >= 130) ? make_color_rgb(255, 220, 75) : make_color_rgb(185, 215, 240)) : make_color_rgb(210, 185, 195));
        draw_text_transformed(_r_px + 12, _hud_y + 26, (_r_is_ally ? "PLAYER" : "ENEMY") + "  |  PILOT: " + _right_u.pilot_name + "  |  WILL: " + string(_r_will), 0.72, 0.72, 0);

        var _r_hp_c = max(0, floor(battle_cinematic[$ "right_display_hp"] ?? (_r_is_ally ? (battle_cinematic[$ "player_display_hp"] ?? _right_u.components.torso.cur) : (battle_cinematic[$ "enemy_display_hp"] ?? _right_u.components.torso.cur))));
        var _r_hp_m = max(1, floor(_right_u.components.torso.max));
        var _r_hp_r = clamp(_r_hp_c / _r_hp_m, 0.0, 1.0);
        var _r_hp_col = (_r_hp_r > 0.6) ? make_color_rgb(60, 240, 100) : ((_r_hp_r > 0.25) ? make_color_rgb(240, 200, 50) : make_color_rgb(255, 60, 60));
        if (_r_hp_c <= 0) _r_hp_col = make_color_rgb(80, 80, 80);
        if (battle_cinematic.limb_flash_timer > 0 && _right_u == _def && (battle_cinematic.limb_flash_timer % 4) < 2) _r_hp_col = c_white;

        var _r_bar_w = _deck_w - 24;
        draw_set_color(make_color_rgb(215, 225, 240));
        draw_text_transformed(_r_px + 12, _hud_y + 44, "HP: " + string(_r_hp_c) + " / " + string(_r_hp_m), 0.74, 0.74, 0);
        draw_set_color(make_color_rgb(20, 28, 40));
        draw_rectangle(_r_px + 12, _hud_y + 58, _r_px + 12 + _r_bar_w, _hud_y + 68, false);
        draw_set_color(_r_hp_col);
        draw_rectangle(_r_px + 12, _hud_y + 58, _r_px + 12 + (_r_bar_w * _r_hp_r), _hud_y + 68, false);
        draw_set_color(_r_is_ally ? make_color_rgb(65, 115, 145) : make_color_rgb(130, 75, 85));
        draw_rectangle(_r_px + 12, _hud_y + 58, _r_px + 12 + _r_bar_w, _hud_y + 68, true);

        var _r_en_c = max(0, floor(_right_u[$ "en"] ?? 140));
        var _r_en_m = max(1, floor(_right_u[$ "max_en"] ?? 140));
        var _r_en_r = clamp(_r_en_c / _r_en_m, 0.0, 1.0);
        draw_set_color(make_color_rgb(100, 225, 255));
        draw_text_transformed(_r_px + 12, _hud_y + 72, "EN: " + string(_r_en_c) + "/" + string(_r_en_m), 0.72, 0.72, 0);
        draw_set_color(make_color_rgb(20, 28, 40));
        draw_rectangle(_r_px + 12, _hud_y + 85, _r_px + 12 + _r_bar_w, _hud_y + 93, false);
        draw_set_color(make_color_rgb(65, 205, 255));
        draw_rectangle(_r_px + 12, _hud_y + 85, _r_px + 12 + (_r_bar_w * _r_en_r), _hud_y + 93, false);
        draw_set_color(make_color_rgb(60, 85, 115));
        draw_rectangle(_r_px + 12, _hud_y + 85, _r_px + 12 + _r_bar_w, _hud_y + 93, true);

        // 3. CENTER PANEL: CENTERED 200x200 PILOT PORTRAIT + SPEAKER SUBTITLE / SILENT TELEMETRY BAR
        var _spk_is_def = (_cut == "CUT_DEF" || _cut == "CUT_CTR_ATK" || _cut == "CUT_CTR_PAN");
        var _spk_u      = _spk_is_def ? _def : _atk;
        var _spk_port   = _spk_is_def ? battle_cinematic.def_portrait : battle_cinematic.atk_portrait;
        var _spk_expr   = _spk_is_def ? battle_cinematic.def_expr : battle_cinematic.atk_expr;
        var _spk_bark   = _spk_is_def ? battle_cinematic.def_radio_bark : battle_cinematic.atk_radio_bark;
        var _spk_is_plr = is_struct(_spk_u) && (_spk_u[$ "pilot_is_player"] ?? false);

        scr_draw_snes_panel(_cen_x, _hud_y, _cen_w, _hud_h, "", _spk_u.team == "ALLIED" ? make_color_rgb(0, 200, 255) : make_color_rgb(255, 90, 90), false, 0.04);

        var _cport_x = _cen_x + 10;
        var _cport_y = _hud_y + 8;
        var _cport_sz = 84;
        if (is_numeric(_spk_port) && _spk_port != noone && sprite_exists(_spk_port)) {
            var _cp_fr = floor(current_time / 150) mod max(1, sprite_get_number(_spk_port));
            draw_sprite_ext(_spk_port, _cp_fr, _cport_x, _cport_y, 0.42, 0.42, 0, c_white, 1.0);
        }
        draw_set_color((_spk_u.team == "ALLIED") ? make_color_rgb(80, 225, 255) : make_color_rgb(255, 90, 90));
        draw_rectangle(_cport_x, _cport_y, _cport_x + _cport_sz, _cport_y + _cport_sz, true);

        var _ctxt_x = _cport_x + _cport_sz + 12;
        var _ctxt_max_w = max(120, (_cen_x + _cen_w - 12) - _ctxt_x);
        var _spk_badge = "ACTIVE";
        if (_cut == "CUT_ATK" || _cut == "CUT_PAN") _spk_badge = "ATTACKING";
        else if (_cut == "CUT_CTR_ATK" || _cut == "CUT_CTR_PAN") _spk_badge = "COUNTERING";
        else if (_spk_expr == "EVADED" || (_spk_is_def && !battle_cinematic.is_hit && _cut == "CUT_DEF") || (!_spk_is_def && !battle_cinematic.counter_is_hit && _cut == "CUT_CTR_DEF")) _spk_badge = "EVADING";
        else if ((_spk_is_def && battle_cinematic.def_anim_state == "guard") || (!_spk_is_def && battle_cinematic.atk_anim_state == "guard")) _spk_badge = "GUARDING";
        else _spk_badge = "DEFENDING";
        var _spk_hdr = "[" + _spk_badge + "] " + string_upper(_spk_u.pilot_name) + " // " + string_upper(_spk_u.callsign);
        var _spk_hdr_sc = min(0.84, _ctxt_max_w / max(1, string_width(_spk_hdr)));
        draw_set_color((_spk_u.team == "ALLIED") ? make_color_rgb(100, 235, 255) : make_color_rgb(255, 130, 100));
        draw_text_transformed(_ctxt_x, _hud_y + 8, _spk_hdr, _spk_hdr_sc, _spk_hdr_sc, 0);

        var _sub_line = "";
        if (_spk_is_plr) {
            var _is_plr_def_cut = (_cut == "CUT_DEF" || _cut == "CUT_CTR_DEF");
            _sub_line = _is_plr_def_cut ? "> [EVASIVE MANEUVER // TELEMETRY LOCKED]" : ("> [WEAPONS HOT // " + _hud_wpn_nm + "]");
            draw_set_color(make_color_rgb(90, 240, 210));
        } else {
            _sub_line = (_spk_bark != "") ? ("> " + chr(34) + _spk_bark + _cursor + chr(34)) : "> [COMMS CHANNEL ACTIVE]";
            draw_set_color((_spk_u.team == "ALLIED") ? make_color_rgb(80, 245, 145) : make_color_rgb(255, 200, 90));
        }
        var _sub_sc = 0.78;
        if (string_height_ext(_sub_line, 15, floor(_ctxt_max_w / _sub_sc)) * _sub_sc > 36) _sub_sc = 0.66;
        draw_text_ext_transformed(_ctxt_x, _hud_y + 28, _sub_line, 15, floor(_ctxt_max_w / _sub_sc), _sub_sc, _sub_sc, 0);

        var _sk_pulse = 0.7 + 0.3 * sin(current_time * 0.008);
        draw_set_color(make_color_rgb(160, 205, 240));
        draw_set_alpha(_sk_pulse);
        var _foot_txt = "DMG: " + string(_is_ctr_cut ? battle_cinematic.counter_damage : battle_cinematic.mitigated_dmg) + "  |  [SPACE/CLICK] 2x / SKIP >>";
        var _foot_sc = min(0.76, _ctxt_max_w / max(1, string_width(_foot_txt)));
        draw_text_transformed(_ctxt_x, _hud_y + 78, _foot_txt, _foot_sc, _foot_sc, 0);
        draw_set_alpha(1.0);
    }
};

// Wave 2 Pass K & Pass L Helpers: Squadron Formations, Carrier Overwatch & [EW PING]
apply_formation_modifiers = function(_is_initial = false) {
    if (active_squad_formation == "NONE") return;
    if (active_squad_formation == "SPEARHEAD_WEDGE") {
        if (turn_number == 1 || _is_initial) {
            for (var _fi = 0; _fi < array_length(units); _fi++) {
                var _fu = units[_fi];
                if (_fu.team == "ALLIED" && !_fu.is_destroyed) {
                    var _ridx = variable_struct_get(_fu, "formation_role_idx") ?? 0;
                    if (_ridx >= 1 && _ridx <= 3 && !(variable_struct_get(_fu, "form_wedge_t1_ap_given") ?? false)) {
                        _fu.form_wedge_t1_ap_given = true;
                        _fu.move_range = (_fu[$ "move_range"] ?? 5) + 1;
                    }
                }
            }
        }
        add_log("[FORMATION: SPEARHEAD_WEDGE] Vanguard +12% DMG/+15% Crit/-10% Eva; Wingmen +1 Turn 1 Move!");
    } else if (active_squad_formation == "AEGIS_PHALANX") {
        add_log("[FORMATION: AEGIS_PHALANX] Adjacent allies (Power >= 10) gain +12% Armor & -15% Stack Splash (-1 Move Range)!");
    } else if (active_squad_formation == "SKIRMISH_ECW") {
        add_log("[FORMATION: SKIRMISH_ECW] Squadron gains +10% Evasion & +1 Sensor Lock Range (-8% Kinetic DMG)!");
    }
};

cycle_squad_formation = function(_u) {
    if (is_undefined(_u) || _u.is_destroyed || _u.team != "ALLIED") return false;
    if (_u[$ "has_acted"] ?? false) {
        scr_audio_play_ui("cancel");
        add_log("[FORMATION] Unit has already acted this turn!");
        return false;
    }
    _u.has_acted = true;
    var _f_list = ["NONE", "SPEARHEAD_WEDGE", "AEGIS_PHALANX", "SKIRMISH_ECW"];
    var _f_idx = array_get_index(_f_list, active_squad_formation);
    active_squad_formation = _f_list[((_f_idx == -1 ? 0 : _f_idx) + 1) % array_length(_f_list)];
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_squad_formation")) {
        obj_GameManager.active_squad_formation = active_squad_formation;
    }
    apply_formation_modifiers(false);
    scr_audio_play_ui("confirm");
    recalculate_moves();
    return true;
};

activate_carrier_overwatch = function() {
    if (!orbital_support_in_range || orbital_charges_left <= 0 || carrier_overwatch_turns > 0) {
        scr_audio_play_ui("cancel");
        add_log("[OVERWATCH CIWS] Unavailable (need Orbital Support in range, >= 1 charge, and not already active).");
        return false;
    }
    var _def_tier = 1;
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.flagship, "upgrades") && variable_struct_exists(obj_GameManager.flagship.upgrades, "defense_tier")) {
        _def_tier = obj_GameManager.flagship.upgrades.defense_tier;
    }
    if (_def_tier < 2) {
        scr_audio_play_ui("cancel");
        add_log("[OVERWATCH CIWS] Requires USN-X Hephaestus Defense Tier >= 2!");
        return false;
    }
    orbital_charges_left -= 1;
    carrier_overwatch_turns = 2;
    scr_audio_play_sfx(snd_weapon_vulcan, 0.9, 0.08);
    scr_audio_play_ui("confirm");
    add_log("[OVERWATCH CIWS] Hephaestus CIWS online for 2 turns (-45% Hostile Missiles, -20% Drop-Pod Landing HP)!");
    return true;
};

unit_has_ew_ping = function(_u) {
    if (is_undefined(_u) || _u.is_destroyed || _u.team != "ALLIED") return false;
    if ((_u[$ "has_ew_doctrine"] ?? false) || (is_struct(_u[$ "pilot_struct"]) && scr_pilot_has_doctrine_perk(_u.pilot_struct, "doc_ew_t1"))) return true;
    var _hid = string_lower(string(variable_struct_get(_u, "head_id") ?? ""));
    var _mty = string_lower(string(variable_struct_get(_u, "mech_type") ?? ""));
    var _csn = string_lower(string(variable_struct_get(_u, "callsign") ?? ""));
    var _atr = string_upper(string(variable_struct_get(_u, "alloy_trait") ?? ""));
    var _lin = variable_struct_get(_u, "lineage_idx") ?? -1;
    if (_hid == "hd_aether_02" || _hid == "hd_sniper_03") return true;
    if (_atr == "STEALTH_RAM") return true;
    if (_lin == 2 || string_pos("stratos", _mty) > 0 || string_pos("stratos", _csn) > 0) return true;
    if (_mty == "aether" || _mty == "kepler" || _mty == "tessen" || _mty == "custom_aero" || _mty == "custom_hover") return true;
    return false;
};

apply_ew_ping = function(_atk, _c, _r) {
    if (!unit_has_ew_ping(_atk)) {
        scr_audio_play_ui("cancel");
        add_log("[EW PING] Unit lacks Recon/EW sensor suite (hd_aether_02, hd_sniper_03, STEALTH_RAM, or Stratos Vector)!");
        return false;
    }
    if (_atk[$ "has_acted"] ?? false) {
        scr_audio_play_ui("cancel");
        add_log("[EW PING] Unit has already acted this turn!");
        return false;
    }
    if ((_atk[$ "en"] ?? 0) < 10) {
        scr_audio_play_ui("cancel");
        add_log("[EW PING] Requires 10 EN!");
        return false;
    }
    if (_c < 0 || _c >= grid_cols || _r < 0 || _r >= grid_rows) return false;
    var _ew_max_r = 6 + ((active_squad_formation == "SKIRMISH_ECW") ? 1 : 0) + (_atk[$ "doc_ew_range_bonus"] ?? 0);
    var _ew_dist = calculate_distance(_atk.grid_c, _atk.grid_r, _c, _r);
    if (_ew_dist < 1 || _ew_dist > _ew_max_r) {
        scr_audio_play_ui("cancel");
        add_log("[EW PING] Target out of EW range (1.." + string(_ew_max_r) + " hexes)!");
        return false;
    }
    _atk.en = max(0, (_atk[$ "en"] ?? 10) - 10);
    _atk.has_acted = true;

    var _hostiles = get_stack_at_tile(_c, _r, "HOSTILE");
    var _px_e = iso_to_screen_x(_c, _r, grid_elev[_c][_r], cam_x, cam_y, zoom);
    var _py_e = iso_to_screen_y(_c, _r, grid_elev[_c][_r], cam_x, cam_y, zoom);
    if (array_length(_hostiles) > 0) {
        var _ew_add_stk = _atk[$ "doc_ew_lock_stacks"] ?? 1;
        for (var _hi = 0; _hi < array_length(_hostiles); _hi++) {
            var _ht = _hostiles[_hi];
            _ht.ew_lock_stacks = min(2, (variable_struct_get(_ht, "ew_lock_stacks") ?? 0) + _ew_add_stk);
            add_log("[EW PING] Sensor Lock-On painted " + _ht.callsign + " (Stacks: " + string(_ht.ew_lock_stacks) + "/2, +" + string(_ht.ew_lock_stacks * 15) + "% Acc / +" + string(_ht.ew_lock_stacks * 10) + "% Crit)!");
        }
        add_floating_text(_px_e, _py_e - 42, "EW LOCK x" + string(_hostiles[0].ew_lock_stacks) + "!", make_color_rgb(255, 200, 70));
    } else {
        var _ew_chaff_t = _atk[$ "doc_ew_chaff_turns"] ?? 2;
        grid_hazards[_c][_r] = 4; // ECM_CHAFE_CLOUD
        grid_hazard_timers[_c][_r] = _ew_chaff_t;
        add_log("[EW PING] Deployed " + string(_ew_chaff_t) + "-turn ECM Chaff Cloud at (" + string(_c) + ", " + string(_r) + ") (-20% Ranged Hit, -6 Beam Heat Disp)!");
        add_floating_text(_px_e, _py_e - 42, "ECM CHAFF [" + string(_ew_chaff_t) + "T]", make_color_rgb(120, 235, 255));
    }
    scr_audio_play_ui("confirm");
    recalculate_moves();
    return true;
};

// Apply doc_commander_t1 (+10 Starting Will within 2 hexes)
for (var _cw_i = 0; _cw_i < array_length(units); _cw_i++) {
    var _cw_u = units[_cw_i];
    if (!is_struct(_cw_u) || _cw_u.team != "ALLIED" || _cw_u.is_destroyed) continue;
    for (var _cw_j = 0; _cw_j < array_length(units); _cw_j++) {
        var _cw_owner = units[_cw_j];
        if (!is_struct(_cw_owner) || _cw_owner.team != "ALLIED" || _cw_owner.is_destroyed) continue;
        if ((_cw_owner[$ "doc_commander_t1"] ?? false) && calculate_distance(_cw_owner.grid_c, _cw_owner.grid_r, _cw_u.grid_c, _cw_u.grid_r) <= 2) {
            _cw_u.will = clamp((_cw_u[$ "will"] ?? 100) + 10, 50, _cw_u[$ "max_will"] ?? 150);
            _cw_u.doc_start_will_aura_applied = true;
            break;
        }
    }
}

setup_mission_objectives();
apply_formation_modifiers(true);
select_unit(0);
scr_load_settings();
scr_apply_settings();

show_debug_message("[obj_BattleManager] Grand-Scale Isometric Arena initialized successfully.");
