/// @description obj_BattleManager Draw GUI Event
// Renders Grand-Scale Tactical HUD, Platoon Timeline, Front Mission Limb Diagnostics & Command Controls
// Strictly implements docs/17_grand_scale_isometric_combat_system.md & docs/05_tactical_combat.md

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();

// -------------------------------------------------------------------------
// GIHREN'S GREED + FRONT MISSION 2-TIER CINEMATIC BATTLE CLASH OVERLAY
// -------------------------------------------------------------------------
if (battle_cinematic.active) {
    draw_battle_cinematic_stage();
    if (battle_cinematic.is_twin_attack) {
        var _tw_hdr = "* TWIN COMBO SYNCHRONIZED STRIKE *";
        var _tw_hdr_sc = min(0.88, 380 / max(1, string_width(_tw_hdr)));
        draw_set_halign(fa_right);
        draw_set_color(make_color_rgb(255, 220, 75));
        draw_text_transformed(_gw - 150, 14, _tw_hdr, _tw_hdr_sc, _tw_hdr_sc, 0);
        draw_set_halign(fa_left);
    }
    var _ca_u = battle_cinematic.attacker;
    var _cd_u = battle_cinematic.defender;
    var _allow_duel_cutin = battle_cinematic.is_twin_attack
        || (is_struct(_ca_u) && ((_ca_u[$ "is_named_rival"] ?? false) || (_ca_u[$ "is_nemesis"] ?? false) || (_ca_u[$ "is_pilot_ace"] ?? false) || (_ca_u[$ "is_custom_ace"] ?? false) || (_ca_u[$ "is_boss"] ?? false) || ((_ca_u[$ "will"] ?? 100) >= 130) || ((_ca_u[$ "ace_overdrive_turns"] ?? 0) > 0)))
        || (is_struct(_cd_u) && ((_cd_u[$ "is_named_rival"] ?? false) || (_cd_u[$ "is_nemesis"] ?? false) || (_cd_u[$ "is_pilot_ace"] ?? false) || (_cd_u[$ "is_custom_ace"] ?? false) || (_cd_u[$ "is_boss"] ?? false) || ((_cd_u[$ "will"] ?? 100) >= 130) || ((_cd_u[$ "ace_overdrive_turns"] ?? 0) > 0)));
    if (_allow_duel_cutin) {
        draw_srw_cutin_banner();
    }
    exit;
}

var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);
var _click = mouse_check_button_pressed(mb_left);
var _hud_modal_open = show_settings_modal || show_help_modal || deployment_deck_active || battle_forecast.active || (state == COMBAT_STATE.WEAPON_PICKER) || (state == COMBAT_STATE.BATTLE_FORECAST) || (state == COMBAT_STATE.CLASH_PROMPT) || (state == COMBAT_STATE.VICTORY_AAR) || (state == COMBAT_STATE.DEFEAT_AAR) || (state == COMBAT_STATE.NEMESIS_INCURSION) || (instance_exists(obj_DebugManager) && obj_DebugManager.is_open);
var _hud_click = _click && !_hud_modal_open;

draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_alpha(1.0);

var _cur_u = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
var _pmc_prof = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "ensure_pmc_profile")) ? obj_GameManager.ensure_pmc_profile() : undefined;
var _pmc_banner_col = (is_struct(_pmc_prof) && variable_struct_exists(_pmc_prof, "banner_color")) ? _pmc_prof.banner_color : make_color_rgb(0, 220, 255);
var _pmc_callsign = (is_struct(_pmc_prof) && variable_struct_exists(_pmc_prof, "callsign") && _pmc_prof.callsign != "") ? string_upper(_pmc_prof.callsign) : "IRON_RIDGE";
var _pmc_pill_txt = "[PMC: " + _pmc_callsign + "]";

// =========================================================================
// 1. TOP SECTOR TELEMETRY RIBBON (y: 0 to 48) - 16-Bit Front Mission Steel
// =========================================================================
scr_draw_snes_panel(0, 0, _gw, 48, "", -1, false, 0.04);
var _top_pmc_col = (is_struct(_pmc_prof) && variable_struct_exists(_pmc_prof, "banner_color")) ? _pmc_prof.banner_color : _pmc_banner_col;
draw_set_color(_top_pmc_col);
draw_rectangle(0, 0, 6, 48, false);

var _center_x = floor(_gw * 0.30);
var _pmc_pill_w = min(156, 22 + floor(string_width(_pmc_pill_txt) * 0.72) + 14);
draw_set_color(make_color_rgb(12, 18, 28));
draw_rectangle(12, 6, 12 + _pmc_pill_w, 24, false);
draw_set_color(_top_pmc_col);
draw_rectangle(12, 6, 12 + _pmc_pill_w, 24, true);
scr_draw_pmc_emblem(14, 7, 16, _top_pmc_col, _pmc_callsign);
var _pmc_pill_sc = min(0.72, (_pmc_pill_w - 28) / max(1, string_width(_pmc_pill_txt)));
draw_set_color(_top_pmc_col);
draw_text_transformed(34, 9, _pmc_pill_txt, _pmc_pill_sc, _pmc_pill_sc, 0);

// Left: Sector Classification & Phase Badge (Dynamic Live Sector Name)
draw_set_color(make_color_rgb(100, 220, 255));
var _hdr_sec_name = map_definitions[current_map_id].name;
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) {
    if (variable_struct_exists(obj_GameManager.active_combat_context, "is_prologue") && obj_GameManager.active_combat_context.is_prologue) {
        _hdr_sec_name = "USN-X HEPHAESTUS // ORBITAL BAY 1";
    } else if (obj_GameManager.active_combat_context[$ "is_hq_strike"] ?? false) {
        _hdr_sec_name = "HQ STRIKE // " + string_upper(variable_struct_get(obj_GameManager.active_combat_context, "sector_name") ?? "CORPORATE HQ");
    } else if (variable_struct_exists(obj_GameManager.active_combat_context, "sector_name") && obj_GameManager.active_combat_context.sector_name != "") {
        _hdr_sec_name = string_upper(obj_GameManager.active_combat_context.sector_name);
    }
}
var _hdr_ath = resolve_arena_theater(-1);
var _hdr_th = string_upper(map_definitions[current_map_id].theater);
if (_hdr_ath == "MARS_SLAG") _hdr_th = "MARS";
else if (_hdr_ath == "DEEP_SPACE" || _hdr_ath == "HEPHAESTUS_HULL") _hdr_th = "SPACE";
var _hdr_line = _hdr_sec_name + " // THEATER: " + _hdr_th;
var _hdr_x = 12 + _pmc_pill_w + 8;
var _hdr_max_w = max(80, (_center_x - 16) - _hdr_x);
var _hdr_sc = min(0.92, _hdr_max_w / max(1, string_width(_hdr_line)));
draw_text_transformed(_hdr_x, 6, _hdr_line, _hdr_sc, _hdr_sc, 0);

var _phase_str = "YOUR TURN - PICK AN ACTION";
var _phase_col = make_color_rgb(60, 240, 100);
if (state == COMBAT_STATE.AI_PHASE) {
    _phase_str = "ENEMY TURN - HOSTILES MOVING";
    _phase_col = make_color_rgb(255, 80, 80);
} else if (state == COMBAT_STATE.MOVE_MODE) {
    _phase_str = (split_mode_active ? "SPLIT MOVE - CLICK A BLUE HEX" : "MOVE MODE - CLICK A BLUE HEX");
    _phase_col = make_color_rgb(100, 220, 255);
} else if (state == COMBAT_STATE.WEAPON_PICKER) {
    _phase_str = "WEAPON PICKER - SELECT WEAPON [1-4]";
    _phase_col = make_color_rgb(255, 210, 75);
} else if (state == COMBAT_STATE.TARGET_MODE) {
    _phase_str = "ATTACK MODE - CLICK A RED ENEMY";
    _phase_col = make_color_rgb(255, 200, 80);
} else if (state == COMBAT_STATE.BATTLE_FORECAST) {
    _phase_str = battle_forecast.is_enemy_phase ? "INCOMING STRIKE - CHOOSE DEFENSE" : "PRE-BATTLE FORECAST - CONFIRM";
    _phase_col = make_color_rgb(255, 130, 90);
} else if (state == COMBAT_STATE.EW_PING_MODE) {
    _phase_str = "EW PING MODE - CLICK ENEMY (LOCK-ON) OR HEX (ECM CHAFF)";
    _phase_col = make_color_rgb(90, 245, 255);
} else if (state == COMBAT_STATE.AUTO_SIM) {
    _phase_str = "AUTO-BATTLE ACTIVE";
    _phase_col = make_color_rgb(210, 140, 255);
}
draw_set_color(_phase_col);
var _status_full = "STATUS: " + _phase_str + " | TURN: " + string(turn_number);
var _st_sc = min(0.84, (_center_x - 24) / max(1, string_width(_status_full)));
draw_text_transformed(16, 26, _status_full, _st_sc, _st_sc, 0);

// Center: Allied vs Hostile Battlegroup Tallies
var _allied_alive = 0;
var _hostile_alive = 0;
for (var u = 0; u < array_length(units); u++) {
    if (!units[u].is_destroyed) {
        if (units[u].team == "ALLIED") _allied_alive++;
        else _hostile_alive++;
    }
}

var _cd_x = _gw - 630;
var _hlp_bx = _cd_x - 80;
var _hlp_bw = 74;
var _obj_max_w = max(180, _hlp_bx - _center_x - 12);

var _sq_txt = "ALLIES: " + string(_allied_alive);
var _sep_txt = "  |  ";
var _en_txt = "ENEMIES: " + string(_hostile_alive);
var _tot_tally_w = string_width(_sq_txt + _sep_txt + _en_txt);
var _tally_sc = clamp(_obj_max_w / max(1, _tot_tally_w), 0.72, 0.96);

draw_set_color(make_color_rgb(60, 220, 255));
draw_text_transformed(_center_x, 12, _sq_txt, _tally_sc, _tally_sc, 0);
var _sep_x = _center_x + floor(string_width(_sq_txt) * _tally_sc);
draw_set_color(make_color_rgb(140, 170, 200));
draw_text_transformed(_sep_x, 12, _sep_txt, _tally_sc, _tally_sc, 0);
var _en_x = _sep_x + floor(string_width(_sep_txt) * _tally_sc);
draw_set_color(make_color_rgb(255, 90, 80));
draw_text_transformed(_en_x, 12, _en_txt, _tally_sc, _tally_sc, 0);

var _obj_lbl = "GOAL: DEFEAT ALL ENEMIES";
var _obj_col = make_color_rgb(160, 220, 255);
if (is_flagship_siege_battle) {
    _obj_lbl = "GOAL: REPEL SIEGE (WAVE " + string(siege_wave) + "/3)";
    _obj_col = make_color_rgb(255, 95, 95);
} else if (mission_objective_type == "HOLD_LINE") {
    _obj_lbl = "OBJ: HOLD PERIMETER (TURN " + string(min(turn_number, objective_target_turns)) + "/" + string(objective_target_turns) + ")";
    _obj_col = make_color_rgb(255, 220, 90);
} else if (mission_objective_type == "DEMOLITION") {
    var _dep_left = 0;
    for (var du = 0; du < array_length(units); du++) {
        if (!units[du].is_destroyed && (units[du][$ "is_objective_depot"] ?? false)) _dep_left++;
    }
    _obj_lbl = "OBJ: DESTROY SUPPLY DEPOTS (" + string(_dep_left) + " LEFT)";
    _obj_col = make_color_rgb(255, 160, 80);
} else if (mission_objective_type == "ESCORT") {
    _obj_lbl = "OBJ: ESCORT VIP SUIT (TURN " + string(min(turn_number, objective_target_turns)) + "/" + string(objective_target_turns) + ")";
    _obj_col = make_color_rgb(110, 255, 170);
}
var _ai_doc_tag = variable_instance_exists(id, "enemy_ai_doctrine_label") ? ("  |  AI: " + enemy_ai_doctrine_label) : "";
draw_set_color(_obj_col);
var _obj_full = _obj_lbl + _ai_doc_tag;
var _obj_sc = min(0.76, _obj_max_w / max(1, string_width(_obj_full)));
draw_text_transformed(_center_x, 30, _obj_full, _obj_sc, _obj_sc, 0);

// Right: Quick Action Controls Chips (spaced cleanly left of [F7: DEBUG])
var _btn_y = 8;
var _btn_h = 32;

// [F1] Quick-Controls Help Button
var _hlp_hov = (!_hud_modal_open && _mx >= _hlp_bx && _mx <= _hlp_bx + _hlp_bw && _my >= _btn_y && _my <= _btn_y + _btn_h);
if (_hlp_hov && _hud_click) {
    show_help_modal = !show_help_modal;
    scr_audio_play_ui("click");
}
scr_draw_snes_button(_hlp_bx, _btn_y, _hlp_bw, _btn_h, "[? HELP]", _hlp_hov, show_help_modal, show_help_modal ? make_color_rgb(80, 240, 180) : make_color_rgb(100, 220, 255));

// [C] 3-Mode SRW Duels Toggle Button (ALL / ACE & BOSS / OFF)
var _cd_w = 118;
var _cd_hov = (!_hud_modal_open && _mx >= _cd_x && _mx <= _cd_x + _cd_w && _my >= _btn_y && _my <= _btn_y + _btn_h);
if (_cd_hov && _hud_click) {
    toggle_duel_animations();
}
var _cd_col = (duel_mode == "ALL") ? make_color_rgb(60, 240, 120) : ((duel_mode == "OFF") ? make_color_rgb(220, 120, 80) : make_color_rgb(95, 220, 255));
scr_draw_snes_button(_cd_x, _btn_y, _cd_w, _btn_h, "[C] DUELS: " + get_duel_mode_label(true), _cd_hov, (duel_mode != "OFF"), _cd_col);

// [ESC / MENU] Battle Menu (Resume / Save / Load / Title / Settings)
var _mnu_x = _cd_x + _cd_w + 6;
var _mnu_w = 78;
var _mnu_hov = (!_hud_modal_open && _mx >= _mnu_x && _mx <= _mnu_x + _mnu_w && _my >= _btn_y && _my <= _btn_y + _btn_h);
if (_mnu_hov && _hud_click) {
    show_settings_modal = !show_settings_modal;
    battle_save_modal_mode = "";
    scr_audio_play_ui("click");
}
scr_draw_snes_button(_mnu_x, _btn_y, _mnu_w, _btn_h, "[MENU]", _mnu_hov, show_settings_modal, show_settings_modal ? make_color_rgb(255, 220, 80) : make_color_rgb(120, 225, 255));

// [GEAR] Audio Settings Button
var _aud_x = _mnu_x + _mnu_w + 6;
var _aud_w = 96;
var _aud_hov = (!_hud_modal_open && _mx >= _aud_x && _mx <= _aud_x + _aud_w && _my >= _btn_y && _my <= _btn_y + _btn_h);
if (_aud_hov && _hud_click) {
    show_settings_modal = !show_settings_modal;
    battle_save_modal_mode = "";
    settings_active_tab = 0;
    scr_audio_play_ui("click");
}
var _is_aud_muted = scr_audio_is_muted();
scr_draw_snes_button(_aud_x, _btn_y, _aud_w, _btn_h, _is_aud_muted ? "[MUTED]" : "[AUDIO]", _aud_hov, _is_aud_muted, _is_aud_muted ? make_color_rgb(255, 90, 90) : make_color_rgb(100, 220, 255));

// [RETREAT HQ] Quick Retreat Button (Locked during Flagship Siege & Onboarding Boarding Defense)
var _is_board_lock = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context) && ((obj_GameManager.active_combat_context[$ "is_boarding_defense"] ?? false) || (obj_GameManager.active_combat_context[$ "is_prologue"] ?? false)));
var _no_retreat = (is_flagship_siege_battle || _is_board_lock);
var _ret_x = _aud_x + _aud_w + 6;
var _ret_w = 156;
var _ret_hov = (!_hud_modal_open && _mx >= _ret_x && _mx <= _ret_x + _ret_w && _my >= _btn_y && _my <= _btn_y + _btn_h);
if (_ret_hov && _hud_click) {
    if (_no_retreat) {
        siege_retreat_toast_timer = 150;
        scr_audio_play_ui("cancel");
        add_log("CANNOT RETREAT - DEFEND THE HEPHAESTUS HULL!");
    } else if (room_exists(rm_hq_terminal)) {
        if (instance_exists(obj_GameManager)) {
            if (is_struct(obj_GameManager.active_combat_context) && (obj_GameManager.active_combat_context[$ "is_node_raid"] ?? false) && variable_instance_exists(obj_GameManager, "resolve_node_raid_outcome")) {
                obj_GameManager.resolve_node_raid_outcome(obj_GameManager.active_combat_context[$ "node_index"] ?? -1, false, obj_GameManager.active_combat_context[$ "sponsor_corp"] ?? "");
            }
            obj_GameManager.active_combat_context = undefined;
        }
        cleanup_battle_before_room_exit();
        room_goto(rm_hq_terminal);
    }
}
scr_draw_snes_button(_ret_x, _btn_y, _ret_w, _btn_h, is_flagship_siege_battle ? "[SIEGE: NO RETREAT]" : (_is_board_lock ? "[SHIP: NO RETREAT]" : "[RETREAT TO HQ]"), _ret_hov, false, make_color_rgb(220, 80, 50));

// 1b. PROLOGUE AMBUSH, FLAGSHIP SIEGE HULL DEFENSE, OR LIVE MILITARY ADOPTION TRIAL SCOREBOARD
var _is_prologue_combat = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && variable_struct_exists(obj_GameManager.active_combat_context, "is_prologue") && obj_GameManager.active_combat_context.is_prologue);
var _is_trial_combat = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && (obj_GameManager.active_combat_context[$ "is_proving_trial"] ?? false));
var _has_top_ribbon = (is_flagship_siege_battle || _is_prologue_combat || _is_trial_combat || (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 4));
if (is_flagship_siege_battle && !_is_prologue_combat && !_is_trial_combat) {
    var _sg_def_t = 1;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && variable_struct_exists(obj_GameManager.flagship, "upgrades") && variable_struct_exists(obj_GameManager.flagship.upgrades, "defense_tier")) {
        _sg_def_t = obj_GameManager.flagship.upgrades.defense_tier;
    }
    var _sg_flak = 18 + (_sg_def_t * 8);
    var _sg_nw = (siege_wave == 1)
        ? "NEXT WAVE (2/3): CLEAR W1 OR <=1 FOE AT T3 / FORCE T5"
        : ((siege_wave == 2) ? "NEXT WAVE (3/3): CLEAR W2 OR <=1 FOE AT T6 / FORCE T8" : "FINAL WAVE (3/3): REPEL ALL BOARDERS");
    var _pb_y = 50;
    var _pb_w = min(_gw - 40, stack_drawer_x - 36);
    var _pb_h = 24;
    draw_set_color(make_color_rgb(28, 12, 16));
    draw_rectangle(20, _pb_y, 20 + _pb_w, _pb_y + _pb_h, false);
    draw_set_color(make_color_rgb(255, 95, 95));
    draw_rectangle(20, _pb_y, 20 + _pb_w, _pb_y + _pb_h, true);
    draw_set_color(make_color_rgb(255, 220, 130));
    var _sg_txt = "HULL DEFENSE [WAVE " + string(siege_wave) + "/3]  |  PD FLAK: " + string(_sg_flak) + " DMG x 1-2/TURN  |  " + _sg_nw;
    var _sg_sc = clamp((_pb_w - 16) / max(1, string_width(_sg_txt)), 0.72, 0.82);
    draw_text_transformed(28, _pb_y + 5, _sg_txt, _sg_sc, _sg_sc, 0);
}
if (_is_trial_combat) {
    var _tr_lead = (array_length(units) > 0 && units[0].team == "ALLIED") ? units[0] : undefined;
    var _tr_hp_ok = (!is_undefined(_tr_lead) && !_tr_lead.is_destroyed && (_tr_lead.components.torso.cur / max(1, _tr_lead.components.torso.max)) >= 0.70);
    var _tr_spd_ok = (turn_number <= 3);
    var _tr_dmg_ok = ((variable_instance_exists(id, "trial_max_single_hit") ? trial_max_single_hit : 0) >= 140);
    var _tr_pts = (_tr_hp_ok ? 30 : 10) + (_tr_spd_ok ? 40 : 15) + (_tr_dmg_ok ? 30 : 10);
    var _pb_y = 50;
    var _pb_w = min(_gw - 40, stack_drawer_x - 36);
    var _pb_h = 24;
    draw_set_color(make_color_rgb(26, 22, 10));
    draw_rectangle(20, _pb_y, 20 + _pb_w, _pb_y + _pb_h, false);
    draw_set_color(make_color_rgb(255, 205, 65));
    draw_rectangle(20, _pb_y, 20 + _pb_w, _pb_y + _pb_h, true);
    draw_set_color(make_color_rgb(255, 230, 115));
    var _tr_txt = "* ADOPTION TRIAL [" + string(_tr_pts) + "/100]  |  HULL>70%: " + (_tr_hp_ok ? "PASS" : "LOW") + "  |  CLEAR<=3T: " + (_tr_spd_ok ? "ON PACE" : "SLOW") + "  |  140+ HIT: " + (_tr_dmg_ok ? "PASS (" + string(trial_max_single_hit) + ")" : string(trial_max_single_hit) + "/140") + "  |  OBSERVERS: BRIGGS / ZHAO / KURODA";
    var _tr_sc_b = min(0.80, (_pb_w - 16) / max(1, string_width(_tr_txt)));
    draw_text_transformed(28, _pb_y + 5, _tr_txt, _tr_sc_b, _tr_sc_b, 0);
}
if (_is_prologue_combat) {
    var _pb_y = 50;
    var _pb_w = min(_gw - 40, stack_drawer_x - 36);
    var _pb_h = 24;
    draw_set_color(make_color_rgb(18, 28, 42));
    draw_rectangle(20, _pb_y, 20 + _pb_w, _pb_y + _pb_h, false);
    draw_set_color(make_color_rgb(0, 240, 255));
    draw_rectangle(20, _pb_y, 20 + _pb_w, _pb_y + _pb_h, true);
    draw_set_color(make_color_rgb(100, 230, 255));
    var _pb_txt = "* PROLOGUE SORTIE // GHA-00 PROTOTYPE // NEUTRALIZE 3 PIRATE RAIDER CRAFT *";
    var _pb_sc = min(0.88, (_pb_w - 16) / max(1, string_width(_pb_txt)));
    draw_text_transformed(28, _pb_y + 5, _pb_txt, _pb_sc, _pb_sc, 0);
}

// 1b. OPERATION GROUNDWORK // CADRE COMBAT GUIDANCE (DOC 50)
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 4) {
    var _tb_y = 50;
    var _tb_w = min(_gw - 40, stack_drawer_x - 36);
    var _tb_h = 24;
    draw_set_color(make_color_rgb(14, 20, 32));
    draw_rectangle(20, _tb_y, 20 + _tb_w, _tb_y + _tb_h, false);
    draw_set_color(make_color_rgb(255, 180, 40));
    draw_rectangle(20, _tb_y, 20 + _tb_w, _tb_y + _tb_h, true);
    draw_set_color(make_color_rgb(255, 220, 80));
    var _tb_txt = "CADRE TACTICAL INSTRUCTION: 1. Click Blue Hex to Move | 2. Click Red Enemy to Strike ([1/2/3] Override)";
    var _tb_sc = min(0.88, (_tb_w - 16) / max(1, string_width(_tb_txt)));
    draw_text_transformed(28, _tb_y + 5, _tb_txt, _tb_sc, _tb_sc, 0);
}


