// 0. Responsive Window / Maximize / Fullscreen Sync (keeps GUI & mouse 1:1 at any resolution!)
if (keyboard_check_pressed(vk_f11) || (keyboard_check(vk_alt) && keyboard_check_pressed(vk_enter))) {
    var _next_fs = !window_get_fullscreen();
    window_set_fullscreen(_next_fs);
    scr_save_settings({ fullscreen: _next_fs });
    last_win_w = -1;
}
var _cur_ww = window_get_width();
var _cur_wh = window_get_height();
if (_cur_ww > 0 && _cur_wh > 0 && (_cur_ww != last_win_w || _cur_wh != last_win_h)) {
    last_win_w = _cur_ww;
    last_win_h = _cur_wh;
    if (surface_exists(application_surface)) {
        surface_resize(application_surface, _cur_ww, _cur_wh);
    }
    if (view_enabled) {
        view_wport[0] = _cur_ww;
        view_hport[0] = _cur_wh;
    }
    display_set_gui_maximize(-1, -1);
    display_set_gui_size(1366, 768);
}

// Prometheus Catalyst: Check maiden mobile suit sortie
if (instance_exists(obj_GameManager) && !obj_GameManager.first_mobile_suit_deployed) {
    if (array_length(units) > 0 && units[0].team == "ALLIED" && (!variable_struct_exists(units[0], "is_vehicle") || !units[0].is_vehicle)) {
        obj_GameManager.trigger_mobile_suit_revolution(units[0]);
    }
}

/// @description obj_BattleManager Step Event
// Drives Turn-Based Isometric Tactical Combat State Machine, Physical Projectile Simulation & Platoon AI
// Strictly implements docs/17_grand_scale_isometric_combat_system.md & docs/05_tactical_combat.md


// Modal Freeze: If Debug Menu is open, halt combat map inputs
if (instance_exists(obj_DebugManager) && obj_DebugManager.is_open) {
    exit;
}

// 1. Screen Shake & Dampening + SRW Cut-In Timer + Orbital Lance FX
screen_shake = max(0.0, screen_shake - 0.65);
if (variable_instance_exists(id, "srw_cutin") && srw_cutin.active) {
    srw_cutin.timer--;
    if (srw_cutin.timer <= 0) {
        srw_cutin.active = false;
        srw_cutin.is_dual = false;
    }
}
if (variable_instance_exists(id, "siege_retreat_toast_timer") && siege_retreat_toast_timer > 0) {
    siege_retreat_toast_timer--;
}
if (variable_instance_exists(id, "art_bug_toast_timer") && art_bug_toast_timer > 0) {
    art_bug_toast_timer--;
}
if (variable_instance_exists(id, "battle_menu_toast_timer") && battle_menu_toast_timer > 0) {
    battle_menu_toast_timer--;
}
if (keyboard_check_pressed(vk_f8)) {
    if (variable_instance_exists(id, "trigger_art_bug_report")) {
        trigger_art_bug_report("F8 hotkey from rm_combat");
    }
}
if (variable_instance_exists(id, "orbital_fx") && orbital_fx.active) {
    orbital_fx.timer--;
    if (orbital_fx.timer <= 0) orbital_fx.active = false;
}
if (variable_instance_exists(id, "support_guard_vfx") && support_guard_vfx.active) {
    support_guard_vfx.timer--;
    if (support_guard_vfx.timer <= 0) support_guard_vfx.active = false;
}
if (variable_instance_exists(id, "ciws_flak_fx") && is_array(ciws_flak_fx)) {
    for (var _fi = array_length(ciws_flak_fx) - 1; _fi >= 0; _fi--) {
        ciws_flak_fx[_fi].timer--;
        if (ciws_flak_fx[_fi].timer <= 0) array_delete(ciws_flak_fx, _fi, 1);
    }
}

// 2. Update Floating Combat Texts
for (var i = array_length(floating_texts) - 1; i >= 0; i--) {
    var _ft = floating_texts[i];
    _ft.y += _ft.vy;
    _ft.timer--;
    _ft.alpha = _ft.timer / 60.0;
    if (_ft.timer <= 0) {
        array_delete(floating_texts, i, 1);
    }
}

// 3. Update Combat Particle Explosions & Sparks (paused during 2D duel cutscene)
if (!variable_instance_exists(id, "battle_cinematic") || !is_struct(battle_cinematic) || !battle_cinematic.active) {
    for (var i = array_length(combat_fx) - 1; i >= 0; i--) {
        var _fx = combat_fx[i];
        _fx.frame += _fx.speed;
        var _max_f = sprite_get_number(_fx.sprite);
        if (_fx.frame >= _max_f) {
            array_delete(combat_fx, i, 1);
        }
    }
}

// 4. Update Physical Projectiles Trajectory Simulation
for (var i = array_length(projectiles) - 1; i >= 0; i--) {
    var _p = projectiles[i];
    _p.t += _p.step_rate;

    // Linear world interpolation
    _p.cur_x = lerp(_p.x1, _p.x2, _p.t);
    var _arc_y = (_p.z_peak * sin(pi * _p.t)) * zoom;
    _p.cur_y = lerp(_p.y1, _p.y2, _p.t) - _arc_y;

    // Update angle to match flight vector
    var _dx = _p.x2 - _p.x1;
    var _dy = (_p.y2 - _p.y1) - ((_p.z_peak * cos(pi * _p.t) * pi) * zoom);
    _p.angle = point_direction(0, 0, _dx, _dy);

    // Emit smoke / sparks along flight path
    if (_p.trail_type == "smoke" || _p.trail_type == "missile_plume") {
        if (irandom(2) == 0) {
            array_push(combat_fx, {
                sprite: spr_fx_spark,
                x: _p.cur_x + irandom_range(-3, 3),
                y: _p.cur_y + irandom_range(-3, 3),
                frame: 0.0,
                speed: 0.45,
                scale: 0.5 * zoom
            });
        }
    }

    // Impact Trigger
    if (_p.t >= 1.0) {
        _p.is_finished = true;
        if (is_callable(_p.on_hit)) {
            _p.on_hit();
        }
        array_delete(projectiles, i, 1);
    }
}

// 4b. Pre-Battle Deployment Deck Modal State Intercept
if (deployment_deck_active) {
    if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(ord("H"))) {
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
    // Update idle animations for units while paused
    for (var i = 0; i < array_length(units); i++) {
        var _u = units[i];
        _u.anim_frame += _u.anim_speed;
        if (_u.anim_frame >= 4.0) _u.anim_frame = 0.0;
    }
    exit;
}

// 4c. Global Help / Settings / Retreat Shortcuts (ESC cancels Help/Settings/Modes first; only retreats in PLAYER_PHASE!)
if (keyboard_check_pressed(vk_f1)) {
    show_help_modal = !show_help_modal;
    scr_audio_play_ui("click");
    exit;
}
if (show_help_modal) {
    if (keyboard_check_pressed(vk_escape)) {
        show_help_modal = false;
        scr_audio_play_ui("cancel");
    }
    exit;
}
if (keyboard_check_pressed(vk_f2)) {
    show_settings_modal = !show_settings_modal;
    battle_save_modal_mode = "";
    scr_audio_play_ui("click");
    exit;
}
if (show_settings_modal) {
    if (keyboard_check_pressed(vk_escape)) {
        if (variable_instance_exists(id, "battle_save_modal_mode") && battle_save_modal_mode != "") {
            battle_save_modal_mode = "";
        } else {
            show_settings_modal = false;
        }
        scr_audio_play_ui("cancel");
    }
    exit;
}
var _gui_mx = device_mouse_x_to_gui(0);
var _gui_my = device_mouse_y_to_gui(0);
if (state == COMBAT_STATE.PLAYER_PHASE && keyboard_check_pressed(vk_escape)) {
    show_settings_modal = true;
    battle_save_modal_mode = "";
    scr_audio_play_ui("click");
    exit;
}

// Responsive Stack Drawer Slide Animation
var _cur_gw = display_get_gui_width();
stack_drawer_w = clamp(floor(_cur_gw * 0.24), 260, 310);
stack_drawer_target_x = stack_drawer_open ? (_cur_gw - stack_drawer_w) : (_cur_gw - 8);
stack_drawer_x = lerp(stack_drawer_x, stack_drawer_target_x, 0.28);

// 5. Camera Navigation (Arrow Keys / Drag / Wheel Zoom -- WASD reserved for tactical hotkeys [A]/[S]/[D])
var _pan_spd = 14.0 / max(0.5, zoom);
if (keyboard_check(vk_up)) cam_target_y += _pan_spd;
if (keyboard_check(vk_down)) cam_target_y -= _pan_spd;
if (keyboard_check(vk_left)) cam_target_x += _pan_spd;
if (keyboard_check(vk_right)) cam_target_x -= _pan_spd;

// Mouse Drag Navigation
var _raw_mx = mouse_x;
var _raw_my = mouse_y;
if (mouse_check_button_pressed(mb_middle) || (mouse_check_button_pressed(mb_right) && state == COMBAT_STATE.PLAYER_PHASE)) {
    is_dragging = true;
    drag_start_mx = _raw_mx;
    drag_start_my = _raw_my;
    drag_start_cam_x = cam_target_x;
    drag_start_cam_y = cam_target_y;
}
if (is_dragging) {
    cam_target_x = drag_start_cam_x + (_raw_mx - drag_start_mx);
    cam_target_y = drag_start_cam_y + (_raw_my - drag_start_my);
    if (!mouse_check_button(mb_middle) && !mouse_check_button(mb_right)) {
        is_dragging = false;
    }
}

// Mouse Wheel Zoom (Clamped 0.60x to 1.35x)
if (mouse_wheel_up()) zoom_target = clamp(zoom_target + 0.08, 0.60, 1.35);
if (mouse_wheel_down()) zoom_target = clamp(zoom_target - 0.08, 0.60, 1.35);

// Reset Camera Key [HOME] (Z reserved strictly for Undo Move per A-149)
if (keyboard_check_pressed(vk_home)) {
    select_unit(selected_unit_idx);
}

// Camera Lerp
cam_x = lerp(cam_x, cam_target_x, 0.18);
cam_y = lerp(cam_y, cam_target_y, 0.18);
zoom = lerp(zoom, zoom_target, 0.18);

