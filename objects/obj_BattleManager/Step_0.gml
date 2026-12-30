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
    display_set_gui_size(1366, 768);
    display_set_gui_maximize(_cur_ww / 1366.0, _cur_wh / 768.0, 0, 0);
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

// Reset Camera Key [Z] / [HOME]
if (keyboard_check_pressed(ord("Z")) || keyboard_check_pressed(vk_home)) {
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
var _step_modal_open = show_settings_modal || show_help_modal || deployment_deck_active || (state == COMBAT_STATE.CLASH_PROMPT) || (state == COMBAT_STATE.VICTORY_AAR) || (state == COMBAT_STATE.DEFEAT_AAR) || (state == COMBAT_STATE.NEMESIS_INCURSION) || (instance_exists(obj_DebugManager) && obj_DebugManager.is_open);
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
if (keyboard_check_pressed(ord("O")) && !show_settings_modal && !show_help_modal && !deployment_deck_active && !(instance_exists(obj_DebugManager) && obj_DebugManager.is_open) && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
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

// Snappy 1-Click Combat Stance Hotkey [X] (cycles VOLLEY -> CHARGE -> DEFEND)
if ((state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) && keyboard_check_pressed(ord("X"))) {
    if (selected_combat_stance == "VOLLEY") selected_combat_stance = "CHARGE";
    else if (selected_combat_stance == "CHARGE") selected_combat_stance = "DEFEND";
    else selected_combat_stance = "VOLLEY";
    scr_audio_play_ui("tab");
    add_log("[STANCE] Combat Stance switched to: " + selected_combat_stance);
}

// SRW Twin / Combo Team Attack Hotkey [T]
if (!show_settings_modal && !show_help_modal && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) && keyboard_check_pressed(ord("T"))) {
    var _tw_u = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
    var _tw_res = (!is_undefined(_tw_u)) ? get_twin_attack_partner(_tw_u) : { eligible: false, partner: undefined, reason: "No active unit" };
    if (_tw_res.eligible) {
        twin_attack_armed = !twin_attack_armed;
        if (twin_attack_armed) {
            if (is_array(_tw_u.weapons) && array_length(_tw_u.weapons) > 0) {
                var _tw_cur_w = (selected_weapon >= 0 && selected_weapon < array_length(_tw_u.weapons)) ? _tw_u.weapons[selected_weapon] : undefined;
                if (is_undefined(_tw_cur_w) || _tw_u.current_ap < _tw_cur_w.ap_cost) {
                    var _best_arm_wi = -1;
                    var _best_arm_dmg = -1;
                    for (var _awi = 0; _awi < array_length(_tw_u.weapons); _awi++) {
                        var _cand_aw = _tw_u.weapons[_awi];
                        if (is_struct(_cand_aw) && _tw_u.current_ap >= _cand_aw.ap_cost && _cand_aw.damage > _best_arm_dmg) {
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
if (!show_settings_modal && !show_help_modal && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE) && keyboard_check_pressed(ord("G"))) {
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

// SRW Spirit Command Tray Hotkeys [1-4] when Tray is Open
if (spirit_tray_open && (state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.MOVE_MODE || state == COMBAT_STATE.TARGET_MODE)) {
    var _sp_u = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) ? units[selected_unit_idx] : undefined;
    if (keyboard_check_pressed(ord("1"))) { cast_spirit_command(_sp_u, "BULLSEYE"); exit; }
    if (keyboard_check_pressed(ord("2"))) { cast_spirit_command(_sp_u, "MIRAGE");   exit; }
    if (keyboard_check_pressed(ord("3"))) { cast_spirit_command(_sp_u, "VALOR");    exit; }
    if (keyboard_check_pressed(ord("4"))) { cast_spirit_command(_sp_u, "COOLANT");  exit; }
    if (keyboard_check_pressed(ord("5"))) { if (trigger_unit_pilot_skill(_sp_u)) spirit_tray_open = false; exit; }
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
                            add_log("[TARGET ACQUIRED] Diagnostics locked on " + _chk.callsign);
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
        if (keyboard_check_pressed(ord("M"))) { twin_attack_armed = false; recalculate_moves(); state = COMBAT_STATE.MOVE_MODE; }
        if (keyboard_check_pressed(ord("1"))) { selected_weapon = 0; state = COMBAT_STATE.TARGET_MODE; }
        if (keyboard_check_pressed(ord("2"))) { selected_weapon = 1; state = COMBAT_STATE.TARGET_MODE; }
        if (keyboard_check_pressed(ord("3"))) { selected_weapon = 2; state = COMBAT_STATE.TARGET_MODE; }
        if (keyboard_check_pressed(ord("4"))) { selected_weapon = 3; state = COMBAT_STATE.TARGET_MODE; }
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
            if (_cur_u.current_ap >= 2) {
                _cur_u.current_ap -= 2;
                _cur_u.braced = true;
                _cur_u.current_heat = max(0, _cur_u.current_heat - 25);
                if ((_cur_u[$ "is_overheated"] ?? false) && _cur_u.current_heat < (_cur_u[$ "max_heat"] ?? 100) * 0.75) {
                    _cur_u.is_overheated = false;
                    add_log("[COOLING COMPLETE] " + _cur_u.callsign + " reactor stabilized!");
                }
                add_log("[TACTICAL DEFENSE] " + _cur_u.callsign + " braced! +35% Evasion, -25% Heat vented.");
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
            state = COMBAT_STATE.TARGET_MODE;
            scr_audio_play_ui("click");
            add_log("[TARGET LOCK] Select an enemy hex within weapon range to engage.");
        }
        if (keyboard_check_pressed(ord("E"))) {
            var _ew_sel = units[selected_unit_idx];
            if (unit_has_ew_ping(_ew_sel) && _ew_sel.current_ap >= 2) {
                state = COMBAT_STATE.EW_PING_MODE;
                scr_audio_play_ui("click");
                add_log("[EW PING] Click a hostile unit (Lock-On) or hex (ECM Chaff Cloud) within range.");
            } else {
                scr_audio_play_ui("cancel");
                add_log("[EW PING] Requires Recon/EW unit with >= 2 AP!");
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
            state = COMBAT_STATE.TARGET_MODE;
            scr_audio_play_ui("click");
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
        if (_rclick) {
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

                    for (var mu = 0; mu < array_length(_moving_units); mu++) {
                        var _mu_u = _moving_units[mu];
                        _mu_u.facing = iso_get_facing(_mu_u.grid_c, _mu_u.grid_r, hover_c, hover_r);
                        _mu_u.grid_c = hover_c;
                        _mu_u.grid_r = hover_r;
                        _mu_u.elev = grid_elev[hover_c][hover_r];
                        _mu_u.current_ap -= min(_mu_u.current_ap, _tile.cost);
                        _mu_u.anim_state = (_mu_u.mech_type == "hyena") ? "walk" : ((_mu_u.mech_type == "aether") ? "boost" : "idle");
                        _mu_u.anim_timer = 20;
                    }

                    scr_audio_play_sfx(snd_mech_step, 0.85, 0.08);
                    add_log("[TACTICAL MARCH] Battlegroup (" + string(array_length(_moving_units)) + " units) moved to (" + string(hover_c) + ", " + string(hover_r) + ") [- " + string(_tile.cost) + " AP]");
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
    // C. TARGET MODE: Selecting Enemy Target Within Weapon Range
    // ---------------------------------------------------------------------
    case COMBAT_STATE.TARGET_MODE:
        if (_rclick || keyboard_check_pressed(vk_escape)) {
            twin_attack_armed = false;
            state = COMBAT_STATE.PLAYER_PHASE;
            exit;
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
            if (selected_weapon >= array_length(_cur_u.weapons)) exit;
            var _w = _cur_u.weapons[selected_weapon];

            for (var u = 0; u < array_length(units); u++) {
                var _target = units[u];
                if (_target.team == "HOSTILE" && !_target.is_destroyed && _target.grid_c == hover_c && _target.grid_r == hover_r) {
                    var _dist = calculate_distance(_cur_u.grid_c, _cur_u.grid_r, _target.grid_c, _target.grid_r);
                    if (twin_attack_armed) {
                        var _cur_eff_max = _w.range_max + max(0, _cur_u.elev - _target.elev);
                        var _tgt_is_air_tw = (variable_struct_exists(_target, "is_aircraft") && _target.is_aircraft) || (variable_struct_get(_target, "move_type") == "aero");
                        var _atk_is_air_tw = (variable_struct_exists(_cur_u, "is_aircraft") && _cur_u.is_aircraft) || (variable_struct_get(_cur_u, "move_type") == "aero");
                        var _cur_air_bad = (_w.proj_type == "MELEE" && _tgt_is_air_tw && !_atk_is_air_tw);
                        if (_dist < _w.range_min || _dist > _cur_eff_max || _cur_u.current_ap < _w.ap_cost || _cur_air_bad) {
                            var _best_tw_wi = -1;
                            var _best_tw_dmg = -1;
                            for (var _tw_wi = 0; _tw_wi < array_length(_cur_u.weapons); _tw_wi++) {
                                var _cw_tw = _cur_u.weapons[_tw_wi];
                                if (!is_struct(_cw_tw) || _cur_u.current_ap < _cw_tw.ap_cost) continue;
                                if (_cw_tw.proj_type == "MELEE" && _tgt_is_air_tw && !_atk_is_air_tw) continue;
                                var _cw_max = _cw_tw.range_max + max(0, _cur_u.elev - _target.elev);
                                if (_dist >= _cw_tw.range_min && _dist <= _cw_max && _cw_tw.damage > _best_tw_dmg) {
                                    _best_tw_dmg = _cw_tw.damage;
                                    _best_tw_wi = _tw_wi;
                                }
                            }
                            if (_best_tw_wi != -1) {
                                selected_weapon = _best_tw_wi;
                                _w = _cur_u.weapons[selected_weapon];
                            }
                        }
                    }

                    var _eff_max_w_range = _w.range_max + max(0, _cur_u.elev - _target.elev);
                    if (_dist >= _w.range_min && _dist <= _eff_max_w_range) {
                        // Prevent ground melee units from engaging high-altitude airborne targets
                        if (_w.proj_type == "MELEE" && ((variable_struct_exists(_target, "is_aircraft") && _target.is_aircraft) || variable_struct_get(_target, "move_type") == "aero") && (!variable_struct_exists(_cur_u, "is_aircraft") || !_cur_u.is_aircraft)) {
                            add_log("[INVALID VECTOR] Airborne aircraft cannot be engaged with surface melee!");
                            scr_audio_play_ui("cancel");
                            exit;
                        }

                        // Traditional Snappy 1-Click Direct Attack (or auto-resolve TWIN when armed!)
                        var _friendly_stack = get_stack_at_tile(_cur_u.grid_c, _cur_u.grid_r, _cur_u.team);
                        if (twin_attack_armed && get_twin_attack_partner(_cur_u, _target).eligible) {
                            open_clash_prompt(_cur_u, _target, _w, _dist, _friendly_stack);
                            resolve_clash_prompt("TWIN");
                            twin_attack_armed = false;
                            exit;
                        }
                        if (array_length(_friendly_stack) == 1 && _cur_u.current_ap < _w.ap_cost) {
                            add_log("[INSUFFICIENT AP] Need " + string(_w.ap_cost) + " AP to fire " + _w.short_name + "!");
                            scr_audio_play_ui("cancel");
                            exit;
                        }
                        open_clash_prompt(_cur_u, _target, _w, _dist, _friendly_stack);
                        if (variable_instance_exists(id, "clash_prompt_enabled") && clash_prompt_enabled) {
                            clash_prompt.just_opened = true;
                            state = COMBAT_STATE.CLASH_PROMPT;
                        } else {
                            resolve_clash_prompt(selected_combat_stance);
                        }
                        exit;
                    }
                }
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
                if (state == COMBAT_STATE.VICTORY_AAR) {
                    // Living Pilot Mission Completion XP (+55 XP to all surviving allied pilots) & Fatigue Check
                    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                        for (var u = 0; u < array_length(units); u++) {
                            var _un = units[u];
                            if (_un.team == "ALLIED" && !_un.is_destroyed) {
                                if (variable_struct_exists(_un, "pilot_struct") && is_struct(_un.pilot_struct)) {
                                    var _mxp = scr_pilot_award_xp(_un.pilot_struct, 55, 0, "PMC");
                                    var _fat_red = _un[$ "doc_fatigue_reduction"] ?? 0;
                                    if (_fat_red == 0 && scr_pilot_has_doctrine_perk(_un.pilot_struct, "doc_interceptor_t3")) _fat_red = 5;
                                    _un.pilot_struct.fatigue = min(100, max(0, (variable_struct_get(_un.pilot_struct, "fatigue") ?? 0) + max(0, 15 - _fat_red)));
                                    if (_mxp.promoted) add_log("[MISSION PROMOTION] " + _un.pilot_name + " promoted to " + string_upper(_mxp.new_rank) + "!");
                                }
                                if (variable_struct_exists(_un, "fatigue") && _un.fatigue >= 50) {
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
                }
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

            // Find next active hostile unit with actions
            var _found_actor = false;
            while (ai_unit_index < array_length(units)) {
                var _ai_u = units[ai_unit_index];
                if (_ai_u.team == "HOSTILE" && !_ai_u.is_destroyed && _ai_u.current_ap >= 2) {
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

                var _ap_before = _ai_u.current_ap;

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
                    // Pass F: Spread pressure -- prefer targets not yet hit this turn and above 30% HP so 1HP units aren't 4v1'd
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

                if (_best_target != undefined) {
                    // Try to fire weapon
                    var _fired = false;
                    for (var w = 0; w < array_length(_ai_u.weapons); w++) {
                        var _ai_w = _ai_u.weapons[w];
                        var _ai_eff_max_range = _ai_w.range_max + max(0, _ai_u.elev - _best_target.elev);
                        if (_best_dist >= _ai_w.range_min && _best_dist <= _ai_eff_max_range && _ai_u.current_ap >= _ai_w.ap_cost) {
                            _ai_u.facing = iso_get_facing(_ai_u.grid_c, _ai_u.grid_r, _best_target.grid_c, _best_target.grid_r);
                            _ai_u.current_ap -= _ai_w.ap_cost;
                            _ai_u.current_heat += _ai_w.heat_cost;
                            _ai_u.anim_state = _ai_w.anim_state;
                            _ai_u.anim_timer = 28;
                            _ai_u.recoil_x = (_ai_u.facing == 0 || _ai_u.facing == 2) ? -12 : 12;

                            spawn_combat_projectile(_ai_u, _best_target, _ai_w);
                            add_log("[HOSTILE ENGAGEMENT] " + _ai_u.callsign + " fires " + _ai_w.name + " at " + _best_target.callsign + "!");
                            state = COMBAT_STATE.ATTACK_EXECUTION;
                            state_timer = 1;
                            _fired = true;
                            break;
                        }
                    }

                    // Smart AI Tactical Brace (Faction Doctrine tuned: Terran Phalanx braces <55% HP, Syndicate Swarm never braces!)
                    var _ai_hp_pct = (_ai_u.components.torso.max > 0) ? (_ai_u.components.torso.cur / _ai_u.components.torso.max) : 1.0;
                    var _brace_thresh = (_f_doc == "PHALANX") ? 0.55 : ((_f_doc == "SWARM") ? 0.0 : 0.40);
                    if (!_fired && ((_brace_thresh > 0 && _ai_hp_pct < _brace_thresh) || ((_ai_role == "SNIPER" || _f_doc == "SNIPER") && _best_dist <= _max_w_range))) {
                        _ai_u.braced = true;
                        _ai_u.current_ap = 0;
                        add_log("[AI TACTIC // " + _f_doc + "] " + _ai_u.callsign + " assumes BRACE STANCE (-40% incoming DMG)!");
                        _fired = true;
                    }

                    // If couldn't fire, advance closer
                    if (!_fired && _ai_u.current_ap >= 2 && _ai_u.components.legs.intact) {
                        var _step_c = sign(_best_target.grid_c - _ai_u.grid_c);
                        var _step_r = sign(_best_target.grid_r - _ai_u.grid_r);

                        // Candidate moves: diagonal first, then horizontal, then vertical
                        var _cand_steps = [
                            [_ai_u.grid_c + _step_c, _ai_u.grid_r + _step_r],
                            [_ai_u.grid_c + _step_c, _ai_u.grid_r],
                            [_ai_u.grid_c, _ai_u.grid_r + _step_r]
                        ];

                        for (var s = 0; s < array_length(_cand_steps); s++) {
                            var _nc = clamp(_cand_steps[s][0], 0, grid_cols - 1);
                            var _nr = clamp(_cand_steps[s][1], 0, grid_rows - 1);
                            if (_nc == _ai_u.grid_c && _nr == _ai_u.grid_r) continue;

                            // Check tile occupancy (allow friendly stack up to 6, block enemies)
                            var _is_occ = false;
                            var _ai_stack_cnt = 0;
                            for (var ou = 0; ou < array_length(units); ou++) {
                                var _ou_chk = units[ou];
                                if (!_ou_chk.is_destroyed && _ou_chk != _ai_u && _ou_chk.grid_c == _nc && _ou_chk.grid_r == _nr) {
                                    if (_ou_chk.team != _ai_u.team) {
                                        _is_occ = true;
                                        break;
                                    } else {
                                        _ai_stack_cnt++;
                                    }
                                }
                            }
                            if (_is_occ || _ai_stack_cnt >= 6) continue;

                            // Check movement cost and passability across terrain
                            var _m_cost = get_terrain_move_cost(_ai_u, _ai_u.grid_c, _ai_u.grid_r, _nc, _nr);
                            if (_m_cost < 999 && abs(grid_elev[_nc][_nr] - _ai_u.elev) <= 1) {
                                _ai_u.facing = iso_get_facing(_ai_u.grid_c, _ai_u.grid_r, _nc, _nr);
                                _ai_u.grid_c = _nc;
                                _ai_u.grid_r = _nr;
                                _ai_u.elev = grid_elev[_nc][_nr];
                                _ai_u.current_ap -= min(_ai_u.current_ap, max(1, _m_cost));
                                add_log("[HOSTILE ADVANCE] " + _ai_u.callsign + " maneuvers across terrain!");
                                scr_audio_play_sfx(snd_mech_step, 0.75, 0.10);
                                check_proximity_cross_banter();
                                break;
                            }
                        }
                    }
                }

                if ((_ai_u[$ "ace_double_turn_ready"] ?? false) && _ap_before > _ai_u.current_ap && _ai_u.current_ap >= 2 && !_ai_u.is_destroyed && (state == COMBAT_STATE.AI_PHASE || state == COMBAT_STATE.ATTACK_EXECUTION)) {
                    // Keep ai_unit_index on _ai_u for DOUBLE_TURN_OVERDRIVE bonus action
                } else {
                    ai_unit_index++;
                }
            } else {
                // Hostile Phase Complete -> Refresh Next Turn & Process Supply Lines
                turn_number++;
                if (check_combat_resolution()) exit;
                if (process_flagship_siege_turn_step()) exit;
                tick_team_ace_durations("ALLIED");
                hostile_turn_ace_ticked = false;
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
                    _u.current_ap = _u.max_ap;
                    var _aura = (!_u.is_destroyed) ? get_unit_ace_aura_mods(_u) : { will_per_turn: 0, heat_disp_delta: 0, enemy_heat_per_turn: 0 };
                    var _hz_pen = (variable_instance_exists(id, "grid_hazards") && _u.grid_c >= 0 && _u.grid_c < grid_cols && _u.grid_r >= 0 && _u.grid_r < grid_rows && grid_hazards[_u.grid_c][_u.grid_r] == 4) ? 6 : 0;
                    var _eff_diss = max(4, _u.heat_dissipation - _hz_pen + _aura.heat_disp_delta);
                    _u.current_heat = max(0, _u.current_heat - _eff_diss);
                    if (_u.team == "ALLIED" && !_u.is_destroyed && variable_instance_exists(id, "active_squad_formation") && active_squad_formation == "SPEARHEAD_WEDGE" && (variable_struct_get(_u, "formation_role_idx") ?? 0) == 0) {
                        _u.current_heat = min((_u[$ "max_heat"] ?? 100) * 1.25, _u.current_heat + 4);
                    }
                    if (!_u.is_destroyed && _aura.enemy_heat_per_turn > 0) {
                        var _mh_a = _u[$ "max_heat"] ?? 100;
                        _u.current_heat = min(_mh_a * 1.25, _u.current_heat + _aura.enemy_heat_per_turn);
                        if (_u.current_heat >= _mh_a) _u.is_overheated = true;
                    }
                    if (!_u.is_destroyed && _aura.will_per_turn != 0) {
                        _u.will = clamp((_u[$ "will"] ?? 100) + _aura.will_per_turn, 50, _u[$ "max_will"] ?? 150);
                    }
                    if ((_u[$ "is_overheated"] ?? false) && _u.current_heat < (_u[$ "max_heat"] ?? 100) * 0.75) {
                        _u.is_overheated = false;
                    }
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
                    // Pass F: Ion Storm Hazard (+15 Heat)
                    if (variable_instance_exists(id, "grid_hazards") && _u.grid_c >= 0 && _u.grid_c < grid_cols && _u.grid_r >= 0 && _u.grid_r < grid_rows) {
                        if (grid_hazards[_u.grid_c][_u.grid_r] == 3 && !_u.is_destroyed) {
                            _u.current_heat = min(_u[$ "max_heat"] ?? 100, _u.current_heat + 15);
                            if (_u.team == "ALLIED") add_log("[ION STORM] " + _u.callsign + " absorbed +15 Heat!");
                        }
                    }

                    // Goal F: Crossfire Suppression Recovery
                    if (variable_struct_exists(_u, "is_suppressed") && _u.is_suppressed) {
                        _u.current_ap = max(1, _u.current_ap - 2);
                        _u.is_suppressed = false;
                        add_log("[PINNED RECOVERY] " + _u.callsign + " pinned down (-2 AP applied)!");
                    }

                    // Goal G & Module 3: 3-Phase Apex Crisis Boss Escalation + Barrier Recharge
                    if (variable_struct_exists(_u, "is_apex_boss") && _u.is_apex_boss && !_u.is_destroyed) {
                        var _bhp_pct = _u.components.torso.cur / max(1, _u.components.torso.max);
                        if (boss_phase == 1 && _bhp_pct < 0.66) {
                            boss_phase = 2;
                            _u.max_ap += 1;
                            _u.current_ap = _u.max_ap;
                            trigger_srw_cutin(_u, "PHASE II // ARCHEO OVERDRIVE", "SANCTION PROTOCOL ESCALATED - DEPLOYING INTERCEPTOR DRONES!");
                            add_log("[BOSS PHASE II] Ouroboros Prime enters OVERDRIVE (+1 AP & +2 Archeo Drones)!");
                            for (var _dr = 0; _dr < 2; _dr++) {
                                var _dc = clamp(_u.grid_c + ((_dr == 0) ? -1 : 1), 1, grid_cols - 2);
                                var _drr = clamp(_u.grid_r + 1, 1, grid_rows - 2);
                                array_push(units, {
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
                                    max_ap: 4, current_ap: 4, move_range: 4, accuracy: 86, evasion: 30,
                                    current_heat: 0, max_heat: 100, heat_dissipation: 25,
                                    is_destroyed: false, braced: false, is_aimed_shot: false, is_overheated: false,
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
                                        torso: { cur: 140, max: 140, armor: 18, intact: true },
                                        arm_left: { cur: 80, max: 80, armor: 12, intact: true },
                                        arm_right: { cur: 80, max: 80, armor: 12, intact: true },
                                        legs: { cur: 90, max: 90, armor: 12, intact: true },
                                        head: { cur: 70, max: 70, armor: 10, intact: true }
                                    },
                                    weapons: [
                                        { name: "Archeo Pulse Laser", short_name: "Pulse Laser", proj_type: "BEAM_PULSE", dmg_type: "ENERGY", type: "ENERGY", anim_state: "fire_beam", damage: 68, range_min: 1, range_max: 4, ap_cost: 2, heat: 12, heat_cost: 12, accuracy: 88 }
                                    ]
                                });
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
                    is_overheated: false,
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
                    if (process_flagship_siege_turn_step()) exit;
                }
            } else {
                if (check_combat_resolution()) exit;
            }
        }
        break;
}

// Combat Audio & Settings Shortcuts
if (keyboard_check_pressed(ord("C"))) {
    cinematic_combat_enabled = !cinematic_combat_enabled;
    scr_save_settings({ duels_enabled: cinematic_combat_enabled });
    scr_audio_play_ui("confirm");
    add_log("[CONFIG] Gihren's Greed Duel Cutscenes: " + (cinematic_combat_enabled ? "ON" : "OFF"));
}

if (keyboard_check_pressed(ord("V"))) {
    var _now_muted = scr_audio_toggle_mute();
    scr_save_settings({ master_muted: _now_muted });
    add_log(_now_muted ? "[AUDIO MUTED]" : "[AUDIO UNMUTED - " + string(floor(scr_audio_get_master_volume() * 100)) + "%]");
}