// =========================================================================
// 2. ACTIVE UNIT STATUS & AP/HEAT HUD (Middle-Left)
// =========================================================================
if (_cur_u != undefined) {
    var _stat_x = 20;
    var _stat_y = _has_top_ribbon ? 78 : 54;
    var _stat_w = min(880, stack_drawer_x - 36);
    scr_draw_snes_panel(_stat_x, _stat_y, _stat_w, 50, "", -1, false, 0.03);

    // 44x44 Framed Unit/Pilot Portrait Box
    var _port_x = _stat_x + 6;
    var _port_y = _stat_y + 3;
    var _port_sz = 44;
    draw_set_color(make_color_rgb(12, 16, 24));
    draw_rectangle(_port_x, _port_y, _port_x + _port_sz, _port_y + _port_sz, false);

    var _cmdr_port_hud = (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && is_numeric(obj_GameManager.player_commander.portrait_asset) && obj_GameManager.player_commander.portrait_asset != noone && sprite_exists(obj_GameManager.player_commander.portrait_asset)) ? obj_GameManager.player_commander.portrait_asset : spr_portrait_commander_silhouette;
    var _hud_port_ref = undefined;
    var _use_non_port_spr = false;
    if (_cur_u[$ "pilot_is_player"] ?? false) {
        var _p_u_port = (variable_struct_exists(_cur_u, "portrait") && is_numeric(_cur_u.portrait) && _cur_u.portrait != noone && sprite_exists(_cur_u.portrait)) ? _cur_u.portrait : _cmdr_port_hud;
        _hud_port_ref = { pilot_is_player: true, portrait: _p_u_port, name: (_cur_u[$ "pilot_name"] ?? "Operator") };
    } else if (!is_undefined(_cur_u[$ "pilot_struct"]) && is_struct(_cur_u.pilot_struct)) {
        _hud_port_ref = _cur_u.pilot_struct;
    } else if ((_cur_u[$ "character_id"] ?? "") != "") {
        _hud_port_ref = _cur_u.character_id;
    } else if ((_cur_u[$ "ace_character_id"] ?? "") != "") {
        _hud_port_ref = _cur_u.ace_character_id;
    } else if (variable_struct_exists(_cur_u, "portrait") && is_numeric(_cur_u.portrait) && _cur_u.portrait != noone && sprite_exists(_cur_u.portrait)) {
        _hud_port_ref = { portrait: _cur_u.portrait, name: (_cur_u[$ "pilot_name"] ?? _cur_u.callsign) };
    } else {
        var _hud_pname = string(_cur_u[$ "pilot_name"] ?? "");
        var _hud_resolved = variable_instance_exists(id, "resolve_unit_pilot_portrait") ? resolve_unit_pilot_portrait(_hud_pname, _cur_u) : -1;
        var _is_named_hud = (_cur_u[$ "is_pilot_ace"] ?? false) || (_cur_u[$ "is_boss"] ?? false) || (_cur_u[$ "is_rival"] ?? false) || (_cur_u[$ "is_nemesis"] ?? false) || (string_pos("Marcus Vance", _hud_pname) > 0) || (is_numeric(_hud_resolved) && _hud_resolved != -1 && _hud_resolved != spr_portrait_commander_male && sprite_exists(_hud_resolved));
        if (_is_named_hud && is_numeric(_hud_resolved) && _hud_resolved != -1 && sprite_exists(_hud_resolved)) {
            _hud_port_ref = { portrait: _hud_resolved, name: (_hud_pname != "" ? _hud_pname : _cur_u.callsign) };
        } else if (variable_struct_exists(_cur_u, "sprite_asset") && is_numeric(_cur_u.sprite_asset) && _cur_u.sprite_asset != noone && sprite_exists(_cur_u.sprite_asset)) {
            _use_non_port_spr = true;
        } else {
            _hud_port_ref = (_hud_pname != "" ? _hud_pname : _cur_u.callsign);
        }
    }

    if (!_use_non_port_spr && !is_undefined(_hud_port_ref)) {
        scr_draw_composite_portrait(_hud_port_ref, _port_x, _port_y, _port_sz, false, "");
    } else if (_use_non_port_spr) {
        var _pspr = _cur_u.sprite_asset;
        draw_sprite_stretched(_pspr, 0, _port_x, _port_y, _port_sz, _port_sz);
    }
    draw_set_color((_cur_u.team == "ALLIED") ? make_color_rgb(80, 220, 255) : make_color_rgb(255, 95, 85));
    draw_rectangle(_port_x, _port_y, _port_x + _port_sz, _port_y + _port_sz, true);

    var _txt_x = _stat_x + 58;
    var _ap_off = (_stat_w >= 860) ? 344 : 300;
    var _ap_x = _stat_x + _ap_off;
    var _max_hud_name_w = max(120, _ap_x - _txt_x - 10);
    var _cs_upper = string_upper(_cur_u.callsign);
    while (string_width(_cs_upper) * 0.72 > _max_hud_name_w && string_length(_cs_upper) > 10) {
        _cs_upper = string_copy(_cs_upper, 1, string_length(_cs_upper) - 4) + "..";
    }
    var _cs_sc = clamp(_max_hud_name_w / max(1, string_width(_cs_upper)), 0.72, 1.0);
    draw_set_color(make_color_rgb(100, 220, 255));
    draw_text_transformed(_txt_x, _stat_y + 8, _cs_upper, _cs_sc, _cs_sc, 0);

    var _sub_upper = "PILOT: " + _cur_u.pilot_name + " | " + string_upper(_cur_u.mech_type);
    if (string_width(_sub_upper) * 0.72 > _max_hud_name_w) {
        _sub_upper = _cur_u.pilot_name + " | " + string_upper(_cur_u.mech_type);
        while (string_width(_sub_upper) * 0.72 > _max_hud_name_w && string_length(_sub_upper) > 12) {
            _sub_upper = string_copy(_sub_upper, 1, string_length(_sub_upper) - 4) + "..";
        }
    }
    var _sub_sc = clamp(_max_hud_name_w / max(1, string_width(_sub_upper)), 0.72, 0.88);
    draw_set_color(make_color_rgb(160, 190, 220));
    draw_text_transformed(_txt_x, _stat_y + 27, _sub_upper, _sub_sc, _sub_sc, 0);

    // AP Movement Meter + [Z] UNDO MOVE Button (A-149 enlarged pill & stack-safe)
    var _ap_y = _stat_y + 8;
    var _mv_ready = (_cur_u.current_ap > 0) && !(_cur_u[$ "braced"] ?? false);
    var _can_undo = ((_cur_u[$ "move_undo_c"] ?? -1) >= 0) && !(_cur_u[$ "has_attacked_this_turn"] ?? false) && !(_cur_u[$ "braced"] ?? false);
    draw_set_color(c_white);
    draw_text_transformed(_ap_x, _ap_y, "AP: " + string(_cur_u.current_ap) + "/" + string(_cur_u.max_ap), 0.84, 0.84, 0);
    if (_can_undo) {
        var _ux0 = _ap_x + 76; var _uy0 = _ap_y - 1;
        var _uw0 = 64; var _uh0 = 17;
        var _u_hov = (!_hud_modal_open && point_in_rectangle(_mx, _my, _ux0, _uy0, _ux0 + _uw0, _uy0 + _uh0));
        draw_set_color(_u_hov ? make_color_rgb(95, 65, 25) : make_color_rgb(45, 34, 18));
        draw_rectangle(_ux0, _uy0, _ux0 + _uw0, _uy0 + _uh0, false);
        draw_set_color(make_color_rgb(255, 200, 80));
        draw_rectangle(_ux0, _uy0, _ux0 + _uw0, _uy0 + _uh0, true);
        draw_text_transformed(_ux0 + 5, _uy0 + 2, "[Z]UNDO", 0.74, 0.74, 0);
        if (_u_hov && _hud_click) {
            undo_unit_move(_cur_u);
        }
    }
    var _bdg_y = _ap_y + 18;
    var _ap_pips = clamp(_cur_u.max_ap, 1, 10);
    for (var _ap_i = 0; _ap_i < _ap_pips; _ap_i++) {
        var _px = _ap_x + (_ap_i * 12);
        var _filled = (_ap_i < _cur_u.current_ap);
        draw_set_color(_filled ? make_color_rgb(80, 245, 140) : make_color_rgb(30, 40, 52));
        draw_rectangle(_px, _bdg_y, _px + 9, _bdg_y + 12, false);
        draw_set_color(_filled ? make_color_rgb(160, 255, 195) : make_color_rgb(65, 80, 95));
        draw_rectangle(_px, _bdg_y, _px + 9, _bdg_y + 12, true);
    }

    // Reactor EN Gauge
    var _en_x = _ap_x + 136;
    var _en_y = _stat_y + 8;
    var _en_cur = floor(_cur_u[$ "en"] ?? 140);
    var _en_max = max(1, floor(_cur_u[$ "max_en"] ?? 140));
    var _en_norm = clamp(_en_cur / _en_max, 0, 1);
    var _en_col = (_en_norm < 0.25) ? make_color_rgb(255, 95, 70) : ((_en_norm < 0.50) ? make_color_rgb(255, 210, 75) : make_color_rgb(80, 225, 255));
    draw_set_color(c_white);
    draw_text_transformed(_en_x, _en_y, "EN: " + string(_en_cur) + "/" + string(_en_max), 0.84, 0.84, 0);
    scr_draw_snes_gauge(_en_x, _en_y + 18, 122, 12, _en_cur, _en_max, _en_col);

    var _tr_x = _en_x + 132;
    var _tr_max_w = max(80, (_stat_x + _stat_w - 10) - _tr_x);
    var _cur_aura = get_unit_ace_aura_mods(_cur_u);
    var _aura_friendly_on = (is_struct(_cur_aura) && _cur_aura.friendly_active);
    var _aura_pill_room = (stack_drawer_x - (_stat_x + _stat_w) >= 124);
    if (_aura_friendly_on && _aura_pill_room) {
        var _ap_bx = _stat_x + _stat_w + 8;
        var _ap_by = _stat_y + 12;
        var _ap_bw = 108;
        var _ap_bh = 26;
        var _aura_col = (_cur_aura.aura_color != c_white) ? merge_color(_cur_aura.aura_color, c_white, 0.35) : make_color_rgb(255, 220, 75);
        draw_set_color(make_color_rgb(14, 22, 34));
        draw_rectangle(_ap_bx, _ap_by, _ap_bx + _ap_bw, _ap_by + _ap_bh, false);
        draw_set_color(_aura_col);
        draw_rectangle(_ap_bx, _ap_by, _ap_bx + _ap_bw, _ap_by + _ap_bh, true);
        var _aura_txt = "[AURA ACTIVE]";
        var _aura_sc = min(0.76, (_ap_bw - 10) / max(1, string_width(_aura_txt)));
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_text_transformed(_ap_bx + floor(_ap_bw * 0.5), _ap_by + floor(_ap_bh * 0.5), _aura_txt, _aura_sc, _aura_sc, 0);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
    var _u_aura_tag = (_aura_friendly_on && !_aura_pill_room) ? "[AURA ACTIVE] | " : "";
    var _u_trait = variable_struct_exists(_cur_u, "alloy_trait") ? string_upper(_cur_u.alloy_trait) : "STANDARD ALLOY";
    var _u_ace = (variable_struct_exists(_cur_u, "is_custom_ace") && _cur_u.is_custom_ace) ? "[ACE CUSTOM] | " : "";
    var _u_prank = variable_struct_get(_cur_u, "pilot_rank") ?? "";
    var _u_pace = (variable_struct_exists(_cur_u, "is_pilot_ace") && _cur_u.is_pilot_ace) ? "[ACE PILOT] | " : (_u_prank != "" ? ("[" + string_upper(_u_prank) + "] | ") : "");
    var _u_leg = ((variable_struct_get(_cur_u, "legacy_pilot_name") ?? "") != "") ? "[LEGACY] | " : "";
    var _u_braced = (variable_struct_exists(_cur_u, "braced") && _cur_u.braced) ? " | [DEFEND]" : "";
    var _u_sp_tags = "";
    if ((_cur_u[$ "spirit_strike"] ?? false) || (_cur_u[$ "spirit_bullseye"] ?? false)) _u_sp_tags += " [STRIKE]";
    if ((_cur_u[$ "spirit_flash"] ?? false) || (_cur_u[$ "spirit_mirage"] ?? false)) _u_sp_tags += " [FLASH]";
    if (_cur_u[$ "spirit_valor"] ?? false) _u_sp_tags += " [VALOR]";
    if (_cur_u[$ "spirit_iron_wall"] ?? false) _u_sp_tags += " [IRON WALL]";
    if (_cur_u[$ "spirit_accelerate"] ?? false) _u_sp_tags += " [ACCEL]";
    var _tr_full = _u_aura_tag + _u_leg + _u_pace + _u_ace + "[" + _u_trait + "]" + _u_braced + _u_sp_tags;
    if (string_width(_tr_full) * 0.72 > _tr_max_w) {
        var _c_aura = (_aura_friendly_on && !_aura_pill_room) ? "[AURA] " : "";
        var _c_leg = (_u_leg != "") ? "[LEG] " : "";
        var _c_pace = (variable_struct_exists(_cur_u, "is_pilot_ace") && _cur_u.is_pilot_ace) ? "[ACE] " : (_u_prank != "" ? ("[" + string_copy(string_upper(_u_prank), 1, 4) + "] ") : "");
        var _c_ace = (_u_ace != "") ? "[CUST] " : "";
        var _c_tr = string_replace_all(_u_trait, "STANDARD ALLOY", "STD");
        _c_tr = string_replace_all(_c_tr, "KINETIC_RICOCHET", "RICOCHET");
        _c_tr = string_replace_all(_c_tr, "FEATHERWEIGHT_VERNIER", "VERNIER");
        _c_tr = string_replace_all(_c_tr, "BEAM_AMPLIFIER", "BEAM AMP");
        _c_tr = string_replace_all(_c_tr, "THERMAL_SINK", "THERM SINK");
        _c_tr = string_replace_all(_c_tr, "STEALTH_RAM", "STEALTH");
        var _c_br = (_u_braced != "") ? " [DEF]" : "";
        var _c_sp = "";
        if ((_cur_u[$ "spirit_strike"] ?? false) || (_cur_u[$ "spirit_bullseye"] ?? false)) _c_sp += " [STR]";
        if ((_cur_u[$ "spirit_flash"] ?? false) || (_cur_u[$ "spirit_mirage"] ?? false)) _c_sp += " [FLS]";
        if (_cur_u[$ "spirit_valor"] ?? false) _c_sp += " [VAL]";
        if (_cur_u[$ "spirit_iron_wall"] ?? false) _c_sp += " [IRN]";
        if (_cur_u[$ "spirit_accelerate"] ?? false) _c_sp += " [ACC]";
        _tr_full = _c_aura + _c_leg + _c_pace + _c_ace + "[" + _c_tr + "]" + _c_br + _c_sp;
        while (string_width(_tr_full) * 0.72 > _tr_max_w && string_length(_tr_full) > 12) {
            _tr_full = string_copy(_tr_full, 1, string_length(_tr_full) - 4) + "..";
        }
    }
    var _tr_sc = clamp(_tr_max_w / max(1, string_width(_tr_full)), 0.72, 0.76);
    draw_set_color((variable_struct_exists(_cur_u, "is_pilot_ace") && _cur_u.is_pilot_ace) ? make_color_rgb(255, 220, 80) : make_color_rgb(100, 240, 160));
    draw_text_transformed(_tr_x, _stat_y + 6, _tr_full, _tr_sc, _tr_sc, 0);
    var _hp_c = floor(_cur_u.components.torso.cur);
    var _hp_m = max(1, floor(_cur_u.components.torso.max));
    var _hp_col = (_hp_c / _hp_m < 0.35) ? c_red : ((_hp_c / _hp_m < 0.65) ? c_yellow : c_lime);
    var _u_will = variable_struct_get(_cur_u, "will") ?? 100;
    var _u_sp_c = variable_struct_get(_cur_u, "sp_cur") ?? 55;
    var _u_sp_m = variable_struct_get(_cur_u, "sp_max") ?? 55;
    var _od_turns = _cur_u[$ "ace_overdrive_turns"] ?? 0;
    var _od_badge = (_od_turns > 0) ? (" [OD: " + string(_od_turns) + "T]") : (is_ace_overdrive_ready(_cur_u) ? " [ACE READY]" : "");
    var _will_str = "HULL:" + string(_hp_c) + "/" + string(_hp_m) + " | WILL:" + string(_u_will) + _od_badge + " | SP:" + string(_u_sp_c) + "/" + string(_u_sp_m);
    if (string_width(_will_str) * 0.72 > _tr_max_w) {
        _will_str = "HP:" + string(_hp_c) + "/" + string(_hp_m) + " | W:" + string(_u_will) + _od_badge + " | SP:" + string(_u_sp_c) + "/" + string(_u_sp_m);
    }
    var _ws_sc = clamp(_tr_max_w / max(1, string_width(_will_str)), 0.72, 0.76);
    draw_set_color((_u_will >= 130) ? make_color_rgb(255, 220, 75) : make_color_rgb(200, 225, 250));
    draw_text_transformed(_tr_x, _stat_y + 22, _will_str, _ws_sc, _ws_sc, 0);
    scr_draw_snes_gauge(_tr_x, _stat_y + 36, min(160, _tr_max_w - 4), 8, _hp_c, _hp_m, _hp_col);
}


// =========================================================================
// 3. TARGETING FORECAST & COMBAT TELEMETRY (When in TARGET_MODE)
// =========================================================================
if (state == COMBAT_STATE.TARGET_MODE && _cur_u != undefined) {
    var _fc_x = 20;
    var _fc_y = _has_top_ribbon ? 132 : 108;
    var _fc_w = min(440, stack_drawer_x - 40);
    var _fc_h = 206;

    scr_draw_snes_panel(_fc_x, _fc_y, _fc_w, _fc_h, "ATTACK PREVIEW // DAMAGE FORECAST", make_color_rgb(255, 180, 60), true, 0.04);

    var _friendly_stack = get_stack_at_tile(_cur_u.grid_c, _cur_u.grid_r, _cur_u.team);
    var _target_u = (target_unit_idx >= 0 && target_unit_idx < array_length(units) && !units[target_unit_idx].is_destroyed) ? units[target_unit_idx] : undefined;

    if (_target_u != undefined) {
        var _dist = calculate_distance(_cur_u.grid_c, _cur_u.grid_r, _target_u.grid_c, _target_u.grid_r);
        var _ovr_pv = variable_instance_exists(id, "weapon_override_mode") ? weapon_override_mode : "AUTO";
        var _tm_wpn_sel = select_smart_context_weapon(_cur_u, _target_u, _dist, _ovr_pv);
        if (is_undefined(_tm_wpn_sel) && is_array(_cur_u.weapons) && selected_weapon >= 0 && selected_weapon < array_length(_cur_u.weapons)) {
            _tm_wpn_sel = _cur_u.weapons[selected_weapon];
        }
        var _fp = get_stack_max_firepower(_friendly_stack, _target_u, _dist, _cur_u, _tm_wpn_sel);
        var _tw_pv = (variable_instance_exists(id, "twin_attack_armed") && twin_attack_armed) ? get_twin_attack_partner(_cur_u, _target_u) : { eligible: false, partner: undefined };
        var _hit_est = calculate_hit_chance(_cur_u, _target_u, _dist, _tm_wpn_sel);
        var _tm_salvo_lbl = "PARTICIPATING SALVO: [" + string(_fp.unit_count) + "/" + string(array_length(_friendly_stack)) + " UNITS FIRING]";
        var _tm_dmg_lbl = "ESTIMATED DAMAGE: " + string(_fp.min_dmg) + " - " + string(_fp.max_dmg) + " HP";
        var _wpn_lbl_fc = is_struct(_tm_wpn_sel) ? _tm_wpn_sel.short_name : "AUTO";
        if (_tw_pv.eligible && is_struct(_tm_wpn_sel)) {
            var _tw_fc = calc_forecast_preview(_cur_u, _target_u, _tm_wpn_sel, _dist, true, "COUNTER");
            _hit_est = _tw_fc.hit_pct;
            _tm_salvo_lbl = "TWIN COMBO: [" + string_upper(_cur_u.callsign) + " + " + string_upper(_tw_pv.partner.callsign) + "]";
            _tm_dmg_lbl = "TWIN EST. DAMAGE: " + string(max(15, floor(_tw_fc.dmg * 0.90))) + " - " + string(max(20, floor(_tw_fc.dmg * 1.15))) + " HP (1.65x + 35% PIERCE)";
        } else if (is_undefined(select_smart_context_weapon(_cur_u, _target_u, _dist, _ovr_pv)) && _fp.unit_count > 0) {
            var _fb_p0 = _fp.plan[0];
            _tm_wpn_sel = _fb_p0.weapon;
            _hit_est = calculate_hit_chance(_fb_p0.unit, _target_u, _dist, _tm_wpn_sel);
            _wpn_lbl_fc = _tm_wpn_sel.short_name + " (" + string_upper(_fb_p0.unit.callsign) + ")";
        }

        draw_set_color(make_color_rgb(255, 90, 80));
        draw_text(_fc_x + 12, _fc_y + 38, "TARGET: " + string_upper(_target_u.callsign));
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text(_fc_x + 12, _fc_y + 56, "DISTANCE: " + string(_dist) + " TILES | EVASION: " + string(_target_u.evasion) + "%");

        draw_set_color(make_color_rgb(255, 215, 60));
        draw_text_transformed(_fc_x + 12, _fc_y + 76, _tm_salvo_lbl, min(1.0, (_fc_w - 24) / max(1, string_width(_tm_salvo_lbl))), min(1.0, (_fc_w - 24) / max(1, string_width(_tm_salvo_lbl))), 0);
        draw_set_color(make_color_rgb(60, 240, 140));
        draw_text_transformed(_fc_x + 12, _fc_y + 94, _tm_dmg_lbl, min(1.0, (_fc_w - 24) / max(1, string_width(_tm_dmg_lbl))), min(1.0, (_fc_w - 24) / max(1, string_width(_tm_dmg_lbl))), 0);

        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text_transformed(_fc_x + 12, _fc_y + 114, _wpn_lbl_fc + " | HIT: " + string(_hit_est) + "% | [CLICK] FIRE | [1/2/3] MODE", 0.78, 0.78, 0);

        // Goal F: Vector, High Ground & Cover HUD (Auto-scaled to fit _fc_w)
        var _elev_delta = _cur_u.elev - _target_u.elev;
        var _inc_dir = iso_get_facing(_target_u.grid_c, _target_u.grid_r, _cur_u.grid_c, _cur_u.grid_r);
        var _is_rear = (_inc_dir == (_target_u.facing + 2) % 4);
        var _is_flank = (_inc_dir == (_target_u.facing + 1) % 4 || _inc_dir == (_target_u.facing + 3) % 4);
        var _tact_str = _is_rear ? "REAR AMBUSH (+40% DMG / +30% HIT)" : (_is_flank ? "FLANKING (+20% DMG / +15% HIT)" : "FRONTAL ATTACK");
        var _tact_col = _is_rear ? make_color_rgb(255, 90, 90) : (_is_flank ? make_color_rgb(255, 200, 60) : make_color_rgb(180, 200, 220));
        var _v_line = "ANGLE: " + _tact_str;
        var _v_sc = min(0.86, (_fc_w - 24) / max(1, string_width(_v_line)));
        draw_set_color(_tact_col);
        draw_text_transformed(_fc_x + 12, _fc_y + 134, _v_line, _v_sc, _v_sc, 0);

        var _elev_str = (_elev_delta > 0) ? ("HIGH GROUND (+" + string(15 * _elev_delta) + "% DMG / +" + string(10 * _elev_delta) + "% HIT)") : ((_elev_delta < 0) ? "LOW GROUND (-15% DMG / -15% HIT)" : "LEVEL GROUND (ELEV " + string(_cur_u.elev) + ")");
        var _elev_col = (_elev_delta > 0) ? make_color_rgb(100, 240, 255) : ((_elev_delta < 0) ? make_color_rgb(240, 140, 100) : make_color_rgb(160, 180, 200));
        var _e_line = "TERRAIN: " + _elev_str;
        var _e_sc = min(0.86, (_fc_w - 24) / max(1, string_width(_e_line)));
        draw_set_color(_elev_col);
        draw_text_transformed(_fc_x + 12, _fc_y + 152, _e_line, _e_sc, _e_sc, 0);

        var _cov_val = grid_cover[_target_u.grid_c][_target_u.grid_r];
        var _is_supp = variable_struct_exists(_target_u, "is_suppressed") && _target_u.is_suppressed;
        var _ew_t_stk = variable_struct_get(_target_u, "ew_lock_stacks") ?? 0;
        var _stat_str = "";
        if (_cov_val == 2) _stat_str += "[HEAVY BASTION: 40% COV] ";
        else if (_cov_val == 1) _stat_str += "[LIGHT RUBBLE: 25% COV] ";
        if (_is_supp) _stat_str += "[TARGET PINNED] ";
        if (_ew_t_stk > 0) _stat_str += "[EW LOCK x" + string(_ew_t_stk) + "] ";
        if (_stat_str != "") {
            var _d_line = "DEFENSE: " + _stat_str;
            var _d_sc = min(0.84, (_fc_w - 24) / max(1, string_width(_d_line)));
            draw_set_color(make_color_rgb(255, 220, 100));
            draw_text_transformed(_fc_x + 12, _fc_y + 172, _d_line, _d_sc, _d_sc, 0);
        }
    } else {
        draw_set_color(make_color_rgb(200, 210, 225));
        draw_text(_fc_x + 12, _fc_y + 44, "Hover cursor over an enemy tile to lock on.");
        draw_set_color(make_color_rgb(255, 215, 60));
        draw_text(_fc_x + 12, _fc_y + 68, "All units in battlegroup with range");
        draw_text(_fc_x + 12, _fc_y + 86, "will auto-fire maximum damage weapons!");
    }
}

// =========================================================================
// 3B. SRW WEAPON PICKER PANEL (When in WEAPON_PICKER)
// =========================================================================
if (state == COMBAT_STATE.WEAPON_PICKER && _cur_u != undefined) {
    var _wp_blocked = show_settings_modal || show_help_modal || deployment_deck_active || (instance_exists(obj_DebugManager) && obj_DebugManager.is_open);
    var _wp_x = 20;
    var _wp_y = _has_top_ribbon ? 132 : 108;
    var _wp_w = clamp(floor(stack_drawer_x - 36), 540, 720);
    var _wp_cnt = is_array(_cur_u.weapons) ? array_length(_cur_u.weapons) : 0;
    var _wp_row_h = 34;
    var _wp_h = 98 + max(1, _wp_cnt) * _wp_row_h;

    scr_draw_snes_panel(_wp_x, _wp_y, _wp_w, _wp_h, "WEAPON PICKER // " + string_upper(_cur_u.callsign), make_color_rgb(255, 200, 75), true, 0.05);

    var _col_idx = _wp_x + 12;
    var _col_p   = _wp_x + 36;
    var _col_nm  = _wp_x + 68;
    var _col_dmg = _wp_x + floor(_wp_w * 0.44);
    var _col_rng = _wp_x + floor(_wp_w * 0.54);
    var _col_res = _wp_x + floor(_wp_w * 0.64);
    var _col_wil = _wp_x + floor(_wp_w * 0.78);
    var _col_st  = _wp_x + floor(_wp_w * 0.86);

    draw_set_color(make_color_rgb(155, 195, 230));
    draw_text_transformed(_col_idx, _wp_y + 34, "#", 0.78, 0.78, 0);
    draw_text_transformed(_col_p,   _wp_y + 34, "[P]", 0.78, 0.78, 0);
    draw_text_transformed(_col_nm,  _wp_y + 34, "WEAPON NAME", 0.78, 0.78, 0);
    draw_text_transformed(_col_dmg, _wp_y + 34, "DMG", 0.78, 0.78, 0);
    draw_text_transformed(_col_rng, _wp_y + 34, "RNG", 0.78, 0.78, 0);
    draw_text_transformed(_col_res, _wp_y + 34, "EN / AMMO", 0.78, 0.78, 0);
    draw_text_transformed(_col_wil, _wp_y + 34, "WILL", 0.78, 0.78, 0);
    draw_text_transformed(_col_st,  _wp_y + 34, "STATUS", 0.78, 0.78, 0);

    draw_set_color(make_color_rgb(65, 95, 130));
    draw_line(_wp_x + 10, _wp_y + 52, _wp_x + _wp_w - 10, _wp_y + 52);

    var _wp_hov_any = -1;
    for (var _wi = 0; _wi < _wp_cnt; _wi++) {
        var _w = _cur_u.weapons[_wi];
        var _ry = _wp_y + 58 + _wi * _wp_row_h;
        var _rx = _wp_x + 10;
        var _rw = _wp_w - 20;
        var _rh = _wp_row_h - 4;
        var _wchk = can_unit_use_weapon(_cur_u, _w, -1, undefined, false);
        var _rhov = (!_wp_blocked && _mx >= _rx && _mx <= _rx + _rw && _my >= _ry && _my <= _ry + _rh);
        if (_rhov) _wp_hov_any = _wi;
        var _is_sel_w = (_wi == selected_weapon);

        draw_set_color(_wchk.ok ? ((_rhov || _is_sel_w) ? make_color_rgb(38, 56, 78) : make_color_rgb(16, 24, 34)) : make_color_rgb(28, 16, 20));
        draw_rectangle(_rx, _ry, _rx + _rw, _ry + _rh, false);
        draw_set_color(_wchk.ok ? ((_rhov || _is_sel_w) ? make_color_rgb(255, 210, 75) : make_color_rgb(60, 90, 120)) : make_color_rgb(150, 50, 55));
        draw_rectangle(_rx, _ry, _rx + _rw, _ry + _rh, true);

        draw_set_color(make_color_rgb(200, 220, 240));
        draw_text_transformed(_col_idx, _ry + 6, string(_wi + 1), 0.80, 0.80, 0);

        var _is_pm = (_w[$ "post_move"] ?? true);
        draw_set_color(_is_pm ? make_color_rgb(80, 245, 130) : make_color_rgb(95, 105, 120));
        draw_text_transformed(_col_p, _ry + 6, _is_pm ? "[P]" : "--", 0.78, 0.78, 0);

        var _wnm_str = string_upper(_w.name);
        var _wnm_max = max(90, _col_dmg - _col_nm - 8);
        var _wnm_sc = min(0.80, _wnm_max / max(1, string_width(_wnm_str)));
        draw_set_color(_wchk.ok ? c_white : make_color_rgb(160, 110, 115));
        draw_text_transformed(_col_nm, _ry + 6, _wnm_str, _wnm_sc, _wnm_sc, 0);

        draw_set_color(_wchk.ok ? make_color_rgb(255, 220, 100) : make_color_rgb(150, 110, 115));
        draw_text_transformed(_col_dmg, _ry + 6, string(_w.damage), 0.80, 0.80, 0);

        draw_set_color(_wchk.ok ? make_color_rgb(140, 220, 255) : make_color_rgb(140, 110, 115));
        draw_text_transformed(_col_rng, _ry + 6, string(_w.range_min) + "-" + string(_w.range_max), 0.80, 0.80, 0);

        var _res_str = ((_w[$ "max_ammo"] ?? 0) > 0) ? (string(_w[$ "ammo"] ?? 0) + "/" + string(_w.max_ammo) + " AM") : (string(_w[$ "en_cost"] ?? 0) + " EN");
        draw_set_color(_wchk.ok ? make_color_rgb(175, 235, 210) : make_color_rgb(220, 110, 110));
        draw_text_transformed(_col_res, _ry + 6, _res_str, 0.76, 0.76, 0);

        var _w_req_v = _w[$ "will_req"] ?? 0;
        draw_set_color((_w_req_v > 0 && (_cur_u[$ "will"] ?? 100) < _w_req_v) ? make_color_rgb(255, 95, 95) : make_color_rgb(200, 215, 235));
        draw_text_transformed(_col_wil, _ry + 6, (_w_req_v > 0) ? string(_w_req_v) : "---", 0.78, 0.78, 0);

        var _st_str = "READY";
        if (!_wchk.ok) {
            if ((_cur_u[$ "has_moved"] ?? false) && !(_w[$ "post_move"] ?? true)) _st_str = "NO [P]";
            else if ((_cur_u[$ "en"] ?? 0) < (_w[$ "en_cost"] ?? 0)) _st_str = "LOW EN";
            else if ((_w[$ "max_ammo"] ?? 0) > 0 && (_w[$ "ammo"] ?? 0) <= 0) _st_str = "NO AMMO";
            else if ((_cur_u[$ "will"] ?? 100) < _w_req_v) _st_str = "WILL < " + string(_w_req_v);
            else _st_str = _wchk.reason;
        }
        var _st_max = max(48, (_wp_x + _wp_w - 16) - _col_st);
        var _st_row_sc = min(0.76, _st_max / max(1, string_width(_st_str)));
        draw_set_color(_wchk.ok ? make_color_rgb(80, 245, 140) : make_color_rgb(255, 85, 85));
        draw_text_transformed(_col_st, _ry + 6, _st_str, _st_row_sc, _st_row_sc, 0);

        if (_rhov && _click && !_wp_blocked) {
            if (_wchk.ok) {
                selected_weapon = _wi;
                weapon_picker_hover = -1;
                state = COMBAT_STATE.TARGET_MODE;
                scr_audio_play_ui("confirm");
                add_log("[WEAPON SELECTED] " + _w.short_name + " locked - click a RED target hex!");
            } else {
                scr_audio_play_ui("cancel");
                add_log("[WEAPON LOCKED: " + _wchk.reason + "] " + _w.short_name + " unavailable!");
            }
        }
    }
    weapon_picker_hover = _wp_hov_any;

    var _wpc_w = 136;
    var _wpc_h = 26;
    var _wpc_x = _wp_x + _wp_w - _wpc_w - 12;
    var _wpc_y = _wp_y + _wp_h - 32;
    var _wpc_hov = (!_wp_blocked && _mx >= _wpc_x && _mx <= _wpc_x + _wpc_w && _my >= _wpc_y && _my <= _wpc_y + _wpc_h);
    if (_wpc_hov && _click && !_wp_blocked) {
        weapon_picker_hover = -1;
        state = COMBAT_STATE.PLAYER_PHASE;
        scr_audio_play_ui("cancel");
    }
    scr_draw_snes_button(_wpc_x, _wpc_y, _wpc_w, _wpc_h, "[ESC] CANCEL", _wpc_hov, false, make_color_rgb(210, 95, 95));
    var _wp_ft_txt = "CLICK / [1-4] LOCK WEAPON  |  [P] POST-MOVE";
    var _wp_ft_max = max(160, _wpc_x - (_wp_x + 12) - 10);
    var _wp_ft_sc = min(0.76, _wp_ft_max / max(1, string_width(_wp_ft_txt)));
    draw_set_color(make_color_rgb(155, 185, 215));
    draw_text_transformed(_wp_x + 12, _wpc_y + 5, _wp_ft_txt, _wp_ft_sc, _wp_ft_sc, 0);
}


// =========================================================================
// 4. RIGHT BATTLEGROUP STACK DRAWER (x: stack_drawer_x to _gw, y: 48 to 754)
// =========================================================================
var _dr_x = stack_drawer_x;
var _dr_y = 48;
var _dr_w = stack_drawer_w;
var _dr_h = _gh - _dr_y - 14;

// Left Edge Toggle Tab Button
var _tab_x = _dr_x - 24;
var _tab_y = 340;
var _tab_w = 24;
var _tab_h = 60;
var _tab_hov = (!_hud_modal_open && _mx >= _tab_x && _mx <= _tab_x + _tab_w && _my >= _tab_y && _my <= _tab_y + _tab_h);
if (_tab_hov && _hud_click) {
    stack_drawer_open = !stack_drawer_open;
    scr_audio_play_ui("click");
}
draw_set_color(make_color_rgb(18, 25, 36));
draw_rectangle(_tab_x, _tab_y, _tab_x + _tab_w, _tab_y + _tab_h, false);
draw_set_color(_tab_hov ? make_color_rgb(0, 220, 255) : make_color_rgb(70, 95, 125));
draw_rectangle(_tab_x, _tab_y, _tab_x + _tab_w, _tab_y + _tab_h, true);
draw_set_color(c_white);
draw_text(_tab_x + 8, _tab_y + 22, stack_drawer_open ? ">" : "<");

if (_dr_x < _gw - 30) {
    // Render Expanded 16-Bit Metallic Console Drawer
    scr_draw_snes_panel(_dr_x, _dr_y, _dr_w, _dr_h, "BATTLEGROUP STACK [6 SLOTS]", make_color_rgb(100, 220, 255), true, 0.04);

    var _tile_stack = (_cur_u != undefined) ? get_stack_at_tile(_cur_u.grid_c, _cur_u.grid_r, _cur_u.team) : [];
    var _stack_cnt = array_length(_tile_stack);

    // Sub-header controls (anchored below scr_draw_snes_panel title bar at _dr_y + 36)
    var _btn_reorg_w = floor((_dr_w - 30) * 0.48);
    var _btn_reorg_h = 24;
    var _btn_reorg_x = _dr_x + 12;
    var _btn_reorg_y = _dr_y + 36;
    var _rhov = (!_hud_modal_open && _mx >= _btn_reorg_x && _mx <= _btn_reorg_x + _btn_reorg_w && _my >= _btn_reorg_y && _my <= _btn_reorg_y + _btn_reorg_h);
    if (_rhov && _hud_click && _cur_u != undefined) {
        reorganize_stack(_cur_u.grid_c, _cur_u.grid_r, _cur_u.team);
    }
    scr_draw_snes_button(_btn_reorg_x, _btn_reorg_y, _btn_reorg_w, _btn_reorg_h, "[R] SWAP ROWS", _rhov, false, make_color_rgb(100, 220, 255));

    var _btn_split_w = floor((_dr_w - 30) * 0.52);
    var _btn_split_x = _btn_reorg_x + _btn_reorg_w + 6;
    var _shov = (!_hud_modal_open && _mx >= _btn_split_x && _mx <= _btn_split_x + _btn_split_w && _my >= _btn_reorg_y && _my <= _btn_reorg_y + _btn_reorg_h);
    if (_shov && _hud_click) {
        split_mode_active = !split_mode_active;
        scr_audio_play_ui("click");
    }
    scr_draw_snes_button(_btn_split_x, _btn_reorg_y, _btn_split_w, _btn_reorg_h, split_mode_active ? "[OK] SPLIT ON" : "[S] SPLIT", _shov, split_mode_active, split_mode_active ? make_color_rgb(0, 240, 140) : make_color_rgb(240, 190, 50));

    // Stack Count Summary Banner
    draw_set_color(make_color_rgb(160, 190, 220));
    var _occ_txt = "CELL OCCUPANCY: [" + string(_stack_cnt) + "/6 UNITS]";
    var _occ_sc = min(0.86, (_dr_w - 28) / max(1, string_width(_occ_txt)));
    draw_text_transformed(_dr_x + 14, _dr_y + 64, _occ_txt, _occ_sc, _occ_sc, 0);

    // Section 1: Vanguard (Frontline 1-3)
    draw_set_color(make_color_rgb(255, 215, 60));
    draw_text_transformed(_dr_x + 14, _dr_y + 82, "-- VANGUARD (FRONTLINE 1-3) --", 0.88, 0.88, 0);

    // Section 2: Support (Rearguard 4-6)
    draw_set_color(make_color_rgb(100, 220, 255));
    draw_text_transformed(_dr_x + 14, _dr_y + 372, "-- SUPPORT (REARGUARD 4-6) --", 0.88, 0.88, 0);

    // Render Compact Unit Cards (up to 6 units, zero title-bar overlap)
    for (var s = 0; s < 6; s++) {
        var _is_vanguard = (s < 3);
        var _card_y = _is_vanguard ? (_dr_y + 100 + s * 88) : (_dr_y + 390 + (s - 3) * 88);
        var _card_x = _dr_x + 12;
        var _card_w = _dr_w - 24;
        var _card_h = 84;

        if (s < _stack_cnt) {
            var _su = _tile_stack[s];
            var _is_sel = (_cur_u != undefined && _su == _cur_u);
            var _card_hov = (!_hud_modal_open && _mx >= _card_x && _mx <= _card_x + _card_w && _my >= _card_y && _my <= _card_y + _card_h);

            // Card Background
            draw_set_color(_is_sel ? make_color_rgb(24, 38, 56) : (_card_hov ? make_color_rgb(18, 28, 42) : make_color_rgb(14, 20, 30)));
            draw_rectangle(_card_x, _card_y, _card_x + _card_w, _card_y + _card_h, false);
            draw_set_color(_is_sel ? make_color_rgb(0, 240, 255) : make_color_rgb(45, 65, 90));
            draw_rectangle(_card_x, _card_y, _card_x + _card_w, _card_y + _card_h, true);

            // Unit Chassis Miniature / Icon
            var _spr_icon = get_unit_sprite(_su);
            if (is_numeric(_spr_icon) && _spr_icon != noone && sprite_exists(_spr_icon)) {
                draw_sprite_ext(_spr_icon, 0, _card_x + 28, _card_y + 70, 0.42, 0.42, 0, _su.image_blend, 1.0);
            }

            // Callsign & Pilot (auto-scaled to never collide with [DETACH] / [PEEL] button)
            var _card_txt_max_w = max(90, (_card_w - 64) - 76);
            var _card_cs = string_upper(_su.callsign);
            var _card_cs_sc = min(0.92, _card_txt_max_w / max(1, string_width(_card_cs)));
            draw_set_color(_is_sel ? make_color_rgb(0, 240, 255) : c_white);
            draw_text_transformed(_card_x + 64, _card_y + 6, _card_cs, _card_cs_sc, _card_cs_sc, 0);

            var _card_sub = _su.pilot_name + " (" + string_upper(_su.mech_type) + ")";
            var _card_sub_sc = min(0.80, _card_txt_max_w / max(1, string_width(_card_sub)));
            draw_set_color(make_color_rgb(150, 180, 210));
            draw_text_transformed(_card_x + 64, _card_y + 23, _card_sub, _card_sub_sc, _card_sub_sc, 0);

            // HP Bar (padded clear of [W:AUTO] button)
            var _hp_cur = _su.components.torso.cur;
            var _hp_max = _su.components.torso.max;
            var _hp_pct = clamp(_hp_cur / max(1, _hp_max), 0.0, 1.0);
            var _hp_col = (_hp_pct > 0.6) ? make_color_rgb(60, 240, 100) : ((_hp_pct > 0.25) ? make_color_rgb(240, 200, 50) : make_color_rgb(255, 60, 60));

            draw_set_color(make_color_rgb(120, 150, 180));
            draw_text_transformed(_card_x + 64, _card_y + 41, "HP:", 0.80, 0.80, 0);
            draw_set_color(make_color_rgb(16, 22, 32));
            draw_rectangle(_card_x + 88, _card_y + 43, _card_x + 168, _card_y + 51, false);
            draw_set_color(_hp_col);
            draw_rectangle(_card_x + 88, _card_y + 43, _card_x + 88 + floor(80 * _hp_pct), _card_y + 51, false);
            draw_set_color(make_color_rgb(45, 65, 90));
            draw_rectangle(_card_x + 88, _card_y + 43, _card_x + 168, _card_y + 51, true);
            draw_set_color(c_white);
            draw_text_transformed(_card_x + 172, _card_y + 41, string(_hp_cur) + "/" + string(_hp_max), 0.70, 0.70, 0);

            // SRW Move / Act & EN Readiness Readout
            var _su_mv_ok = (_su.current_ap > 0) && !(_su[$ "has_acted"] ?? false);
            var _su_ac_ok = !(_su[$ "has_acted"] ?? false);
            var _su_en_c = floor(_su[$ "en"] ?? 140);
            var _su_en_m = max(1, floor(_su[$ "max_en"] ?? 140));
            var _su_will = floor(_su[$ "will"] ?? 100);
            draw_set_color(_su_mv_ok ? make_color_rgb(80, 240, 140) : make_color_rgb(110, 125, 140));
            draw_text_transformed(_card_x + 64, _card_y + 60, _su_mv_ok ? "[MV]" : "[--]", 0.70, 0.70, 0);
            draw_set_color(_su_ac_ok ? make_color_rgb(90, 225, 255) : make_color_rgb(110, 125, 140));
            draw_text_transformed(_card_x + 98, _card_y + 60, _su_ac_ok ? "[ACT]" : "[DONE]", 0.70, 0.70, 0);
            draw_set_color(make_color_rgb(140, 215, 250));
            draw_text_transformed(_card_x + 144, _card_y + 60, "EN:" + string(_su_en_c) + "/" + string(_su_en_m) + " W:" + string(_su_will), 0.68, 0.68, 0);

            // Detach / Split Button
            if (split_mode_active) {
                var _is_sp = (variable_struct_exists(split_selected_units, _su.id) && split_selected_units[$ _su.id] == true);
                var _sp_btn_w = 64;
                var _sp_btn_x = _card_x + _card_w - _sp_btn_w - 6;
                var _sp_btn_y = _card_y + 8;
                var _sphov = (!_hud_modal_open && _mx >= _sp_btn_x && _mx <= _sp_btn_x + _sp_btn_w && _my >= _sp_btn_y && _my <= _sp_btn_y + 22);
                if (_sphov && _hud_click) {
                    if (_is_sp) variable_struct_remove(split_selected_units, _su.id);
                    else split_selected_units[$ _su.id] = true;
                    scr_audio_play_ui("click");
                }
                scr_draw_snes_button(_sp_btn_x, _sp_btn_y, _sp_btn_w, 22, _is_sp ? "[*] PEEL" : "[+] PEEL", _sphov, _is_sp, _is_sp ? make_color_rgb(0, 240, 140) : make_color_rgb(240, 190, 50));
            } else {
                var _det_btn_w = 64;
                var _det_btn_x = _card_x + _card_w - _det_btn_w - 6;
                var _det_btn_y = _card_y + 8;
                var _dethov = (!_hud_modal_open && _mx >= _det_btn_x && _mx <= _det_btn_x + _det_btn_w && _my >= _det_btn_y && _my <= _det_btn_y + 22);
                if (_dethov && _hud_click) {
                    // Solo detach: select this unit only and enter move mode
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u] == _su) {
                            select_unit(u);
                            split_mode_active = true;
                            split_selected_units = {};
                            split_selected_units[$ _su.id] = true;
                            recalculate_moves();
                            state = COMBAT_STATE.MOVE_MODE;
                            add_log("[DETACH] " + _su.callsign + " detached for solo orders.");
                            break;
                        }
                    }
                }
                scr_draw_snes_button(_det_btn_x, _det_btn_y, _det_btn_w, 22, "DETACH", _dethov, false, make_color_rgb(100, 220, 255));
            }

            // Manual Weapon Override Button
            var _wpn_btn_w = 64;
            var _wpn_btn_x = _card_x + _card_w - _wpn_btn_w - 6;
            var _wpn_btn_y = _card_y + 56;
            var _wpnhov = (!_hud_modal_open && _mx >= _wpn_btn_x && _mx <= _wpn_btn_x + _wpn_btn_w && _my >= _wpn_btn_y && _my <= _wpn_btn_y + 22);
            if (_wpnhov && _hud_click && array_length(_su.weapons) > 1) {
                if (!variable_struct_exists(_su, "manual_weapon_idx")) _su.manual_weapon_idx = 0;
                _su.manual_weapon_idx = (_su.manual_weapon_idx + 1) % array_length(_su.weapons);
                scr_audio_play_ui("tab");
                add_log("[WEAPON OVERRIDE] " + _su.callsign + " selected: " + _su.weapons[_su.manual_weapon_idx].short_name);
            }
            var _w_name = (variable_struct_exists(_su, "manual_weapon_idx") && _su.manual_weapon_idx >= 0 && _su.manual_weapon_idx < array_length(_su.weapons)) ? string_copy(_su.weapons[_su.manual_weapon_idx].short_name, 1, 6) : "AUTO";
            scr_draw_snes_button(_wpn_btn_x, _wpn_btn_y, _wpn_btn_w, 22, "W:" + _w_name, _wpnhov, variable_struct_exists(_su, "manual_weapon_idx"), make_color_rgb(255, 215, 60));

            // Click card to select unit
            if (_card_hov && _hud_click && !_is_sel && !split_mode_active) {
                for (var u = 0; u < array_length(units); u++) {
                    if (units[u] == _su) {
                        select_unit(u);
                        break;
                    }
                }
            }
        } else {
            // Empty formation slot
            draw_set_color(make_color_rgb(10, 14, 20));
            draw_rectangle(_card_x, _card_y, _card_x + _card_w, _card_y + _card_h, false);
            draw_set_color(make_color_rgb(26, 36, 48));
            draw_rectangle(_card_x, _card_y, _card_x + _card_w, _card_y + _card_h, true);
            draw_set_color(make_color_rgb(60, 80, 105));
            draw_text(_card_x + 90, _card_y + 34, "[EMPTY FORMATION SLOT " + string(s + 1) + "]");
        }
    }
}