// 6. Unit Visual Position Lerp & Springs
for (var i = 0; i < array_length(units); i++) {
    var _u = units[i];
    var _target_sx = iso_to_screen_x(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);
    var _target_sy = iso_to_screen_y(_u.grid_c, _u.grid_r, _u.elev, cam_x, cam_y, zoom);

    // Gihren's Greed 6-Unit Tile Stacking Echelon Offset
    var _slot = 0;
    var _tile_stack = 0;
    for (var su = 0; su < array_length(units); su++) {
        var _tu = units[su];
        if (!_tu.is_destroyed && _tu.grid_c == _u.grid_c && _tu.grid_r == _u.grid_r) {
            if (su < i) _slot++;
            _tile_stack++;
        }
    }
    if (_tile_stack > 1) {
        var _offsets_x = [0, -14, 14, -20, 0, 20];
        var _offsets_y = [0, -8, -8, 6, 12, 6];
        var _s_idx = min(_slot, 5);
        _target_sx += _offsets_x[_s_idx] * zoom;
        _target_sy += _offsets_y[_s_idx] * zoom;
    }

    _u.visual_x = lerp(_u.visual_x, _target_sx, 0.20);
    _u.visual_y = lerp(_u.visual_y, _target_sy, 0.20);

    // Spring Recoil Dampening
    _u.recoil_x = lerp(_u.recoil_x, 0, 0.15);
    _u.recoil_y = lerp(_u.recoil_y, 0, 0.15);
    _u.recoil_shake = max(0, _u.recoil_shake - 0.5);

    // Animation Frame Progress
    _u.anim_frame += _u.anim_speed;

    // Action State Timer Countdown
    if (_u.anim_timer > 0) {
        _u.anim_timer--;
        if (_u.anim_timer <= 0) {
            if (!_u.is_destroyed) {
                _u.anim_state = "idle";
            }
        }
    }
    // Hex-grid death explosion/fade timer (paused while 2D duel stage is active)
    if (variable_instance_exists(id, "battle_cinematic") && is_struct(battle_cinematic)) {
        if (!battle_cinematic.active && _u.is_destroyed && variable_struct_exists(_u, "death_fx_timer") && _u.death_fx_timer > 0) {
            _u.death_fx_timer--;
            _u.death_alpha = clamp(_u.death_fx_timer / 40.0, 0.0, 1.0);
        }
    }
}

// 7. Mouse Coordinates & Grid Unprojection
_gui_mx = device_mouse_x_to_gui(0);
_gui_my = device_mouse_y_to_gui(0);
var _click = mouse_check_button_pressed(mb_left);
var _rclick = mouse_check_button_pressed(mb_right);

hover_c = screen_to_iso_col(_raw_mx, _raw_my, cam_x, cam_y, zoom);
hover_r = screen_to_iso_row(_raw_mx, _raw_my, cam_x, cam_y, zoom);

// Check if mouse is hovering over interactive HUD regions (Responsive to live _gw/_gh & stack_drawer_x)
var _cur_gh = display_get_gui_height();
twin_ui_hovered = false;
var _step_cur_u = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
var _step_modal_open = show_settings_modal || show_help_modal || deployment_deck_active || battle_forecast.active || (state == COMBAT_STATE.WEAPON_PICKER) || (state == COMBAT_STATE.BATTLE_FORECAST) || (state == COMBAT_STATE.CLASH_PROMPT) || (state == COMBAT_STATE.VICTORY_AAR) || (state == COMBAT_STATE.DEFEAT_AAR) || (state == COMBAT_STATE.NEMESIS_INCURSION) || (instance_exists(obj_DebugManager) && obj_DebugManager.is_open);
if (!_step_modal_open && _step_cur_u != undefined && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
    var _step_act_x = 20;
    var _step_act_y = _cur_gh - 60;
    var _step_act_w = min(1016, stack_drawer_x - 32);
    var _step_drawer_open = (combat_tactics_open || spirit_tray_open);
    var _step_help_y = _step_drawer_open ? (_step_act_y - 92) : (_step_act_y - 24);
    var _step_tw_y = _step_help_y - 34;
    var _step_tw_h = 28;
    var _step_twin = get_twin_attack_partner(_step_cur_u);
    if (_step_twin.eligible && !is_undefined(_step_twin.partner)) {
        var _step_tw_w = min(460, _step_act_w);
        if (_gui_mx >= _step_act_x && _gui_mx <= _step_act_x + _step_tw_w && _gui_my >= _step_tw_y && _gui_my <= _step_tw_y + _step_tw_h) {
            twin_ui_hovered = true;
        }
    }
    if (_step_cur_u.team == "ALLIED" && is_ace_overdrive_ready(_step_cur_u)) {
        var _step_od_x = (_step_twin.eligible && !is_undefined(_step_twin.partner)) ? (_step_act_x + min(460, _step_act_w) + 8) : _step_act_x;
        var _step_od_w = min(250, (_step_act_x + _step_act_w) - _step_od_x);
        if (_step_od_w >= 120 && _gui_mx >= _step_od_x && _gui_mx <= _step_od_x + _step_od_w && _gui_my >= _step_tw_y && _gui_my <= _step_tw_y + _step_tw_h) {
            twin_ui_hovered = true;
        }
    }
}
var _bot_guard = (combat_tactics_open || spirit_tray_open) ? 156 : 88;
var _hud_blocked = (_gui_my < 130) || (_gui_my >= _cur_gh - _bot_guard) || (_gui_mx >= stack_drawer_x - 24) || twin_ui_hovered;

// Direct [O] Orbital Fire Support Hotkey (Single modal-gated handler after hover_c/hover_r computation)
if (keyboard_check_pressed(ord("O")) && !show_settings_modal && !show_help_modal && !deployment_deck_active && !battle_forecast.active && !(instance_exists(obj_DebugManager) && obj_DebugManager.is_open) && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
    if (hover_c >= 0 && hover_r >= 0 && array_length(get_stack_at_tile(hover_c, hover_r, "HOSTILE")) > 0) {
        call_flagship_orbital_strike(hover_c, hover_r);
    } else if (target_unit_idx >= 0 && target_unit_idx < array_length(units) && !units[target_unit_idx].is_destroyed) {
        call_flagship_orbital_strike(units[target_unit_idx].grid_c, units[target_unit_idx].grid_r);
    } else {
        scr_audio_play_ui("cancel");
        add_log("[ORBITAL] Hover an enemy hex and press [O] to call USN-X Hephaestus 600mm Mass-Driver!");
    }
    exit;
}

// SRW Auto-Counter Toggle Hotkey [X]
if (!battle_forecast.active && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) && keyboard_check_pressed(ord("X"))) {
    auto_counter_enabled = !auto_counter_enabled;
    scr_audio_play_ui("tab");
    add_log("[AUTO-COUNTER] Automatic Defensive Counterattack: " + (auto_counter_enabled ? "ON" : "OFF"));
}

// A-149: [Z] Undo Move across PLAYER_PHASE, MOVE_MODE, and TARGET_MODE
if (!battle_forecast.active && !show_settings_modal && !show_help_modal && !spirit_tray_open && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) && keyboard_check_pressed(ord("Z"))) {
    var _zu_global = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
    if (_zu_global != undefined && undo_unit_move(_zu_global)) {
        weapon_override_mode = "AUTO";
        state = COMBAT_STATE.PLAYER_PHASE;
        exit;
    } else {
        scr_audio_play_ui("cancel");
    }
}

// SRW Twin / Combo Team Attack Hotkey [T]
if (!show_settings_modal && !show_help_modal && !battle_forecast.active && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) && keyboard_check_pressed(ord("T"))) {
    var _tw_u = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
    var _tw_res = (!is_undefined(_tw_u)) ? get_twin_attack_partner(_tw_u) : { eligible: false, partner: undefined, reason: "No active unit" };
    if (_tw_res.eligible) {
        twin_attack_armed = !twin_attack_armed;
        if (twin_attack_armed) {
            if (is_array(_tw_u.weapons) && array_length(_tw_u.weapons) > 0) {
                var _tw_cur_w = (selected_weapon >= 0 && selected_weapon < array_length(_tw_u.weapons)) ? _tw_u.weapons[selected_weapon] : undefined;
                if (!can_unit_use_weapon(_tw_u, _tw_cur_w, -1, undefined, false).ok) {
                    var _best_arm_wi = -1;
                    var _best_arm_dmg = -1;
                    for (var _awi = 0; _awi < array_length(_tw_u.weapons); _awi++) {
                        var _cand_aw = _tw_u.weapons[_awi];
                        if (is_struct(_cand_aw) && can_unit_use_weapon(_tw_u, _cand_aw, -1, undefined, false).ok && _cand_aw.damage > _best_arm_dmg) {
                            _best_arm_dmg = _cand_aw.damage;
                            _best_arm_wi = _awi;
                        }
                    }
                    if (_best_arm_wi != -1) selected_weapon = _best_arm_wi;
                }
            }
            state = COMBAT_STATE.TARGET_MODE;
            scr_audio_play_ui("confirm");
            add_log("[TWIN ATTACK ARMED] Synced w/ " + _tw_res.partner.callsign + " (-" + string(_tw_res.sp_cost) + " SP) - click an enemy in range!");
        } else {
            scr_audio_play_ui("cancel");
            add_log("[TWIN ATTACK] Disarmed.");
        }
    } else {
        twin_attack_armed = false;
        scr_audio_play_ui("cancel");
        add_log("[TWIN ATTACK] Unavailable: " + _tw_res.reason);
    }
}

// Direct Ace Overdrive Hotkey [G]
if (!show_settings_modal && !show_help_modal && !battle_forecast.active && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) && keyboard_check_pressed(ord("G"))) {
    var _od_u = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
    if (!is_undefined(_od_u) && _od_u.team == "ALLIED" && is_ace_overdrive_ready(_od_u)) {
        trigger_ace_active_skill(_od_u);
        combat_tactics_open = false;
        spirit_tray_open = false;
        exit;
    } else {
        scr_audio_play_ui("cancel");
        add_log("[ACE OVERDRIVE] Requires an Allied Ace at Will >= 120 or Hull <= 40% (1/Battle).");
    }
}

// SRW Spirit Command Tray Hotkeys [1-6] & Pilot Skill [7] when Tray is Open
if (spirit_tray_open && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
    var _sp_u = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
    if (keyboard_check_pressed(ord("1"))) { cast_spirit_command(_sp_u, "STRIKE");     exit; }
    if (keyboard_check_pressed(ord("2"))) { cast_spirit_command(_sp_u, "FLASH");      exit; }
    if (keyboard_check_pressed(ord("3"))) { cast_spirit_command(_sp_u, "VALOR");      exit; }
    if (keyboard_check_pressed(ord("4"))) { cast_spirit_command(_sp_u, "IRON_WALL");  exit; }
    if (keyboard_check_pressed(ord("5"))) { cast_spirit_command(_sp_u, "TRUST");      exit; }
    if (keyboard_check_pressed(ord("6"))) { cast_spirit_command(_sp_u, "ACCELERATE"); exit; }
    if (keyboard_check_pressed(ord("7"))) { if (trigger_unit_pilot_skill(_sp_u)) spirit_tray_open = false; exit; }
}