// =========================================================================
// 5. BOTTOM COMMAND RIBBON (x: 20 to min(1026, stack_drawer_x - 16), y: 704 to 754)
// =========================================================================
var _act_x = 20;
var _act_h = 50;
var _act_y = _gh - _act_h - 10;
var _act_w = min(1016, stack_drawer_x - 32);

// Plain-English Context Help Strip (positioned cleanly above open drawers)
var _help_txt = "HOW TO PLAY: [M] Move  |  1-Click Enemy (Auto Melee/Ranged)  |  [1/2/3] Override  |  [Z] Undo  |  [SPACE] End Turn";
var _any_btn_hov = false;
var _ovr_hud = variable_instance_exists(id, "weapon_override_mode") ? weapon_override_mode : "AUTO";
if (state == COMBAT_STATE.MOVE_MODE) _help_txt = "MOVE MODE: Click any glowing BLUE hex to move (1 AP/hex). Press [Z] to Undo Move.";
else if (state == COMBAT_STATE.TARGET_MODE) _help_txt = "ATTACK MODE [" + _ovr_hud + "]: 1-Click RED enemy to fire! ([1] Ranged  [2] Melee  [3] Special)";
else if (state == COMBAT_STATE.EW_PING_MODE) _help_txt = "EW PING [10 EN]: Click a RED enemy for Sensor Lock (+15% Acc/+10% Crit) or an empty hex for ECM Chaff [2T]!";

scr_draw_snes_panel(_act_x, _act_y, _act_w, _act_h, "", -1, false, 0.04);

// Zero-Modal Smart-Context Command Ribbon + [1/2/3] Override Pills + [+ TACTICS]
var _ace_od_ready = (_cur_u != undefined && _cur_u.team == "ALLIED" && is_ace_overdrive_ready(_cur_u));
var _tact_has_active = (split_mode_active || auto_combat_enabled || (variable_instance_exists(id, "carrier_overwatch_turns") && carrier_overwatch_turns > 0) || (variable_instance_exists(id, "active_squad_formation") && active_squad_formation != "NONE") || _ace_od_ready);
var _tact_lbl = combat_tactics_open ? "[- TACTICS]" : (_tact_has_active ? "[+ TACTICS *]" : "[+ TACTICS]");
var _cmd_buttons = [
    { label: "[M] MOVE", mode: COMBAT_STATE.MOVE_MODE, col: make_color_rgb(80, 200, 255), tip: "MOVE [M]: Show blue hexes reachable with remaining AP (1 AP/hex, 2 AP rough).", w_weight: 0.90 },
    { label: "[1] RANGED", override_val: "RANGED", col: make_color_rgb(255, 165, 70), tip: "RANGED [1]: Override Smart-Context to fire Primary Ranged weapon (3 AP).", w_weight: 0.92 },
    { label: "[2] MELEE", override_val: "MELEE", col: make_color_rgb(255, 105, 85), tip: "MELEE [2]: Override Smart-Context to strike with Melee weapon (2 AP, Dist 1).", w_weight: 0.90 },
    { label: "[3] SPECIAL", override_val: "SPECIAL", col: make_color_rgb(255, 205, 75), tip: "SPECIAL [3]: Override Smart-Context to unleash EN/Will Finisher or Special weapon.", w_weight: 0.94 },
    { label: "[B] DEFEND", brace: true, col: make_color_rgb(80, 220, 160), tip: "DEFEND [B]: Brace for 0.50x incoming DMG, Shield Guard, and +20% max EN.", w_weight: 0.92 },
    { label: "[K] SPIRIT", pilot_skill: true, col: make_color_rgb(200, 140, 255), tip: "SPIRIT [K]: Open SRW Pilot Spirit Commands (Strike, Flash, Valor, Iron Wall, Trust, Accelerate).", w_weight: 0.92 },
    { label: _tact_lbl, tactics_toggle: true, col: _ace_od_ready ? make_color_rgb(255, 220, 75) : make_color_rgb(130, 175, 220), tip: "TACTICS: Open advanced squad orders (Split Stack, Reorder, Formation, EW Ping, CIWS, Orbital, Ace Overdrive).", w_weight: 1.00 },
    { label: "[SPC] END TURN", end_turn: true, col: make_color_rgb(255, 205, 70), tip: "END TURN [SPACE]: Finish your turn, trigger EN regen, and start Enemy Phase.", w_weight: 1.15 }
];

var _num_btns = array_length(_cmd_buttons);
var _btn_gap = 6;
var _avail_btn_w = _act_w - 20 - (_num_btns - 1) * _btn_gap;
var _sum_w = 0;
for (var bw = 0; bw < _num_btns; bw++) _sum_w += _cmd_buttons[bw].w_weight;
var _cb_h = 34;
var _cur_bx = _act_x + 10;

for (var b = 0; b < _num_btns; b++) {
    var _cmd = _cmd_buttons[b];
    var _cb_w = (b == _num_btns - 1) ? ((_act_x + _act_w - 10) - _cur_bx) : floor(_avail_btn_w * (_cmd.w_weight / _sum_w));
    var _bx = _cur_bx;
    var _by = _act_y + 8;
    _cur_bx += _cb_w + _btn_gap;
    var _bhov = (!_hud_modal_open && _mx >= _bx && _mx <= _bx + _cb_w && _my >= _by && _my <= _by + _cb_h);
    if (_bhov && variable_struct_exists(_cmd, "tip")) {
        _help_txt = _cmd.tip;
        _any_btn_hov = true;
    }

    if (_bhov && _hud_click) {
        if (variable_struct_exists(_cmd, "tactics_toggle")) {
            combat_tactics_open = !combat_tactics_open;
            if (combat_tactics_open) spirit_tray_open = false;
            scr_audio_play_ui("tab");
        } else if (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) {
            if (variable_struct_exists(_cmd, "override_val")) {
                if (weapon_override_mode == _cmd.override_val && state == COMBAT_STATE.TARGET_MODE) {
                    weapon_override_mode = "AUTO";
                } else {
                    weapon_override_mode = _cmd.override_val;
                    state = COMBAT_STATE.TARGET_MODE;
                }
                if (_cur_u != undefined) {
                    for (var _owi = 0; _owi < array_length(_cur_u.weapons); _owi++) {
                        var _owp = _cur_u.weapons[_owi];
                        if ((weapon_override_mode == "RANGED" && !is_weapon_melee_class(_owp) && !is_weapon_special_class(_owp))
                            || (weapon_override_mode == "MELEE" && is_weapon_melee_class(_owp))
                            || (weapon_override_mode == "SPECIAL" && is_weapon_special_class(_owp))) {
                            selected_weapon = _owi;
                            break;
                        }
                    }
                }
                scr_audio_play_ui("tab");
            } else if (variable_struct_exists(_cmd, "mode")) {
                if (_cmd.mode == COMBAT_STATE.MOVE_MODE) {
                    if (_cur_u != undefined && _cur_u.current_ap > 0 && !(_cur_u[$ "braced"] ?? false)) {
                        recalculate_moves();
                        state = COMBAT_STATE.MOVE_MODE;
                        scr_audio_play_ui("click");
                    } else {
                        scr_audio_play_ui("cancel");
                        add_log("[MOVE EXPENDED] No AP remaining or unit is braced this turn!");
                    }
                } else {
                    state = _cmd.mode;
                    scr_audio_play_ui("click");
                }
            } else if (variable_struct_exists(_cmd, "brace")) {
                if (_cur_u != undefined && !(_cur_u[$ "braced"] ?? false) && !(_cur_u[$ "has_acted"] ?? false)) {
                    _cur_u.braced = true;
                    _cur_u.has_acted = true;
                    _cur_u.current_ap = 0;
                    var _m_en_def = _cur_u[$ "max_en"] ?? 140;
                    var _en_gain_def = max(10, floor(_m_en_def * 0.20));
                    _cur_u.en = min(_m_en_def, (_cur_u[$ "en"] ?? _m_en_def) + _en_gain_def);
                    recalculate_moves();
                    state = COMBAT_STATE.PLAYER_PHASE;
                    scr_audio_play_ui("confirm");
                    add_log("[DEFEND] " + _cur_u.callsign + " braced! 0.50x DMG, Shield Guard, +" + string(_en_gain_def) + " EN!");
                } else {
                    scr_audio_play_ui("cancel");
                    add_log("[DEFEND] Unit has already expended its turn!");
                }
            } else if (variable_struct_exists(_cmd, "pilot_skill")) {
                spirit_tray_open = !spirit_tray_open;
                if (spirit_tray_open) combat_tactics_open = false;
                scr_audio_play_ui("tab");
            } else if (variable_struct_exists(_cmd, "end_turn")) {
                begin_turn_execution();
            }
        }
    }

    var _is_cmd_act = false;
    if (variable_struct_exists(_cmd, "mode") && state == _cmd.mode) _is_cmd_act = true;
    if (variable_struct_exists(_cmd, "override_val") && _ovr_hud == _cmd.override_val && state == COMBAT_STATE.TARGET_MODE) _is_cmd_act = true;
    if (variable_struct_exists(_cmd, "tactics_toggle") && combat_tactics_open) _is_cmd_act = true;
    if (variable_struct_exists(_cmd, "pilot_skill") && spirit_tray_open) _is_cmd_act = true;

    scr_draw_snes_button(_bx, _by, _cb_w, _cb_h, _cmd.label, _bhov, _is_cmd_act, _is_cmd_act ? make_color_rgb(0, 240, 140) : _cmd.col);
    if (variable_struct_exists(_cmd, "tactics_toggle") && _ace_od_ready && !combat_tactics_open) {
        draw_set_color(make_color_rgb(255, 220, 75));
        draw_rectangle(_bx, _by, _bx + _cb_w, _by + _cb_h, true);
    }
}

// Collapsible SRW Spirit Command Tray (6 Spirit Commands + Pilot Skill toggled by [K] SPIRIT)
if (spirit_tray_open && _cur_u != undefined) {
    var _st_y = _act_y - 68;
    var _st_h = 40;
    var _st_w = min(980, _act_w);
    var _st_x = _act_x;
    scr_draw_snes_panel(_st_x, _st_y, _st_w, _st_h, "", make_color_rgb(200, 140, 255), false, 0.04);

    var _sp_avail = variable_struct_get(_cur_u, "sp_cur") ?? 55;
    var _sig_used = (_cur_u[$ "skill_used"] ?? false);
    var _sig_name = get_unit_pilot_skill_name(_cur_u);
    var _sp_cmds = [
        { id: "STRIKE",     label: "[1] STRIKE (15)",    cost: 15, active: ((_cur_u[$ "spirit_strike"] ?? false) || (_cur_u[$ "spirit_bullseye"] ?? false)), tip: "STRIKE (15 SP): Guaranteed 100% HIT on next attack." },
        { id: "FLASH",      label: "[2] FLASH (15)",     cost: 15, active: ((_cur_u[$ "spirit_flash"] ?? false) || (_cur_u[$ "spirit_mirage"] ?? false)),   tip: "FLASH (15 SP): Auto-dodge next incoming enemy attack." },
        { id: "VALOR",      label: "[3] VALOR (30)",     cost: 30, active: (_cur_u[$ "spirit_valor"] ?? false),                                              tip: "VALOR (30 SP): Next strike deals 2.0x DAMAGE!" },
        { id: "IRON_WALL",  label: "[4] IRON WALL (20)", cost: 20, active: (_cur_u[$ "spirit_iron_wall"] ?? false),                                          tip: "IRON WALL (20 SP): Incoming damage halved (0.5x) this enemy turn." },
        { id: "TRUST",      label: "[5] TRUST (20)",     cost: 20, active: false,                                                                            tip: "Restore +40% Hull HP (min 150) to wounded ally." },
        { id: "ACCELERATE", label: "[6] ACCEL (10)",     cost: 10, active: (_cur_u[$ "spirit_accelerate"] ?? false),                                         tip: "ACCELERATE (10 SP): +3 Move Range until next move." },
        { id: "SIG_SKILL",  label: _sig_used ? "[7] USED" : "[7] " + _sig_name, cost: 0, active: _sig_used,                                                  tip: _sig_name + " (Free, 1/battle): Pilot signature tactical skill." }
    ];
    var _sn = array_length(_sp_cmds);
    var _sb_w = floor((_st_w - 20 - (_sn - 1) * 5) / _sn);
    for (var sb = 0; sb < _sn; sb++) {
        var _scmd = _sp_cmds[sb];
        var _sbx = _st_x + 10 + sb * (_sb_w + 5);
        var _sby = _st_y + 6;
        var _shov = (!_hud_modal_open && _mx >= _sbx && _mx <= _sbx + _sb_w && _my >= _sby && _my <= _sby + 28);
        if (_shov) {
            _help_txt = _scmd.tip;
            _any_btn_hov = true;
        }
        if (_shov && _hud_click) {
            if (_scmd.id == "SIG_SKILL") {
                if (trigger_unit_pilot_skill(_cur_u)) spirit_tray_open = false;
            } else {
                cast_spirit_command(_cur_u, _scmd.id);
            }
        }
        var _eff_sp_c = (_scmd.id == "SIG_SKILL") ? 0 : max(5, _scmd.cost - (_cur_u[$ "spirit_discount"] ?? 0));
        var _can_sp = (_scmd.id == "SIG_SKILL") ? (!_sig_used) : ((_sp_avail >= _eff_sp_c) && !_scmd.active);
        var _scol = (_scmd.id == "SIG_SKILL") ? (_can_sp ? make_color_rgb(90, 235, 210) : make_color_rgb(100, 110, 125)) : (_scmd.active ? make_color_rgb(255, 220, 75) : (_can_sp ? make_color_rgb(200, 150, 255) : make_color_rgb(100, 110, 125)));
        scr_draw_snes_button(_sbx, _sby, _sb_w, 28, _scmd.label, _shov, _scmd.active, _scol);
    }
}

// Collapsible Advanced Tactics Tray (y: 636..676)
if (combat_tactics_open) {
    var _tt_y = _act_y - 68;
    var _tt_h = 40;
    var _tt_w = min(1016, _act_w);
    var _tt_x = _act_x + _act_w - _tt_w;
    scr_draw_snes_panel(_tt_x, _tt_y, _tt_w, _tt_h, "", make_color_rgb(90, 150, 210), false, 0.04);

    var _orb_lbl = !orbital_support_in_range ? "[O] ORBIT (FAR)" : ("[O] ORBITAL (" + string(orbital_charges_left) + ")");
    var _ciws_def_t = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.flagship, "upgrades") && variable_struct_exists(obj_GameManager.flagship.upgrades, "defense_tier")) ? obj_GameManager.flagship.upgrades.defense_tier : 1;
    var _ciws_ok = (orbital_support_in_range && orbital_charges_left > 0 && carrier_overwatch_turns == 0 && _ciws_def_t >= 2);
    var _ciws_lbl = (carrier_overwatch_turns > 0) ? ("[CIWS: " + string(carrier_overwatch_turns) + "T]") : ((_ciws_def_t < 2) ? "[CIWS T2 REQ]" : "[OVERWATCH CIWS]");
    var _form_lbl = "FORM: " + ((active_squad_formation == "SPEARHEAD_WEDGE") ? "WEDGE" : ((active_squad_formation == "AEGIS_PHALANX") ? "PHALANX" : ((active_squad_formation == "SKIRMISH_ECW") ? "ECW" : "STD")));
    var _ew_btn_ok = (_cur_u != undefined && unit_has_ew_ping(_cur_u) && !(_cur_u[$ "has_acted"] ?? false) && (_cur_u[$ "en"] ?? 0) >= 10);
    var _ace_od_ok = (_cur_u != undefined && _cur_u.team == "ALLIED" && is_ace_overdrive_ready(_cur_u));
    var _ace_od_lbl = _ace_od_ok ? "[ACE OVERDRIVE]" : ((_cur_u != undefined && (_cur_u[$ "ace_skill_used"] ?? false)) ? "[ACE OD: USED]" : "[ACE OVERDRIVE]");
    var _ace_od_tip = "ACE OVERDRIVE: Activate Personal Ace Skill (Requires Ace Pilot at Will >= 120 or HP <= 40%, 1/Battle).";
    if (_cur_u != undefined && (_cur_u[$ "ace_character_id"] ?? "") != "") {
        var _od_sk = scr_ace_get_active_skill(_cur_u.ace_character_id);
        if (is_struct(_od_sk)) {
            _ace_od_tip = "ACE OVERDRIVE: " + string_upper(_od_sk.name) + " (Trigger: " + string(_od_sk.trigger) + ", 1/Battle).";
        }
    }
    var _adv_cmds = [
        { label: "[S] SPLIT", split_toggle: true, tip: "SPLIT [S]: Peel individual mechs out of a stacked hex." },
        { label: "[R] REORDER", reorg_action: true, tip: "REORDER [R]: Swap front-row Vanguard (1-3) and back-row Support (4-6)." },
        { label: _form_lbl, form_cycle: true, tip: "FORMATION: Cycle Standard -> Wedge (+DMG/+Crit) -> Phalanx (+Armor) -> ECW (+Eva/+EW)." },
        { label: _ew_btn_ok ? "[E] EW PING" : "[E] EW (REQ)", ew_ping_btn: true, tip: "EW PING [E] (10 EN, Recon/EW): Lock-On enemy (+15% Acc/+10% Crit) or deploy 2T ECM Chaff (-20% Hit)." },
        { label: _ciws_lbl, ciws_btn: true, tip: "OVERWATCH CIWS (1 Charge, Def Tier 2+): 2T Missile Defense (-45% Missile DMG, -20% Drop-Pod HP)." },
        { label: _orb_lbl, orbital_strike: true, tip: "ORBITAL [O]: Fire Hephaestus 600mm Mass-Driver at targeted enemy (Ship <=1 hop on War Map)." },
        { label: _ace_od_lbl, ace_overdrive: true, tip: _ace_od_tip },
        { label: auto_combat_enabled ? "[U] AUTO: ON" : "[U] AUTO-BATTLE", auto_sim: true, tip: "AUTO-BATTLE [U]: Let the AI control your squad automatically." }
    ];
    var _an = array_length(_adv_cmds);
    var _ab_w = floor((_tt_w - 20 - (_an - 1) * 6) / _an);
    for (var ab = 0; ab < _an; ab++) {
        var _ac = _adv_cmds[ab];
        var _abx = _tt_x + 10 + ab * (_ab_w + 6);
        var _aby = _tt_y + 6;
        var _ahov = (!_hud_modal_open && _mx >= _abx && _mx <= _abx + _ab_w && _my >= _aby && _my <= _aby + 28);
        if (_ahov) {
            _help_txt = _ac.tip;
            _any_btn_hov = true;
        }
        if (_ahov && _hud_click) {
            if (variable_struct_exists(_ac, "split_toggle")) {
                split_mode_active = !split_mode_active;
                scr_audio_play_ui("click");
                add_log("[SPLIT SQUAD] " + (split_mode_active ? "Select units in drawer to peel off." : "Disengaged."));
            } else if (variable_struct_exists(_ac, "reorg_action") && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
                if (_cur_u != undefined) reorganize_stack(_cur_u.grid_c, _cur_u.grid_r, _cur_u.team);
            } else if (variable_struct_exists(_ac, "form_cycle") && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
                cycle_squad_formation(_cur_u);
            } else if (variable_struct_exists(_ac, "ew_ping_btn") && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
                if (_ew_btn_ok) {
                    state = COMBAT_STATE.EW_PING_MODE;
                    combat_tactics_open = false;
                    scr_audio_play_ui("click");
                } else {
                    scr_audio_play_ui("cancel");
                    add_log("[EW PING] Requires Recon/EW unit with >= 10 EN & Ready Act!");
                }
            } else if (variable_struct_exists(_ac, "ciws_btn") && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
                activate_carrier_overwatch();
            } else if (variable_struct_exists(_ac, "orbital_strike") && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
                if (target_unit_idx >= 0 && target_unit_idx < array_length(units) && !units[target_unit_idx].is_destroyed) {
                    call_flagship_orbital_strike(units[target_unit_idx].grid_c, units[target_unit_idx].grid_r);
                } else {
                    scr_audio_play_ui("cancel");
                    add_log("[ORBITAL] Hover or target an enemy first before calling an Orbital Strike!");
                }
            } else if (variable_struct_exists(_ac, "ace_overdrive")) {
                if ((state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) && _cur_u != undefined && _cur_u.team == "ALLIED" && is_ace_overdrive_ready(_cur_u)) {
                    trigger_ace_active_skill(_cur_u);
                    combat_tactics_open = false;
                } else {
                    scr_audio_play_ui("cancel");
                    add_log("[ACE OVERDRIVE] Requires an Allied Ace at Will >= 120 or Hull <= 40% (1/Battle) during your turn!");
                }
            } else if (variable_struct_exists(_ac, "auto_sim")) {
                auto_combat_enabled = !auto_combat_enabled;
                if (auto_combat_enabled) {
                    auto_sim_step_count = 0;
                    state = COMBAT_STATE.AUTO_SIM;
                } else if (state == COMBAT_STATE.AUTO_SIM) state = COMBAT_STATE.PLAYER_PHASE;
                add_log("[AUTO-COMBAT] " + (auto_combat_enabled ? "Autonomous Simulation Engaged!" : "Disengaged."));
            }
        }
        var _a_act = (variable_struct_exists(_ac, "split_toggle") && split_mode_active)
            || (variable_struct_exists(_ac, "auto_sim") && auto_combat_enabled)
            || (variable_struct_exists(_ac, "ciws_btn") && carrier_overwatch_turns > 0)
            || (variable_struct_exists(_ac, "form_cycle") && active_squad_formation != "NONE")
            || (variable_struct_exists(_ac, "ew_ping_btn") && state == COMBAT_STATE.EW_PING_MODE)
            || (variable_struct_exists(_ac, "ace_overdrive") && _ace_od_ok);
        var _a_col = _a_act ? make_color_rgb(255, 220, 75) : (((variable_struct_exists(_ac, "ciws_btn") && !_ciws_ok) || (variable_struct_exists(_ac, "ew_ping_btn") && !_ew_btn_ok) || (variable_struct_exists(_ac, "ace_overdrive") && !_ace_od_ok)) ? make_color_rgb(100, 115, 130) : make_color_rgb(110, 195, 240));
        scr_draw_snes_button(_abx, _aby, _ab_w, 28, _ac.label, _ahov, _a_act, _a_col);
        if (variable_struct_exists(_ac, "ace_overdrive") && _ace_od_ok) {
            draw_set_color(make_color_rgb(255, 220, 75));
            draw_rectangle(_abx, _aby, _abx + _ab_w, _aby + 28, true);
        }
    }
}
var _drawer_open = (combat_tactics_open || (spirit_tray_open && _cur_u != undefined));
var _help_y = _drawer_open ? (_act_y - 92) : (_act_y - 24);
twin_ui_hovered = false;
if (_cur_u != undefined && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
    var _twin_hud = get_twin_attack_partner(_cur_u);
    var _has_twin_btn = (_twin_hud.eligible && !is_undefined(_twin_hud.partner));
    var _tw_btn_y = _help_y - 34;
    var _tw_btn_h = 28;
    var _tw_btn_w = _has_twin_btn ? min(460, _act_w) : 0;
    if (_has_twin_btn) {
        var _tw_sp_hud = _twin_hud.sp_cost;
        var _tw_btn_x = _act_x;
        var _tw_hov = (!_hud_modal_open && _mx >= _tw_btn_x && _mx <= _tw_btn_x + _tw_btn_w && _my >= _tw_btn_y && _my <= _tw_btn_y + _tw_btn_h);
        if (_tw_hov) {
            twin_ui_hovered = true;
            _help_txt = "TWIN ATTACK [T] (-" + string(_tw_sp_hud) + " SP): Synchronized 1.65x combined strike w/ " + _twin_hud.partner.callsign + " (Ignores 35% Armor)!";
            _any_btn_hov = true;
        }
        if (_tw_hov && _hud_click) {
            twin_attack_armed = !twin_attack_armed;
            if (twin_attack_armed) {
                if (is_array(_cur_u.weapons) && array_length(_cur_u.weapons) > 0) {
                    var _tw_cur_wb = (selected_weapon >= 0 && selected_weapon < array_length(_cur_u.weapons)) ? _cur_u.weapons[selected_weapon] : undefined;
                    if (is_undefined(_tw_cur_wb) || !can_unit_use_weapon(_cur_u, _tw_cur_wb, -1, undefined, false).ok) {
                        var _best_bw = -1;
                        var _best_bd = -1;
                        for (var _bwi = 0; _bwi < array_length(_cur_u.weapons); _bwi++) {
                            var _cbw = _cur_u.weapons[_bwi];
                            if (is_struct(_cbw) && can_unit_use_weapon(_cur_u, _cbw, -1, undefined, false).ok && _cbw.damage > _best_bd) {
                                _best_bd = _cbw.damage;
                                _best_bw = _bwi;
                            }
                        }
                        if (_best_bw != -1) selected_weapon = _best_bw;
                    }
                }
                state = COMBAT_STATE.TARGET_MODE;
                scr_audio_play_ui("confirm");
                add_log("[TWIN ATTACK ARMED] Synced w/ " + _twin_hud.partner.callsign + " (-" + string(_tw_sp_hud) + " SP) - click an enemy in range!");
            } else {
                scr_audio_play_ui("cancel");
                add_log("[TWIN ATTACK] Disarmed.");
            }
        }
        var _tw_lbl = "[T] TWIN ATTACK (-" + string(_tw_sp_hud) + " SP) // " + _twin_hud.partner.callsign + (twin_attack_armed ? " [ARMED]" : "");
        scr_draw_snes_button(_tw_btn_x, _tw_btn_y, _tw_btn_w, _tw_btn_h, _tw_lbl, _tw_hov || twin_attack_armed, twin_attack_armed, twin_attack_armed ? make_color_rgb(255, 225, 80) : make_color_rgb(90, 235, 255));
    }
    if (_cur_u.team == "ALLIED" && is_ace_overdrive_ready(_cur_u)) {
        var _od_btn_x = _has_twin_btn ? (_act_x + _tw_btn_w + 8) : _act_x;
        var _od_btn_w = min(250, (_act_x + _act_w) - _od_btn_x);
        if (_od_btn_w >= 120) {
            var _od_hov = (!_hud_modal_open && _mx >= _od_btn_x && _mx <= _od_btn_x + _od_btn_w && _my >= _tw_btn_y && _my <= _tw_btn_y + _tw_btn_h);
            if (_od_hov) {
                twin_ui_hovered = true;
                _help_txt = "ACE OVERDRIVE [G]: Trigger pilot's unique 1/Battle Ace Overdrive skill now!";
                _any_btn_hov = true;
            }
            if (_od_hov && _hud_click) {
                trigger_ace_active_skill(_cur_u);
                combat_tactics_open = false;
                spirit_tray_open = false;
            }
            scr_draw_snes_button(_od_btn_x, _tw_btn_y, _od_btn_w, _tw_btn_h, "[G] ACE OVERDRIVE!", _od_hov, true, make_color_rgb(255, 220, 75));
        }
    }
}
draw_set_color(make_color_rgb(12, 18, 28));
draw_rectangle(_act_x, _help_y, _act_x + _act_w, _help_y + 20, false);
draw_set_color(_any_btn_hov ? make_color_rgb(90, 210, 255) : make_color_rgb(35, 70, 105));
draw_rectangle(_act_x, _help_y, _act_x + _act_w, _help_y + 20, true);
draw_set_color(_any_btn_hov ? make_color_rgb(255, 230, 120) : make_color_rgb(175, 225, 255));
var _hlp_sc = min(0.78, (_act_w - 16) / max(1, string_width(_help_txt)));
draw_text_transformed(_act_x + 8, _help_y + 4, _help_txt, _hlp_sc, _hlp_sc, 0);

// =========================================================================
// 6. FLOATING COMBAT TEXT LAYER (GUI SPACE)
// =========================================================================
for (var i = 0; i < array_length(floating_texts); i++) {
    var _ft = floating_texts[i];
    draw_set_alpha(_ft.alpha);
    draw_set_color(c_black);
    draw_text(_ft.x - string_width(_ft.text) * 0.5 + 1, _ft.y + 1, _ft.text);
    draw_set_color(_ft.color);
    draw_text(_ft.x - string_width(_ft.text) * 0.5, _ft.y, _ft.text);
    draw_set_alpha(1.0);
}

if (variable_instance_exists(id, "siege_retreat_toast_timer") && siege_retreat_toast_timer > 0) {
    var _st_x = clamp(floor(_gw * 0.5) - 240, 472, max(472, stack_drawer_x - 496));
    var _st_y = (variable_instance_exists(id, "srw_cutin") && srw_cutin.active) ? 282 : (_has_top_ribbon ? 134 : 112);
    draw_set_alpha(min(1.0, siege_retreat_toast_timer / 20.0));
    draw_set_color(make_color_rgb(70, 14, 18));
    draw_rectangle(_st_x, _st_y, _st_x + 480, _st_y + 32, false);
    draw_set_color(make_color_rgb(255, 90, 90));
    draw_rectangle(_st_x, _st_y, _st_x + 480, _st_y + 32, true);
    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(255, 225, 160));
    draw_text(_st_x + 240, _st_y + 8, "CANNOT RETREAT - DEFEND THE HEPHAESTUS HULL!");
    draw_set_halign(fa_left);
    draw_set_alpha(1.0);
}