// =========================================================================
// 8. COMBAT STATE MACHINE
// =========================================================================
switch (state) {

    // ---------------------------------------------------------------------
    // A. PLAYER PHASE: Commander Orders
    // ---------------------------------------------------------------------
    case COMBAT_STATE.PLAYER_PHASE:
        if (!srw_cutin.active) {
            for (var _hi = 0; _hi < array_length(units); _hi++) {
                var _hu = units[_hi];
                if (_hu.team == "HOSTILE" && !_hu.is_destroyed && is_ace_overdrive_ready(_hu)) {
                    var _h_sk = scr_ace_get_active_skill(_hu.ace_character_id);
                    if (is_struct(_h_sk) && (_h_sk[$ "effect_type"] ?? "") != "DOUBLE_TURN_OVERDRIVE") {
                        trigger_ace_active_skill(_hu);
                        break;
                    }
                }
            }
            if (state != COMBAT_STATE.PLAYER_PHASE) exit;
        }
        // Clicking units on the isometric battlefield (with Gihren's Greed Stack Cycling)
        if (_click && !_hud_blocked) {
            var _clicked_unit = false;
            var _tile_allies = [];
            for (var u = 0; u < array_length(units); u++) {
                var _chk = units[u];
                if (!_chk.is_destroyed && _chk.grid_c == hover_c && _chk.grid_r == hover_r && _chk.team == "ALLIED") {
                    array_push(_tile_allies, u);
                }
            }
            if (array_length(_tile_allies) > 1) {
                var _found_cur = -1;
                for (var ti = 0; ti < array_length(_tile_allies); ti++) {
                    if (_tile_allies[ti] == selected_unit_idx) { _found_cur = ti; break; }
                }
                var _next_u_idx = _tile_allies[(_found_cur + 1) % array_length(_tile_allies)];
                select_unit(_next_u_idx);
                add_log("[STACK CYCLE] Selected " + units[_next_u_idx].callsign + " [" + string((_found_cur + 1) % array_length(_tile_allies) + 1) + "/" + string(array_length(_tile_allies)) + " IN STACK]");
                _clicked_unit = true;
            } else {
                for (var u = 0; u < array_length(units); u++) {
                    var _chk = units[u];
                    if (!_chk.is_destroyed && _chk.grid_c == hover_c && _chk.grid_r == hover_r) {
                        if (_chk.team == "ALLIED") {
                            select_unit(u);
                            add_log("[UNIT SELECTED] Switched focus to " + _chk.callsign);
                            _clicked_unit = true;
                            break;
                        } else {
                            target_unit_idx = u;
                            var _sel_atk = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
                            if (_sel_atk != undefined && _sel_atk.team == "ALLIED" && !_sel_atk.is_destroyed) {
                                var _clk_d = calculate_distance(_sel_atk.grid_c, _sel_atk.grid_r, _chk.grid_c, _chk.grid_r);
                                var _smart_w = select_smart_context_weapon(_sel_atk, _chk, _clk_d, weapon_override_mode);
                                var _atk_stk = get_stack_at_tile(_sel_atk.grid_c, _sel_atk.grid_r, _sel_atk.team);
                                var _can_atk_stk = (array_length(_atk_stk) > 1 && !(twin_attack_armed && get_twin_attack_partner(_sel_atk, _chk).eligible) && get_stack_max_firepower(_atk_stk, _chk, _clk_d, _sel_atk, _smart_w).unit_count > 0);
                                if (!is_undefined(_smart_w) || _can_atk_stk) {
                                    if (execute_smart_attack(_sel_atk, _chk, _smart_w, _clk_d, _atk_stk)) {
                                        weapon_override_mode = "AUTO";
                                        _clicked_unit = true;
                                        exit;
                                    }
                                } else {
                                    add_log("[TARGET LOCK] " + _chk.callsign + " (Dist " + string(_clk_d) + ") out of range or insufficient AP - move closer or press [1/2/3].");
                                }
                            } else {
                                add_log("[TARGET ACQUIRED] Diagnostics locked on " + _chk.callsign);
                            }
                            _clicked_unit = true;
                            break;
                        }
                    }
                }
            }
        }

        // Hotkeys
        if (keyboard_check_pressed(ord("H"))) { deployment_deck_active = !deployment_deck_active; }
        if (keyboard_check_pressed(vk_tab)) cycle_allied_unit();
        if (keyboard_check_pressed(ord("F"))) cycle_unit_facing(units[selected_unit_idx]);
        if (keyboard_check_pressed(ord("D"))) { stack_drawer_open = !stack_drawer_open; scr_audio_play_ui("click"); }
        if (keyboard_check_pressed(ord("S"))) { split_mode_active = !split_mode_active; scr_audio_play_ui("click"); add_log("[SPLIT MODE] " + (split_mode_active ? "Select units in drawer to peel off." : "Disengaged.")); }
        if (keyboard_check_pressed(ord("R"))) { var _u_sel = units[selected_unit_idx]; if (_u_sel != undefined) reorganize_stack(_u_sel.grid_c, _u_sel.grid_r, _u_sel.team); }
        if (keyboard_check_pressed(ord("M"))) {
            var _mv_u = units[selected_unit_idx];
            if (_mv_u.current_ap <= 0 || (_mv_u[$ "braced"] ?? false)) {
                scr_audio_play_ui("cancel");
                add_log("[NO MOVE] " + _mv_u.callsign + " has 0 AP or is braced! Press [Z] to Undo Move if available.");
            } else {
                twin_attack_armed = false;
                recalculate_moves();
                state = COMBAT_STATE.MOVE_MODE;
            }
        }
        if (keyboard_check_pressed(ord("1"))) {
            var _wu1 = units[selected_unit_idx];
            weapon_override_mode = "RANGED";
            for (var _wi1 = 0; _wi1 < array_length(_wu1.weapons); _wi1++) {
                if (!is_weapon_melee_class(_wu1.weapons[_wi1]) && !is_weapon_special_class(_wu1.weapons[_wi1])) { selected_weapon = _wi1; break; }
            }
            scr_audio_play_ui("tab");
            state = COMBAT_STATE.TARGET_MODE;
            add_log("[WEAPON MODE] RANGED override active - click hostile target in range.");
        }
        if (keyboard_check_pressed(ord("2"))) {
            var _wu2 = units[selected_unit_idx];
            weapon_override_mode = "MELEE";
            for (var _wi2 = 0; _wi2 < array_length(_wu2.weapons); _wi2++) {
                if (is_weapon_melee_class(_wu2.weapons[_wi2])) { selected_weapon = _wi2; break; }
            }
            scr_audio_play_ui("tab");
            state = COMBAT_STATE.TARGET_MODE;
            add_log("[WEAPON MODE] MELEE override active - click adjacent hostile target.");
        }
        if (keyboard_check_pressed(ord("3"))) {
            var _wu3 = units[selected_unit_idx];
            weapon_override_mode = "SPECIAL";
            for (var _wi3 = 0; _wi3 < array_length(_wu3.weapons); _wi3++) {
                if (is_weapon_special_class(_wu3.weapons[_wi3])) { selected_weapon = _wi3; break; }
            }
            scr_audio_play_ui("tab");
            state = COMBAT_STATE.TARGET_MODE;
            add_log("[WEAPON MODE] SPECIAL / FINISHER override active - click hostile target.");
        }
        if (keyboard_check_pressed(ord("4"))) {
            var _wu4 = units[selected_unit_idx];
            weapon_override_mode = "SPECIAL";
            if (array_length(_wu4.weapons) > 3) selected_weapon = 3;
            scr_audio_play_ui("tab");
            state = COMBAT_STATE.TARGET_MODE;
        }
        if (keyboard_check_pressed(ord("N")) && state == COMBAT_STATE.PLAYER_PHASE) {
            if (evaluate_nemesis_incursion()) {
                state = COMBAT_STATE.NEMESIS_INCURSION;
                nemesis_incursion_state = 0;
                nemesis_incursion_timer = 0;
                add_log("[MANUAL TRIGGER] Nemesis incursion drop-pod dispatched!");
            }
        }
        if (keyboard_check_pressed(ord("B"))) {
            var _cur_u = units[selected_unit_idx];
            if (!(_cur_u[$ "braced"] ?? false) && !(_cur_u[$ "has_acted"] ?? false)) {
                _cur_u.braced = true;
                _cur_u.has_acted = true;
                _cur_u.current_ap = 0;
                var _m_en_b = _cur_u[$ "max_en"] ?? 160;
                var _en_rec = max(10, floor(_m_en_b * 0.20));
                _cur_u.en = min(_m_en_b, (_cur_u[$ "en"] ?? _m_en_b) + _en_rec);
                recalculate_moves();
                scr_audio_play_ui("confirm");
                add_log("[TACTICAL DEFEND] " + _cur_u.callsign + " braced! Shield Guard, 0.50x DMG, +" + string(_en_rec) + " EN!");
            } else {
                scr_audio_play_ui("cancel");
                add_log("[DEFEND] " + _cur_u.callsign + " has already expended its turn!");
            }
        }
        if (keyboard_check_pressed(ord("K"))) {
            spirit_tray_open = !spirit_tray_open;
            if (spirit_tray_open) combat_tactics_open = false;
            scr_audio_play_ui("tab");
        }
        if (keyboard_check_pressed(vk_space)) {
            begin_turn_execution();
        }
        if (keyboard_check_pressed(ord("A"))) {
            weapon_override_mode = "AUTO";
            twin_attack_armed = false;
            state = COMBAT_STATE.TARGET_MODE;
            scr_audio_play_ui("tab");
            add_log("[SMART TARGET] 1-click enemy (Range 1 Melee / Range 2+ Ranged) or [1/2/3] override.");
        }
        if (keyboard_check_pressed(ord("E"))) {
            var _ew_sel = units[selected_unit_idx];
            if (unit_has_ew_ping(_ew_sel) && !(_ew_sel[$ "braced"] ?? false) && (_ew_sel[$ "en"] ?? 0) >= 10) {
                state = COMBAT_STATE.EW_PING_MODE;
                scr_audio_play_ui("click");
                add_log("[EW PING] Click a hostile unit (Lock-On) or hex (ECM Chaff Cloud) within range.");
            } else {
                scr_audio_play_ui("cancel");
                add_log("[EW PING] Requires ready Recon/EW unit with >= 10 EN!");
            }
        }
        if (keyboard_check_pressed(ord("U"))) {
            auto_combat_enabled = !auto_combat_enabled;
            if (auto_combat_enabled) {
                auto_sim_step_count = 0;
                state = COMBAT_STATE.AUTO_SIM;
            }
            scr_audio_play_ui("confirm");
            add_log("[AUTO-COMBAT] Autonomous Battle Simulation: " + (auto_combat_enabled ? "ENGAGED" : "DISENGAGED"));
        }
        break;

    // ---------------------------------------------------------------------
    // B2. EW PING MODE: Paint Hostile Unit (Lock-On) or Hex (ECM_CHAFE_CLOUD)
    // ---------------------------------------------------------------------
    case COMBAT_STATE.EW_PING_MODE:
        if (_rclick || keyboard_check_pressed(vk_escape)) {
            state = COMBAT_STATE.PLAYER_PHASE;
            exit;
        }
        if (_click && !_hud_blocked && hover_c >= 0 && hover_c < grid_cols && hover_r >= 0 && hover_r < grid_rows) {
            var _ew_u = units[selected_unit_idx];
            if (apply_ew_ping(_ew_u, hover_c, hover_r)) {
                state = COMBAT_STATE.PLAYER_PHASE;
            }
            exit;
        }
        break;

    // ---------------------------------------------------------------------
    // B. MOVE MODE: Selecting Destination Tile on Isometric Grid
    // ---------------------------------------------------------------------
    case COMBAT_STATE.MOVE_MODE:
        if (keyboard_check_pressed(ord("A"))) {
            weapon_override_mode = "AUTO";
            state = COMBAT_STATE.TARGET_MODE;
            scr_audio_play_ui("tab");
            exit;
        }
        if (keyboard_check_pressed(vk_space)) {
            begin_turn_execution();
            exit;
        }
        if (keyboard_check_pressed(ord("K"))) {
            spirit_tray_open = !spirit_tray_open;
            if (spirit_tray_open) combat_tactics_open = false;
            scr_audio_play_ui("tab");
            exit;
        }
        if (_rclick || keyboard_check_pressed(vk_escape)) {
            // Milestone 55: Mid-Battle Tactical Radio Incursion
                if (turn_number >= mid_battle_incursion_turn && !mid_battle_incursion_triggered) {
                    trigger_mid_battle_tactical_incursion();
                }

                state = COMBAT_STATE.PLAYER_PHASE;
            exit;
        }

        if (_click && !_hud_blocked && hover_c >= 0 && hover_c < grid_cols && hover_r >= 0 && hover_r < grid_rows) {
            var _cur_u = units[selected_unit_idx];
            for (var m = 0; m < array_length(valid_move_tiles); m++) {
                var _tile = valid_move_tiles[m];
                if (_tile.col == hover_c && _tile.row == hover_r) {
                    var _moving_units = [];
                    if (split_mode_active) {
                        for (var u = 0; u < array_length(units); u++) {
                            var _chk = units[u];
                            if (!_chk.is_destroyed && _chk.grid_c == _cur_u.grid_c && _chk.grid_r == _cur_u.grid_r) {
                                if (variable_struct_exists(split_selected_units, _chk.id) && split_selected_units[$ _chk.id] == true) {
                                    array_push(_moving_units, _chk);
                                }
                            }
                        }
                        if (array_length(_moving_units) == 0) array_push(_moving_units, _cur_u);
                        split_mode_active = false;
                        split_selected_units = {};
                    } else {
                        _moving_units = get_stack_at_tile(_cur_u.grid_c, _cur_u.grid_r, _cur_u.team);
                        if (array_length(_moving_units) == 0) array_push(_moving_units, _cur_u);
                    }

                    move_undo_batch_counter++;
                    var _move_batch_id = move_undo_batch_counter;
                    for (var mu = 0; mu < array_length(_moving_units); mu++) {
                        var _mu_u = _moving_units[mu];
                        if ((_mu_u[$ "move_undo_c"] ?? -1) < 0) {
                            _mu_u.move_undo_c = _mu_u.grid_c;
                            _mu_u.move_undo_r = _mu_u.grid_r;
                            _mu_u.move_undo_ap = _mu_u.current_ap;
                            _mu_u.move_undo_accel = (_mu_u[$ "spirit_accelerate"] ?? false);
                        }
                        _mu_u.move_undo_batch = _move_batch_id;
                        _mu_u.facing = iso_get_facing(_mu_u.grid_c, _mu_u.grid_r, hover_c, hover_r);
                        _mu_u.grid_c = hover_c;
                        _mu_u.grid_r = hover_r;
                        _mu_u.elev = grid_elev[hover_c][hover_r];
                        _mu_u.current_ap = max(0, _mu_u.current_ap - max(1, _tile.cost));
                        _mu_u.has_moved = true;
                        _mu_u.spirit_accelerate = false;
                        _mu_u.anim_state = (_mu_u.mech_type == "hyena") ? "walk" : ((_mu_u.mech_type == "aether") ? "boost" : "idle");
                        _mu_u.anim_timer = 20;
                    }
                    recalculate_moves();

                    scr_audio_play_sfx(snd_mech_step, 0.85, 0.08);
                    add_log("[TACTICAL MARCH] Battlegroup (" + string(array_length(_moving_units)) + " units) moved to (" + string(hover_c) + ", " + string(hover_r) + ") [Cost " + string(_tile.cost) + "]");
                    if (array_length(_moving_units) > 0) check_base_capture(_moving_units[0]);
                    // High-Speed Vernier Zoom-Past Observer Shock during Live Military Adoption Trials!
                    var _is_tr_mv = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_combat_context") && !is_undefined(obj_GameManager.active_combat_context) && (obj_GameManager.active_combat_context[$ "is_proving_trial"] ?? false));
                    if (_is_tr_mv && !trial_bark_speed && _tile.cost >= 3 && array_length(_moving_units) > 0) {
                        trial_bark_speed = true;
                        var _z_sx = iso_to_screen_x(hover_c, hover_r, grid_elev[hover_c][hover_r], cam_x, cam_y, zoom);
                        var _z_sy = iso_to_screen_y(hover_c, hover_r, grid_elev[hover_c][hover_r], cam_x, cam_y, zoom);
                        add_floating_text(_z_sx, _z_sy - 48, "SONIC VERNIER OVERDRIVE!", make_color_rgb(80, 240, 255));
                        scr_vn_trigger_combat_intercom("ADM. HELMUT ZHAO [OBSERVER]", spr_portrait_zhao, "Look at those radar tracks! That Mobile Suit just out-accelerated our assault choppers in a standing burn - nothing in our fleet can catch it!", 230, make_color_rgb(100, 235, 195));
                    }
                    check_proximity_cross_banter();
                    state = COMBAT_STATE.PLAYER_PHASE;
                    exit;
                }
            }
        }
        break;

    // ---------------------------------------------------------------------
    // C0. WEAPON PICKER: Choose Affordable Arsenal Before Target Selection
    // ---------------------------------------------------------------------
    case COMBAT_STATE.WEAPON_PICKER:
        if (_rclick || keyboard_check_pressed(vk_escape)) {
            weapon_picker_hover = -1;
            state = COMBAT_STATE.PLAYER_PHASE;
            scr_audio_play_ui("cancel");
            exit;
        }
        var _wp_u = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
        if (!is_struct(_wp_u) || (_wp_u[$ "is_destroyed"] ?? false)) {
            weapon_picker_hover = -1;
            state = COMBAT_STATE.PLAYER_PHASE;
            exit;
        }
        if (keyboard_check_pressed(vk_up) && array_length(_wp_u.weapons) > 0) {
            selected_weapon = (selected_weapon - 1 + array_length(_wp_u.weapons)) % array_length(_wp_u.weapons);
            scr_audio_play_ui("tab");
        }
        if (keyboard_check_pressed(vk_down) && array_length(_wp_u.weapons) > 0) {
            selected_weapon = (selected_weapon + 1) % array_length(_wp_u.weapons);
            scr_audio_play_ui("tab");
        }
        for (var _wk = 0; _wk < 4; _wk++) {
            if (keyboard_check_pressed(ord(string(_wk + 1))) && _wk < array_length(_wp_u.weapons)) {
                var _wchk_k = can_unit_use_weapon(_wp_u, _wp_u.weapons[_wk], -1, undefined, false);
                if (_wchk_k.ok) {
                    selected_weapon = _wk;
                    weapon_picker_hover = -1;
                    state = COMBAT_STATE.TARGET_MODE;
                    scr_audio_play_ui("confirm");
                    add_log("[WEAPON SELECTED] " + _wp_u.weapons[_wk].short_name + " locked - click a RED target hex!");
                } else {
                    scr_audio_play_ui("cancel");
                    add_log("[WEAPON LOCKED: " + _wchk_k.reason + "] " + _wp_u.weapons[_wk].short_name + " unavailable!");
                }
                exit;
            }
        }
        if ((keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) && selected_weapon >= 0 && selected_weapon < array_length(_wp_u.weapons)) {
            var _wchk_e = can_unit_use_weapon(_wp_u, _wp_u.weapons[selected_weapon], -1, undefined, false);
            if (_wchk_e.ok) {
                weapon_picker_hover = -1;
                state = COMBAT_STATE.TARGET_MODE;
                scr_audio_play_ui("confirm");
            } else {
                scr_audio_play_ui("cancel");
            }
            exit;
        }
        break;

    // ---------------------------------------------------------------------
    // C. TARGET MODE: Selecting Enemy Target Within Weapon Range
    // ---------------------------------------------------------------------
    case COMBAT_STATE.TARGET_MODE:
        if (_rclick || keyboard_check_pressed(vk_escape)) {
            twin_attack_armed = false;
            weapon_override_mode = "AUTO";
            state = COMBAT_STATE.PLAYER_PHASE;
            exit;
        }
        if (!spirit_tray_open) {
            var _tm_u = units[selected_unit_idx];
            if (keyboard_check_pressed(ord("W"))) {
                var _modes_w = ["AUTO", "RANGED", "MELEE", "SPECIAL"];
                var _cur_mi = 0;
                for (var _mi = 0; _mi < array_length(_modes_w); _mi++) {
                    if (_modes_w[_mi] == weapon_override_mode) { _cur_mi = _mi; break; }
                }
                weapon_override_mode = _modes_w[(_cur_mi + 1) mod array_length(_modes_w)];
                scr_audio_play_ui("tab");
                add_log("[WEAPON MODE] Override: " + weapon_override_mode);
            }
            if (keyboard_check_pressed(ord("1"))) {
                weapon_override_mode = (weapon_override_mode == "RANGED") ? "AUTO" : "RANGED";
                for (var _t1 = 0; _t1 < array_length(_tm_u.weapons); _t1++) {
                    if (!is_weapon_melee_class(_tm_u.weapons[_t1]) && !is_weapon_special_class(_tm_u.weapons[_t1])) { selected_weapon = _t1; break; }
                }
                scr_audio_play_ui("tab");
                add_log("[WEAPON MODE] " + ((weapon_override_mode == "AUTO") ? "SMART AUTO" : "RANGED"));
            }
            if (keyboard_check_pressed(ord("2"))) {
                weapon_override_mode = (weapon_override_mode == "MELEE") ? "AUTO" : "MELEE";
                for (var _t2 = 0; _t2 < array_length(_tm_u.weapons); _t2++) {
                    if (is_weapon_melee_class(_tm_u.weapons[_t2])) { selected_weapon = _t2; break; }
                }
                scr_audio_play_ui("tab");
                add_log("[WEAPON MODE] " + ((weapon_override_mode == "AUTO") ? "SMART AUTO" : "MELEE"));
            }
            if (keyboard_check_pressed(ord("3"))) {
                weapon_override_mode = (weapon_override_mode == "SPECIAL") ? "AUTO" : "SPECIAL";
                for (var _t3 = 0; _t3 < array_length(_tm_u.weapons); _t3++) {
                    if (is_weapon_special_class(_tm_u.weapons[_t3])) { selected_weapon = _t3; break; }
                }
                scr_audio_play_ui("tab");
                add_log("[WEAPON MODE] " + ((weapon_override_mode == "AUTO") ? "SMART AUTO" : "SPECIAL / FINISHER"));
            }
        }

        var _cur_u = units[selected_unit_idx];

        // Single Unified HP Bar: legacy aimed-shot keys disabled for streamlined accessibility

        // Auto-update target_unit_idx when hovering over enemy
        for (var u = 0; u < array_length(units); u++) {
            var _target = units[u];
            if (_target.team == "HOSTILE" && !_target.is_destroyed && _target.grid_c == hover_c && _target.grid_r == hover_r) {
                target_unit_idx = u;
                break;
            }
        }

        if (_click && !_hud_blocked) {
            _cur_u = units[selected_unit_idx];
            if (array_length(_cur_u.weapons) <= 0) exit;

            for (var u = 0; u < array_length(units); u++) {
                var _target = units[u];
                if (_target.team == "HOSTILE" && !_target.is_destroyed && _target.grid_c == hover_c && _target.grid_r == hover_r) {
                    var _dist = calculate_distance(_cur_u.grid_c, _cur_u.grid_r, _target.grid_c, _target.grid_r);
                    var _w = select_smart_context_weapon(_cur_u, _target, _dist, weapon_override_mode);
                    var _friendly_stack = get_stack_at_tile(_cur_u.grid_c, _cur_u.grid_r, _cur_u.team);

                    if (twin_attack_armed && get_twin_attack_partner(_cur_u, _target).eligible) {
                        var _w_twin = !is_undefined(_w) ? _w : ((selected_weapon >= 0 && selected_weapon < array_length(_cur_u.weapons)) ? _cur_u.weapons[selected_weapon] : _cur_u.weapons[0]);
                        var _tw_eff_max = _w_twin.range_max + max(0, _cur_u.elev - _target.elev);
                        if (_dist >= _w_twin.range_min && _dist <= _tw_eff_max && can_unit_use_weapon(_cur_u, _w_twin, _dist, _target, false).ok) {
                            open_player_forecast(_cur_u, _target, _w_twin, _dist, _friendly_stack);
                            resolve_battle_forecast("TWIN");
                            twin_attack_armed = false;
                            weapon_override_mode = "AUTO";
                            exit;
                        }
                    }

                    var _can_tm_stk = (array_length(_friendly_stack) > 1 && get_stack_max_firepower(_friendly_stack, _target, _dist, _cur_u, _w).unit_count > 0);
                    if (!is_undefined(_w) || _can_tm_stk) {
                        if (execute_smart_attack(_cur_u, _target, _w, _dist, _friendly_stack)) {
                            weapon_override_mode = "AUTO";
                            exit;
                        }
                    }

                    // Out of range, insufficient AP/EN/Will, or airborne melee rejection
                    var _fb_w = (selected_weapon >= 0 && selected_weapon < array_length(_cur_u.weapons)) ? _cur_u.weapons[selected_weapon] : _cur_u.weapons[0];
                    if (weapon_override_mode == "MELEE" && _dist == 1 && ((variable_struct_exists(_target, "is_aircraft") && _target.is_aircraft) || variable_struct_get(_target, "move_type") == "aero") && (!variable_struct_exists(_cur_u, "is_aircraft") || !_cur_u.is_aircraft)) {
                        add_log("[INVALID VECTOR] Airborne aircraft cannot be engaged with surface melee!");
                    } else if (is_struct(_fb_w)) {
                        var _fb_chk = can_unit_use_weapon(_cur_u, _fb_w, _dist, _target, false);
                        add_log("[NO VALID STRIKE: " + (_fb_chk.reason == "OK" ? "OUT OF RANGE" : _fb_chk.reason) + "] Dist " + string(_dist) + " | Mode " + weapon_override_mode);
                    }
                    scr_audio_play_ui("cancel");
                    exit;
                }
            }
        }
        break;

    // ---------------------------------------------------------------------
    // C1. SPLIT-SCREEN PRE-BATTLE FORECAST (Player & Enemy Phase)
    // ---------------------------------------------------------------------
    case COMBAT_STATE.BATTLE_FORECAST:
        if (!battle_forecast.active) {
            state = battle_forecast.is_enemy_phase ? COMBAT_STATE.AI_PHASE : COMBAT_STATE.PLAYER_PHASE;
            exit;
        }
        if (keyboard_check_pressed(ord("C"))) {
            toggle_duel_animations();
            exit;
        }
        if (battle_forecast.is_enemy_phase) {
            // Enemy Phase Defense: NO cancel/abort allowed! Player picks COUNTER / EVADE / DEFEND.
            if (_rclick || keyboard_check_pressed(vk_escape)) {
                scr_audio_play_ui("cancel");
                exit;
            }
            if ((keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("Q"))) && array_length(battle_forecast.counter_options) > 1) {
                var _nc_l = array_length(battle_forecast.counter_options);
                battle_forecast.counter_sel_idx = (battle_forecast.counter_sel_idx - 1 + _nc_l) % _nc_l;
                scr_audio_play_ui("tab");
            }
            if ((keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("E"))) && array_length(battle_forecast.counter_options) > 1) {
                var _nc_r = array_length(battle_forecast.counter_options);
                battle_forecast.counter_sel_idx = (battle_forecast.counter_sel_idx + 1) % _nc_r;
                scr_audio_play_ui("tab");
            }
            if (keyboard_check_pressed(ord("1"))) {
                if (array_length(battle_forecast.counter_options) > 0) {
                    battle_forecast.reaction_mode = "COUNTER";
                    resolve_battle_forecast("COUNTER");
                } else {
                    scr_audio_play_ui("cancel");
                }
                exit;
            }
            if (keyboard_check_pressed(ord("2"))) {
                battle_forecast.reaction_mode = "EVADE";
                resolve_battle_forecast("EVADE");
                exit;
            }
            if (keyboard_check_pressed(ord("3"))) {
                battle_forecast.reaction_mode = "DEFEND";
                resolve_battle_forecast("DEFEND");
                exit;
            }
            if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) {
                resolve_battle_forecast(battle_forecast.reaction_mode);
                exit;
            }
        } else {
            // Player Phase Attack Forecast: START BATTLE / TWIN / CANCEL
            if (_rclick || keyboard_check_pressed(vk_escape)) {
                resolve_battle_forecast("CANCEL");
                exit;
            }
            if (keyboard_check_pressed(ord("T"))) {
                if (get_twin_attack_partner(battle_forecast.attacker, battle_forecast.defender).eligible) {
                    resolve_battle_forecast("TWIN");
                    exit;
                }
            }
            if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space) || keyboard_check_pressed(ord("1"))) {
                resolve_battle_forecast("START");
                exit;
            }
        }
        break;

    // ---------------------------------------------------------------------
    // C2. PRE-CLASH TACTICAL COMMAND MENU (Gihren's Greed Stance Prompt)
    // ---------------------------------------------------------------------
    case COMBAT_STATE.CLASH_PROMPT:
        if (_rclick || keyboard_check_pressed(vk_escape) || keyboard_check_pressed(ord("4"))) {
            resolve_clash_prompt("RETREAT");
            exit;
        }
        if (keyboard_check_pressed(ord("1"))) { resolve_clash_prompt("CHARGE"); exit; }
        if (keyboard_check_pressed(ord("2")) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) { resolve_clash_prompt("VOLLEY"); exit; }
        if (keyboard_check_pressed(ord("3"))) { resolve_clash_prompt("DEFEND"); exit; }
        if (keyboard_check_pressed(ord("T")) || keyboard_check_pressed(ord("5"))) {
            if (get_twin_attack_partner(clash_prompt.attacker, clash_prompt.defender).eligible) {
                resolve_clash_prompt("TWIN");
                exit;
            }
        }
        break;

    // ---------------------------------------------------------------------
    // D. ATTACK EXECUTION: Waiting for In-Flight Projectiles to Resolve
    // ---------------------------------------------------------------------
    case COMBAT_STATE.ATTACK_EXECUTION:
        if (battle_cinematic.active) {
            update_battle_cinematic();
            exit;
        }

        if (array_length(projectiles) == 0) {
            if (check_combat_resolution()) {
                exit;
            }

            // Return to prior phase (or drain next Gihren's Greed queued order!)
            if (executing_queued_orders) {
                pop_and_execute_next_order();
            } else if (auto_combat_enabled) {
                state = COMBAT_STATE.AUTO_SIM;
            } else if (state_timer > 0) {
                state = COMBAT_STATE.AI_PHASE;
            } else {
                state = COMBAT_STATE.PLAYER_PHASE;
                recalculate_moves();
            }
        }
        break;

    // ---------------------------------------------------------------------
    // E. AI PHASE: Hostile Syndicate Battlegroup Sequencing
    // ---------------------------------------------------------------------
    case COMBAT_STATE.AI_PHASE:
        if (!hostile_turn_ace_ticked) {
            hostile_turn_ace_ticked = true;
            tick_team_ace_durations("HOSTILE");
        }
        ai_action_timer++;
        if (ai_action_timer >= 28) {
            ai_action_timer = 0;

            // Find next active hostile unit that has not acted
            var _found_actor = false;
            while (ai_unit_index < array_length(units)) {
                var _ai_u = units[ai_unit_index];
                if (_ai_u.team == "HOSTILE" && !_ai_u.is_destroyed && !(_ai_u[$ "has_acted"] ?? false)) {
                    _found_actor = true;
                    break;
                }
                ai_unit_index++;
            }

            if (_found_actor) {
                var _ai_u = units[ai_unit_index];

                if (!srw_cutin.active && is_ace_overdrive_ready(_ai_u)) {
                    trigger_ace_active_skill(_ai_u);
                    if (state != COMBAT_STATE.AI_PHASE || _ai_u.is_destroyed) {
                        ai_unit_index++;
                        exit;
                    }
                }

                // Find closest living allied unit (or Nemesis Priority Target)
                var _best_target = undefined;
                var _best_dist = 999;

                // Nemesis Threat Priority Override (Document 19)
                if (variable_struct_get(_ai_u, "is_nemesis") == true && variable_struct_exists(_ai_u, "nemesis_target_id") && _ai_u.nemesis_target_id != "") {
                    for (var u = 0; u < array_length(units); u++) {
                        if (units[u].id == _ai_u.nemesis_target_id && !units[u].is_destroyed) {
                            _best_target = units[u];
                            _best_dist = calculate_distance(_ai_u.grid_c, _ai_u.grid_r, units[u].grid_c, units[u].grid_r);
                            break;
                        }
                    }
                }

                // Goal F: Platoon Role AI Specialization
                var _max_w_range = 1;
                var _has_melee = false;
                for (var w = 0; w < array_length(_ai_u.weapons); w++) {
                    if (_ai_u.weapons[w].range_max > _max_w_range) _max_w_range = _ai_u.weapons[w].range_max;
                    if (_ai_u.weapons[w].proj_type == "MELEE") _has_melee = true;
                }
                var _ai_role = "VANGUARD";
                if (_max_w_range >= 5 || _ai_u.mech_type == "siegebreaker") _ai_role = "SNIPER";
                else if (_has_melee || _max_w_range <= 2 || _ai_u.mech_type == "muramasa") _ai_role = "FLANKER";

                // Module 3 + Pass F: Faction AI Quirks with Fair-Play Spread-Pressure Guardrail
                var _f_doc = variable_instance_exists(id, "enemy_ai_doctrine") ? enemy_ai_doctrine : "SWARM";
                if (_best_target == undefined) {
                    var _best_score = -999999;
                    for (var u = 0; u < array_length(units); u++) {
                        var _allied_chk = units[u];
                        if (_allied_chk.team == "ALLIED" && !_allied_chk.is_destroyed) {
                            var _d = calculate_distance(_ai_u.grid_c, _ai_u.grid_r, _allied_chk.grid_c, _allied_chk.grid_r);
                            var _hp_r = _allied_chk.components.torso.cur / max(1, _allied_chk.components.torso.max);
                            var _hits_t = variable_struct_get(_allied_chk, "hits_taken_this_turn") ?? 0;
                            var _score = 100 - (_d * 6) - (_hits_t * 35) - ((_hp_r < 0.30) ? 45 : 0);
                            if (_f_doc == "SNIPER" && (_allied_chk.mech_type == "support" || (variable_struct_get(_allied_chk, "is_pilot_ace") ?? false))) {
                                _score += 18;
                            } else if (_f_doc == "FLANKER" && _hp_r >= 0.30 && _hp_r < 0.75) {
                                _score += 15;
                            }
                            if (_score > _best_score) {
                                _best_score = _score;
                                _best_target = _allied_chk;
                                _best_dist = _d;
                            }
                        }
                    }
                }

                var _fired = false;
                if (_best_target != undefined) {
                    // Step 1: Stationary Fire (can use non-[P] heavy / long-range weapons if not moved yet)
                    var _best_ai_w = undefined;
                    var _best_ai_wdmg = -1;
                    for (var w = 0; w < array_length(_ai_u.weapons); w++) {
                        var _ai_w = _ai_u.weapons[w];
                        if (can_unit_use_weapon(_ai_u, _ai_w, _best_dist, _best_target, false).ok) {
                            if ((_ai_w[$ "damage"] ?? 0) > _best_ai_wdmg) {
                                _best_ai_wdmg = _ai_w[$ "damage"] ?? 0;
                                _best_ai_w = _ai_w;
                            }
                        }
                    }

                    if (!is_undefined(_best_ai_w)) {
                        var _used_dt_s = (_ai_u[$ "ace_double_turn_ready"] ?? false);
                        if (_used_dt_s) {
                            _ai_u.ace_double_turn_ready = false;
                            _ai_u.has_moved = false;
                            _ai_u.has_acted = false;
                        } else {
                            _ai_u.has_acted = true;
                            ai_unit_index++;
                        }
                        // A-148: Zero-Modal Fast Auto-Counter Enemy Phase (no blocking forecast popup)
                        _ai_u.facing = iso_get_facing(_ai_u.grid_c, _ai_u.grid_r, _best_target.grid_c, _best_target.grid_r);
                        _ai_u.anim_state = _best_ai_w.anim_state;
                        _ai_u.anim_timer = 28;
                        _ai_u.recoil_x = (_ai_u.facing == 0 || _ai_u.facing == 2) ? -12 : 12;

                        if (!should_play_srw_duel(_ai_u, _best_target, false)) {
                            consume_unit_weapon_resources(_ai_u, _best_ai_w);
                        }
                        spawn_combat_projectile(_ai_u, _best_target, _best_ai_w);
                        if (_used_dt_s && battle_cinematic.active) {
                            battle_cinematic.preserve_atk_action = true;
                        }
                        add_log("[HOSTILE ENGAGEMENT] " + _ai_u.callsign + " fires " + _best_ai_w.name + " at " + _best_target.callsign + "!");
                        state = COMBAT_STATE.ATTACK_EXECUTION;
                        state_timer = 1;
                        _fired = true;
                    }

                    // Step 2: Multi-Tile BFS Move + [P] Post-Movement Weapon Fire
                    if (!_fired && !(_ai_u[$ "has_moved"] ?? false) && _ai_u.components.legs.intact) {
                        var _ai_move_pool = max(1, (_ai_u[$ "move_range"] ?? 5) + ((turn_number == 1) ? (_ai_u[$ "turn1_bonus_move"] ?? 0) : 0) - (_ai_u[$ "suppression_move_pen"] ?? 0) + ((_ai_u[$ "spirit_accelerate"] ?? false) ? 3 : 0));
                        var _bfs_cost = array_create(grid_cols);
                        for (var _bc = 0; _bc < grid_cols; _bc++) _bfs_cost[_bc] = array_create(grid_rows, 999999);
                        _bfs_cost[_ai_u.grid_c][_ai_u.grid_r] = 0;
                        var _bfs_q = [{ col: _ai_u.grid_c, row: _ai_u.grid_r, cost: 0 }];
                        var _bfs_h = 0;
                        while (_bfs_h < array_length(_bfs_q)) {
                            var _bcur = _bfs_q[_bfs_h];
                            _bfs_h++;
                            if (_bcur.cost > _bfs_cost[_bcur.col][_bcur.row]) continue;
                            var _bnbrs = hex_get_neighbors(_bcur.col, _bcur.row);
                            for (var _bn = 0; _bn < 6; _bn++) {
                                var _nc = _bnbrs[_bn][0];
                                var _nr = _bnbrs[_bn][1];
                                if (_nc < 0 || _nc >= grid_cols || _nr < 0 || _nr >= grid_rows) continue;
                                var _hostile_blk = false;
                                for (var _ou = 0; _ou < array_length(units); _ou++) {
                                    var _ochk = units[_ou];
                                    if (!_ochk.is_destroyed && _ochk.team != _ai_u.team && _ochk.grid_c == _nc && _ochk.grid_r == _nr) {
                                        _hostile_blk = true;
                                        break;
                                    }
                                }
                                if (_hostile_blk) continue;
                                var _scost = get_terrain_move_cost(_ai_u, _bcur.col, _bcur.row, _nc, _nr);
                                if (_scost >= 999) continue;
                                var _ncost = _bcur.cost + _scost;
                                if (_ncost <= _ai_move_pool && _ncost < _bfs_cost[_nc][_nr]) {
                                    _bfs_cost[_nc][_nr] = _ncost;
                                    array_push(_bfs_q, { col: _nc, row: _nr, cost: _ncost });
                                }
                            }
                        }

                        var _best_mc = _ai_u.grid_c;
                        var _best_mr = _ai_u.grid_r;
                        var _best_mscore = -999999;
                        var _saved_moved = _ai_u[$ "has_moved"] ?? false;
                        var _saved_elev = _ai_u.elev;
                        _ai_u.has_moved = true;

                        for (var _mc = 0; _mc < grid_cols; _mc++) {
                            for (var _mr = 0; _mr < grid_rows; _mr++) {
                                if (_bfs_cost[_mc][_mr] <= 0 || _bfs_cost[_mc][_mr] > _ai_move_pool) continue;
                                var _tile_occ = false;
                                var _fstack = 0;
                                for (var _ou2 = 0; _ou2 < array_length(units); _ou2++) {
                                    var _ochk2 = units[_ou2];
                                    if (!_ochk2.is_destroyed && _ochk2 != _ai_u && _ochk2.grid_c == _mc && _ochk2.grid_r == _mr) {
                                        if (_ochk2.team != _ai_u.team) { _tile_occ = true; break; }
                                        else _fstack++;
                                    }
                                }
                                if (_tile_occ || _fstack >= 6) continue;

                                var _cand_dist = calculate_distance(_mc, _mr, _best_target.grid_c, _best_target.grid_r);
                                _ai_u.elev = grid_elev[_mc][_mr];
                                var _p_best_dmg = 0;
                                for (var _pw_i = 0; _pw_i < array_length(_ai_u.weapons); _pw_i++) {
                                    var _pw_c = _ai_u.weapons[_pw_i];
                                    if ((_pw_c[$ "post_move"] ?? true) && can_unit_use_weapon(_ai_u, _pw_c, _cand_dist, _best_target, false).ok) {
                                        _p_best_dmg = max(_p_best_dmg, _pw_c[$ "damage"] ?? 0);
                                    }
                                }
                                var _cov_val = (grid_cover[_mc][_mr] == 2) ? 20 : ((grid_cover[_mc][_mr] == 1) ? 10 : 0);
                                var _mscore = (_p_best_dmg > 0 ? (10000 + _p_best_dmg) : 0) - (_cand_dist * 45) + _cov_val + (_ai_u.elev * 12) - (_fstack * 8);
                                if (_mscore > _best_mscore) {
                                    _best_mscore = _mscore;
                                    _best_mc = _mc;
                                    _best_mr = _mr;
                                }
                            }
                        }
                        _ai_u.has_moved = _saved_moved;
                        _ai_u.elev = _saved_elev;

                        if (_best_mc != _ai_u.grid_c || _best_mr != _ai_u.grid_r) {
                            _ai_u.facing = iso_get_facing(_ai_u.grid_c, _ai_u.grid_r, _best_mc, _best_mr);
                            _ai_u.grid_c = _best_mc;
                            _ai_u.grid_r = _best_mr;
                            _ai_u.elev = grid_elev[_best_mc][_best_mr];
                            _ai_u.has_moved = true;
                            _ai_u.spirit_accelerate = false;
                            add_log("[HOSTILE ADVANCE] " + _ai_u.callsign + " maneuvers to (" + string(_best_mc) + ", " + string(_best_mr) + ")!");
                            scr_audio_play_sfx(snd_mech_step, 0.75, 0.10);
                            check_proximity_cross_banter();

                            // Attempt post-movement [P] weapon fire
                            var _post_dist = calculate_distance(_ai_u.grid_c, _ai_u.grid_r, _best_target.grid_c, _best_target.grid_r);
                            var _best_p_w = undefined;
                            var _best_p_dmg = -1;
                            for (var _pw2 = 0; _pw2 < array_length(_ai_u.weapons); _pw2++) {
                                var _ai_pw = _ai_u.weapons[_pw2];
                                if ((_ai_pw[$ "post_move"] ?? true) && can_unit_use_weapon(_ai_u, _ai_pw, _post_dist, _best_target, false).ok) {
                                    if ((_ai_pw[$ "damage"] ?? 0) > _best_p_dmg) {
                                        _best_p_dmg = _ai_pw[$ "damage"] ?? 0;
                                        _best_p_w = _ai_pw;
                                    }
                                }
                            }
                            if (!is_undefined(_best_p_w)) {
                                var _used_dt_p = (_ai_u[$ "ace_double_turn_ready"] ?? false);
                                if (_used_dt_p) {
                                    _ai_u.ace_double_turn_ready = false;
                                    _ai_u.has_moved = false;
                                    _ai_u.has_acted = false;
                                } else {
                                    _ai_u.has_acted = true;
                                    ai_unit_index++;
                                }
                                // A-148: Zero-Modal Fast Auto-Counter Enemy Phase (no blocking forecast popup)
                                _ai_u.facing = iso_get_facing(_ai_u.grid_c, _ai_u.grid_r, _best_target.grid_c, _best_target.grid_r);
                                _ai_u.anim_state = _best_p_w.anim_state;
                                _ai_u.anim_timer = 28;
                                _ai_u.recoil_x = (_ai_u.facing == 0 || _ai_u.facing == 2) ? -12 : 12;

                                if (!should_play_srw_duel(_ai_u, _best_target, false)) {
                                    consume_unit_weapon_resources(_ai_u, _best_p_w);
                                }
                                spawn_combat_projectile(_ai_u, _best_target, _best_p_w);
                                if (_used_dt_p && battle_cinematic.active) {
                                    battle_cinematic.preserve_atk_action = true;
                                }
                                add_log("[HOSTILE [P] STRIKE] " + _ai_u.callsign + " fires " + _best_p_w.name + " on the move at " + _best_target.callsign + "!");
                                state = COMBAT_STATE.ATTACK_EXECUTION;
                                state_timer = 1;
                                _fired = true;
                            }
                        }
                    }

                    // Step 3: Fallback Brace / End Action
                    if (!_fired) {
                        var _ai_hp_pct = (_ai_u.components.torso.max > 0) ? (_ai_u.components.torso.cur / _ai_u.components.torso.max) : 1.0;
                        var _brace_thresh = (_f_doc == "PHALANX") ? 0.55 : ((_f_doc == "SWARM") ? 0.0 : 0.40);
                        if ((_brace_thresh > 0 && _ai_hp_pct < _brace_thresh) || ((_ai_role == "SNIPER" || _f_doc == "SNIPER") && _best_dist <= _max_w_range)) {
                            _ai_u.braced = true;
                            add_log("[AI TACTIC // " + _f_doc + "] " + _ai_u.callsign + " assumes BRACE STANCE (-40% incoming DMG)!");
                        }
                        if (_ai_u[$ "ace_double_turn_ready"] ?? false) {
                            _ai_u.ace_double_turn_ready = false;
                            _ai_u.has_moved = false;
                            _ai_u.has_acted = false;
                        } else {
                            _ai_u.has_acted = true;
                            ai_unit_index++;
                        }
                    }
                } else {
                    _ai_u.has_acted = true;
                    ai_unit_index++;
                }
            } else {
                // Hostile Phase Complete -> Refresh Next Turn & Process Supply Lines
                turn_number++;
                if (check_combat_resolution()) exit;
                if (process_flagship_siege_turn_step()) exit;
                tick_team_ace_durations("ALLIED");
                hostile_turn_ace_ticked = false;
                advance_combat_turn_timers(false);

                // Goal G & Module 3: 3-Phase Apex Crisis Boss Escalation + Barrier Recharge
                for (var _bu = 0; _bu < array_length(units); _bu++) {
                    var _u = units[_bu];
                    if (variable_struct_exists(_u, "is_apex_boss") && _u.is_apex_boss && !_u.is_destroyed) {
                        var _bhp_pct = _u.components.torso.cur / max(1, _u.components.torso.max);
                        if (boss_phase == 1 && _bhp_pct < 0.66) {
                            boss_phase = 2;
                            _u.max_en = (_u[$ "max_en"] ?? 180) + 30;
                            _u.en = _u.max_en;
                            _u.has_moved = false;
                            _u.move_undo_c = -1;
                            _u.move_undo_r = -1;
                            _u.has_acted = false;
                            trigger_srw_cutin(_u, "PHASE II // ARCHEO OVERDRIVE", "SANCTION PROTOCOL ESCALATED - DEPLOYING INTERCEPTOR DRONES!");
                            add_log("[BOSS PHASE II] Ouroboros Prime enters OVERDRIVE (+30 EN & +2 Archeo Drones)!");
                            for (var _dr = 0; _dr < 2; _dr++) {
                                var _dc = clamp(_u.grid_c + ((_dr == 0) ? -1 : 1), 1, grid_cols - 2);
                                var _drr = clamp(_u.grid_r + 1, 1, grid_rows - 2);
                                var _drone_u = {
                                    id: "ARCHEO_DRONE_" + string(_dr + 1),
                                    callsign: "Archeo Drone #" + string(_dr + 1),
                                    pilot_name: "Autonomous Sub-Core",
                                    team: "HOSTILE",
                                    mech_type: "kage",
                                    squad_type: "GRUNT",
                                    squad_members_count: 1,
                                    grid_c: _dc, grid_r: _drr, elev: grid_elev[_dc][_drr],
                                    visual_x: iso_to_screen_x(_dc, _drr, grid_elev[_dc][_drr], cam_x, cam_y, zoom),
                                    visual_y: iso_to_screen_y(_dc, _drr, grid_elev[_dc][_drr], cam_x, cam_y, zoom),
                                    recoil_x: 0, recoil_y: 0, recoil_shake: 0, facing: 3, anim_state: "idle", anim_frame: 0, anim_speed: 0.18, anim_timer: 0,
                                    image_blend: make_color_rgb(255, 110, 140),
                                    max_ap: 4, current_ap: 4, move_range: 5, accuracy: 86, evasion: 30,
                                    current_heat: 0, max_heat: 100, heat_dissipation: 25,
                                    is_destroyed: false, braced: false, is_aimed_shot: false,
                                    support_fire_used: false, support_def_used: false,
                                    ew_lock_stacks: 0, hits_taken_this_turn: 0,
                                    skill_acc_buff: 0, skill_dmg_buff: 0, skill_eva_buff: 0,
                                    ace_skill_used: false, ace_perfect_evade_turns: 0, ace_double_turn_ready: false,
                                    ace_character_id: "", ace_livery_color: c_white,
                                    ace_bastion_turns: 0, ace_bastion_dmg_red_pct: 0, ace_bastion_counter_mult: 1.0,
                                    ace_perfect_evade_counter_mult: 1.0,
                                    ace_overdrive_turns: 0, ace_overdrive_dmg_mult: 1.0, ace_overdrive_crit_pct: 0, ace_overdrive_evasion_pct: 0,
                                    ace_armor_shred_pct: 0, ace_salvage_bonus_pct: 0,
                                    components: {
                                        torso: { name: "Core", cur: 140, max: 140, armor: 18, intact: true },
                                        arm_left: { name: "Left Arm", cur: 80, max: 80, armor: 12, intact: true },
                                        arm_right: { name: "Right Arm", cur: 80, max: 80, armor: 12, intact: true },
                                        legs: { name: "Legs", cur: 90, max: 90, armor: 12, intact: true },
                                        head: { name: "Head", cur: 70, max: 70, armor: 10, intact: true }
                                    },
                                    weapons: [
                                        { name: "Archeo Pulse Laser", short_name: "Pulse Laser", proj_type: "BEAM_PULSE", dmg_type: "ENERGY", type: "ENERGY", anim_state: "fire_beam", damage: 68, range_min: 1, range_max: 4, ap_cost: 2, heat: 12, heat_cost: 12, accuracy: 88 }
                                    ]
                                };
                                ensure_srw_unit_fields(_drone_u);
                                array_push(units, _drone_u);
                            }
                        } else if (boss_phase < 3 && _bhp_pct < 0.33) {
                            boss_phase = 3;
                            for (var _bw = 0; _bw < array_length(_u.weapons); _bw++) {
                                _u.weapons[_bw].damage = floor(_u.weapons[_bw].damage * 1.25);
                            }
                            trigger_srw_cutin(_u, "PHASE III // OMEGA SANCTION", "ORBITAL BEAM CAPACITORS AT 100% - ALL HOSTILES WILL BE PURGED!");
                            add_log("[BOSS PHASE III] OMEGA SANCTION ACTIVE (+25% Boss Weapon Damage)!");
                        }
                        if (variable_struct_exists(_u.components, "backpack") && _u.components.backpack.intact) {
                            _u.barrier_cur = min(_u.barrier_max, _u.barrier_cur + _u.barrier_regen);
                            add_log("[BARRIER RECHARGE] Ouroboros Prime regenerated +" + string(_u.barrier_regen) + " Phase Barrier!");
                        }
                    }
                }

                ai_unit_index = 0;
                state_timer = 0;
                var _first_alive = 0;
                for (var _fa = 0; _fa < array_length(units); _fa++) {
                    if (units[_fa].team == "ALLIED" && !units[_fa].is_destroyed) { _first_alive = _fa; break; }
                }
                select_unit(_first_alive);
                add_log("[INITIATIVE RESET // TURN " + string(turn_number) + "] Player Platoon Initiative Restored (+AP)!");

                // Check Procedural Nemesis Drop-Pod Ambush Incursion (Gated to Era 2+ when rival MS exist!)
                var _cur_era_incur = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "timeline_era")) ? obj_GameManager.timeline_era : 0;
                if (_cur_era_incur >= 2 && turn_number >= nemesis_incursion_turn && !nemesis_incursion_checked) {
                    nemesis_incursion_checked = true;
                    if (evaluate_nemesis_incursion()) {
                        state = COMBAT_STATE.NEMESIS_INCURSION;
                        nemesis_incursion_state = 0;
                        nemesis_incursion_timer = 0;
                        exit;
                    }
                }

                check_proximity_cross_banter();
                state = COMBAT_STATE.PLAYER_PHASE;
            }
        }
        break;

    // ---------------------------------------------------------------------
    // E2. NEMESIS INCURSION: Atmospheric Drop-Pod Descent & Comms Bark (Document 19)
    // ---------------------------------------------------------------------
    case COMBAT_STATE.NEMESIS_INCURSION:
        nemesis_incursion_timer++;

        // Substate 0: Warning Siren & Camera Pan (Frames 0 to 50)
        if (nemesis_incursion_state == 0) {
            if (nemesis_incursion_timer == 1) {
                scr_audio_play_sfx(snd_alarm_critical, 1.0, 0.0);
                scr_audio_play_location_bgm("nemesis");
            }
            screen_shake = max(screen_shake, 3.5);
            var _t_c = incursion_data.target_c;
            var _t_r = incursion_data.target_r;
            cam_target_x = -(iso_to_screen_x(_t_c, _t_r, 0, 0, 0, 1.0) - 1366 * 0.5);
            cam_target_y = -(iso_to_screen_y(_t_c, _t_r, 0, 0, 0, 1.0) - 768 * 0.5);

            if (nemesis_incursion_timer >= 50) {
                nemesis_incursion_state = 1;
                nemesis_incursion_timer = 0;
            }
        }
        // Substate 1: Atmospheric Descent Streak (Frames 51 to 120)
        else if (nemesis_incursion_state == 1) {
            incursion_data.pod_altitude = max(0, incursion_data.pod_altitude - 11.0);
            screen_shake = max(screen_shake, 6.0 + (1.0 - (incursion_data.pod_altitude / 650.0)) * 8.0);

            // Reentry plasma particles
            var _tc = incursion_data.target_c;
            var _tr = incursion_data.target_r;
            var _tx = iso_to_screen_x(_tc, _tr, 0, cam_x, cam_y, zoom);
            var _ty = iso_to_screen_y(_tc, _tr, 0, cam_x, cam_y, zoom) - incursion_data.pod_altitude * zoom;

            array_push(combat_fx, {
                sprite: spr_fx_spark,
                x: _tx + irandom_range(-15, 15),
                y: _ty + irandom_range(-10, 10),
                frame: 0.0,
                speed: 0.4,
                scale: 1.5 * zoom
            });

            if (incursion_data.pod_altitude <= 0) {
                nemesis_incursion_state = 2;
                nemesis_incursion_timer = 0;
            }
        }
        // Substate 2: Impact Detonation & Unit Insertion (Frames 121 to 170)
        else if (nemesis_incursion_state == 2) {
            if (!incursion_data.impact_fx_played) {
                incursion_data.impact_fx_played = true;
                screen_shake = 26.0;
                scr_audio_play_sfx(snd_explosion_large, 1.0, 0.05);
                scr_audio_play_impact("kinetic", true);

                var _tc = incursion_data.target_c;
                var _tr = incursion_data.target_r;
                var _tx = iso_to_screen_x(_tc, _tr, 0, cam_x, cam_y, zoom);
                var _ty = iso_to_screen_y(_tc, _tr, 0, cam_x, cam_y, zoom);

                // Spawn explosion blast ring
                for (var ex = 0; ex < 6; ex++) {
                    var _ang = ex * (360.0 / 6.0);
                    array_push(combat_fx, {
                        sprite: spr_fx_explosion,
                        x: _tx + lengthdir_x(25.0 * zoom, _ang),
                        y: _ty + lengthdir_y(15.0 * zoom, _ang),
                        frame: 0.0,
                        speed: 0.35,
                        scale: 1.6 * zoom
                    });
                }

                add_floating_text(_tx, _ty - 70, "ORBITAL IMPACT // NEMESIS INVASION", c_red);
                add_log("[DROP-POD IMPACT] Atmospheric breach confirmed at Grid (" + string(_tc) + ", " + string(_tr) + ")!");

                // Stagger adjacent units
                for (var u = 0; u < array_length(units); u++) {
                    var _adj_u = units[u];
                    if (!_adj_u.is_destroyed) {
                        var _dist = calculate_distance(_tc, _tr, _adj_u.grid_c, _adj_u.grid_r);
                        if (_dist <= 1) {
                            _adj_u.components.torso.cur = max(10, _adj_u.components.torso.cur - 40);
                            add_log("[SHOCKWAVE] " + _adj_u.callsign + " suffered -40 Kinetic Shock damage from drop-pod impact!");
                        }
                    }
                }

                // Spawn Nemesis Mobile Suit into units array
                var _type = "hyena";
                if (string_pos("GHA", incursion_data.preferred_chassis) > 0 || string_pos("ironclad", incursion_data.preferred_chassis) > 0) _type = "ironclad";
                else if (string_pos("AET", incursion_data.preferred_chassis) > 0 || string_pos("aether", incursion_data.preferred_chassis) > 0) _type = "aether";
                else if (string_pos("MUR", incursion_data.preferred_chassis) > 0 || string_pos("muramasa", incursion_data.preferred_chassis) > 0) _type = "muramasa";

                var _nem_u = {
                    id: "NEMESIS_" + incursion_data.nemesis_id,
                    callsign: incursion_data.callsign + " [NEMESIS]",
                    pilot_name: incursion_data.nemesis_name,
                    team: "HOSTILE",
                    is_nemesis: true,
                    nemesis_target_id: "ALLIED_0",
                    character_id: incursion_data.nemesis_id,
                    faction_id: incursion_data.faction_id,
                    portrait: incursion_data.portrait_asset,
                    mech_type: _type,
                    squad_type: "SUPER_ACE",
                    squad_members_count: 1,
                    squad_max_count: 1,
                    grid_c: _tc,
                    grid_r: _tr,
                    elev: grid_elev[_tc][_tr],
                    visual_x: 0,
                    visual_y: 0,
                    facing: 0,
                    max_ap: 8,
                    current_ap: 8,
                    current_heat: 0.0,
                    max_heat: 120.0,
                    heat_dissipation: 45.0,
                    accuracy: 94,
                    evasion: 55,
                    braced: false,
                    is_aimed_shot: false,
                    support_fire_used: false,
                    support_def_used: false,
                    ew_lock_stacks: 0,
                    hits_taken_this_turn: 0,
                    skill_acc_buff: 0,
                    skill_dmg_buff: 0,
                    skill_eva_buff: 0,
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
                    components: create_components(850, 520, 680, 240, 310, 36),
                    weapons: [
                        { name: "Nemesis Overcharged Cannon", short_name: "120MM SABOT", proj_type: "KINETIC_CANNON", ap_cost: 3, heat_cost: 16, range_min: 1, range_max: 7, damage: 220, anim_state: "fire_rifle", desc: "Overcharged sabot with explosive breach." },
                        { name: "Blood-Feud Heavy Vulcan", short_name: "HEAVY VULCAN", proj_type: "ROTARY_VULCAN", ap_cost: 2, heat_cost: 10, range_min: 1, range_max: 4, damage: 115, anim_state: "fire_chaingun", desc: "Sustained kinetic barrage." },
                        { name: "Vengeance Micro-Missile Pod", short_name: "SWARM MISSILES", proj_type: "MICRO_MISSILE", ap_cost: 4, heat_cost: 24, range_min: 2, range_max: 7, damage: 240, anim_state: "fire_missiles", desc: "Saturation cluster." },
                        { name: "Hydraulic Breaching Claw", short_name: "CRUSHER CLAW", proj_type: "MELEE", ap_cost: 3, heat_cost: 12, range_min: 1, range_max: 1, damage: 280, anim_state: "melee", desc: "Savage close-quarters armor peel." }
                    ],
                    anim_state: "idle",
                    anim_timer: 0,
                    anim_frame: 0.0,
                    anim_speed: 0.18,
                    recoil_x: 0,
                    recoil_y: 0,
                    recoil_shake: 0,
                    image_blend: make_color_rgb(255, 90, 80),
                    is_destroyed: false
                };

                init_unit_ace_fantasy(_nem_u);
                ensure_srw_unit_fields(_nem_u);

                if (variable_instance_exists(id, "carrier_overwatch_turns") && carrier_overwatch_turns > 0) {
                    _nem_u.components.torso.cur = floor(_nem_u.components.torso.max * 0.80);
                    scr_audio_play_sfx(snd_weapon_vulcan, 0.9, 0.08);
                    var _nx_f = iso_to_screen_x(_tc, _tr, grid_elev[_tc][_tr], cam_x, cam_y, zoom);
                    var _ny_f = iso_to_screen_y(_tc, _tr, grid_elev[_tc][_tr], cam_x, cam_y, zoom);
                    array_push(ciws_flak_fx, { tx: _nx_f, ty: _ny_f, timer: 32, max_timer: 32 });
                    add_floating_text(_nx_f, _ny_f - 48, "CIWS INTERCEPT -20% HP!", c_white);
                    add_log("[CIWS DROP-POD INTERCEPT] Hephaestus flak hammered Nemesis drop-pod (-20% Landing HP)!");
                }
                array_push(units, _nem_u);
            }

            if (nemesis_incursion_timer >= 50) {
                nemesis_incursion_state = 3;
                nemesis_incursion_timer = 0;
            }
        }
        // Substate 3: Comms Intercom Bark Window (Interactive Dismiss)
        else if (nemesis_incursion_state == 3) {
            _click = mouse_check_button_pressed(mb_left);
            var _space = keyboard_check_pressed(vk_space);
            if (_click || _space || nemesis_incursion_timer >= 300) {
                nemesis_incursion_state = 4;
            }
        }
        // Substate 4: Insertion Complete -> Return to Combat
        else if (nemesis_incursion_state == 4) {
            add_log("[NEMESIS ENGAGED] " + incursion_data.nemesis_name + " has locked combat targeting onto player vanguard!");
            state = COMBAT_STATE.PLAYER_PHASE;
            nemesis_incursion_state = 0;
            nemesis_incursion_timer = 0;
            select_unit(0);
        }
        break;

    // ---------------------------------------------------------------------
    // F. AUTO SIMULATION: Tactical Focus-Fire Auto-Battle
    // ---------------------------------------------------------------------
    case COMBAT_STATE.AUTO_SIM:
        auto_combat_timer++;
        if (auto_combat_timer >= 12) {
            auto_combat_timer = 0;

            var _living_allies = [];
            for (var u = 0; u < array_length(units); u++) if (units[u].team == "ALLIED" && !units[u].is_destroyed) array_push(_living_allies, units[u]);

            var _living_hostiles = [];
            for (var u = 0; u < array_length(units); u++) if (units[u].team == "HOSTILE" && !units[u].is_destroyed) array_push(_living_hostiles, units[u]);

            if (array_length(_living_allies) > 0 && array_length(_living_hostiles) > 0) {
                var _a_unit = _living_allies[irandom(array_length(_living_allies) - 1)];
                // Focus-fire lowest-HP enemy so battles resolve decisively
                var _h_unit = _living_hostiles[0];
                for (var hi = 1; hi < array_length(_living_hostiles); hi++) {
                    if (_living_hostiles[hi].components.torso.cur < _h_unit.components.torso.cur) _h_unit = _living_hostiles[hi];
                }
                var _low_ally = _living_allies[0];
                for (var ai = 1; ai < array_length(_living_allies); ai++) {
                    if (_living_allies[ai].components.torso.cur < _low_ally.components.torso.cur) _low_ally = _living_allies[ai];
                }

                // 60% ally initiative (player squad tactical edge), 40% hostile counter-salvo
                var _h_atk = _living_hostiles[irandom(array_length(_living_hostiles) - 1)];
                if (irandom(99) < 60 && array_length(_a_unit.weapons) > 0) {
                    var _w = _a_unit.weapons[0];
                    for (var wi = 1; wi < array_length(_a_unit.weapons); wi++) {
                        if ((variable_struct_get(_a_unit.weapons[wi], "damage") ?? 0) > (variable_struct_get(_w, "damage") ?? 0)) _w = _a_unit.weapons[wi];
                    }
                    _a_unit.facing = iso_get_facing(_a_unit.grid_c, _a_unit.grid_r, _h_unit.grid_c, _h_unit.grid_r);
                    _a_unit.anim_state = variable_struct_get(_w, "anim_state") ?? "fire_rifle";
                    _a_unit.anim_timer = 18;
                    spawn_combat_projectile(_a_unit, _h_unit, _w);
                    state = COMBAT_STATE.ATTACK_EXECUTION;
                } else if (array_length(_h_atk.weapons) > 0) {
                    var _w = _h_atk.weapons[irandom(array_length(_h_atk.weapons) - 1)];
                    _h_atk.facing = iso_get_facing(_h_atk.grid_c, _h_atk.grid_r, _low_ally.grid_c, _low_ally.grid_r);
                    _h_atk.anim_state = variable_struct_get(_w, "anim_state") ?? "fire_rifle";
                    _h_atk.anim_timer = 18;
                    spawn_combat_projectile(_h_atk, _low_ally, _w);
                    state = COMBAT_STATE.ATTACK_EXECUTION;
                }
                auto_sim_step_count = (auto_sim_step_count + 1) mod 5;
                if (auto_sim_step_count == 0) {
                    turn_number++;
                    if (check_combat_resolution()) exit;
                    if (process_flagship_siege_turn_step()) exit;
                    advance_combat_turn_timers(true);
                }
            } else {
                if (check_combat_resolution()) exit;
            }
        }
        break;
}