// =========================================================================
// 7. AFTER-ACTION REPORT (AAR) MODAL (VICTORY OR DEFEAT)
// =========================================================================
if (state == COMBAT_STATE.VICTORY_AAR || state == COMBAT_STATE.DEFEAT_AAR) {
    var _is_win = (state == COMBAT_STATE.VICTORY_AAR);
    var _aar_blocked = show_settings_modal || (instance_exists(obj_DebugManager) && obj_DebugManager.is_open);
    var _aar_click = _click && !_aar_blocked;
    var _is_prologue_aar = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && variable_struct_exists(obj_GameManager.active_combat_context, "is_prologue") && obj_GameManager.active_combat_context.is_prologue);
    var _is_trial_aar = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && (obj_GameManager.active_combat_context[$ "is_proving_trial"] ?? false));
    var _is_siege_aar = is_flagship_siege_battle || (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && (obj_GameManager.active_combat_context[$ "is_flagship_siege"] ?? false));
    var _has_pows = (_is_win && variable_instance_exists(id, "captured_pows") && array_length(captured_pows) > 0);
    var _aar_banter = "";
    if (!(_is_win && _is_trial_aar)) {
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "last_rival_aar_note") && obj_GameManager.last_rival_aar_note != "") {
            _aar_banter = obj_GameManager.last_rival_aar_note;
        } else {
            for (var abi = 0; abi < array_length(units); abi++) {
                var _abu = units[abi];
                if (_abu.team == "ALLIED" && !_abu.is_destroyed) {
                    var _apnm = variable_struct_get(_abu, "pilot_name") ?? _abu.callsign;
                    if (variable_struct_get(_abu, "is_former_rival") ?? false) {
                        _aar_banter = _apnm + ": \"My old faction fights predictably. Keep the ammo flowing.\"";
                        break;
                    } else if (variable_struct_get(_abu, "is_custom_ace") ?? false) {
                        _aar_banter = _apnm + ": \"" + _abu.callsign + " answered every stick input like a second skin.\"";
                        break;
                    } else if (variable_struct_get(_abu, "is_pilot_ace") ?? false) {
                        _aar_banter = _apnm + ": \"Clean sector sweep. Returning to Hephaestus gantry.\"";
                        break;
                    }
                }
            }
        }
    }

    var _mw_w = 680;
    var _aar_lw = _mw_w - 56;
    var _sb_y_off = _has_pows ? 268 : 248;
    var _sb_l1 = "* SIEGE BONUS: +250,000 Cr, +2x Os, +2x He-3, +3x Tritium, +8x Tungsten";
    var _sb_l2 = "* ENEMY OFFENSIVE BROKEN: Attacker locked out of offensive ops for 20 turns!";
    var _sb_h1 = (_is_win && _is_siege_aar) ? max(18, string_height_ext(_sb_l1, 18, _aar_lw)) : 0;
    var _sb_h2 = (_is_win && _is_siege_aar) ? max(18, string_height_ext(_sb_l2, 18, _aar_lw)) : 0;
    var _banter_y_off = (_is_win && _is_siege_aar) ? (_sb_y_off + _sb_h1 + _sb_h2 + 12) : 285;
    var _banter_txt = (_aar_banter != "") ? ("ACE COMM // " + _aar_banter) : "";
    var _banter_h = (_banter_txt != "") ? max(20, string_height_ext(_banter_txt, 18, _mw_w - 60)) : 0;
    var _btn_y_off = (_banter_txt != "") ? max(360, _banter_y_off + _banter_h + 14) : max(360, _banter_y_off + 14);
    var _mw_h = (_is_win && _is_trial_aar) ? 440 : max(440, _btn_y_off + 44 + 24);
    var _mw_x = floor((_gw - _mw_w) * 0.5);
    var _mw_y = floor((_gh - _mw_h) * 0.5);

    draw_set_alpha(0.85);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    draw_set_color(make_color_rgb(12, 18, 26));
    draw_rectangle(_mw_x, _mw_y, _mw_x + _mw_w, _mw_y + _mw_h, false);
    draw_set_color(_is_win ? c_lime : c_red);
    draw_rectangle(_mw_x, _mw_y, _mw_x + _mw_w, _mw_y + _mw_h, true);
    var _aar_pmc_col = (is_struct(_pmc_prof) && variable_struct_exists(_pmc_prof, "banner_color")) ? _pmc_prof.banner_color : _pmc_banner_col;
    draw_set_color(_aar_pmc_col);
    draw_rectangle(_mw_x, _mw_y, _mw_x + 6, _mw_y + _mw_h, false);

    var _aar_pmc_w = min(176, 22 + floor(string_width(_pmc_pill_txt) * 0.76) + 14);
    var _aar_pmc_x = _mw_x + _mw_w - _aar_pmc_w - 28;
    var _aar_pmc_y = _mw_y + 22;
    draw_set_color(make_color_rgb(12, 18, 28));
    draw_rectangle(_aar_pmc_x, _aar_pmc_y, _aar_pmc_x + _aar_pmc_w, _aar_pmc_y + 22, false);
    draw_set_color(_aar_pmc_col);
    draw_rectangle(_aar_pmc_x, _aar_pmc_y, _aar_pmc_x + _aar_pmc_w, _aar_pmc_y + 22, true);
    scr_draw_pmc_emblem(_aar_pmc_x + 4, _aar_pmc_y + 3, 16, _aar_pmc_col, _pmc_callsign);
    var _aar_pmc_sc = min(0.76, (_aar_pmc_w - 28) / max(1, string_width(_pmc_pill_txt)));
    draw_set_color(_aar_pmc_col);
    draw_text_transformed(_aar_pmc_x + 24, _aar_pmc_y + 4, _pmc_pill_txt, _aar_pmc_sc, _aar_pmc_sc, 0);

    draw_set_color(_is_win ? make_color_rgb(80, 255, 120) : make_color_rgb(255, 80, 80));
    var _aar_hdr = _is_trial_aar
        ? (_is_win ? "== MILITARY ADOPTION TRIAL COMPLETE // COMPETING FACTION BIDS ==" : "== ADOPTION TRIAL FAILED // RETURN TO HANGAR ==")
        : (_is_siege_aar
            ? (_is_win ? "== OPERATION FORGE BREACH REPELLED // HULL SECURED ==" : "== HULL BREACH CRITICAL // FOUNDRY CAPTURED ==")
            : (_is_prologue_aar
                ? (_is_win ? "== PROLOGUE VICTORY // DOCKING BAY SECURED ==" : "== AMBUSH OVERWHELMED // PROTOTYPE CRITICAL ==")
                : (_is_win ? "== MISSION ACCOMPLISHED // SECTOR SECURED ==" : "== DEFEAT // SQUADRON DESTROYED ==")));
    var _aar_sc = min(1.0, (_mw_w - 216) / max(1, string_width(_aar_hdr)));
    draw_text_transformed(_mw_x + 30, _mw_y + 24, _aar_hdr, _aar_sc, _aar_sc, 0);

    // LIVE MILITARY ADOPTION VERDICT & COMPETING BIDS (When winning a Proving Grounds Trial!)
    if (_is_win && _is_trial_aar) {
        var _tctx = obj_GameManager.active_combat_context;
        var _tm_name = variable_struct_get(_tctx, "trial_mech_name") ?? "Prototype MS";
        var _tm_grd  = variable_struct_get(_tctx, "trial_mech_grade") ?? "A";
        var _t_lead = (array_length(units) > 0 && units[0].team == "ALLIED") ? units[0] : undefined;
        var _t_hp_ok = (!is_undefined(_t_lead) && !_t_lead.is_destroyed && (_t_lead.components.torso.cur / max(1, _t_lead.components.torso.max)) >= 0.70);
        var _t_spd_ok = (turn_number <= 3);
        var _t_dmg_ok = ((variable_instance_exists(id, "trial_max_single_hit") ? trial_max_single_hit : 0) >= 140);
        var _t_score = (_t_hp_ok ? 30 : 12) + (_t_spd_ok ? 40 : 18) + (_t_dmg_ok ? 30 : 12);

        draw_set_color(make_color_rgb(255, 220, 85));
        draw_text_transformed(_mw_x + 30, _mw_y + 58, "EVALUATED UNIT: " + _tm_name + "  |  TRIAL SCORE: " + string(_t_score) + "/100  |  PEAK HIT: " + string(trial_max_single_hit) + " DMG", 0.78, 0.78, 0);
        draw_set_color(make_color_rgb(175, 220, 250));
        draw_text_transformed(_mw_x + 30, _mw_y + 80, "Survivability (>70% Hull): " + (_t_hp_ok ? "PASS (+30)" : "PARTIAL (+12)") + "  |  Lethality (<=3T): " + (_t_spd_ok ? "PASS (+40)" : "SLOW (+18)") + "  |  Firepower: " + (_t_dmg_ok ? "PASS (+30)" : "PARTIAL (+12)"), 0.72, 0.72, 0);

        var _bids = [
            { fid: "faction_a", name: "TERRAN COALITION",    obs: "Gen. Briggs", spr: spr_portrait_briggs, pay: 85000 + _t_score * 500, roy: 10000 + _t_score * 60, col: make_color_rgb(110, 185, 255) },
            { fid: "faction_b", name: "OUTER COLONY LEAGUE", obs: "Adm. Zhao",   spr: spr_portrait_zhao,   pay: 80000 + _t_score * 550, roy: 11000 + _t_score * 55, col: make_color_rgb(100, 235, 185) },
            { fid: "faction_d", name: "APEX ZAIBATSU",       obs: "Dir. Kuroda", spr: spr_portrait_kuroda, pay: 95000 + _t_score * 480, roy: 9500 + _t_score * 65,  col: make_color_rgb(205, 155, 255) }
        ];
        for (var bi = 0; bi < 3; bi++) {
            var _bd = _bids[bi];
            var _by_b = _mw_y + 110 + bi * 74;
            draw_set_color(make_color_rgb(18, 26, 38));
            draw_rectangle(_mw_x + 28, _by_b, _mw_x + _mw_w - 28, _by_b + 64, false);
            draw_set_color(_bd.col);
            draw_rectangle(_mw_x + 28, _by_b, _mw_x + _mw_w - 28, _by_b + 64, true);
            if (is_numeric(_bd.spr) && _bd.spr != noone && sprite_exists(_bd.spr)) draw_sprite_stretched(_bd.spr, 0, _mw_x + 34, _by_b + 6, 52, 52);
            draw_set_color(_bd.col);
            draw_text_transformed(_mw_x + 96, _by_b + 8, _bd.name + " (" + _bd.obs + ")", 0.80, 0.80, 0);
            draw_set_color(c_white);
            draw_text_transformed(_mw_x + 96, _by_b + 28, "SIGNING BONUS: +" + string(_bd.pay) + " Cr  |  ROYALTY: +" + string(_bd.roy) + " Cr/Turn  |  +20 Standing", 0.72, 0.72, 0);
            var _sb_x = _mw_x + _mw_w - 196;
            var _sb_y = _by_b + 16;
            var _sb_hov = (!_aar_blocked && _mx >= _sb_x && _mx <= _sb_x + 160 && _my >= _sb_y && _my <= _sb_y + 32);
            if (_sb_hov && _aar_click) {
                obj_GameManager.add_funds(_bd.pay);
                obj_GameManager.total_sorties_won += 1;
                if (instance_exists(obj_FactionManager)) {
                    obj_FactionManager.modify_standing(_bd.fid, 20);
                    if (variable_struct_exists(obj_FactionManager.mass_production_contracts, _bd.fid)) {
                        var _mpc = variable_struct_get(obj_FactionManager.mass_production_contracts, _bd.fid);
                        _mpc.replaced = true;
                        _mpc.source_player_name = _tm_name;
                        _mpc.replacement_name = scr_faction_generate_adopted_designation(_bd.fid, _tm_name, 1);
                        _mpc.exported_livery_col = scr_faction_get_livery_color(_bd.fid);
                        _mpc.exported_grade = _tm_grd;
                        _mpc.royalty_per_turn = _bd.roy;
                    }
                }
                var _signed_desig = (instance_exists(obj_FactionManager) && variable_struct_exists(obj_FactionManager.mass_production_contracts, _bd.fid))
                    ? string(variable_struct_get(obj_FactionManager.mass_production_contracts, _bd.fid).replacement_name)
                    : _tm_name;
                array_push(obj_GameManager.last_turn_events, "* MILITARY ADOPTION CONTRACT SIGNED: " + _bd.name + " adopted " + _signed_desig + " (+" + string(_bd.pay) + " Cr & +" + string(_bd.roy) + " Cr/T)!");
                obj_GameManager.active_combat_context = undefined;
                scr_audio_play_ui("confirm");
                if (room_exists(rm_hq_terminal)) room_goto(rm_hq_terminal);
            }
            scr_draw_snes_button(_sb_x, _sb_y, 160, 32, "SIGN CONTRACT", _sb_hov, false, _bd.col);
        }

        // Option 4: Keep Prototype Exclusive for PMC Squad
        var _kp_x = _mw_x + 160;
        var _kp_y = _mw_y + 356;
        var _kp_w = 360;
        var _kp_h = 44;
        var _kp_hov = (!_aar_blocked && _mx >= _kp_x && _mx <= _kp_x + _kp_w && _my >= _kp_y && _my <= _kp_y + _kp_h);
        if (_kp_hov && _aar_click) {
            obj_GameManager.add_funds(35000);
            obj_GameManager.total_sorties_won += 1;
            scr_research_add_eureka("trial_telemetry", 0.35);
            obj_GameManager.active_combat_context = undefined;
            scr_audio_play_ui("confirm");
            if (room_exists(rm_hq_terminal)) room_goto(rm_hq_terminal);
        }
        scr_draw_snes_button(_kp_x, _kp_y, _kp_w, _kp_h, "[KEEP FOR PMC SQUAD (+35k Cr & +42 R&D)]", _kp_hov, false, make_color_rgb(80, 240, 145));
    } else {

    draw_set_color(c_white);
    draw_text(_mw_x + 30, _mw_y + 55, "AFTER-ACTION SUMMARY:");

    var _aar_era = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "timeline_era")) ? max(1, obj_GameManager.timeline_era) : 1;
    var _diff_aar = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_difficulty_profile"))
        ? obj_GameManager.get_difficulty_profile()
        : { payout_mult: 1.0, salvage_mult: 1.0 };
    var _scarcity_on = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_mutators") && is_array(obj_GameManager.active_mutators) && array_get_index(obj_GameManager.active_mutators, "SCARCITY_PROTOCOL") != -1);
    var _liq_double = (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "salvage_double_active") && obj_FactionManager.salvage_double_active);
    var _ace_salvage_pct = 0;
    if (_is_win) {
        for (var _as_i = 0; _as_i < array_length(units); _as_i++) {
            var _as_u = units[_as_i];
            if (!is_struct(_as_u) || _as_u.team != "ALLIED") continue;
            if (!(_as_u[$ "is_destroyed"] ?? false)) {
                var _as_cid = _as_u[$ "ace_character_id"] ?? "";
                if (_as_cid != "") {
                    var _as_aura = scr_ace_get_passive_aura(_as_cid);
                    if (is_struct(_as_aura) && variable_struct_exists(_as_aura, "stat_mods") && is_struct(_as_aura.stat_mods)) {
                        _ace_salvage_pct += (_as_aura.stat_mods[$ "salvage_yield_pct"] ?? 0);
                    }
                }
            }
            _ace_salvage_pct += (_as_u[$ "ace_salvage_bonus_pct"] ?? 0);
        }
    }
    var _salv_mult = ((_scarcity_on ? 1.40 : 1.00) + (_ace_salvage_pct / 100.0)) * _diff_aar.salvage_mult;
    if (_liq_double) _salv_mult *= 2.0;
    var _doc_pay_bon = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_squadron_doctrine_payout_bonus")) ? obj_GameManager.get_squadron_doctrine_payout_bonus() : 0.0;
    var _era_pay_cr   = floor(((_aar_era == 1) ? 120000 : ((_aar_era == 2) ? 180000 : ((_aar_era == 3) ? 260000 : 360000))) * _diff_aar.payout_mult * (1.0 + _doc_pay_bon));
    var _era_pay_al   = floor(((_aar_era == 1) ? 3 : ((_aar_era == 2) ? 4 : ((_aar_era == 3) ? 5 : 6))) * _salv_mult);
    var _era_pay_tung = floor(((_aar_era == 1) ? 20 : ((_aar_era == 2) ? 30 : ((_aar_era == 3) ? 40 : 55))) * _salv_mult);

    if (_is_win) {
        var _aar_lx = _mw_x + 28;
        draw_set_color(make_color_rgb(180, 220, 255));
        var _mp_str = "* Mission Payout (Era " + string(_aar_era) + "): +" + string(_is_prologue_aar ? 200000 : _era_pay_cr) + " Cr (+ Contract Bonus if active)";
        var _mp_sc = clamp(_aar_lw / max(1, string_width(_mp_str)), 0.72, 0.96);
        draw_text_transformed(_aar_lx, _mw_y + 85, _mp_str, _mp_sc, _mp_sc, 0);
        draw_set_color(make_color_rgb(100, 255, 140));
        draw_text(_aar_lx, _mw_y + 110, "* SQUAD COMMENDATION: +40 Pilot XP (Deployed Pilots)");
        draw_set_color(make_color_rgb(120, 220, 255));
        draw_text(_aar_lx, _mw_y + 135, "* R&D FIELD TELEMETRY: +25% Research Eureka Progress");
        draw_set_color(make_color_rgb(240, 210, 100));
        var _salv_hdr = "BATTLEFIELD SALVAGE RECOVERED" + (_scarcity_on ? " [SCARCITY +40%]" : "") + (_liq_double ? " [2.0x LIQUIDATION]" : "") + ((_ace_salvage_pct > 0) ? (" [ACE +" + string(_ace_salvage_pct) + "%]") : "") + " (ADDED TO INVENTORY):";
        var _salv_hdr_sc = clamp(_aar_lw / max(1, string_width(_salv_hdr)), 0.72, 0.94);
        draw_text_transformed(_aar_lx, _mw_y + 170, _salv_hdr, _salv_hdr_sc, _salv_hdr_sc, 0);
        draw_set_color(make_color_rgb(200, 230, 255));
        draw_text(_mw_x + 48, _mw_y + 195, "-> " + string(_is_prologue_aar ? 4 : _era_pay_al) + "x Vanguard Composite Plating");
        draw_text(_mw_x + 48, _mw_y + 220, "-> " + string(_is_prologue_aar ? 2 : _era_pay_tung) + "x Raw Tungsten Ore");
        if (_has_pows) {
            draw_set_color(make_color_rgb(120, 240, 255));
            var _pow_str = "-> " + string(array_length(captured_pows)) + "x Captured Enemy Pilots (Transferred to Flagship Brig)";
            var _pow_sc = clamp((_aar_lw - 20) / max(1, string_width(_pow_str)), 0.72, 0.95);
            draw_text_transformed(_mw_x + 48, _mw_y + 245, _pow_str, _pow_sc, _pow_sc, 0);
        }
        if (_is_siege_aar) {
            draw_set_color(make_color_rgb(255, 220, 90));
            draw_text_ext(_aar_lx, _mw_y + _sb_y_off, _sb_l1, 18, _aar_lw);
            draw_set_color(make_color_rgb(110, 245, 180));
            draw_text_ext(_aar_lx, _mw_y + _sb_y_off + _sb_h1 + 2, _sb_l2, 18, _aar_lw);
        }
    } else {
        draw_set_color(make_color_rgb(255, 80, 80));
        if (_is_siege_aar) {
            draw_text(_mw_x + 30, _mw_y + 85, "* HULL BREACH CRITICAL: Boarding armada seized USN-X Hephaestus!");
            draw_text(_mw_x + 30, _mw_y + 110, "* Foundry reactors scuttled; command deck overrun.");
            draw_text(_mw_x + 30, _mw_y + 135, "* Proceed to Command Terminal for Emergency Resolution.");
        } else {
            draw_text(_mw_x + 30, _mw_y + 85, "* DEFEAT: Squadron forced to withdraw from the theater.");
            draw_text(_mw_x + 30, _mw_y + 110, "* Emergency med-evac: Lead pilot admitted to ICU (2 days).");
            draw_text(_mw_x + 30, _mw_y + 135, "* Deployed pilot morale reduced by -20.");
        }
    }
    if (_banter_txt != "") {
        var _banter_y = _mw_y + _banter_y_off;
        draw_set_color(make_color_rgb(255, 220, 110));
        draw_text_ext(_mw_x + 30, _banter_y, _banter_txt, 18, _mw_w - 60);
    }

    var _btn_txt = _is_prologue_aar ? "[>> DOCK WITH HEPHAESTUS // REBOOT TACTICAL CORE >>]" : "[PROCEED TO HQ COMMAND TERMINAL]";
    var _btn_p_w = max(_is_prologue_aar ? 440 : 380, string_width(_btn_txt) + 40);
    var _btn_p_x = _mw_x + floor((_mw_w - _btn_p_w) * 0.5);
    var _btn_p_y = _mw_y + _btn_y_off;
    var _btn_p_h = 44;
    var _p_hov = (!_aar_blocked && _mx >= _btn_p_x && _mx <= _btn_p_x + _btn_p_w && _my >= _btn_p_y && _my <= _btn_p_y + _btn_p_h);

    if (_p_hov && _aar_click && !aar_rewards_applied) {
        aar_rewards_applied = true;
        if (instance_exists(obj_GameManager)) {
            if (_is_prologue_aar) {
                var _prol_ctx = (variable_instance_exists(obj_GameManager, "active_combat_context") && is_struct(obj_GameManager.active_combat_context)) ? obj_GameManager.active_combat_context : undefined;
                obj_GameManager.has_completed_prologue = true;
                obj_GameManager.has_completed_intro = true;
                obj_GameManager.prologue_active = false;
                obj_GameManager.boarding_defense_pending = false;
                if (_is_win) {
                    obj_GameManager.total_sorties_won += 1;
                    obj_GameManager.add_funds(200000);
                    obj_GameManager.add_alloy("alloy_vanguard_comp", 4);
                    obj_GameManager.add_raw_material("mat_tungsten", 2);
                } else {
                    obj_GameManager.add_funds(50000);
                }
                if (array_length(obj_GameManager.inventory.deployable_mechs) >= 1 && obj_GameManager.tutorial_step >= 3) {
                    obj_GameManager.tutorial_step = max(4, obj_GameManager.tutorial_step);
                } else {
                    obj_GameManager.tutorial_step = max(1, obj_GameManager.tutorial_step);
                }
                obj_GameManager.last_battle_report = {
                    is_win: _is_win,
                    is_prologue: true,
                    is_boarding_defense: is_struct(_prol_ctx) ? (variable_struct_get(_prol_ctx, "is_boarding_defense") ?? true) : true,
                    sector_id: is_struct(_prol_ctx) ? (variable_struct_get(_prol_ctx, "sector_id") ?? "space_kepler_haven") : "space_kepler_haven",
                    sector_name: is_struct(_prol_ctx) ? (variable_struct_get(_prol_ctx, "sector_name") ?? "USN-X HEPHAESTUS // OUTER DOCKYARD APRON") : "USN-X HEPHAESTUS // OUTER DOCKYARD APRON",
                    controlling_faction: is_struct(_prol_ctx) ? (variable_struct_get(_prol_ctx, "controlling_faction") ?? "faction_c") : "faction_c",
                    credits_gained: _is_win ? 200000 : 50000,
                    alloy_gained: _is_win ? 4 : 0,
                    tungsten_gained: _is_win ? 2 : 0,
                    xp_gained: _is_win ? 40 : 15,
                    enemy_kills: 0,
                    mvp_callsign: "COMMANDER",
                    mvp_kills: 0
                };
                obj_GameManager.active_combat_context = undefined;
            } else {
                var _contract_bonus_cr = 0;
                if (variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context)) {
                    var _ctx = obj_GameManager.active_combat_context;
                    // Module 3: Tactical Mission Objective Bonus (+30,000 Cr) & Crisis Boss Grand Victory!
                    if (_is_win && (mission_objective_type == "DEMOLITION" || mission_objective_type == "ESCORT" || mission_objective_type == "HOLD_LINE")) {
                        obj_GameManager.add_funds(30000);
                    }
                    if (_is_win && variable_instance_exists(id, "is_crisis_boss_battle") && is_crisis_boss_battle) {
                        obj_GameManager.crisis_defeated = true;
                        obj_GameManager.evaluate_campaign_victory();
                    }
                    // Module 1: Live Fly-Off Combat Trial Override -- Winning awards the Procurement Contract!
                    if (_is_win && variable_struct_exists(_ctx, "is_flyoff_trial") && _ctx.is_flyoff_trial && instance_exists(obj_FactionManager)) {
                        var _tfid = variable_struct_get(_ctx, "trial_faction_id") ?? "faction_a";
                        var _tmech = variable_struct_get(_ctx, "trial_mech");
                        var _tres  = variable_struct_get(_ctx, "trial_result");
                        if (is_struct(_tmech)) {
                            if (!is_struct(_tres)) _tres = { composite_score: 88, passed: true, grade: "GRADE A" };
                            _tres.passed = true;
                            _tres.composite_score = max(85, variable_struct_get(_tres, "composite_score") ?? 85);
                            obj_FactionManager.award_procurement_contract(_tfid, _tmech, _tres);
                        }
                    }
                    // Complete active sortie contract if launched from Contracts tab
                    if (_is_win && variable_struct_exists(_ctx, "contract_id") && _ctx.contract_id != "" && instance_exists(obj_FactionManager)) {
                        for (var ci = array_length(obj_FactionManager.active_contracts) - 1; ci >= 0; ci--) {
                            var _cc = obj_FactionManager.active_contracts[ci];
                            if (_cc.id == _ctx.contract_id) {
                                _contract_bonus_cr = floor((variable_struct_get(_cc, "payout_credits") ?? 80000) * (1.0 + _doc_pay_bon));
                                obj_GameManager.add_funds(_contract_bonus_cr);
                                obj_FactionManager.modify_standing(_cc.faction, variable_struct_get(_cc, "reputation_gain") ?? 15);
                                var _rmat = variable_struct_get(_cc, "reward_material_id") ?? "";
                                var _ramt = variable_struct_get(_cc, "reward_material_amount") ?? 0;
                                if (_rmat != "" && _ramt > 0) obj_GameManager.add_raw_material(_rmat, _ramt);
                                array_delete(obj_FactionManager.active_contracts, ci, 1);
                                break;
                            }
                        }
                    }
                    var _t = (_ctx.sector_id != "") ? scr_territory_get(_ctx.sector_id) : undefined;
                    if (_is_win && (variable_struct_get(_ctx, "is_crisis_intercept") ?? false) && instance_exists(obj_GameManager)) {
                        obj_GameManager.resolve_active_crisis_victory();
                    }
                    if ((_ctx[$ "is_flagship_siege"] ?? false) == true && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "resolve_flagship_siege_outcome")) {
                        obj_GameManager.resolve_flagship_siege_outcome(_is_win, _ctx.controlling_faction);
                    }
                    if ((_ctx[$ "is_hq_strike"] ?? false) == true && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "execute_corporate_hq_strike")) {
                        var _hq_cid = variable_struct_get(_ctx, "target_corp_id") ?? "";
                        if (_hq_cid != "") {
                            obj_GameManager.execute_corporate_hq_strike(_hq_cid, _is_win);
                        }
                    }
                    if ((_ctx[$ "is_node_raid"] ?? false) == true && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "resolve_node_raid_outcome")) {
                        obj_GameManager.resolve_node_raid_outcome(_ctx[$ "node_index"] ?? -1, _is_win, _ctx[$ "sponsor_corp"] ?? "");
                    }
                    if (!is_undefined(_t) && !(_ctx[$ "is_flagship_siege"] ?? false) && !(_ctx[$ "is_hq_strike"] ?? false)) {
                        if (_is_win) {
                            var _prev_fac = _t.controlling_faction;
                            _t.controlling_faction = "pmc";
                            _t.defense_rating = max(45, _t.defense_rating - 20);
                            scr_territory_recalculate_control_percentages();
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing(_prev_fac, -15);
                                if (variable_instance_exists(obj_FactionManager, "inflict_war_casualties")) {
                                    obj_FactionManager.inflict_war_casualties(_prev_fac, 4.5, 0.4, true);
                                }
                            }
                            // 20% Salvage Chance on Combat Victory to unearth 1x Rare Periodic Element Dopant!
                            if (irandom(99) < 20) {
                                var _bd_pool = ["mat_027_co", "mat_022_ti", "mat_060_nd", "mat_039_y", "mat_076_os", "mat_002_he"];
                                var _bd_id = _bd_pool[irandom(array_length(_bd_pool) - 1)];
                                obj_GameManager.add_raw_material(_bd_id, 1);
                            }
                        } else {
                            _t.defense_rating = max(15, _t.defense_rating - 5);
                        }
                    }
                    var _enemy_kills = 0;
                    var _mvp_name = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "player_commander")) ? obj_GameManager.player_commander.callsign : "COMMANDER";
                    var _mvp_kills = -1;
                    for (var ku = 0; ku < array_length(units); ku++) {
                        var _ku = units[ku];
                        if (_ku.team != "ALLIED" && _ku.is_destroyed) {
                            _enemy_kills++;
                        } else if (_ku.team == "ALLIED") {
                            var _uk = variable_struct_exists(_ku, "kills") ? _ku.kills : 0;
                            if (_uk > _mvp_kills) {
                                _mvp_kills = _uk;
                                _mvp_name = variable_struct_exists(_ku, "pilot_name") ? _ku.pilot_name : (variable_struct_exists(_ku, "name") ? _ku.name : _ku.callsign);
                            }
                        }
                    }
                    if (_is_win && variable_struct_exists(_ctx, "command_feed_idx") && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "command_feed")) {
                        var _cf_i = _ctx.command_feed_idx;
                        if (_cf_i >= 0 && _cf_i < array_length(obj_GameManager.command_feed)) {
                            var _cf_card = obj_GameManager.command_feed[_cf_i];
                            if (is_struct(_cf_card) && !(variable_struct_get(_cf_card, "completed") ?? false)) {
                                _cf_card.completed = true;
                                var _cf_cr = variable_struct_get(_cf_card, "reward_cr") ?? (variable_struct_get(_ctx, "command_feed_bonus_cr") ?? 0);
                                var _cf_ore = variable_struct_get(_cf_card, "reward_ore") ?? 0;
                                if (_cf_cr > 0) {
                                    obj_GameManager.add_funds(_cf_cr);
                                    _contract_bonus_cr += _cf_cr;
                                }
                                if (_cf_ore > 0) obj_GameManager.add_raw_material("mat_titanium", _cf_ore);
                            }
                        }
                    }
                    var _em_paid_cr = 0;
                    var _em_ctx = variable_struct_get(_ctx, "endless_mode") ?? "";
                    if (_is_win && _em_ctx != "") {
                        obj_GameManager.endless_contracts_completed = (variable_instance_exists(obj_GameManager, "endless_contracts_completed") ? obj_GameManager.endless_contracts_completed : 0) + 1;
                        var _em_cr_def = (_em_ctx == "RECONSTRUCTION") ? 220000 : ((_em_ctx == "VOID_ANOMALY") ? 250000 : ((_em_ctx == "ANTITRUST_DEFENSE") ? 180000 : 0));
                        var _em_cr = variable_struct_get(_ctx, "reward_cr") ?? _em_cr_def;
                        if (!variable_struct_exists(_ctx, "command_feed_idx") && _em_cr > 0) {
                            obj_GameManager.add_funds(_em_cr);
                            _em_paid_cr = _em_cr;
                        }
                        if (_em_ctx == "RECONSTRUCTION") {
                            var _ra_id = variable_struct_get(_ctx, "reward_alloy") ?? "alloy_adamantine_carbide";
                            var _ra_qty = variable_struct_get(_ctx, "reward_alloy_qty") ?? 4;
                            obj_GameManager.add_alloy(_ra_id, _ra_qty);
                            if (variable_instance_exists(obj_GameManager, "last_turn_events") && is_array(obj_GameManager.last_turn_events)) {
                                array_push(obj_GameManager.last_turn_events, "* ENDLESS OP [RECONSTRUCTION]: Mars insurgent cells pacified! (+" + string(_ra_qty) + "x " + string(_ra_id) + ")");
                            }
                        } else if (_em_ctx == "VOID_ANOMALY") {
                            var _rd_id = variable_struct_get(_ctx, "reward_dopant") ?? "mat_076_os";
                            var _rd_qty = variable_struct_get(_ctx, "reward_dopant_qty") ?? 2;
                            obj_GameManager.add_raw_material(_rd_id, _rd_qty);
                            if (variable_instance_exists(obj_GameManager, "last_turn_events") && is_array(obj_GameManager.last_turn_events)) {
                                array_push(obj_GameManager.last_turn_events, "* ENDLESS OP [VOID_ANOMALY]: Ouroboros Remnant dispersed! (+" + string(_rd_qty) + "x " + string(_rd_id) + ")");
                            }
                        } else if (_em_ctx == "ANTITRUST_DEFENSE") {
                            obj_GameManager.antitrust_threat_pending = false;
                            if (variable_instance_exists(obj_GameManager, "last_turn_events") && is_array(obj_GameManager.last_turn_events)) {
                                array_push(obj_GameManager.last_turn_events, "* ENDLESS OP [ANTITRUST_DEFENSE]: Charter defense victory! Antitrust threat neutralized.");
                            }
                        }
                    }
                    obj_GameManager.last_battle_report = {
                        is_win: _is_win,
                        sector_id: _ctx.sector_id,
                        sector_name: _ctx.sector_name,
                        controlling_faction: _ctx.controlling_faction,
                        credits_gained: _is_win ? (_era_pay_cr + _contract_bonus_cr + _em_paid_cr) : 0,
                        alloy_gained: _is_win ? _era_pay_al : 0,
                        tungsten_gained: _is_win ? _era_pay_tung : 0,
                        xp_gained: _is_win ? 40 : 15,
                        enemy_kills: _enemy_kills,
                        mvp_callsign: _mvp_name,
                        mvp_kills: max(0, _mvp_kills)
                    };
                    obj_GameManager.active_combat_context = undefined;
                }

                // Award Pilot Combat XP, Sortie Credit & Defeat Morale/ICU strictly to Actual Deployed Pilots
                if (variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                    var _xp_reward = _is_win ? 40 : 15;
                    var _icu_applied = false;
                    var _awarded_p_indices = [];
                    var _hv_uids = [];
                    for (var _du = 0; _du < array_length(units); _du++) {
                        var _du_u = units[_du];
                        if (!is_struct(_du_u) || _du_u.team != "ALLIED") continue;
                        var _p_idx_m = -1;
                        var _du_pstruct = variable_struct_get(_du_u, "pilot_struct");
                        var _du_uid = string(variable_struct_get(_du_u, "character_id") ?? (variable_struct_get(_du_u, "pilot_id") ?? ""));
                        var _du_pname = string(variable_struct_get(_du_u, "pilot_name") ?? "");
                        var _du_is_pl = (variable_struct_get(_du_u, "pilot_is_player") ?? false);
                        for (var p = 0; p < array_length(obj_GameManager.facilities.roster_pilots); p++) {
                            var _cand_rp = obj_GameManager.facilities.roster_pilots[p];
                            if (!is_struct(_cand_rp)) continue;
                            var _rp_uid = string(variable_struct_get(_cand_rp, "id") ?? (variable_struct_get(_cand_rp, "character_id") ?? ""));
                            var _rp_cid = string(variable_struct_get(_cand_rp, "character_id") ?? "");
                            var _rp_is_cmdr = (variable_struct_get(_cand_rp, "is_player_commander") ?? false) || (_rp_uid == "player_commander");
                            if ((is_struct(_du_pstruct) && _cand_rp == _du_pstruct) ||
                                (_du_uid != "" && (_rp_uid == _du_uid || _rp_cid == _du_uid)) ||
                                (_du_is_pl && _rp_is_cmdr) ||
                                (_du_pname != "" && (variable_struct_get(_cand_rp, "name") ?? "") == _du_pname)) {
                                _p_idx_m = p;
                                break;
                            }
                        }
                        if (_p_idx_m != -1 && array_get_index(_awarded_p_indices, _p_idx_m) == -1) {
                            array_push(_awarded_p_indices, _p_idx_m);
                            var _plt = obj_GameManager.facilities.roster_pilots[_p_idx_m];
                            _plt.sorties = (variable_struct_exists(_plt, "sorties") ? _plt.sorties : 0) + 1;
                            if (!_is_win) {
                                _plt.morale = max(0, (variable_struct_exists(_plt, "morale") ? _plt.morale : 80) - 20);
                                if (!_icu_applied) {
                                    _plt.status = "HOSPITALIZED";
                                    _plt.recovery_days = 2;
                                    _plt.recovery_days_left = 2;
                                    _icu_applied = true;
                                }
                            }
                            var _xp_pid = string(variable_struct_get(_plt, "id") ?? (variable_struct_get(_plt, "character_id") ?? ""));
                            if (_xp_pid != "") {
                                obj_GameManager.pilot_add_xp(_xp_pid, _xp_reward);
                            }
                        }
                        // Wave 2 Pass L: HYPER_VIGILANCE trauma adds +15 extra fatigue per sortie (once per deployed pilot)
                        if ((variable_struct_get(_du_u, "hyper_vigilance_fatigue") ?? false) && variable_struct_exists(_du_u, "pilot_struct") && is_struct(_du_u.pilot_struct)) {
                            var _hv_uid = scr_pilot_get_uid(_du_u.pilot_struct);
                            if (array_get_index(_hv_uids, _hv_uid) == -1) {
                                array_push(_hv_uids, _hv_uid);
                                _du_u.pilot_struct.fatigue = min(100, (variable_struct_get(_du_u.pilot_struct, "fatigue") ?? 0) + 15);
                            }
                        }
                    }
                }
                // Pillar 3 + Permadeath: Post-Battle Hull Attrition & Permanent Loss Sync back to Hangar
                var _lost_names = [];
                if (variable_struct_exists(obj_GameManager, "inventory") && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs")) {
                    var _dmechs = obj_GameManager.inventory.deployable_mechs;
                    for (var u = 0; u < array_length(units); u++) {
                        var _bu = units[u];
                        if (_bu.team == "ALLIED" && variable_struct_exists(_bu, "linked_mech_id")) {
                            for (var m = array_length(_dmechs) - 1; m >= 0; m--) {
                                if (is_struct(_dmechs[m]) && variable_struct_exists(_dmechs[m], "id") && _dmechs[m].id == _bu.linked_mech_id) {
                                    if (_bu.is_destroyed) {
                                        array_push(_lost_names, _dmechs[m].name);
                                        array_delete(_dmechs, m, 1);
                                        if (variable_instance_exists(obj_GameManager, "active_sortie_ids")) {
                                            var _sidx = array_get_index(obj_GameManager.active_sortie_ids, _bu.linked_mech_id);
                                            if (_sidx != -1) array_delete(obj_GameManager.active_sortie_ids, _sidx, 1);
                                        }
                                    } else {
                                        var _hp_pct = clamp(_bu.components.torso.cur / max(1, _bu.components.torso.max), 0.15, 1.0);
                                        _dmechs[m].current_condition_pct = _hp_pct;
                                        _dmechs[m].status = (_hp_pct < 0.99) ? "DAMAGED" : "READY";
                                        // Pass B: Increment Pilot-Mech Bond & Mint Ace Custom Suit at 3+ Sorties
                                        if (variable_struct_exists(_bu, "pilot_struct") && is_struct(_bu.pilot_struct)) {
                                            var _bond_res = scr_pilot_record_mech_bond(_bu.pilot_struct, _dmechs[m]);
                                            if (_bond_res.newly_minted) {
                                                array_push(obj_GameManager.last_turn_events, "* ACE CUSTOM MINTED: " + _bu.pilot_struct.name + " bonded with " + _bond_res.custom_title + " (+10 Acc/Eva, +10 Will, -5 SP)!");
                                            }
                                        }
                                    }
                                    break;
                                }
                            }
                        }
                    }
                    if (variable_instance_exists(obj_GameManager, "sync_sortie_ids")) obj_GameManager.sync_sortie_ids();
                }
                // Record pilot-to-pilot shared sorties for surviving deployed allied pilots
                var _deployed_allied_pilots = [];
                for (var _sp_u = 0; _sp_u < array_length(units); _sp_u++) {
                    var _sau = units[_sp_u];
                    if (is_struct(_sau) && _sau.team == "ALLIED" && !_sau.is_destroyed && variable_struct_exists(_sau, "pilot_struct") && is_struct(_sau.pilot_struct)) {
                        array_push(_deployed_allied_pilots, _sau.pilot_struct);
                    }
                }
                if (array_length(_deployed_allied_pilots) >= 2) {
                    scr_pilot_record_shared_sorties(_deployed_allied_pilots);
                }
                if (!is_undefined(obj_GameManager.last_battle_report)) {
                    obj_GameManager.last_battle_report.lost_count = array_length(_lost_names);
                    obj_GameManager.last_battle_report.lost_names = _lost_names;
                    obj_GameManager.last_battle_report.ace_banter = _aar_banter;
                }
                if (_is_win) {
                    obj_GameManager.total_sorties_won += 1;
                    obj_GameManager.add_funds(_era_pay_cr);
                    obj_GameManager.add_alloy("alloy_vanguard_comp", _era_pay_al);
                    obj_GameManager.add_raw_material("mat_tungsten", _era_pay_tung);
                    scr_research_add_eureka("weapons_kinetic", 0.25);
                }
            }
        }
        if (instance_exists(obj_NemesisManager) && variable_instance_exists(id, "captured_pows") && is_array(captured_pows)) {
            for (var k = 0; k < array_length(captured_pows); k++) {
                var _pw = captured_pows[k];
                array_push(obj_NemesisManager.prisoner_list, _pw);
                variable_struct_set(obj_NemesisManager.characters_map, _pw.id, _pw);
            }
        }
        if (room_exists(rm_hq_terminal)) room_goto(rm_hq_terminal);
    }

    draw_set_color(_p_hov ? make_color_rgb(30, 90, 50) : make_color_rgb(18, 50, 30));
    draw_rectangle(_btn_p_x, _btn_p_y, _btn_p_x + _btn_p_w, _btn_p_y + _btn_p_h, false);
    draw_set_color(make_color_rgb(80, 240, 120));
    draw_rectangle(_btn_p_x, _btn_p_y, _btn_p_x + _btn_p_w, _btn_p_y + _btn_p_h, true);
    draw_set_color(c_white);
    var _btn_tx = _btn_p_x + floor((_btn_p_w - string_width(_btn_txt)) * 0.5);
    draw_text(_btn_tx, _btn_p_y + 12, _btn_txt);
    }
}

// =========================================================================
// 9. PROCEDURAL NEMESIS DROP-POD AMBUSH HUD & COMMS INTERCOM (Document 19)
// =========================================================================
if (state == COMBAT_STATE.NEMESIS_INCURSION) {
    // 1. Top Flashing Atmospheric Warning Banner
    var _banner_w = min(900, _gw - 40);
    var _banner_h = 52;
    var _banner_x = (_gw - _banner_w) * 0.5;
    var _banner_y = 18;

    var _flash = (current_time mod 400 < 200);
    draw_set_color(_flash ? make_color_rgb(180, 20, 20) : make_color_rgb(100, 10, 10));
    draw_rectangle(_banner_x, _banner_y, _banner_x + _banner_w, _banner_y + _banner_h, false);
    draw_set_color(_flash ? make_color_rgb(255, 180, 60) : make_color_rgb(200, 40, 40));
    draw_rectangle(_banner_x, _banner_y, _banner_x + _banner_w, _banner_y + _banner_h, true);

    draw_set_color(c_white);
    var _drop_msg = "^ EMERGENCY WARNING: UNIDENTIFIED DROP-POD TRAJECTORY DETECTED // SECTOR BREACH ^";
    var _drop_sc = min(1.0, (_banner_w - 44) / max(1, string_width(_drop_msg)));
    draw_text_transformed(_banner_x + 22, _banner_y + 10, _drop_msg, _drop_sc, _drop_sc, 0);
    draw_set_color(make_color_rgb(255, 220, 120));
    var _alt_str = (incursion_data.pod_altitude > 0) ? ("DESCENT ALTITUDE: " + string(floor(incursion_data.pod_altitude)) + " METERS // IMPACT IMMINENT") : "ATMOSPHERIC PENETRATION CONFIRMED // TARGET ON GRID";
    draw_text(_banner_x + 22, _banner_y + 28, _alt_str);

    // 2. Substate 3: Front Mission Retro Comms Intercom Dialog Window
    if (nemesis_incursion_state >= 3) {
        var _box_w = min(780, _gw - 40);
        var _box_h = 210;
        var _box_x = (_gw - _box_w) * 0.5;
        var _box_y = _gh - _box_h - 32;

        // Outer Beveled SNES Metallic Frame
        draw_set_color(make_color_rgb(14, 18, 24));
        draw_rectangle(_box_x, _box_y, _box_x + _box_w, _box_y + _box_h, false);
        draw_set_color(make_color_rgb(110, 120, 135)); // Highlight border
        draw_rectangle(_box_x, _box_y, _box_x + _box_w, _box_y + _box_h, true);
        draw_set_color(make_color_rgb(45, 50, 60)); // Inner recessed shadow
        draw_rectangle(_box_x + 2, _box_y + 2, _box_x + _box_w - 2, _box_y + _box_h - 2, true);

        // Pilot Portrait Box (128x128 inside frame)
        var _port_x = _box_x + 20;
        var _port_y = _box_y + 24;
        draw_set_color(make_color_rgb(8, 10, 14));
        draw_rectangle(_port_x, _port_y, _port_x + 128, _port_y + 128, false);
        draw_set_color(make_color_rgb(90, 100, 115));
        draw_rectangle(_port_x, _port_y, _port_x + 128, _port_y + 128, true);

        // Layered 5-Stack Procedural Portrait Compositor (Document 19, Phase 5)
        var _inc_port_ref = {
            id: incursion_data.nemesis_id,
            name: incursion_data.nemesis_name,
            faction_id: incursion_data.faction_id,
            portrait: incursion_data.portrait_asset
        };
        scr_draw_composite_portrait(_inc_port_ref, _port_x, _port_y, 128, true, "enraged");

        // Header Information
        var _info_x = _box_x + 168;
        draw_set_color(make_color_rgb(255, 140, 40));
        draw_text(_info_x, _box_y + 18, "[PRIORITY COMMS OVERRIDE] " + string_upper(incursion_data.faction_id));

        draw_set_color(make_color_rgb(240, 220, 120));
        draw_text(_info_x, _box_y + 38, incursion_data.nemesis_name + " [\"" + incursion_data.callsign + "\"] - " + incursion_data.preferred_chassis);

        // Crimson Nemesis Badge
        draw_set_color(make_color_rgb(180, 20, 20));
        draw_rectangle(_info_x, _box_y + 58, _info_x + 230, _box_y + 78, false);
        draw_set_color(make_color_rgb(255, 80, 80));
        draw_rectangle(_info_x, _box_y + 58, _info_x + 230, _box_y + 78, true);
        draw_set_color(c_white);
        draw_text(_info_x + 10, _box_y + 61, "^ VENDETTA INVASION ACE ^");

        // Dialogue Bark Text
        draw_set_color(make_color_rgb(220, 235, 255));
        draw_text_ext(_info_x, _box_y + 92, "\"" + incursion_data.bark_dialogue + "\"", 20, _box_w - 188);

        // Dismiss Prompt
        var _prompt_flash = (current_time mod 600 < 350);
        draw_set_color(_prompt_flash ? make_color_rgb(80, 230, 140) : make_color_rgb(40, 150, 90));
        draw_text(_box_x + _box_w - 320, _box_y + _box_h - 26, "[CLICK OR SPACE TO ENGAGE TARGET]");
    }
}


// =========================================================================
// 10. PRE-BATTLE DEPLOYMENT DECK & CHASSIS SWAPPING MODAL (Full Staging)
// =========================================================================
if (deployment_deck_active) {
    // Dim background
    draw_set_alpha(0.88);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _deck_x = 24;
    var _deck_y = 16;
    var _deck_w = _gw - 48;
    var _deck_h = _gh - 32;

    // Custom header bar places TAC-COM // OK cleanly left of [RTB: RETREAT] & [X CLOSE]
    scr_draw_snes_panel(_deck_x, _deck_y, _deck_w, _deck_h, "", make_color_rgb(100, 220, 255), true, 0.05);
    var _dk_th_x = _deck_x + 10;
    var _dk_th_y = _deck_y + 8;
    var _dk_th_w = _deck_w - 20;
    var _dk_th_h = 24;
    draw_set_color(make_color_rgb(12, 17, 24));
    draw_rectangle(_dk_th_x, _dk_th_y, _dk_th_x + _dk_th_w, _dk_th_y + _dk_th_h, false);
    draw_set_color(make_color_rgb(45, 62, 82));
    draw_rectangle(_dk_th_x, _dk_th_y, _dk_th_x + _dk_th_w, _dk_th_y + _dk_th_h, true);
    var _dk_pmc_col = (is_struct(_pmc_prof) && variable_struct_exists(_pmc_prof, "banner_color")) ? _pmc_prof.banner_color : _pmc_banner_col;
    draw_set_color(_dk_pmc_col);
    draw_rectangle(_dk_th_x + 2, _dk_th_y + 2, _dk_th_x + 8, _dk_th_y + _dk_th_h - 2, false);
    draw_circle(_dk_th_x + 18, _dk_th_y + 12, 3, false);
    draw_set_color(c_white);
    draw_circle(_dk_th_x + 18, _dk_th_y + 12, 1, false);
    var _dk_pmc_x = _deck_x + _deck_w - 552;
    var _dk_pmc_y = _dk_th_y + 2;
    var _dk_pmc_w = 160;
    var _dk_pmc_h = 20;
    var _dk_ttl = "PRE-BATTLE DEPLOYMENT DECK // HANGAR CHASSIS STAGING & THEATER SELECTOR";
    var _dk_ttl_sc = min(1.0, max(120, _dk_pmc_x - (_dk_th_x + 36)) / max(1, string_width(_dk_ttl)));
    draw_text_transformed(_dk_th_x + 28, _dk_th_y + 4, _dk_ttl, _dk_ttl_sc, _dk_ttl_sc, 0);
    draw_set_color(make_color_rgb(16, 24, 36));
    draw_rectangle(_dk_pmc_x, _dk_pmc_y, _dk_pmc_x + _dk_pmc_w, _dk_pmc_y + _dk_pmc_h, false);
    draw_set_color(_dk_pmc_col);
    draw_rectangle(_dk_pmc_x, _dk_pmc_y, _dk_pmc_x + _dk_pmc_w, _dk_pmc_y + _dk_pmc_h, true);
    scr_draw_pmc_emblem(_dk_pmc_x + 3, _dk_pmc_y + 2, 16, _dk_pmc_col, _pmc_callsign);
    var _dk_pmc_sc = min(0.74, (_dk_pmc_w - 28) / max(1, string_width(_pmc_pill_txt)));
    draw_set_color(_dk_pmc_col);
    draw_text_transformed(_dk_pmc_x + 22, _dk_pmc_y + 3, _pmc_pill_txt, _dk_pmc_sc, _dk_pmc_sc, 0);
    draw_set_color(make_color_rgb(85, 120, 155));
    draw_text(_deck_x + _deck_w - 384, _dk_th_y + 4, "TAC-COM // OK");

    // Close Button (Top-Right)
    var _close_x = _deck_x + _deck_w - 110;
    var _close_y = _deck_y + 8;
    var _close_w = 95;
    var _close_h = 28;
    var _close_hov = (_mx >= _close_x && _mx <= _close_x + _close_w && _my >= _close_y && _my <= _close_y + _close_h);
    if (_close_hov && _click) {
        deployment_deck_active = false;
    }
    scr_draw_snes_button(_close_x, _close_y, _close_w, _close_h, "[X CLOSE]", _close_hov, false, make_color_rgb(220, 80, 80));

    // Direct RTB / Retreat Button from Deployment Deck
    var _rtb_x = _close_x - 145;
    var _rtb_y = _deck_y + 8;
    var _rtb_w = 135;
    var _rtb_h = 28;
    var _rtb_hov = (_mx >= _rtb_x && _mx <= _rtb_x + _rtb_w && _my >= _rtb_y && _my <= _rtb_y + _rtb_h);
    if (_rtb_hov && _click) {
        deployment_deck_active = false;
        if (is_flagship_siege_battle) {
            siege_retreat_toast_timer = 150;
            scr_audio_play_ui("cancel");
            add_log("CANNOT RETREAT - DEFEND THE HEPHAESTUS HULL!");
        } else if (room_exists(rm_hq_terminal)) {
            if (instance_exists(obj_GameManager)) obj_GameManager.active_combat_context = undefined;
            room_goto(rm_hq_terminal);
            exit;
        }
    }
    scr_draw_snes_button(_rtb_x, _rtb_y, _rtb_w, _rtb_h, is_flagship_siege_battle ? "[SIEGE: LOCKED]" : "[RTB: RETREAT]", _rtb_hov, false, make_color_rgb(230, 110, 50));

    // COLUMN 1: UNIT SLOTS (x: _deck_x + 16, w: 270)
    var _col1_x = _deck_x + 16;
    var _col1_y = _deck_y + 45;
    var _col1_w = 270;

    // Team Tabs
    var _tab_allied_hov = (_mx >= _col1_x && _mx <= _col1_x + 130 && _my >= _col1_y && _my <= _col1_y + 26);
    if (_tab_allied_hov && _click) deployment_selected_team = "ALLIED";
    scr_draw_snes_button(_col1_x, _col1_y, 130, 26, "ALLIED PMC (8)", _tab_allied_hov, (deployment_selected_team == "ALLIED"), make_color_rgb(80, 220, 255));

    var _tab_hostile_hov = (_mx >= _col1_x + 135 && _mx <= _col1_x + 265 && _my >= _col1_y && _my <= _col1_y + 26);
    if (_tab_hostile_hov && _click) deployment_selected_team = "HOSTILE";
    scr_draw_snes_button(_col1_x + 135, _col1_y, 130, 26, "HOSTILE OPFOR (8)", _tab_hostile_hov, (deployment_selected_team == "HOSTILE"), make_color_rgb(255, 100, 100));

    // Slots 0 to 7
    for (var s = 0; s < 8; s++) {
        var _slot_idx = (deployment_selected_team == "ALLIED") ? s : (s + 8);
        if (_slot_idx >= array_length(units)) break;
        var _su = units[_slot_idx];
        var _sy = _col1_y + 36 + (s * 75);
        var _sh = 70;
        var _shov = (_mx >= _col1_x && _mx <= _col1_x + _col1_w && _my >= _sy && _my <= _sy + _sh);
        var _ssel = (deployment_selected_slot == _slot_idx);

        if (_shov && _click) {
            deployment_selected_slot = _slot_idx;
        }

        draw_set_color(_ssel ? make_color_rgb(20, 48, 70) : (_shov ? make_color_rgb(16, 28, 42) : make_color_rgb(10, 16, 24)));
        draw_rectangle(_col1_x, _sy, _col1_x + _col1_w, _sy + _sh, false);
        draw_set_color(_ssel ? make_color_rgb(80, 220, 255) : make_color_rgb(32, 50, 72));
        draw_rectangle(_col1_x, _sy, _col1_x + _col1_w, _sy + _sh, true);

        draw_set_color(_ssel ? make_color_rgb(100, 230, 255) : c_white);
        draw_text(_col1_x + 8, _sy + 6, _su.callsign);
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text(_col1_x + 8, _sy + 26, "TYPE: " + string_upper(_su.mech_type) + " [" + string_upper(_su.move_type) + "]");

        var _f_tag = (_su.squad_type == "SUPER_ACE") ? "* [SUPER ACE]" : ("[" + string(_su.squad_members_count) + "x PLATOON]");
        var _f_col = (_su.squad_type == "SUPER_ACE") ? make_color_rgb(255, 215, 80) : make_color_rgb(80, 240, 140);
        draw_set_color(_f_col);
        draw_text(_col1_x + 8, _sy + 46, _f_tag + " | HP: " + string(_su.components.torso.max));
    }

    // COLUMN 2: CAD CHAMBER & CHASSIS SWAPPER (x: _deck_x + 300, w: 580)
    var _col2_x = _deck_x + 300;
    var _col2_y = _deck_y + 45;
    var _col2_w = 580;

    var _cur_slot_u = units[clamp(deployment_selected_slot, 0, array_length(units) - 1)];

    // CAD Chamber Viewport Box
    var _cad_h = 300;
    draw_set_color(make_color_rgb(8, 12, 18));
    draw_rectangle(_col2_x, _col2_y, _col2_x + _col2_w, _col2_y + _cad_h, false);
    draw_set_color(make_color_rgb(45, 75, 110));
    draw_rectangle(_col2_x, _col2_y, _col2_x + _col2_w, _col2_y + _cad_h, true);

    // Chamber Grid Lines & Concentric Rings
    var _cad_cx = _col2_x + (_col2_w * 0.5);
    var _cad_cy = _col2_y + 220;
    draw_set_color(make_color_rgb(18, 30, 46));
    draw_ellipse(_cad_cx - 140, _cad_cy - 45, _cad_cx + 140, _cad_cy + 45, true);
    draw_ellipse(_cad_cx - 90, _cad_cy - 28, _cad_cx + 90, _cad_cy + 28, true);
    draw_set_color(make_color_rgb(10, 20, 32));
    draw_ellipse(_cad_cx - 70, _cad_cy - 20, _cad_cx + 70, _cad_cy + 20, false);

    // Draw Live Animated Mobile Suit in CAD Chamber
    scr_draw_animated_mobile_suit(_cur_slot_u, _cad_cx, _cad_cy, 1.40, (deployment_facing == 0 || deployment_facing == 2) ? 1 : -1, deployment_anim_state, -1, _cur_slot_u.image_blend, (deployment_facing >= 2) ? "back" : "front");

    // Overhead Model Tag
    draw_set_color(make_color_rgb(100, 220, 255));
    draw_text(_col2_x + 14, _col2_y + 10, "LIVE 3D CAD PROJECTION // " + string_upper(_cur_slot_u.callsign));
    var _dir_labels = ["SOUTH-EAST SE (FRONT-RIGHT)", "SOUTH-WEST SW (FRONT-LEFT)", "NORTH-EAST NE (BACK-RIGHT)", "NORTH-WEST NW (BACK-LEFT)"];
    draw_set_color(make_color_rgb(255, 215, 100));
    draw_text(_col2_x + 14, _col2_y + 28, "HEADING: " + _dir_labels[deployment_facing]);

    // 4-Way Direction Facing Control Buttons
    var _fc_y = _col2_y + _cad_h + 10;
    var _dirs = [
        { label: "[SE]", face: 0 },
        { label: "[SW]", face: 1 },
        { label: "[NE]", face: 2 },
        { label: "[NW]", face: 3 }
    ];
    for (var d = 0; d < 4; d++) {
        var _fx = _col2_x + (d * 75);
        var _fhov = (_mx >= _fx && _mx <= _fx + 70 && _my >= _fc_y && _my <= _fc_y + 26);
        var _fsel = (deployment_facing == _dirs[d].face);
        if (_fhov && _click) {
            deployment_facing = _dirs[d].face;
            _cur_slot_u.facing = deployment_facing;
        }
        scr_draw_snes_button(_fx, _fc_y, 70, 26, _dirs[d].label, _fhov, _fsel, make_color_rgb(100, 220, 255));
    }

    // Animation Pose Selector Buttons
    var _anim_states = [
        { label: "[IDLE]", a_state: "idle" },
        { label: "[WALK]", a_state: "walk" },
        { label: "[FIRE]", a_state: "fire_rifle" },
        { label: "[HIT]", a_state: "hit" }
    ];
    for (var a = 0; a < 4; a++) {
        var _ax = _col2_x + 310 + (a * 66);
        var _ahov = (_mx >= _ax && _mx <= _ax + 62 && _my >= _fc_y && _my <= _fc_y + 26);
        var _asel = (deployment_anim_state == _anim_states[a].a_state);
        if (_ahov && _click) {
            deployment_anim_state = _anim_states[a].a_state;
        }
        scr_draw_snes_button(_ax, _fc_y, 62, 26, _anim_states[a].label, _ahov, _asel, make_color_rgb(180, 140, 255));
    }

    // Chassis Selector Controls
    var _swp_y = _fc_y + 36;
    var _prev_hov = (_mx >= _col2_x && _mx <= _col2_x + 130 && _my >= _swp_y && _my <= _swp_y + 28);
    if (_prev_hov && _click) {
        deployment_chassis_idx = (deployment_chassis_idx - 1 + array_length(chassis_swap_pool)) % array_length(chassis_swap_pool);
        swap_unit_chassis(deployment_selected_slot, chassis_swap_pool[deployment_chassis_idx]);
    }
    scr_draw_snes_button(_col2_x, _swp_y, 130, 28, "< PREV CHASSIS", _prev_hov, false, make_color_rgb(100, 220, 255));

    var _next_hov = (_mx >= _col2_x + _col2_w - 130 && _mx <= _col2_x + _col2_w && _my >= _swp_y && _my <= _swp_y + 28);
    if (_next_hov && _click) {
        deployment_chassis_idx = (deployment_chassis_idx + 1) % array_length(chassis_swap_pool);
        swap_unit_chassis(deployment_selected_slot, chassis_swap_pool[deployment_chassis_idx]);
    }
    scr_draw_snes_button(_col2_x + _col2_w - 130, _swp_y, 130, 28, "NEXT CHASSIS >", _next_hov, false, make_color_rgb(100, 220, 255));

    // Active Chassis Title in Middle
    draw_set_color(c_white);
    draw_text(_col2_x + 145, _swp_y + 6, string_upper(_cur_slot_u.mech_type) + " (" + string(deployment_chassis_idx + 1) + "/" + string(array_length(chassis_swap_pool)) + ")");

    // Quick Pick Custom Combinations Archetypes
    var _arche_y = _swp_y + 38;
    var _archetypes = [
        { label: "[BIPED HEAVY]", idx: 0 },
        { label: "[HOVER SNIPER]", idx: 1 },
        { label: "[TREAD SIEGE]", idx: 2 },
        { label: "[AERO STRIKER]", idx: 3 }
    ];
    for (var k = 0; k < 4; k++) {
        var _kx = _col2_x + (k * 142);
        var _khov = (_mx >= _kx && _mx <= _kx + 138 && _my >= _arche_y && _my <= _arche_y + 26);
        if (_khov && _click) {
            deployment_chassis_idx = _archetypes[k].idx;
            swap_unit_chassis(deployment_selected_slot, chassis_swap_pool[deployment_chassis_idx]);
        }
        scr_draw_snes_button(_kx, _arche_y, 138, 26, _archetypes[k].label, _khov, (deployment_chassis_idx == _archetypes[k].idx), make_color_rgb(255, 200, 80));
    }

    // Formation Doctrine Toggle Button
    var _form_y = _arche_y + 36;
    var _is_ace = (_cur_slot_u.squad_type == "SUPER_ACE");
    var _form_label = _is_ace ? "* FORMATION: [1-MECH SUPER ACE] (CLICK FOR 3-MECH PLATOON)" : "FORMATION: [3-MECH MASS-PRODUCTION PLATOON] (CLICK FOR ACE)";
    var _form_hov = (_mx >= _col2_x && _mx <= _col2_x + _col2_w && _my >= _form_y && _my <= _form_y + 30);
    if (_form_hov && _click) {
        if (_is_ace) {
            _cur_slot_u.squad_type = "PLATOON_3";
            _cur_slot_u.squad_members_count = 3;
            _cur_slot_u.squad_max_count = 3;
        } else {
            _cur_slot_u.squad_type = "SUPER_ACE";
            _cur_slot_u.squad_members_count = 1;
            _cur_slot_u.squad_max_count = 1;
        }
    }
    scr_draw_snes_button(_col2_x, _form_y, _col2_w, 30, _form_label, _form_hov, _is_ace, _is_ace ? make_color_rgb(255, 215, 80) : make_color_rgb(80, 240, 140));

    // Telemetry Summary Card
    var _spec_y = _form_y + 40;
    var _spec_max_w = _col2_w - 32;
    scr_draw_snes_panel(_col2_x, _spec_y, _col2_w, 136, "CHASSIS SPECIFICATIONS // BATTLE READINESS", make_color_rgb(140, 180, 220), false, 0.03);
    draw_set_color(make_color_rgb(180, 220, 255));
    var _sp_l1 = "PROPULSION: " + string_upper(_cur_slot_u.move_type) + " | SPACE ADAPTED: " + (_cur_slot_u.space_adapted ? "YES (NO SPACE PENALTY)" : "NO (1 AP PENALTY)");
    var _sp_sc1 = min(0.90, _spec_max_w / max(1, string_width(_sp_l1)));
    draw_text_transformed(_col2_x + 16, _spec_y + 36, _sp_l1, _sp_sc1, 0.90, 0);

    var _sp_l2 = "ARMOR INTEGRITY: " + string(_cur_slot_u.components.torso.max) + " HP | ACCURACY: " + string(_cur_slot_u.accuracy) + "% | EVASION: " + string(_cur_slot_u.evasion) + "%";
    var _sp_sc2 = min(0.90, _spec_max_w / max(1, string_width(_sp_l2)));
    draw_text_transformed(_col2_x + 16, _spec_y + 54, _sp_l2, _sp_sc2, 0.90, 0);

    var _sp_l3 = "MOVE RANGE: " + string(_cur_slot_u[$ "move_range"] ?? 5) + " HEX | REACTOR EN: " + string(_cur_slot_u[$ "max_en"] ?? 140) + " EN";
    var _sp_sc3 = min(0.90, _spec_max_w / max(1, string_width(_sp_l3)));
    draw_text_transformed(_col2_x + 16, _spec_y + 72, _sp_l3, _sp_sc3, 0.90, 0);

    draw_set_color(make_color_rgb(240, 210, 120));
    var _sp_l4 = "TERRAIN EFFICIENCY: Road (1 MV) | Rubble (" + string(get_terrain_move_cost(_cur_slot_u, 0, 0, 1, 0)) + " MV) | Water (" + string(get_terrain_move_cost(_cur_slot_u, 0, 0, 2, 0)) + " MV)";
    var _sp_sc4 = min(0.90, _spec_max_w / max(1, string_width(_sp_l4)));
    draw_text_transformed(_col2_x + 16, _spec_y + 90, _sp_l4, _sp_sc4, 0.90, 0);

    if (variable_struct_exists(_cur_slot_u, "has_affinity_match") && _cur_slot_u.has_affinity_match) {
        draw_set_color(make_color_rgb(255, 215, 80));
        var _sp_l5 = "[FRAME AFFINITY: RESONANCE (+8% ACC/EVA, +1 MOVE)]";
        var _sp_sc5 = min(0.90, _spec_max_w / max(1, string_width(_sp_l5)));
        draw_text_transformed(_col2_x + 16, _spec_y + 108, _sp_l5, _sp_sc5, 0.90, 0);
    }

    // COLUMN 3: THEATER MAP SELECTION & LAUNCH (x: _deck_x + 900, w: 380)
    var _col3_x = _deck_x + 900;
    var _col3_y = _deck_y + 45;
    var _col3_w = _deck_w - 920;

    draw_set_color(make_color_rgb(100, 220, 255));
    draw_text(_col3_x, _col3_y, "OPERATIONAL THEATER SELECTION (24 MAPS):");

    // Category Filter Tabs
    var _filter_tabs = [
        { label: "ALL (24)", key: "ALL", w: 86 },
        { label: "EARTH (10)", key: "EARTH", w: 90 },
        { label: "SPACE (10)", key: "SPACE", w: 90 },
        { label: "TEST (4)", key: "TEST", w: 86 }
    ];
    var _cur_tab_x = _col3_x;
    var _map_tab_y = _col3_y + 20;
    for (var t = 0; t < array_length(_filter_tabs); t++) {
        var _ft = _filter_tabs[t];
        var _thov = (_mx >= _cur_tab_x && _mx <= _cur_tab_x + _ft.w && _my >= _map_tab_y && _my <= _map_tab_y + 22);
        var _tsel = (deployment_map_filter == _ft.key);
        if (_thov && _click) {
            deployment_map_filter = _ft.key;
            deployment_map_page = 0;
        }
        scr_draw_snes_button(_cur_tab_x, _map_tab_y, _ft.w, 22, _ft.label, _thov, _tsel, make_color_rgb(100, 220, 255));
        _cur_tab_x += _ft.w + 6;
    }

    // Filter maps array
    var _filtered_maps = [];
    for (var m = 0; m < array_length(map_definitions); m++) {
        var _md = map_definitions[m];
        if (deployment_map_filter == "ALL" || _md.category == deployment_map_filter) {
            array_push(_filtered_maps, _md);
        }
    }

    var _total_maps = array_length(_filtered_maps);
    var _total_pages = max(1, ceil(_total_maps / 4));
    deployment_map_page = clamp(deployment_map_page, 0, _total_pages - 1);

    // Pagination Controls Bar
    var _pg_y = _col3_y + 46;
    var _p_prev_hov = (_mx >= _col3_x && _mx <= _col3_x + 75 && _my >= _pg_y && _my <= _pg_y + 22);
    if (_p_prev_hov && _click && deployment_map_page > 0) {
        deployment_map_page--;
    }
    scr_draw_snes_button(_col3_x, _pg_y, 75, 22, "< PREV", _p_prev_hov, false, make_color_rgb(100, 220, 255));

    var _p_next_hov = (_mx >= _col3_x + _col3_w - 75 && _mx <= _col3_x + _col3_w && _my >= _pg_y && _my <= _pg_y + 22);
    if (_p_next_hov && _click && deployment_map_page < _total_pages - 1) {
        deployment_map_page++;
    }
    scr_draw_snes_button(_col3_x + _col3_w - 75, _pg_y, 75, 22, "NEXT >", _p_next_hov, false, make_color_rgb(100, 220, 255));

    draw_set_color(make_color_rgb(255, 215, 100));
    draw_text(_col3_x + 95, _pg_y + 3, "PAGE " + string(deployment_map_page + 1) + " / " + string(_total_pages) + " (" + string(_total_maps) + " THEATERS)");

    // Render 4 Map Cards for Current Page
    var _start_idx = deployment_map_page * 4;
    for (var i = 0; i < 4; i++) {
        var _idx = _start_idx + i;
        if (_idx >= _total_maps) break;
        var _md = _filtered_maps[_idx];
        var _my_card = _col3_y + 74 + (i * 112);
        var _mh_card = 106;
        var _m_hov = (_mx >= _col3_x && _mx <= _col3_x + _col3_w && _my >= _my_card && _my <= _my_card + _mh_card);
        var _m_sel = (current_map_id == _md.id);

        if (_m_hov && _click) {
            load_map(_md.id);
        }

        draw_set_color(_m_sel ? make_color_rgb(24, 46, 68) : (_m_hov ? make_color_rgb(16, 26, 38) : make_color_rgb(10, 16, 24)));
        draw_rectangle(_col3_x, _my_card, _col3_x + _col3_w, _my_card + _mh_card, false);
        draw_set_color(_m_sel ? make_color_rgb(80, 220, 255) : make_color_rgb(40, 60, 85));
        draw_rectangle(_col3_x, _my_card, _col3_x + _col3_w, _my_card + _mh_card, true);

        draw_set_color(_m_sel ? make_color_rgb(100, 240, 255) : c_white);
        var _m_title = "MAP " + string(_md.id + 1) + ": " + _md.name;
        var _m_tsc = min(0.95, (_col3_w - 20) / max(1, string_width(_m_title)));
        draw_text_transformed(_col3_x + 10, _my_card + 6, _m_title, _m_tsc, 0.95, 0);

        draw_set_color(make_color_rgb(255, 200, 80));
        draw_text(_col3_x + 10, _my_card + 24, string_copy(_md.theater, 1, 20) + " [" + _md.category + "] | " + string(_md.gravity) + "G");

        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_col3_x + 10, _my_card + 42, _md.desc, 16, _col3_w - 20);

        draw_set_color(make_color_rgb(80, 220, 140));
        var _m_amb_sc = min(0.84, (_col3_w - 20) / max(1, string_width(_md.ambient_tag)));
        draw_text_transformed(_col3_x + 10, _my_card + 84, _md.ambient_tag, _m_amb_sc, 0.84, 0);
    }

    // Deploy / Launch Button
    var _lnch_x = _col3_x;
    var _lnch_y = _col3_y + 530;
    var _lnch_w = _col3_w;
    var _lnch_h = 60;
    var _lnch_hov = (_mx >= _lnch_x && _mx <= _lnch_x + _lnch_w && _my >= _lnch_y && _my <= _lnch_y + _lnch_h);
    if (_lnch_hov && _click) {
        deployment_deck_active = false;
        state = COMBAT_STATE.PLAYER_PHASE;
        select_unit(0);
        add_log("[DEPLOYMENT COMPLETE] Battlegroup deployed to " + map_definitions[current_map_id].name);
    }
    scr_draw_snes_button(_lnch_x, _lnch_y, _lnch_w, _lnch_h, ">> DEPLOY TO BATTLEFIELD <<", _lnch_hov, false, make_color_rgb(80, 255, 140));
}