// Unified Victory Trauma Check across all victory paths (ATTACK_EXECUTION, AI_PHASE, AUTO_SIM, Orbital/Ace)
if (state == COMBAT_STATE.VICTORY_AAR && !victory_trauma_checked) {
    victory_trauma_checked = true;
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
        for (var u = 0; u < array_length(units); u++) {
            var _un = units[u];
            if (_un.team == "ALLIED" && !_un.is_destroyed && variable_struct_exists(_un, "fatigue") && _un.fatigue >= 50) {
                for (var p = 0; p < array_length(obj_GameManager.facilities.roster_pilots); p++) {
                    var _plt = obj_GameManager.facilities.roster_pilots[p];
                    if (_plt.name == _un.pilot_name || string_pos(_un.pilot_name, _plt.name) > 0) {
                        obj_GameManager.mutate_pilot_trait(p, "Ghost of Phobos");
                        break;
                    }
                }
            }
        }
    }
}

// Combat Audio & Settings Shortcuts
if (!_step_modal_open && !battle_forecast.active && state != COMBAT_STATE.BATTLE_FORECAST && keyboard_check_pressed(ord("C"))) {
    toggle_duel_animations();
}

if (keyboard_check_pressed(ord("V"))) {
    var _now_muted = scr_audio_toggle_mute();
    scr_save_settings({ master_muted: _now_muted });
    add_log(_now_muted ? "[AUDIO MUTED]" : "[AUDIO UNMUTED - " + string(floor(scr_audio_get_master_volume() * 100)) + "%]");
}