// =========================================================================
// 7B. SRW SPLIT-SCREEN PRE-BATTLE FORECAST SCREEN (Player & Enemy Phase)
// =========================================================================
if (state == COMBAT_STATE.BATTLE_FORECAST && battle_forecast.active && !is_undefined(battle_forecast.attacker) && !is_undefined(battle_forecast.defender)) {
    var _bf_blocked = show_settings_modal || show_help_modal || (instance_exists(obj_DebugManager) && obj_DebugManager.is_open);
    var _bf_click = _click && !_bf_blocked;
    var _bf_skip = (variable_struct_exists(battle_forecast, "just_opened") && battle_forecast.just_opened);

    draw_set_alpha(0.74);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _is_ep = battle_forecast.is_enemy_phase;
    var _fa = battle_forecast.attacker;
    var _fd = battle_forecast.defender;
    var _fw = battle_forecast.weapon;
    var _fdist = battle_forecast.dist;
    var _cnt_opts = battle_forecast.counter_options;
    var _cnt_idx = battle_forecast.counter_sel_idx;
    var _cnt_w = (_cnt_idx >= 0 && _cnt_idx < array_length(_cnt_opts)) ? _cnt_opts[_cnt_idx] : undefined;

    var _left_u  = _is_ep ? _fa : _fd; // ENEMY (Left)
    var _right_u = _is_ep ? _fd : _fa; // PLAYER (Right)

    var _fm_w = min(940, _gw - 60);
    var _fm_h = 446;
    var _fm_x = floor((_gw - _fm_w) * 0.5);
    var _fm_y = floor((_gh - _fm_h) * 0.5);
    var _card_w = floor((_fm_w - 64) * 0.5);
    var _card_h = 286;
    var _lx = _fm_x + 20;
    var _rx = _fm_x + _fm_w - _card_w - 20;
    var _cy = _fm_y + 42;
    var _act_by = _cy + _card_h + 16;

    // Dynamically preview hovered reaction button on Enemy Phase (COUNTER / EVADE / DEFEND)
    var _preview_react = _is_ep ? battle_forecast.reaction_mode : "COUNTER";
    if (_is_ep && !_bf_blocked) {
        var _has_cnt_hov = (array_length(_cnt_opts) > 0);
        var _hx_c = _fm_x + 20;
        var _hx_e = _hx_c + 190 + 14;
        var _hx_d = _hx_e + 215 + 14;
        if (_has_cnt_hov && _mx >= _hx_c && _mx <= _hx_c + 190 && _my >= _act_by && _my <= _act_by + 42) _preview_react = "COUNTER";
        else if (_mx >= _hx_e && _mx <= _hx_e + 215 && _my >= _act_by && _my <= _act_by + 42) _preview_react = "EVADE";
        else if (_mx >= _hx_d && _mx <= _hx_d + 220 && _my >= _act_by && _my <= _act_by + 42) _preview_react = "DEFEND";
    }

    var _atk_pv = calc_forecast_preview(_fa, _fd, _fw, _fdist, false, _preview_react);
    var _cnt_pv = is_struct(_cnt_w) ? calc_forecast_preview(_fd, _fa, _cnt_w, _fdist, false, "COUNTER") : { hit_pct: 0, crit_pct: 0, dmg: 0 };

    var _enemy_wpn  = _is_ep ? _fw : _cnt_w;
    var _player_wpn = _is_ep ? _cnt_w : _fw;
    var _enemy_pv   = _is_ep ? _atk_pv : _cnt_pv;
    var _player_pv  = _is_ep ? _cnt_pv : _atk_pv;
    var _enemy_inc  = _is_ep ? (is_struct(_cnt_w) && _preview_react == "COUNTER" ? _cnt_pv.dmg : 0) : _atk_pv.dmg;
    var _player_inc = _is_ep ? _atk_pv.dmg : (is_struct(_cnt_w) ? _cnt_pv.dmg : 0);

    var _fm_title = _is_ep ? "PRE-BATTLE FORECAST // ENEMY PHASE DEFENSE" : "PRE-BATTLE FORECAST // PLAYER ATTACK CONFIRMATION";
    scr_draw_snes_panel(_fm_x, _fm_y, _fm_w, _fm_h, _fm_title, _is_ep ? make_color_rgb(255, 95, 95) : make_color_rgb(90, 225, 255), true, 0.05);

    var _pulse_a = 0.45 + 0.45 * sin(current_time * 0.012);

    // --- LEFT CARD: ENEMY ---
    draw_set_color(make_color_rgb(28, 16, 20));
    draw_rectangle(_lx, _cy, _lx + _card_w, _cy + _card_h, false);
    draw_set_color(make_color_rgb(235, 75, 80));
    draw_rectangle(_lx, _cy, _lx + _card_w, _cy + _card_h, true);
    draw_set_color(make_color_rgb(255, 110, 110));
    draw_text_transformed(_lx + 12, _cy + 8, "ENEMY // " + string_upper(_left_u.callsign), 0.90, 0.90, 0);
    draw_set_color(make_color_rgb(210, 175, 180));
    draw_text_transformed(_lx + 12, _cy + 28, "PILOT: " + _left_u.pilot_name + "  |  WILL: " + string(_left_u[$ "will"] ?? 100) + "  |  EN: " + string(floor(_left_u[$ "en"] ?? 140)), 0.76, 0.76, 0);

    var _l_spr = get_unit_sprite(_left_u);
    if (is_numeric(_l_spr) && _l_spr != noone && sprite_exists(_l_spr)) {
        draw_sprite_ext(_l_spr, 0, _lx + _card_w - 58, _cy + 104, 0.55, 0.55, 0, _left_u.image_blend, 1.0);
    }

    var _lhp_cur = max(0, floor(_left_u.components.torso.cur));
    var _lhp_max = max(1, floor(_left_u.components.torso.max));
    var _lhp_after = max(0, _lhp_cur - _enemy_inc);
    var _lbar_w = _card_w - 130;
    draw_set_color(c_white);
    draw_text_transformed(_lx + 12, _cy + 52, "HP: " + string(_lhp_cur) + " -> " + string(_lhp_after) + " / " + string(_lhp_max), 0.78, 0.78, 0);
    draw_set_color(make_color_rgb(18, 22, 28));
    draw_rectangle(_lx + 12, _cy + 70, _lx + 12 + _lbar_w, _cy + 84, false);
    draw_set_color(make_color_rgb(65, 225, 110));
    draw_rectangle(_lx + 12, _cy + 70, _lx + 12 + floor(_lbar_w * (_lhp_after / _lhp_max)), _cy + 84, false);
    if (_enemy_inc > 0 && _lhp_cur > _lhp_after) {
        draw_set_alpha(_pulse_a);
        draw_set_color(make_color_rgb(255, 70, 65));
        draw_rectangle(_lx + 12 + floor(_lbar_w * (_lhp_after / _lhp_max)), _cy + 70, _lx + 12 + floor(_lbar_w * (_lhp_cur / _lhp_max)), _cy + 84, false);
        draw_set_alpha(1.0);
    }
    draw_set_color(make_color_rgb(180, 90, 95));
    draw_rectangle(_lx + 12, _cy + 70, _lx + 12 + _lbar_w, _cy + 84, true);

    draw_set_color(make_color_rgb(255, 210, 110));
    if (is_struct(_enemy_wpn)) {
        var _ew_pm = (_enemy_wpn[$ "post_move"] ?? true) ? " [P]" : "";
        draw_text_transformed(_lx + 12, _cy + 114, (_is_ep ? "ATTACK: " : "PLANNED COUNTER: ") + string_upper(_enemy_wpn.short_name) + _ew_pm, 0.80, 0.80, 0);
        draw_set_color(make_color_rgb(245, 230, 235));
        draw_text_transformed(_lx + 12, _cy + 140, "HIT:  " + string(_enemy_pv.hit_pct) + "%", 0.90, 0.90, 0);
        draw_text_transformed(_lx + 12, _cy + 162, "CRIT: " + string(_enemy_pv.crit_pct) + "%", 0.90, 0.90, 0);
        draw_set_color(make_color_rgb(255, 130, 110));
        draw_text_transformed(_lx + 12, _cy + 184, "DAMAGE: " + string(_enemy_pv.dmg), 0.92, 0.92, 0);
    } else {
        var _no_cnt_reason = "OUT OF RANGE / CANNOT COUNTER";
        if (is_array(_left_u.weapons) && array_length(_left_u.weapons) > 0) {
            var _chk_f = can_unit_use_weapon(_left_u, _left_u.weapons[0], _fdist, _right_u, true);
            if (!_chk_f.ok) _no_cnt_reason = _chk_f.reason;
        }
        draw_text_transformed(_lx + 12, _cy + 114, "PLANNED COUNTER: NONE", 0.82, 0.82, 0);
        draw_set_color(make_color_rgb(175, 145, 150));
        draw_text_transformed(_lx + 12, _cy + 142, "STATUS: " + _no_cnt_reason, 0.78, 0.78, 0);
        draw_text_transformed(_lx + 12, _cy + 168, "HIT: --%   CRIT: --%   DMG: --", 0.78, 0.78, 0);
    }
    var _l_cov = grid_cover[_left_u.grid_c][_left_u.grid_r];
    draw_set_color(make_color_rgb(175, 195, 215));
    draw_text_transformed(_lx + 12, _cy + 230, "TERRAIN: ELEV " + string(_left_u.elev) + (_l_cov == 2 ? " | HEAVY COVER" : (_l_cov == 1 ? " | LIGHT COVER" : " | OPEN")), 0.74, 0.74, 0);
    draw_text_transformed(_lx + 12, _cy + 252, "RANGE: " + string(_fdist) + " HEX" + ((_left_u[$ "braced"] ?? false) ? " | BRACED (0.60x)" : ""), 0.74, 0.74, 0);

    // --- RIGHT CARD: PLAYER ---
    draw_set_color(make_color_rgb(14, 24, 36));
    draw_rectangle(_rx, _cy, _rx + _card_w, _cy + _card_h, false);
    draw_set_color(make_color_rgb(80, 215, 255));
    draw_rectangle(_rx, _cy, _rx + _card_w, _cy + _card_h, true);
    draw_set_color(make_color_rgb(100, 230, 255));
    draw_text_transformed(_rx + 12, _cy + 8, "PLAYER // " + string_upper(_right_u.callsign), 0.90, 0.90, 0);
    draw_set_color(make_color_rgb(175, 210, 235));
    draw_text_transformed(_rx + 12, _cy + 28, "PILOT: " + _right_u.pilot_name + "  |  WILL: " + string(_right_u[$ "will"] ?? 100) + "  |  EN: " + string(floor(_right_u[$ "en"] ?? 140)), 0.76, 0.76, 0);

    var _r_spr = get_unit_sprite(_right_u);
    if (is_numeric(_r_spr) && _r_spr != noone && sprite_exists(_r_spr)) {
        draw_sprite_ext(_r_spr, 0, _rx + _card_w - 58, _cy + 104, -0.55, 0.55, 0, _right_u.image_blend, 1.0);
    }

    var _rhp_cur = max(0, floor(_right_u.components.torso.cur));
    var _rhp_max = max(1, floor(_right_u.components.torso.max));
    var _rhp_after = max(0, _rhp_cur - _player_inc);
    var _rbar_w = _card_w - 130;
    draw_set_color(c_white);
    draw_text_transformed(_rx + 12, _cy + 52, "HP: " + string(_rhp_cur) + " -> " + string(_rhp_after) + " / " + string(_rhp_max), 0.78, 0.78, 0);
    draw_set_color(make_color_rgb(18, 22, 28));
    draw_rectangle(_rx + 12, _cy + 70, _rx + 12 + _rbar_w, _cy + 84, false);
    draw_set_color(make_color_rgb(65, 225, 110));
    draw_rectangle(_rx + 12, _cy + 70, _rx + 12 + floor(_rbar_w * (_rhp_after / _rhp_max)), _cy + 84, false);
    if (_player_inc > 0 && _rhp_cur > _rhp_after) {
        draw_set_alpha(_pulse_a);
        draw_set_color(make_color_rgb(255, 70, 65));
        draw_rectangle(_rx + 12 + floor(_rbar_w * (_rhp_after / _rhp_max)), _cy + 70, _rx + 12 + floor(_rbar_w * (_rhp_cur / _rhp_max)), _cy + 84, false);
        draw_set_alpha(1.0);
    }
    draw_set_color(make_color_rgb(80, 180, 220));
    draw_rectangle(_rx + 12, _cy + 70, _rx + 12 + _rbar_w, _cy + 84, true);

    draw_set_color(make_color_rgb(255, 220, 90));
    if (_is_ep) {
        if (_preview_react == "COUNTER" && is_struct(_player_wpn)) {
            var _pw_pm = (_player_wpn[$ "post_move"] ?? true) ? " [P]" : "";
            draw_text_transformed(_rx + 12, _cy + 114, "COUNTER: " + string_upper(_player_wpn.short_name) + _pw_pm, 0.80, 0.80, 0);
            draw_set_color(make_color_rgb(225, 245, 255));
            draw_text_transformed(_rx + 12, _cy + 140, "HIT:  " + string(_player_pv.hit_pct) + "%", 0.90, 0.90, 0);
            draw_text_transformed(_rx + 12, _cy + 162, "CRIT: " + string(_player_pv.crit_pct) + "%", 0.90, 0.90, 0);
            draw_set_color(make_color_rgb(90, 245, 160));
            draw_text_transformed(_rx + 12, _cy + 184, "DAMAGE: " + string(_player_pv.dmg), 0.92, 0.92, 0);
        } else if (_preview_react == "EVADE") {
            draw_text_transformed(_rx + 12, _cy + 114, "REACTION: EVADE (0.50x ENEMY HIT%)", 0.80, 0.80, 0);
            draw_set_color(make_color_rgb(130, 225, 255));
            draw_text_transformed(_rx + 12, _cy + 144, "NO COUNTER (EVADE) - thruster dodge.", 0.78, 0.78, 0);
        } else {
            draw_text_transformed(_rx + 12, _cy + 114, "REACTION: DEFEND (0.50x ENEMY DMG)", 0.80, 0.80, 0);
            draw_set_color(make_color_rgb(130, 240, 190));
            draw_text_transformed(_rx + 12, _cy + 144, "NO COUNTER (DEFEND) - shield brace.", 0.78, 0.78, 0);
        }
    } else {
        var _pw_pm2 = (_player_wpn[$ "post_move"] ?? true) ? " [P]" : "";
        draw_text_transformed(_rx + 12, _cy + 114, "WEAPON: " + string_upper(_player_wpn.short_name) + _pw_pm2, 0.80, 0.80, 0);
        draw_set_color(make_color_rgb(225, 245, 255));
        draw_text_transformed(_rx + 12, _cy + 140, "HIT:  " + string(_player_pv.hit_pct) + "%", 0.90, 0.90, 0);
        draw_text_transformed(_rx + 12, _cy + 162, "CRIT: " + string(_player_pv.crit_pct) + "%", 0.90, 0.90, 0);
        draw_set_color(make_color_rgb(90, 245, 160));
        draw_text_transformed(_rx + 12, _cy + 184, "DAMAGE: " + string(_player_pv.dmg), 0.92, 0.92, 0);
    }
    var _r_cov = grid_cover[_right_u.grid_c][_right_u.grid_r];
    var _sup_cnt = max(0, is_array(battle_forecast.atk_stack) ? array_length(battle_forecast.atk_stack) - 1 : 0);
    draw_set_color(make_color_rgb(175, 210, 235));
    draw_text_transformed(_rx + 12, _cy + 230, "TERRAIN: ELEV " + string(_right_u.elev) + (_r_cov == 2 ? " | HEAVY COVER" : (_r_cov == 1 ? " | LIGHT COVER" : " | OPEN")), 0.74, 0.74, 0);
    draw_text_transformed(_rx + 12, _cy + 252, "SUPPORT: " + (_sup_cnt > 0 ? (string(_sup_cnt) + " STACK WINGMEN") : "SOLO UNIT"), 0.74, 0.74, 0);

    // --- BOTTOM ACTION STRIP ---
    if (!_is_ep) {
        var _cp_twin_f = get_twin_attack_partner(_fa, _fd);
        var _show_tw = (_cp_twin_f.eligible && !is_undefined(_cp_twin_f.partner));
        var _pbtns = [
            { id: "START", lbl: "START BATTLE [ENTER]", col: make_color_rgb(75, 240, 140), w: 220 },
            { id: "ANIM",  lbl: "DUELS: " + get_duel_mode_label(false), col: make_color_rgb(100, 210, 255), w: 200 },
            { id: "CANCEL",lbl: "CANCEL [ESC]", col: make_color_rgb(220, 95, 95), w: 170 }
        ];
        if (_show_tw) {
            array_insert(_pbtns, 1, { id: "TWIN", lbl: "[T] TWIN ATTACK (-" + string(_cp_twin_f.sp_cost) + " SP)", col: make_color_rgb(255, 215, 75), w: 230 });
        }
        var _tot_bw = 0;
        for (var _bi = 0; _bi < array_length(_pbtns); _bi++) _tot_bw += _pbtns[_bi].w;
        _tot_bw += (array_length(_pbtns) - 1) * 14;
        var _bx0 = _fm_x + floor((_fm_w - _tot_bw) * 0.5);
        for (var _bi2 = 0; _bi2 < array_length(_pbtns); _bi2++) {
            var _pb = _pbtns[_bi2];
            var _pbh = (!_bf_blocked && _mx >= _bx0 && _mx <= _bx0 + _pb.w && _my >= _act_by && _my <= _act_by + 42);
            if (!_bf_skip && _pbh && _bf_click) {
                if (_pb.id == "ANIM") {
                    toggle_duel_animations();
                } else {
                    resolve_battle_forecast(_pb.id);
                }
            }
            scr_draw_snes_button(_bx0, _act_by, _pb.w, 42, _pb.lbl, _pbh, false, _pb.col);
            _bx0 += _pb.w + 14;
        }
        draw_set_halign(fa_center);
        draw_set_color(make_color_rgb(160, 185, 210));
        draw_text_transformed(_fm_x + floor(_fm_w * 0.5), _act_by + 56, "[ENTER] START BATTLE  |  [C] TOGGLE ANIMATION  |  [ESC / R-CLICK] CANCEL", 0.76, 0.76, 0);
        draw_set_halign(fa_left);
    } else {
        // Enemy Phase Defense Strip: COUNTER (< weapon >), EVADE, DEFEND, ANIMATION: ON/OFF (NO CANCEL)
        var _has_cnt_opt = (array_length(_cnt_opts) > 0);
        var _cnt_y = _act_by;
        if (_has_cnt_opt && array_length(_cnt_opts) > 1) {
            var _prev_x = _fm_x + 20;
            var _next_x = _fm_x + 220;
            var _phov = (!_bf_blocked && _mx >= _prev_x && _mx <= _prev_x + 32 && _my >= _cnt_y - 34 && _my <= _cnt_y - 6);
            var _nhov = (!_bf_blocked && _mx >= _next_x && _mx <= _next_x + 32 && _my >= _cnt_y - 34 && _my <= _cnt_y - 6);
            if (!_bf_skip && _phov && _bf_click) {
                battle_forecast.counter_sel_idx = (_cnt_idx - 1 + array_length(_cnt_opts)) % array_length(_cnt_opts);
                battle_forecast.reaction_mode = "COUNTER";
                scr_audio_play_ui("tab");
            }
            if (!_bf_skip && _nhov && _bf_click) {
                battle_forecast.counter_sel_idx = (_cnt_idx + 1) % array_length(_cnt_opts);
                battle_forecast.reaction_mode = "COUNTER";
                scr_audio_play_ui("tab");
            }
            scr_draw_snes_button(_prev_x, _cnt_y - 34, 32, 26, "<", _phov, false, make_color_rgb(120, 210, 255));
            draw_set_color(make_color_rgb(255, 220, 100));
            draw_text_transformed(_prev_x + 40, _cnt_y - 28, "WPN " + string(_cnt_idx + 1) + "/" + string(array_length(_cnt_opts)), 0.78, 0.78, 0);
            scr_draw_snes_button(_next_x, _cnt_y - 34, 32, 26, ">", _nhov, false, make_color_rgb(120, 210, 255));
        }
        var _ebtns = [
            { id: "COUNTER", lbl: _has_cnt_opt ? "[1] COUNTER" : "[1] NO COUNTER", enabled: _has_cnt_opt, col: _has_cnt_opt ? make_color_rgb(255, 195, 70) : make_color_rgb(95, 100, 110), w: 190 },
            { id: "EVADE",   lbl: "[2] EVADE (0.5x HIT)", enabled: true, col: make_color_rgb(85, 220, 255), w: 215 },
            { id: "DEFEND",  lbl: "[3] DEFEND (0.5x DMG)", enabled: true, col: make_color_rgb(85, 235, 165), w: 220 },
            { id: "ANIM",    lbl: "DUELS: " + get_duel_mode_label(false), enabled: true, col: make_color_rgb(160, 200, 240), w: 200 }
        ];
        var _ebx = _fm_x + 20;
        for (var _ei = 0; _ei < array_length(_ebtns); _ei++) {
            var _eb = _ebtns[_ei];
            var _ebh = (_eb.enabled && !_bf_blocked && _mx >= _ebx && _mx <= _ebx + _eb.w && _my >= _act_by && _my <= _act_by + 42);
            if (!_bf_skip && _ebh && _bf_click) {
                if (_eb.id == "ANIM") {
                    toggle_duel_animations();
                } else {
                    battle_forecast.reaction_mode = _eb.id;
                    resolve_battle_forecast(_eb.id);
                }
            }
            var _e_act = (battle_forecast.reaction_mode == _eb.id);
            scr_draw_snes_button(_ebx, _act_by, _eb.w, 42, _eb.lbl, _ebh, _e_act, _eb.col);
            _ebx += _eb.w + 14;
        }
        draw_set_halign(fa_center);
        draw_set_color(make_color_rgb(230, 175, 175));
        draw_text_transformed(_fm_x + floor(_fm_w * 0.5), _act_by + 56, "[1] COUNTER (< / > CYCLE WEAPON)  |  [2] EVADE  |  [3] DEFEND  |  [C] ANIMATION", 0.76, 0.76, 0);
        draw_set_halign(fa_left);
    }
    if (_bf_skip && !_bf_blocked) battle_forecast.just_opened = false;
}


// =========================================================================
// 8. SYSTEM CONFIGURATION & TACTICAL AUDIO MODAL (LEAD AUDIO ENGINEER SPEC)
// =========================================================================
if (show_settings_modal) {
    // 1. Full Screen Backdrop Dimmer
    draw_set_alpha(0.80);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    // 2. Modal Dimensions (800x588 centered dynamically)
    var _mw = 800;
    var _mh = 588;
    var _mx0 = floor((_gw - _mw) / 2);
    var _my0 = floor((_gh - _mh) / 2);

    if (variable_instance_exists(id, "battle_save_modal_mode") && battle_save_modal_mode != "") {
        var _sm_w = 680;
        var _sm_h = 440;
        var _sm_x = floor((_gw - _sm_w) * 0.5);
        var _sm_y = floor((_gh - _sm_h) * 0.5);
        var _is_sv_m = (battle_save_modal_mode == "SAVE");
        scr_draw_snes_panel(_sm_x, _sm_y, _sm_w, _sm_h, _is_sv_m ? "SOVEREIGN ARCHIVE // SAVE CAMPAIGN SLOT" : "SOVEREIGN ARCHIVE // LOAD CAMPAIGN SLOT", _is_sv_m ? make_color_rgb(80, 240, 140) : make_color_rgb(0, 220, 255), true, 0.04);

        var _slot_labels = ["AUTOSAVE (END-OF-TURN)", "MANUAL SLOT 1", "MANUAL SLOT 2", "MANUAL SLOT 3"];
        var _slot_files  = ["pmc_autosave.json", "pmc_save_slot_1.json", "pmc_save_slot_2.json", "pmc_save_slot_3.json"];
        for (var _bsi = 0; _bsi < 4; _bsi++) {
            var _bsy = _sm_y + 54 + _bsi * 76;
            var _bmeta = (_bsi < array_length(battle_save_slot_cache)) ? battle_save_slot_cache[_bsi] : { exists: false };
            var _brow_can = _is_sv_m ? (_bsi > 0) : _bmeta.exists;
            var _brow_hov = (_brow_can && point_in_rectangle(_mx, _my, _sm_x + 22, _bsy, _sm_x + _sm_w - 22, _bsy + 66));

            draw_set_color(_brow_hov ? make_color_rgb(24, 52, 76) : make_color_rgb(14, 22, 32));
            draw_rectangle(_sm_x + 22, _bsy, _sm_x + _sm_w - 22, _bsy + 66, false);
            draw_set_color(_brow_hov ? make_color_rgb(100, 235, 255) : (_bmeta.exists ? make_color_rgb(65, 115, 160) : make_color_rgb(45, 55, 70)));
            draw_rectangle(_sm_x + 22, _bsy, _sm_x + _sm_w - 22, _bsy + 66, true);

            draw_set_color(_bsi == 0 ? make_color_rgb(255, 215, 75) : c_white);
            draw_text_transformed(_sm_x + 36, _bsy + 8, _slot_labels[_bsi], 0.90, 0.90, 0);

            if (_bmeta.exists) {
                var _bts_meta = string(variable_struct_get(_bmeta, "timestamp") ?? "");
                if (_bts_meta != "") {
                    draw_set_halign(fa_right);
                    draw_set_color(make_color_rgb(130, 165, 195));
                    draw_text_transformed(_sm_x + _sm_w - 36, _bsy + 10, _bts_meta, 0.72, 0.72, 0);
                    draw_set_halign(fa_left);
                }
                var _bmeta_line = string(_bmeta.commander) + "  |  Turn " + string(_bmeta.turn) + "  |  Era " + string(_bmeta.era) + "  |  " + string(_bmeta.funds) + " Cr  |  [" + string(_bmeta.difficulty) + "]";
                var _bmeta_sc = min(0.78, (_sm_w - 72) / max(1, string_width(_bmeta_line)));
                draw_set_color(make_color_rgb(150, 225, 255));
                draw_text_transformed(_sm_x + 36, _bsy + 32, _bmeta_line, _bmeta_sc, _bmeta_sc, 0);
            } else {
                draw_set_color(make_color_rgb(120, 135, 155));
                draw_text_transformed(_sm_x + 36, _bsy + 30, (_is_sv_m && _bsi == 0) ? "[AUTOMATICALLY UPDATED EVERY TURN]" : "[ EMPTY ARCHIVE SLOT ]", 0.78, 0.78, 0);
            }

            if (_brow_hov && _click) {
                if (_is_sv_m) {
                    if (scr_save_game(_slot_files[_bsi], false)) {
                        refresh_battle_save_slots();
                        battle_save_modal_mode = "";
                        battle_menu_toast = "STRATEGIC CAMPAIGN SNAPSHOT SAVED TO SLOT " + string(_bsi) + "!";
                        battle_menu_toast_timer = 160;
                        scr_audio_play_ui("confirm");
                    } else {
                        battle_menu_toast = "SAVE FAILED FOR SLOT " + string(_bsi) + "!";
                        battle_menu_toast_timer = 160;
                        scr_audio_play_ui("cancel");
                    }
                } else {
                    if (instance_exists(obj_GameManager)) {
                        obj_GameManager.active_combat_context = undefined;
                        obj_GameManager.last_battle_report = undefined;
                    }
                    if (scr_load_game(_slot_files[_bsi])) {
                        if (instance_exists(obj_GameManager)) {
                            obj_GameManager.has_dismissed_title_screen = true;
                            obj_GameManager.flagship_captured_game_over = false;
                        }
                        battle_save_modal_mode = "";
                        show_settings_modal = false;
                        cleanup_battle_before_room_exit();
                        scr_audio_play_ui("confirm");
                        if (room_exists(rm_hq_terminal)) room_goto(rm_hq_terminal);
                    } else {
                        battle_menu_toast = "FAILED TO LOAD " + _slot_labels[_bsi] + "!";
                        battle_menu_toast_timer = 160;
                        scr_audio_play_ui("cancel");
                    }
                }
            }
        }

        var _bsm_cls_hov = point_in_rectangle(_mx, _my, _sm_x + 240, _sm_y + 374, _sm_x + 440, _sm_y + 416);
        if (_bsm_cls_hov && _click) {
            battle_save_modal_mode = "";
            scr_audio_play_ui("cancel");
        }
        scr_draw_snes_button(_sm_x + 240, _sm_y + 374, 200, 42, "[ BACK TO MENU ]", _bsm_cls_hov, false, make_color_rgb(200, 110, 110));
    } else {

    // Tactical SNES Border Panel (custom header plate shifts TAC-COM // OK cleanly left of [X])
    scr_draw_snes_panel(_mx0, _my0, _mw, _mh, "", 0, true, 0.08);
    var _sm_th_x = _mx0 + 10;
    var _sm_th_y = _my0 + 8;
    var _sm_th_w = _mw - 20;
    var _sm_th_h = 24;
    draw_set_color(make_color_rgb(12, 17, 24));
    draw_rectangle(_sm_th_x, _sm_th_y, _sm_th_x + _sm_th_w, _sm_th_y + _sm_th_h, false);
    draw_set_color(make_color_rgb(45, 62, 82));
    draw_rectangle(_sm_th_x, _sm_th_y, _sm_th_x + _sm_th_w, _sm_th_y + _sm_th_h, true);
    draw_set_color(make_color_rgb(80, 190, 255));
    draw_rectangle(_sm_th_x + 2, _sm_th_y + 2, _sm_th_x + 6, _sm_th_y + _sm_th_h - 2, false);
    draw_circle(_sm_th_x + 16, _sm_th_y + 12, 3, false);
    draw_set_color(c_white);
    draw_circle(_sm_th_x + 16, _sm_th_y + 12, 1, false);
    draw_text(_sm_th_x + 26, _sm_th_y + 4, "TERMINAL CONFIGURATION // AUDIO & SYSTEM SETTINGS");
    draw_set_color(make_color_rgb(85, 120, 155));
    draw_text(_mx0 + _mw - 172, _sm_th_y + 4, "TAC-COM // OK");

    // Close Button [X] Top Right of Modal
    var _close_x = _mx0 + _mw - 44;
    var _close_y = _my0 + 8;
    var _close_hov = (_mx >= _close_x && _mx <= _close_x + 32 && _my >= _close_y && _my <= _close_y + 26);
    if (_close_hov && _click) {
        show_settings_modal = false;
        scr_audio_play_ui("cancel");
    }
    draw_set_color(_close_hov ? make_color_rgb(180, 40, 40) : make_color_rgb(70, 20, 20));
    draw_rectangle(_close_x, _close_y, _close_x + 32, _close_y + 26, false);
    draw_set_color(_close_hov ? make_color_rgb(255, 100, 100) : make_color_rgb(200, 50, 50));
    draw_rectangle(_close_x, _close_y, _close_x + 32, _close_y + 26, true);
    draw_set_color(c_white);
    draw_text(_close_x + 10, _close_y + 6, "X");

    // Subtabs: [1. AUDIO CHANNELS & MUTE]  [2. DISPLAY & SHORTCUTS]
    var _set_tab_y = _my0 + 44;
    var _t1_w = 260;
    var _t1_hov = (_mx >= _mx0 + 24 && _mx <= _mx0 + 24 + _t1_w && _my >= _set_tab_y && _my <= _set_tab_y + 28);
    if (_t1_hov && _click) { settings_active_tab = 0; scr_audio_play_ui("tab"); }
    scr_draw_snes_button(_mx0 + 24, _set_tab_y, _t1_w, 28, "1. AUDIO & MUTE CONTROL", _t1_hov || (settings_active_tab == 0), (settings_active_tab == 0), (settings_active_tab == 0) ? make_color_rgb(0, 240, 255) : c_white);

    var _t2_x = _mx0 + 24 + _t1_w + 12;
    var _t2_w = 260;
    var _t2_hov = (_mx >= _t2_x && _mx <= _t2_x + _t2_w && _my >= _set_tab_y && _my <= _set_tab_y + 28);
    if (_t2_hov && _click) { settings_active_tab = 1; scr_audio_play_ui("tab"); }
    scr_draw_snes_button(_t2_x, _set_tab_y, _t2_w, 28, "2. DISPLAY & SHORTCUTS", _t2_hov || (settings_active_tab == 1), (settings_active_tab == 1), (settings_active_tab == 1) ? make_color_rgb(0, 240, 255) : c_white);

    // =====================================================================
    // TAB 0: AUDIO CHANNELS & MUTE (LEAD AUDIO ENGINEER SPEC)
    // =====================================================================
    if (settings_active_tab == 0) {
        var _is_muted = scr_audio_is_muted();
        var _m_vol = scr_audio_get_master_volume();
        var _b_vol = scr_audio_get_bgm_volume();
        var _s_vol = scr_audio_get_sfx_volume();
        var _b_muted = scr_audio_is_bgm_muted();
        var _s_muted = scr_audio_is_sfx_muted();

        // 1. PRIMARY MASTER MUTE HERO BUTTON (Fixed: anchored to _set_tab_y instead of _tab_y)
        var _hero_x = _mx0 + 24;
        var _hero_y = _set_tab_y + 38;
        var _hero_w = _mw - 48;
        var _hero_h = 58;
        var _hero_hov = (_mx >= _hero_x && _mx <= _hero_x + _hero_w && _my >= _hero_y && _my <= _hero_y + _hero_h);

        if (_hero_hov && _click) {
            scr_audio_toggle_mute();
            scr_audio_play_ui("confirm");
        }

        draw_set_color(_hero_hov ? (_is_muted ? make_color_rgb(90, 28, 28) : make_color_rgb(20, 70, 95)) : (_is_muted ? make_color_rgb(52, 16, 16) : make_color_rgb(14, 38, 54)));
        draw_rectangle(_hero_x, _hero_y, _hero_x + _hero_w, _hero_y + _hero_h, false);
        draw_set_color(_hero_hov ? (_is_muted ? make_color_rgb(255, 120, 120) : make_color_rgb(80, 255, 180)) : (_is_muted ? make_color_rgb(220, 60, 60) : make_color_rgb(0, 220, 255)));
        draw_rectangle(_hero_x, _hero_y, _hero_x + _hero_w, _hero_y + _hero_h, true);

        // Accent indicator block
        draw_set_color(_is_muted ? make_color_rgb(255, 50, 50) : make_color_rgb(0, 255, 150));
        draw_rectangle(_hero_x + 4, _hero_y + 4, _hero_x + 12, _hero_y + _hero_h - 4, false);

        draw_set_color(_is_muted ? make_color_rgb(255, 140, 140) : make_color_rgb(0, 240, 255));
        draw_text(_hero_x + 24, _hero_y + 10, _is_muted ? "[!] MASTER AUDIO IS CURRENTLY MUTED (DEFAULT)" : "[OK] MASTER AUDIO IS ACTIVE & OPERATIONAL");
        draw_set_color(c_white);
        draw_text(_hero_x + 24, _hero_y + 30, _is_muted ? ">> CLICK HERE TO UNMUTE ALL AUDIO CHANNELS <<" : ">> CLICK HERE TO MUTE ALL AUDIO (Silent Mode) <<");

        // 2. MASTER VOLUME CHANNEL
        var _ch_y = _hero_y + _hero_h + 16;
        var _ch_w = _hero_w;
        var _ch_h = 74;

        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_hero_x, _ch_y, _hero_x + _ch_w, _ch_y + _ch_h, false);
        draw_set_color(make_color_rgb(32, 54, 82));
        draw_rectangle(_hero_x, _ch_y, _hero_x + _ch_w, _ch_y + _ch_h, true);

        draw_set_color(make_color_rgb(100, 210, 255));
        draw_text(_hero_x + 14, _ch_y + 10, "MASTER VOLUME: " + string(floor(_m_vol * 100)) + "%" + (_is_muted ? " [MUTED]" : ""));

        // Level Meter Bar
        var _bar_x = _hero_x + 210;
        var _bar_w = 160;
        var _bar_h = 16;
        draw_set_color(make_color_rgb(20, 30, 45));
        draw_rectangle(_bar_x, _ch_y + 12, _bar_x + _bar_w, _ch_y + 12 + _bar_h, false);
        var _fill_w = floor(_bar_w * (_is_muted ? 0.0 : _m_vol));
        if (_fill_w > 0) {
            draw_set_color(_is_muted ? make_color_rgb(120, 50, 50) : make_color_rgb(0, 240, 255));
            draw_rectangle(_bar_x, _ch_y + 12, _bar_x + _fill_w, _ch_y + 12 + _bar_h, false);
        }
        draw_set_color(make_color_rgb(60, 90, 130));
        draw_rectangle(_bar_x, _ch_y + 12, _bar_x + _bar_w, _ch_y + 12 + _bar_h, true);

        // Volume Presets: 0%, 25%, 50%, 75%, 100%
        var _steps = [0.0, 0.25, 0.50, 0.75, 1.0];
        var _sb_w = 64;
        var _sb_x0 = _hero_x + 390;
        for (var vi = 0; vi < 5; vi++) {
            var _sv = _steps[vi];
            var _sb_x = _sb_x0 + vi * (_sb_w + 6);
            var _sb_hov = (_mx >= _sb_x && _mx <= _sb_x + _sb_w && _my >= _ch_y + 8 && _my <= _ch_y + 34);
            var _is_act = (abs(_m_vol - _sv) < 0.05 && !_is_muted);
            if (_sb_hov && _click) {
                scr_audio_set_master_volume(_sv);
                if (_sv > 0 && _is_muted) scr_audio_set_muted(false);
                scr_audio_play_ui("click");
            }
            scr_draw_snes_button(_sb_x, _ch_y + 8, _sb_w, 26, string(floor(_sv * 100)) + "%", _sb_hov || _is_act, _is_act, _is_act ? make_color_rgb(100, 255, 180) : c_white);
        }
        draw_set_color(make_color_rgb(150, 180, 210));
        draw_text(_hero_x + 14, _ch_y + 44, "Controls overall output gain for all sound channels via GameMaker audio listener.");

        // 3. BGM (MUSIC SCORE) CHANNEL
        var _ch2_y = _ch_y + _ch_h + 10;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_hero_x, _ch2_y, _hero_x + _ch_w, _ch2_y + _ch_h, false);
        draw_set_color(make_color_rgb(32, 54, 82));
        draw_rectangle(_hero_x, _ch2_y, _hero_x + _ch_w, _ch2_y + _ch_h, true);

        draw_set_color(make_color_rgb(100, 210, 255));
        draw_text(_hero_x + 14, _ch2_y + 10, "BGM SCORE: " + string(floor(_b_vol * 100)) + "%");
        // Meter Bar
        draw_set_color(make_color_rgb(20, 30, 45));
        draw_rectangle(_bar_x, _ch2_y + 12, _bar_x + _bar_w, _ch2_y + 12 + _bar_h, false);
        var _b_fill = floor(_bar_w * (_b_muted ? 0.0 : _b_vol));
        if (_b_fill > 0) {
            draw_set_color(_b_muted ? make_color_rgb(120, 50, 50) : make_color_rgb(255, 200, 80));
            draw_rectangle(_bar_x, _ch2_y + 12, _bar_x + _b_fill, _ch2_y + 12 + _bar_h, false);
        }
        draw_set_color(make_color_rgb(60, 90, 130));
        draw_rectangle(_bar_x, _ch2_y + 12, _bar_x + _bar_w, _ch2_y + 12 + _bar_h, true);

        for (var bi = 0; bi < 5; bi++) {
            var _bv = _steps[bi];
            var _bb_x = _sb_x0 + bi * (_sb_w + 6);
            var _bb_hov = (_mx >= _bb_x && _mx <= _bb_x + _sb_w && _my >= _ch2_y + 8 && _my <= _ch2_y + 34);
            var _is_act = (abs(_b_vol - _bv) < 0.05 && !_b_muted);
            if (_bb_hov && _click) {
                scr_audio_set_bgm_volume(_bv);
                if (_b_muted) scr_audio_set_bgm_muted(false);
                scr_audio_play_ui("click");
            }
            scr_draw_snes_button(_bb_x, _ch2_y + 8, _sb_w, 26, string(floor(_bv * 100)) + "%", _bb_hov || _is_act, _is_act, _is_act ? make_color_rgb(100, 255, 180) : c_white);
        }

        // BGM Mute Button
        var _bm_w = 110;
        var _bm_x = _hero_x + 14;
        var _bm_y = _ch2_y + 38;
        var _bm_hov = (_mx >= _bm_x && _mx <= _bm_x + _bm_w && _my >= _bm_y && _my <= _bm_y + 26);
        if (_bm_hov && _click) {
            scr_audio_set_bgm_muted(!_b_muted);
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_bm_x, _bm_y, _bm_w, 26, _b_muted ? "[BGM MUTED]" : "[MUTE BGM]", _bm_hov, _b_muted, _b_muted ? make_color_rgb(255, 100, 100) : c_white);
        draw_set_color(make_color_rgb(150, 180, 210));
        draw_text(_hero_x + 140, _ch2_y + 44, "Tactical synth soundtrack (Front Mission / Gundam ambient & battle themes).");

        // 4. SFX (FOLEY & WEAPONS) CHANNEL
        var _ch3_y = _ch2_y + _ch_h + 10;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_hero_x, _ch3_y, _hero_x + _ch_w, _ch3_y + _ch_h, false);
        draw_set_color(make_color_rgb(32, 54, 82));
        draw_rectangle(_hero_x, _ch3_y, _hero_x + _ch_w, _ch3_y + _ch_h, true);

        draw_set_color(make_color_rgb(100, 210, 255));
        draw_text(_hero_x + 14, _ch3_y + 10, "SFX FOLEY: " + string(floor(_s_vol * 100)) + "%");
        // Meter Bar
        draw_set_color(make_color_rgb(20, 30, 45));
        draw_rectangle(_bar_x, _ch3_y + 12, _bar_x + _bar_w, _ch3_y + 12 + _bar_h, false);
        var _s_fill = floor(_bar_w * (_s_muted ? 0.0 : _s_vol));
        if (_s_fill > 0) {
            draw_set_color(_s_muted ? make_color_rgb(120, 50, 50) : make_color_rgb(0, 240, 140));
            draw_rectangle(_bar_x, _ch3_y + 12, _bar_x + _s_fill, _ch3_y + 12 + _bar_h, false);
        }
        draw_set_color(make_color_rgb(60, 90, 130));
        draw_rectangle(_bar_x, _ch3_y + 12, _bar_x + _bar_w, _ch3_y + 12 + _bar_h, true);

        for (var si = 0; si < 5; si++) {
            var _sv = _steps[si];
            var _sb_x = _sb_x0 + si * (_sb_w + 6);
            var _sb_hov = (_mx >= _sb_x && _mx <= _sb_x + _sb_w && _my >= _ch3_y + 8 && _my <= _ch3_y + 34);
            var _is_act = (abs(_s_vol - _sv) < 0.05 && !_s_muted);
            if (_sb_hov && _click) {
                scr_audio_set_sfx_volume(_sv);
                if (_s_muted) scr_audio_set_sfx_muted(false);
                scr_audio_play_ui("click");
            }
            scr_draw_snes_button(_sb_x, _ch3_y + 8, _sb_w, 26, string(floor(_sv * 100)) + "%", _sb_hov || _is_act, _is_act, _is_act ? make_color_rgb(100, 255, 180) : c_white);
        }

        // SFX Mute Button & Test Sound Button
        var _sm_w = 110;
        var _sm_x = _hero_x + 14;
        var _sm_y = _ch3_y + 38;
        var _sm_hov = (_mx >= _sm_x && _mx <= _sm_x + _sm_w && _my >= _sm_y && _my <= _sm_y + 26);
        if (_sm_hov && _click) {
            scr_audio_set_sfx_muted(!_s_muted);
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_sm_x, _sm_y, _sm_w, 26, _s_muted ? "[SFX MUTED]" : "[MUTE SFX]", _sm_hov, _s_muted, _s_muted ? make_color_rgb(255, 100, 100) : c_white);

        var _ts_w = 160;
        var _ts_x = _sm_x + _sm_w + 12;
        var _ts_hov = (_mx >= _ts_x && _mx <= _ts_x + _ts_w && _my >= _sm_y && _my <= _sm_y + 26);
        if (_ts_hov && _click) {
            scr_audio_play_sfx(snd_weapon_beam_rifle, 1.0, 0.05);
            scr_audio_play_ui("confirm");
        }
        scr_draw_snes_button(_ts_x, _sm_y, _ts_w, 26, "[SFX] TEST WEAPON SFX", _ts_hov, false, make_color_rgb(100, 220, 255));
        draw_set_color(make_color_rgb(150, 180, 210));
        draw_text(_ts_x + _ts_w + 14, _ch3_y + 44, "Mechanical hydraulics, beam discharge, plasma venting.");
    }

    // =====================================================================
    // TAB 1: DISPLAY SETTINGS & SHORTCUTS REFERENCE
    // =====================================================================
    else if (settings_active_tab == 1) {
        var _dsp_x = _mx0 + 24;
        var _dsp_y = _set_tab_y + 40;
        var _dsp_w = _mw - 48;

        // Visual Options Card (Expanded height 148 to fit 2 clean button rows)
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_dsp_x, _dsp_y, _dsp_x + _dsp_w, _dsp_y + 148, false);
        draw_set_color(make_color_rgb(32, 54, 82));
        draw_rectangle(_dsp_x, _dsp_y, _dsp_x + _dsp_w, _dsp_y + 148, true);

        draw_set_color(make_color_rgb(100, 210, 255));
        draw_text(_dsp_x + 14, _dsp_y + 12, "TACTICAL DISPLAY & COMBAT PRESENTATION SETTINGS:");

        // Row 1: CRT Scanlines, Screen Shake & Clash Stance Prompt Toggle
        var _crt_w = 220;
        var _crt_hov = (_mx >= _dsp_x + 14 && _mx <= _dsp_x + 14 + _crt_w && _my >= _dsp_y + 38 && _my <= _dsp_y + 68);
        if (_crt_hov && _click) {
            settings_crt_scanlines = !settings_crt_scanlines;
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_dsp_x + 14, _dsp_y + 38, _crt_w, 30, settings_crt_scanlines ? "[OK] CRT SCANLINES: ON" : "[X] CRT SCANLINES: OFF", _crt_hov, settings_crt_scanlines, settings_crt_scanlines ? make_color_rgb(0, 240, 140) : make_color_rgb(220, 100, 100));

        var _shk_x = _dsp_x + 14 + _crt_w + 12;
        var _shk_w = 220;
        var _shk_hov = (_mx >= _shk_x && _mx <= _shk_x + _shk_w && _my >= _dsp_y + 38 && _my <= _dsp_y + 68);
        if (_shk_hov && _click) {
            settings_screen_shake = !settings_screen_shake;
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_shk_x, _dsp_y + 38, _shk_w, 30, settings_screen_shake ? "[OK] SCREEN SHAKE: ON" : "[X] SCREEN SHAKE: OFF", _shk_hov, settings_screen_shake, settings_screen_shake ? make_color_rgb(0, 240, 140) : make_color_rgb(220, 100, 100));

        var _cp_tog_x = _shk_x + _shk_w + 12;
        var _cp_tog_w = 260;
        var _cp_tog_hov = (_mx >= _cp_tog_x && _mx <= _cp_tog_x + _cp_tog_w && _my >= _dsp_y + 38 && _my <= _dsp_y + 68);
        if (_cp_tog_hov && _click) {
            auto_counter_enabled = !auto_counter_enabled;
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_cp_tog_x, _dsp_y + 38, _cp_tog_w, 30, auto_counter_enabled ? "AUTO-COUNTER: ON" : "AUTO-COUNTER: OFF", _cp_tog_hov, auto_counter_enabled, auto_counter_enabled ? make_color_rgb(0, 240, 140) : make_color_rgb(160, 200, 240));

        // Row 2: Fullscreen, Combat Speed, 2D Duel Clashes (Persisted in settings.json)
        var _r2_y = _dsp_y + 76;
        var _is_fs = window_get_fullscreen();
        var _fs_x = _dsp_x + 14;
        var _fs_w = 216;
        var _fs_hov = (_mx >= _fs_x && _mx <= _fs_x + _fs_w && _my >= _r2_y && _my <= _r2_y + 30);
        if (_fs_hov && _click) {
            var _next_fs = !_is_fs;
            window_set_fullscreen(_next_fs);
            scr_save_settings({ fullscreen: _next_fs });
            scr_apply_settings();
            last_win_w = -1;
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_fs_x, _r2_y, _fs_w, 30, _is_fs ? "FULLSCREEN: ON" : "FULLSCREEN: OFF", _fs_hov, _is_fs, _is_fs ? make_color_rgb(0, 240, 140) : make_color_rgb(160, 200, 240));

        var _cur_spd = variable_instance_exists(id, "combat_speed") ? combat_speed : 1.0;
        var _cs_x = _fs_x + _fs_w + 10;
        var _cs_w = 228;
        var _cs_hov = (_mx >= _cs_x && _mx <= _cs_x + _cs_w && _my >= _r2_y && _my <= _r2_y + 30);
        if (_cs_hov && _click) {
            var _next_spd = (_cur_spd < 1.25) ? 1.5 : ((_cur_spd < 1.75) ? 2.0 : 1.0);
            combat_speed = _next_spd;
            scr_save_settings({ combat_speed: _next_spd });
            scr_apply_settings();
            scr_audio_play_ui("click");
        }
        var _spd_lbl = "COMBAT SPEED: " + ((abs(_cur_spd - 1.5) < 0.1) ? "1.5x" : ((_cur_spd >= 1.9) ? "2.0x" : "1.0x"));
        scr_draw_snes_button(_cs_x, _r2_y, _cs_w, 30, _spd_lbl, _cs_hov, (_cur_spd > 1.1), make_color_rgb(255, 215, 75));

        var _dl_x = _cs_x + _cs_w + 10;
        var _dl_w = 246;
        var _dl_hov = (_mx >= _dl_x && _mx <= _dl_x + _dl_w && _my >= _r2_y && _my <= _r2_y + 30);
        if (_dl_hov && _click) {
            toggle_duel_animations();
        }
        var _dl_col = (duel_mode == "ALL") ? make_color_rgb(0, 240, 140) : ((duel_mode == "OFF") ? make_color_rgb(220, 120, 80) : make_color_rgb(95, 220, 255));
        scr_draw_snes_button(_dl_x, _r2_y, _dl_w, 30, "2D DUELS: " + get_duel_mode_label(false), _dl_hov, (duel_mode != "OFF"), _dl_col);

        draw_set_color(make_color_rgb(150, 180, 210));
        var _crt_desc = "Display mode, Combat Speed, and 2D Duel Clashes persist automatically to settings.json.";
        var _crt_sc = min(0.82, (_dsp_w - 28) / max(1, string_width(_crt_desc)));
        draw_text_transformed(_dsp_x + 14, _dsp_y + 116, _crt_desc, _crt_sc, _crt_sc, 0);

        // Tactical Keyboard Shortcuts Cheatsheet Card
        var _kb_y = _dsp_y + 158;
        var _kb_h = 172;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_dsp_x, _kb_y, _dsp_x + _dsp_w, _kb_y + _kb_h, false);
        draw_set_color(make_color_rgb(32, 54, 82));
        draw_rectangle(_dsp_x, _kb_y, _dsp_x + _dsp_w, _kb_y + _kb_h, true);

        draw_set_color(make_color_rgb(255, 220, 90));
        draw_text(_dsp_x + 14, _kb_y + 10, "TACTICAL HOTKEYS & RAPID COMMAND SHORTCUTS:");

        var _shortcuts = [
            { key: "[M]", desc: "Move Mode - Highlight blue tiles (1 AP/hex)" },
            { key: "[1/2/3]", desc: "Weapon Override - Ranged / Melee / Special (or 1-Click Enemy)" },
            { key: "[Z]", desc: "Undo Move - Restore unit or stack position before attacking" },
            { key: "[B]", desc: "Defend - 0.50x DMG taken, Shield Guard, +20% EN" },
            { key: "[K]", desc: "Spirit / Skill - Open Pilot Spirit & Tactical Skills" },
            { key: "[SPACE]", desc: "End Turn - Pass initiative to enemies & regen EN" },
            { key: "[HOME]", desc: "Recenter camera on selected unit | [C] Toggle 2D Duels" },
            { key: "[F11]", desc: "Toggle Fullscreen | [V] Toggle Master Audio Mute" }
        ];

        for (var ki = 0; ki < array_length(_shortcuts); ki++) {
            var _sc = _shortcuts[ki];
            var _row = ki % 4;
            var _col = floor(ki / 4);
            var _rx = _dsp_x + 18 + _col * 360;
            var _ry = _kb_y + 38 + _row * 32;

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text_transformed(_rx, _ry, _sc.key, 0.82, 0.82, 0);
            draw_set_color(make_color_rgb(200, 220, 240));
            var _dsc = min(0.76, 272 / max(1, string_width(_sc.desc)));
            draw_text_transformed(_rx + 68, _ry + 1, _sc.desc, _dsc, _dsc, 0);
        }
    }

    // =====================================================================
    // CAMPAIGN / BATTLE MENU ACTIONS + CLOSE / ART BUG ROW
    // =====================================================================
    var _act_y = _my0 + _mh - 92;
    var _act_h = 34;
    var _act_w = 178;
    var _act_gap = 12;
    var _act_x0 = _mx0 + 24;

    var _rsm_hov = (_mx >= _act_x0 && _mx <= _act_x0 + _act_w && _my >= _act_y && _my <= _act_y + _act_h);
    if (_rsm_hov && _click) {
        show_settings_modal = false;
        battle_save_modal_mode = "";
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_act_x0, _act_y, _act_w, _act_h, "[RESUME BATTLE]", _rsm_hov, false, make_color_rgb(80, 240, 145));

    var _sav_x = _act_x0 + _act_w + _act_gap;
    var _sav_hov = (_mx >= _sav_x && _mx <= _sav_x + _act_w && _my >= _act_y && _my <= _act_y + _act_h);
    if (_sav_hov && _click) {
        refresh_battle_save_slots();
        battle_save_modal_mode = "SAVE";
        scr_audio_play_ui("click");
    }
    scr_draw_snes_button(_sav_x, _act_y, _act_w, _act_h, "[SAVE GAME]", _sav_hov, false, make_color_rgb(90, 210, 255));

    var _lod_x = _sav_x + _act_w + _act_gap;
    var _lod_hov = (_mx >= _lod_x && _mx <= _lod_x + _act_w && _my >= _act_y && _my <= _act_y + _act_h);
    if (_lod_hov && _click) {
        refresh_battle_save_slots();
        battle_save_modal_mode = "LOAD";
        scr_audio_play_ui("click");
    }
    scr_draw_snes_button(_lod_x, _act_y, _act_w, _act_h, "[LOAD SAVE]", _lod_hov, false, make_color_rgb(255, 215, 75));

    var _ttl_x = _lod_x + _act_w + _act_gap;
    var _ttl_w = (_mx0 + _mw - 24) - _ttl_x;
    var _ttl_hov = (_mx >= _ttl_x && _mx <= _ttl_x + _ttl_w && _my >= _act_y && _my <= _act_y + _act_h);
    if (_ttl_hov && _click) {
        if (instance_exists(obj_GameManager)) {
            obj_GameManager.active_combat_context = undefined;
            obj_GameManager.last_battle_report = undefined;
            if (variable_instance_exists(obj_GameManager, "reset_campaign_state")) {
                obj_GameManager.reset_campaign_state(true);
            }
            obj_GameManager.has_dismissed_title_screen = false;
        }
        battle_save_modal_mode = "";
        show_settings_modal = false;
        cleanup_battle_before_room_exit();
        scr_audio_play_ui("confirm");
        if (room_exists(rm_hq_terminal)) room_goto(rm_hq_terminal);
    }
    scr_draw_snes_button(_ttl_x, _act_y, _ttl_w, _act_h, "[RETURN TO TITLE SCREEN]", _ttl_hov, false, make_color_rgb(255, 115, 95));

    var _btn_art_w = 220;
    var _btn_art_h = 36;
    var _btn_art_x = _mx0 + 24;
    var _btn_art_y = _my0 + _mh - 48;
    var _ba_hov = (_mx >= _btn_art_x && _mx <= _btn_art_x + _btn_art_w && _my >= _btn_art_y && _my <= _btn_art_y + _btn_art_h);
    if (_ba_hov && _click) {
        if (variable_instance_exists(id, "trigger_art_bug_report")) {
            trigger_art_bug_report("Settings modal button from rm_combat");
        }
    }
    scr_draw_snes_button(_btn_art_x, _btn_art_y, _btn_art_w, _btn_art_h, "[F8: REPORT ART BUG]", _ba_hov, false, make_color_rgb(255, 190, 75));

    var _mret_w = 210;
    var _mret_x = _btn_art_x + _btn_art_w + 14;
    var _mret_hov = (_mx >= _mret_x && _mx <= _mret_x + _mret_w && _my >= _btn_art_y && _my <= _btn_art_y + _btn_art_h);
    if (_mret_hov && _click) {
        if (is_flagship_siege_battle) {
            siege_retreat_toast_timer = 150;
            scr_audio_play_ui("cancel");
            add_log("CANNOT RETREAT - DEFEND THE HEPHAESTUS HULL!");
        } else if (room_exists(rm_hq_terminal)) {
            if (instance_exists(obj_GameManager)) obj_GameManager.active_combat_context = undefined;
            show_settings_modal = false;
            cleanup_battle_before_room_exit();
            room_goto(rm_hq_terminal);
        }
    }
    scr_draw_snes_button(_mret_x, _btn_art_y, _mret_w, _btn_art_h, is_flagship_siege_battle ? "[SIEGE: NO RETREAT]" : "[RETREAT TO HQ]", _mret_hov, false, make_color_rgb(220, 80, 50));

    var _btn_close_w = (_mx0 + _mw - 24) - (_mret_x + _mret_w + 14);
    var _btn_close_h = 36;
    var _btn_close_x = _mret_x + _mret_w + 14;
    var _btn_close_y = _btn_art_y;
    var _bc_hov = (_mx >= _btn_close_x && _mx <= _btn_close_x + _btn_close_w && _my >= _btn_close_y && _my <= _btn_close_y + _btn_close_h);

    if (_bc_hov && _click) {
        show_settings_modal = false;
        battle_save_modal_mode = "";
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_btn_close_x, _btn_close_y, _btn_close_w, _btn_close_h, ">> CLOSE MENU <<", _bc_hov, false, make_color_rgb(60, 240, 140));
    }
}

if (variable_instance_exists(id, "battle_menu_toast_timer") && battle_menu_toast_timer > 0 && battle_menu_toast != "") {
    var _bt_w = min(640, string_width(battle_menu_toast) + 44);
    var _bt_x = floor((_gw - _bt_w) * 0.5);
    var _bt_y = 58;
    draw_set_alpha(min(1.0, battle_menu_toast_timer / 20.0));
    draw_set_color(make_color_rgb(14, 26, 38));
    draw_rectangle(_bt_x, _bt_y, _bt_x + _bt_w, _bt_y + 32, false);
    draw_set_color(make_color_rgb(80, 240, 165));
    draw_rectangle(_bt_x, _bt_y, _bt_x + _bt_w, _bt_y + 32, true);
    draw_set_halign(fa_center);
    draw_text_transformed(floor(_gw * 0.5), _bt_y + 8, battle_menu_toast, 0.85, 0.85, 0);
    draw_set_halign(fa_left);
    draw_set_alpha(1.0);
}

// =========================================================================
// 8B. QUICK-CONTROLS HELP OVERLAY ([F1] / [? HELP])
// =========================================================================
if (show_help_modal && !show_settings_modal) {
    draw_set_alpha(0.82);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _hm_w = 920;
    var _hm_h = 516;
    var _hm_x = floor((_gw - _hm_w) * 0.5);
    var _hm_y = floor((_gh - _hm_h) * 0.5);
    scr_draw_snes_panel(_hm_x, _hm_y, _hm_w, _hm_h, "", make_color_rgb(90, 225, 255), true, 0.06);

    var _hm_th_x = _hm_x + 10;
    var _hm_th_y = _hm_y + 8;
    var _hm_th_w = _hm_w - 20;
    var _hm_th_h = 24;
    draw_set_color(make_color_rgb(12, 17, 24));
    draw_rectangle(_hm_th_x, _hm_th_y, _hm_th_x + _hm_th_w, _hm_th_y + _hm_th_h, false);
    draw_set_color(make_color_rgb(45, 62, 82));
    draw_rectangle(_hm_th_x, _hm_th_y, _hm_th_x + _hm_th_w, _hm_th_y + _hm_th_h, true);
    draw_set_color(make_color_rgb(90, 225, 255));
    draw_rectangle(_hm_th_x + 2, _hm_th_y + 2, _hm_th_x + 6, _hm_th_y + _hm_th_h - 2, false);
    draw_circle(_hm_th_x + 16, _hm_th_y + 12, 3, false);
    draw_set_color(c_white);
    draw_circle(_hm_th_x + 16, _hm_th_y + 12, 1, false);
    draw_text(_hm_th_x + 26, _hm_th_y + 4, "TACTICAL QUICK-CONTROLS & FLAGSHIP SIEGE GUIDE");
    draw_set_color(make_color_rgb(85, 120, 155));
    draw_text(_hm_x + _hm_w - 176, _hm_th_y + 4, "TAC-COM : OK");

    var _hx_c = _hm_x + _hm_w - 42;
    var _hy_c = _hm_y + 8;
    var _hc_hov = (_mx >= _hx_c && _mx <= _hx_c + 30 && _my >= _hy_c && _my <= _hy_c + 24);
    if (_hc_hov && _click) {
        show_help_modal = false;
        scr_audio_play_ui("cancel");
    }
    scr_draw_snes_button(_hx_c, _hy_c, 30, 24, "X", _hc_hov, false, make_color_rgb(220, 75, 75));

    draw_set_color(make_color_rgb(255, 220, 90));
    draw_text_transformed(_hm_x + 24, _hm_y + 42, "COMBAT HOTKEYS:", 0.90, 0.90, 0);

    var _help_keys = [
        { k: "[M]",       d: "Move Mode - highlight blue hexes (1 AP/hex)" },
        { k: "[1/2/3]",   d: "Ranged / Melee / Special (or 1-Click Enemy)" },
        { k: "[Z]",       d: "Undo Move (before attacking)" },
        { k: "[B]",       d: "Defend: 0.50x DMG, Shield Guard, +20% EN" },
        { k: "[O]",       d: "Orbital Strike (Ship <= 1 hop away)" },
        { k: "[U]",       d: "Toggle Autonomous Auto-Battle" },
        { k: "[G]",       d: "Trigger Ace Overdrive (when Ready)" },
        { k: "[HOME]",    d: "Recenter camera on selected unit" },
        { k: "[R]",       d: "Swap Vanguard and Support stack rows" },
        { k: "[K] / [T]", d: "Spirit Tray (6 Cmds) / Twin Attack" },
        { k: "[H] / [D]", d: "Deployment Deck / Stack Drawer" },
        { k: "[F1]/[ESC]",d: "Toggle Help / Cancel or Settings" }
    ];
    var _hk_col_w = floor((_hm_w - 72) * 0.5);
    var _hk_key_w = 92;
    var _hk_desc_w = _hk_col_w - _hk_key_w;
    for (var _hki = 0; _hki < array_length(_help_keys); _hki++) {
        var _hk = _help_keys[_hki];
        var _hk_col = floor(_hki / 6);
        var _hk_row = _hki % 6;
        var _hkx = _hm_x + 24 + _hk_col * (_hk_col_w + 24);
        var _hky = _hm_y + 68 + _hk_row * 34;
        draw_set_color(make_color_rgb(100, 230, 255));
        draw_text_transformed(_hkx, _hky, _hk.k, 0.78, 0.78, 0);
        draw_set_color(make_color_rgb(210, 230, 245));
        draw_text_ext_transformed(_hkx + _hk_key_w, _hky, _hk.d, 16, floor(_hk_desc_w / 0.76), 0.76, 0.76, 0);
    }

    var _sg_box_y = _hm_y + 286;
    draw_set_color(make_color_rgb(22, 16, 22));
    draw_rectangle(_hm_x + 24, _sg_box_y, _hm_x + _hm_w - 24, _sg_box_y + 144, false);
    draw_set_color(make_color_rgb(255, 95, 95));
    draw_rectangle(_hm_x + 24, _sg_box_y, _hm_x + _hm_w - 24, _sg_box_y + 144, true);
    draw_set_color(make_color_rgb(255, 195, 110));
    draw_text_transformed(_hm_x + 36, _sg_box_y + 10, "FLAGSHIP SIEGE PROTOCOL (MAP 24 - OPERATION FORGE BREACH):", 0.84, 0.84, 0);
    draw_set_color(make_color_rgb(220, 230, 245));
    draw_text_ext_transformed(_hm_x + 36, _sg_box_y + 34, "* Repel all 3 boarding waves on USN-X Hephaestus Exterior Hull. Retreat is LOCKED during siege.\n* Dorsal PD Flak turrets automatically strike 1-2 hostiles each turn (scales with Ship Defense Tier).\n* Wave 2 escalates when Wave 1 clears (or <=1 foe at Turn 3 / Turn 5); Wave 3 at Turn 6 / Turn 8.\n* Use [+ TACTICS] -> [OVERWATCH CIWS] & [O] ORBITAL STRIKE plus high-ground spine cover (E+2)!", 22, floor((_hm_w - 72) / 0.76), 0.76, 0.76, 0);

    var _hab_w = 220;
    var _hab_h = 36;
    var _hab_x = _hm_x + 24;
    var _hab_y = _hm_y + _hm_h - 52;
    var _hab_hov = (_mx >= _hab_x && _mx <= _hab_x + _hab_w && _my >= _hab_y && _my <= _hab_y + _hab_h);
    if (_hab_hov && _click) {
        if (variable_instance_exists(id, "trigger_art_bug_report")) {
            trigger_art_bug_report("Help modal button from rm_combat");
        }
    }
    scr_draw_snes_button(_hab_x, _hab_y, _hab_w, _hab_h, "[F8: REPORT ART BUG]", _hab_hov, false, make_color_rgb(255, 190, 75));

    var _hcb_w = 240;
    var _hcb_h = 36;
    var _hcb_x = _hm_x + floor((_hm_w - _hcb_w) * 0.5);
    var _hcb_y = _hm_y + _hm_h - 52;
    var _hcb_hov = (_mx >= _hcb_x && _mx <= _hcb_x + _hcb_w && _my >= _hcb_y && _my <= _hcb_y + _hcb_h);
    if (_hcb_hov && _click) {
        show_help_modal = false;
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_hcb_x, _hcb_y, _hcb_w, _hcb_h, ">> CLOSE HELP [F1] <<", _hcb_hov, false, make_color_rgb(80, 240, 180));
}

// 10. Tactical Radio Comms Intercom Overlay (Doc 52 -- hidden while Settings modal, Forecast, or SRW Cut-In is open)
var _srw_active_now = (variable_instance_exists(id, "srw_cutin") && srw_cutin.active && !show_settings_modal && !(variable_instance_exists(id, "battle_forecast") && battle_forecast.active) && !(variable_instance_exists(id, "clash_prompt") && clash_prompt.active));
if (!show_settings_modal && !_srw_active_now && !(variable_instance_exists(id, "battle_forecast") && battle_forecast.active)) scr_vn_draw_combat_intercom();

// 11. Super Robot Taisen (SRW) Style Pilot Cut-In Flash Banner (Stage 2 & Twin Combo)
if (_srw_active_now) {
    draw_srw_cutin_banner();
}

// 12. Art Bug Reporter Toast (A-041: top-most Z-order above AAR, Deployment Deck, Settings, and Help modals)
if (variable_instance_exists(id, "art_bug_toast_timer") && art_bug_toast_timer > 0) {
    var _ab_modal_top = show_help_modal || show_settings_modal || deployment_deck_active || (state == COMBAT_STATE.VICTORY_AAR) || (state == COMBAT_STATE.DEFEAT_AAR);
    var _ab_x = _ab_modal_top ? floor((_gw - 500) * 0.5) : clamp(floor(_gw * 0.5) - 250, 472, max(472, stack_drawer_x - 516));
    var _ab_y = _ab_modal_top ? 22 : ((variable_instance_exists(id, "srw_cutin") && srw_cutin.active) ? 282 : (_has_top_ribbon ? 134 : 112));
    if (!_ab_modal_top && variable_instance_exists(id, "siege_retreat_toast_timer") && siege_retreat_toast_timer > 0) {
        _ab_y += 38;
    }
    draw_set_alpha(min(1.0, art_bug_toast_timer / 20.0));
    draw_set_color(make_color_rgb(10, 28, 38));
    draw_rectangle(_ab_x, _ab_y, _ab_x + 500, _ab_y + 32, false);
    draw_set_color(c_aqua);
    draw_rectangle(_ab_x, _ab_y, _ab_x + 500, _ab_y + 32, true);
    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(190, 250, 255));
    var _ab_txt = (variable_instance_exists(id, "art_bug_toast_text") && art_bug_toast_text != "") ? art_bug_toast_text : "ART BUG LOGGED -> art_bug_reports.json";
    var _ab_sc = min(0.84, 480 / max(1, string_width(_ab_txt)));
    draw_text_transformed(_ab_x + 250, _ab_y + 8, _ab_txt, _ab_sc, _ab_sc, 0);
    draw_set_halign(fa_left);
    draw_set_alpha(1.0);
}

draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_alpha(1.0);
