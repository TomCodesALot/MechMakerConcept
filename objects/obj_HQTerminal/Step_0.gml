/// @description obj_HQTerminal Step Event
// Turn-based UI controller, discrete draggable inputs, and spark particle dynamics
// Strictly adheres to docs/02_alloy_chemistry.md, docs/03_prototyping_minigames.md & docs/09_ui_ux_flow.md

// 0. Responsive Window / Maximize / Fullscreen Sync (keeps GUI & mouse 1:1 at any resolution!)
if (keyboard_check_pressed(vk_f11) || (keyboard_check(vk_alt) && keyboard_check_pressed(vk_enter))) {
    var _next_fs = !window_get_fullscreen();
    window_set_fullscreen(_next_fs);
    last_win_w = -1;
    scr_save_settings({ fullscreen: _next_fs });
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

// 0b. Keep obj_GameManager.hq_state_cache synchronized across room transitions (A-077)
if (variable_instance_exists(id, "sync_hq_state_cache")) {
    sync_hq_state_cache();
}

// 1. Toast & Alert Timers
if (toast_timer > 0) toast_timer--;

if (variable_instance_exists(id, "sync_corp_intel_to_alerts_feed")) {
    sync_corp_intel_to_alerts_feed();
}
alert_timer++;
if (alert_timer >= 320) {
    alert_timer = 0;
    if (array_length(alerts_feed) > 0) {
        alert_index = (alert_index + 1) % array_length(alerts_feed);
    } else {
        alert_index = 0;
    }
}

// 2. Camera / UI Screen Shake Recovery & Quench Bath FX Timer
crucible_shake = max(0.0, crucible_shake - 0.7);
if (variable_instance_exists(id, "quench_fx_timer") && quench_fx_timer > 0) quench_fx_timer--;

// Custom Alloy Spec Card Live Renaming Input
if (variable_instance_exists(id, "alloy_rename_active") && alloy_rename_active) {
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_escape)) {
        alloy_rename_active = false;
        scr_audio_play_ui("confirm");
    } else if (keyboard_check_pressed(vk_backspace)) {
        if (string_length(alloy_rename_buf) > 0) alloy_rename_buf = string_delete(alloy_rename_buf, string_length(alloy_rename_buf), 1);
    } else if (keyboard_lastchar != "" && ord(keyboard_lastchar) >= 32 && ord(keyboard_lastchar) <= 126) {
        if (string_length(alloy_rename_buf) < 28) alloy_rename_buf += keyboard_lastchar;
        keyboard_lastchar = "";
    }
    exit;
}

// Pilot Academy Live PMC Callsign Editor
if (variable_instance_exists(id, "pmc_callsign_edit_active") && pmc_callsign_edit_active) {
    if (active_tab != 5 || pilot_deck_subtab != 4) {
        pmc_callsign_edit_active = false;
    } else {
        if (keyboard_check_pressed(vk_enter)) {
            if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "set_pmc_callsign")) {
                var _cs_res = obj_GameManager.set_pmc_callsign(pmc_callsign_edit_buf);
                pmc_callsign_edit_buf = _cs_res.callsign;
                if (_cs_res.ok) {
                    show_toast("PMC CALLSIGN UPDATED: " + _cs_res.callsign, c_aqua);
                } else {
                    show_toast("CALLSIGN TOO SHORT -- RESET TO " + _cs_res.callsign, c_orange);
                }
            }
            pmc_callsign_edit_active = false;
            keyboard_lastchar = "";
            keyboard_string = "";
            if (audio_exists(snd_ui_confirm)) scr_audio_play_ui("confirm");
            exit;
        } else if (pmc_callsign_edit_active && keyboard_check_pressed(vk_escape)) {
            pmc_callsign_edit_active = false;
            keyboard_lastchar = "";
            keyboard_string = "";
            if (audio_exists(snd_ui_cancel)) scr_audio_play_ui("cancel");
            exit;
        } else if (keyboard_check_pressed(vk_backspace)) {
            if (string_length(pmc_callsign_edit_buf) > 0) {
                pmc_callsign_edit_buf = string_delete(pmc_callsign_edit_buf, string_length(pmc_callsign_edit_buf), 1);
            }
            keyboard_lastchar = "";
            keyboard_string = "";
            exit;
        } else {
            var _cs_in = keyboard_lastchar;
            if (_cs_in == "" && keyboard_string != "") {
                _cs_in = string_char_at(keyboard_string, string_length(keyboard_string));
            }
            if (_cs_in != "") {
                var _cs_ord = ord(_cs_in);
                if (_cs_ord >= 32 && _cs_ord <= 126 && string_length(pmc_callsign_edit_buf) < 16) {
                    pmc_callsign_edit_buf += string_upper(_cs_in);
                }
            }
            keyboard_lastchar = "";
            keyboard_string = "";
            exit;
        }
    }
}

// 3. Update Spark Particles
for (var i = array_length(spark_particles) - 1; i >= 0; i--) {
    var _sp = spark_particles[i];
    _sp.x += _sp.vx;
    _sp.y += _sp.vy;
    _sp.life -= 0.05;
    if (_sp.life <= 0) {
        array_delete(spark_particles, i, 1);
    }
}


// Modal Freeze: If Debug Menu is open, halt background HQ inputs
if (instance_exists(obj_DebugManager) && obj_DebugManager.is_open) {
    exit;
}

// Animated Military Adoption Trial Showcase Tick (yields cleanly if higher-priority overlay is open)
var _ts_step_siege = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && (obj_GameManager.flagship[$ "under_siege"] ?? false));
var _ts_step_go = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over);
if (variable_instance_exists(id, "trial_showcase") && trial_showcase.active && !title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active() && !_ts_step_siege && !_ts_step_go && !showing_victory_modal && !showing_retire_modal) {
    if (!keyboard_check_pressed(vk_escape)) {
        update_military_trial_showcase();
        exit;
    }
}

// Mech Builder 2.0: Live Keyboard Custom Mech Naming (blocks HQ hotkeys while typing)
if (variable_instance_exists(id, "mech_name_edit_active") && mech_name_edit_active) {
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_escape)) {
        mech_name_edit_active = false;
        scr_audio_play_ui("confirm");
        if (mech_name_edit_target == "fleet" && instance_exists(obj_GameManager)) {
            var _dm_list = obj_GameManager.inventory.deployable_mechs;
            if (hangar_fleet_selected_idx >= 0 && hangar_fleet_selected_idx < array_length(_dm_list)) {
                show_toast("RENAMED MECH: " + _dm_list[hangar_fleet_selected_idx].name, c_aqua);
            }
        }
    } else {
        var _cur_str = assembly_custom_name;
        if (mech_name_edit_target == "fleet" && instance_exists(obj_GameManager)) {
            var _dm_list2 = obj_GameManager.inventory.deployable_mechs;
            if (hangar_fleet_selected_idx >= 0 && hangar_fleet_selected_idx < array_length(_dm_list2)) {
                _cur_str = _dm_list2[hangar_fleet_selected_idx].name;
            }
        }
        if (keyboard_check_pressed(vk_backspace)) {
            if (string_length(_cur_str) > 0) _cur_str = string_delete(_cur_str, string_length(_cur_str), 1);
        } else if (keyboard_string != "") {
            var _add = keyboard_string;
            if (string_length(_cur_str) + string_length(_add) <= 26) _cur_str += _add;
        }
        keyboard_string = "";
        if (mech_name_edit_target == "fleet" && instance_exists(obj_GameManager)) {
            var _dm_list3 = obj_GameManager.inventory.deployable_mechs;
            if (hangar_fleet_selected_idx >= 0 && hangar_fleet_selected_idx < array_length(_dm_list3) && string_length(_cur_str) > 0) {
                _dm_list3[hangar_fleet_selected_idx].name = _cur_str;
                _dm_list3[hangar_fleet_selected_idx].callsign = _cur_str;
            }
        } else {
            assembly_custom_name = _cur_str;
        }
    }
    exit;
}

if (!variable_instance_exists(id, "trigger_hq_art_bug_report")) {
    trigger_hq_art_bug_report = function(_note = "F8 hotkey from rm_hq_terminal") {
        var _tab_names = ["R&D_LAB", "FACTORY_HANGAR", "CONTRACTS", "WAR_MAP", "FLAGSHIP", "PILOT_ROSTER"];
        var _tab_lbl = (active_tab >= 0 && active_tab < array_length(_tab_names)) ? _tab_names[active_tab] : ("TAB_" + string(active_tab));
        if (variable_instance_exists(id, "title_screen_active") && title_screen_active) _tab_lbl = "TITLE_SCREEN";
        else if (variable_instance_exists(id, "show_settings_modal") && show_settings_modal) _tab_lbl = "SETTINGS_MODAL";
        else if (variable_instance_exists(id, "audience_faction_id") && audience_faction_id != "") _tab_lbl = "AUDIENCE_" + string_upper(string(audience_faction_id));

        var _theater_name = "HQ:" + _tab_lbl;
        var _unit_callsign = _tab_lbl;
        var _spr_idle = "none";
        var _spr_act = "none";
        var _port_name = "none";

        if (active_tab == 3 && variable_instance_exists(id, "selected_territory_id") && selected_territory_id != "") {
            var _sel_t = scr_territory_get(selected_territory_id);
            if (is_struct(_sel_t)) {
                _unit_callsign = string(variable_struct_get(_sel_t, "name") ?? selected_territory_id);
                if (variable_struct_exists(_sel_t, "loc_sprite_name")) {
                    _spr_idle = string(_sel_t.loc_sprite_name);
                    _spr_act = _spr_idle;
                }
            }
        } else if (active_tab == 1 && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "inventory") && is_struct(obj_GameManager.inventory) && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs") && is_array(obj_GameManager.inventory.deployable_mechs)) {
            var _dmechs = obj_GameManager.inventory.deployable_mechs;
            if (array_length(_dmechs) > 0) {
                var _mi = variable_instance_exists(id, "hangar_fleet_selected_idx") ? clamp(hangar_fleet_selected_idx, 0, array_length(_dmechs) - 1) : 0;
                var _sel_m = _dmechs[_mi];
                if (is_struct(_sel_m)) {
                    _unit_callsign = string(variable_struct_get(_sel_m, "callsign") ?? (variable_struct_get(_sel_m, "name") ?? "MECH"));
                    var _mspr = variable_struct_get(_sel_m, "sprite_asset");
                    if (is_numeric(_mspr) && sprite_exists(_mspr)) {
                        _spr_idle = sprite_get_name(_mspr);
                        _spr_act = _spr_idle;
                    }
                }
            }
        } else if (active_tab == 5 && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "facilities") && is_struct(obj_GameManager.facilities) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots") && is_array(obj_GameManager.facilities.roster_pilots)) {
            var _pilots = obj_GameManager.facilities.roster_pilots;
            if (array_length(_pilots) > 0) {
                var _pi = variable_instance_exists(id, "selected_roster_pilot_idx") ? clamp(selected_roster_pilot_idx, 0, array_length(_pilots) - 1) : 0;
                var _sel_p = _pilots[_pi];
                if (is_struct(_sel_p)) {
                    _unit_callsign = string(variable_struct_get(_sel_p, "callsign") ?? (variable_struct_get(_sel_p, "name") ?? "PILOT"));
                    var _pspr = variable_struct_get(_sel_p, "portrait");
                    if (is_undefined(_pspr)) _pspr = variable_struct_get(_sel_p, "portrait_asset");
                    if (is_numeric(_pspr) && sprite_exists(_pspr)) {
                        _port_name = sprite_get_name(_pspr);
                    }
                }
            }
        }

        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "report_art_bug")) {
            obj_GameManager.report_art_bug(room_get_name(room), _theater_name, _unit_callsign, _spr_idle, _spr_act, _port_name, _note);
        }
        show_toast("ART BUG LOGGED -> art_bug_reports.json", c_aqua);
        scr_audio_play_ui("confirm");
    };
}

if (keyboard_check_pressed(vk_f8) && !(variable_instance_exists(id, "pmc_callsign_edit_active") && pmc_callsign_edit_active)) {
    trigger_hq_art_bug_report("F8 hotkey from rm_hq_terminal");
}

// Thermal Quench / Drill / Centrifuge Timing Minigame Tick (blocked when alloy_spec_modal or any overlay modal is open)
var _step_quench_blocked = (title_screen_active || intro_active
    || (variable_instance_exists(id, "forge_lineage_intro_modal") && forge_lineage_intro_modal)
    || show_settings_modal || save_modal_mode != "" || scr_vn_is_active()
    || (variable_instance_exists(id, "alloy_spec_modal") && is_struct(alloy_spec_modal))
    || (variable_instance_exists(id, "salvager_intro_active") && salvager_intro_active)
    || (variable_instance_exists(id, "trial_showcase") && is_struct(trial_showcase) && trial_showcase.active)
    || (variable_instance_exists(id, "war_ledger_open") && war_ledger_open)
    || (variable_instance_exists(id, "field_guide_open") && field_guide_open)
    || (variable_instance_exists(id, "patron_summons_modal") && patron_summons_modal)
    || (variable_instance_exists(id, "audience_faction_id") && audience_faction_id != "")
    || (variable_instance_exists(id, "debrief_modal_open") && debrief_modal_open)
    || (variable_instance_exists(id, "stronghold_defeat_modal_open") && stronghold_defeat_modal_open)
    || (variable_instance_exists(id, "hq_strike_modal_corp_id") && hq_strike_modal_corp_id != "")
    || (variable_instance_exists(id, "trial_picker_mech_idx") && trial_picker_mech_idx >= 0)
    || (variable_instance_exists(id, "active_tutorial_modal") && active_tutorial_modal != "")
    || show_turn_briefing_modal
    || (variable_instance_exists(id, "auction_drawer_open") && auction_drawer_open)
    || (variable_instance_exists(id, "subcontract_modal_bp_id") && subcontract_modal_bp_id >= 0)
    || showing_victory_modal || showing_retire_modal
    || (instance_exists(obj_GameManager) && ((variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over)
        || (variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && (obj_GameManager.flagship[$ "under_siege"] ?? false))
        || (variable_instance_exists(obj_GameManager, "active_event_popup") && !is_undefined(obj_GameManager.active_event_popup))
        || (variable_instance_exists(obj_GameManager, "pending_poaching_offer") && !is_undefined(obj_GameManager.pending_poaching_offer))
        || (variable_instance_exists(obj_GameManager, "pending_ultimatum") && !is_undefined(obj_GameManager.pending_ultimatum))
        || (variable_instance_exists(obj_GameManager, "pending_foundry_audit") && is_struct(obj_GameManager.pending_foundry_audit))
        || (variable_instance_exists(obj_GameManager, "pending_crisis_modal") && obj_GameManager.pending_crisis_modal && variable_instance_exists(obj_GameManager, "active_faction_crisis") && is_struct(obj_GameManager.active_faction_crisis))
        || (variable_instance_exists(obj_GameManager, "pending_raid") && !is_undefined(obj_GameManager.pending_raid))
        || (variable_instance_exists(obj_GameManager, "pending_sector_defense") && !is_undefined(obj_GameManager.pending_sector_defense))))
    || (variable_instance_exists(id, "show_title_load_modal") && show_title_load_modal)
    || (variable_instance_exists(id, "pmc_callsign_edit_active") && pmc_callsign_edit_active)
    || (variable_instance_exists(id, "alloy_rename_active") && alloy_rename_active)
    || (variable_instance_exists(id, "mech_name_edit_active") && mech_name_edit_active)
    || (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "pending_sol_peace_conference") && obj_FactionManager.pending_sol_peace_conference));
if (!_step_quench_blocked) {
if (quench_active) {
    var _q_esc = keyboard_check_pressed(vk_escape);
    if (_q_esc) {
        quench_active = false;
        crucible_repeat_queue = 0;
        promote_pending_alloy_spec_modal();
        show_toast("CRUCIBLE QUENCH CANCELLED", c_orange);
        scr_audio_play_ui("cancel");
        exit;
    }
    var _q_spd = (quench_mode == "DRILL") ? 0.022 : ((quench_mode == "CENTRIFUGE") ? 0.030 : (crucible_overclock_enabled ? 0.038 : 0.026));
    quench_cursor += quench_dir * _q_spd;
    if (quench_cursor >= 1.0) { quench_cursor = 1.0; quench_dir = -1; }
    else if (quench_cursor <= 0.0) { quench_cursor = 0.0; quench_dir = 1; }
    if (keyboard_check_pressed(vk_space)) {
        crucible_resolve_quench();
        exit;
    }
}

if (variable_instance_exists(id, "part_machining_active") && part_machining_active) {
    if (keyboard_check_pressed(vk_escape)) {
        part_machining_active = false;
        part_machining_recipe = undefined;
        show_toast("PART MACHINING CANCELLED (NO RESOURCES SPENT)", c_orange);
        scr_audio_play_ui("cancel");
        exit;
    }
    var _rec_tier = (is_struct(part_machining_recipe) && variable_struct_exists(part_machining_recipe, "recipe")) ? (variable_struct_get(part_machining_recipe.recipe, "req_tech_tier") ?? 0) : 0;
    var _m_spd = 0.024 + (_rec_tier * 0.004);
    part_machining_cursor += part_machining_dir * _m_spd;
    if (part_machining_cursor >= 1.0) { part_machining_cursor = 1.0; part_machining_dir = -1; }
    else if (part_machining_cursor <= 0.0) { part_machining_cursor = 0.0; part_machining_dir = 1; }
    part_machining_timer--;
    if (keyboard_check_pressed(vk_space) || part_machining_timer <= 0) {
        var _res_m = obj_GameManager.fabricate_part_with_machining(part_machining_recipe, part_machining_cursor);
        part_machining_last_result = _res_m;
        part_machining_active = false;
        part_machining_recipe = undefined;
        scr_audio_play_ui((is_struct(_res_m) && _res_m.passed) ? "confirm" : "cancel");
        exit;
    }
}

// 5-Stage Fantasy Life Mech Assembly Minigame Step (Overhauled Skill Arcade Suite!)
if (weld_active) {
    if (build_mg_fb_timer > 0) build_mg_fb_timer--;
    if (build_mg_pop_scale > 0.0) build_mg_pop_scale = max(0.0, build_mg_pop_scale - 0.10);
    var _w_esc = keyboard_check_pressed(vk_escape);
    if (_w_esc) {
        if (build_mg_stage < 5) {
            weld_active = false;
            pending_unified_prototype = undefined;
            build_mg_react_charging = false;
            show_toast("PROTOTYPE CALIBRATION ABORTED (NO RESOURCES SPENT)", c_orange);
            scr_audio_play_ui("cancel");
            exit;
        } else {
            weld_active = false;
            pending_unified_prototype = undefined;
            scr_audio_play_ui("confirm");
            exit;
        }
    }
}
if (weld_active && build_mg_stage < 5) {
    weld_timer--;
    if (build_mg_stage == 0) {
        // Stage 1: Contracting Arc-Weld Ring on 4 Chassis Seams ([SPACE] or Click in Card!)
        if (build_mg_weld_flash > 0) build_mg_weld_flash--;
        var _wpx_arr = [600, 640, 680, 640];
        var _wpy_arr = [335, 355, 335, 395];
        var _w_ci = clamp(build_mg_weld_idx, 0, 3);
        var _wpx = _wpx_arr[_w_ci];
        var _wpy = _wpy_arr[_w_ci];
        if (build_mg_weld_cooldown > 0) {
            build_mg_weld_cooldown--;
            build_mg_weld_ring_r = 44.0;
        } else {
            var _ring_spd = 0.72 + build_mg_weld_idx * 0.14;
            build_mg_weld_ring_r -= _ring_spd;
            if (build_mg_weld_ring_r < 6.0) {
                // Missed timing window -> resets ring with penalty
                build_mg_weld_ring_r = 44.0;
                build_mg_trigger_feedback("TIMING MISSED!", c_red, _wpx, _wpy, 0.8);
                scr_audio_play_ui("cancel");
                if (audio_exists(snd_alarm_critical)) scr_audio_play_sfx(snd_alarm_critical, 0.55, 0.05);
            }
            var _w1_mx = device_mouse_x_to_gui(0);
            var _w1_my = device_mouse_y_to_gui(0);
            var _w1_click = (mouse_check_button_pressed(mb_left)
                && point_in_rectangle(_w1_mx, _w1_my, 316, 228, 964, 514)
                && !point_in_rectangle(_w1_mx, _w1_my, 870, 144, 968, 168));
            if ((keyboard_check_pressed(vk_space) || _w1_click) && build_mg_weld_cooldown <= 0 && build_mg_weld_idx < 4) {
                if (build_mg_weld_ring_r >= 12.0 && build_mg_weld_ring_r <= 22.0) {
                    build_mg_weld_score += 2;
                    build_mg_weld_flash = 12;
                    build_mg_trigger_feedback("PERFECT WELD! +2", make_color_rgb(255, 215, 65), _wpx, _wpy, 1.0);
                    scr_audio_play_sfx(snd_plasma_weld, 0.90, 0.06, 1.15);
                    if (audio_exists(snd_ui_confirm)) scr_audio_play_sfx(snd_ui_confirm, 0.72, 0.04);
                } else if (build_mg_weld_ring_r >= 8.0 && build_mg_weld_ring_r <= 28.0) {
                    build_mg_weld_score += 1;
                    build_mg_weld_flash = 6;
                    build_mg_trigger_feedback("GOOD WELD +1", c_aqua, _wpx, _wpy, 0.65);
                    scr_audio_play_sfx(snd_plasma_weld, 0.70, 0.08, 0.92);
                } else {
                    build_mg_trigger_feedback("MISSED WELD!", c_red, _wpx, _wpy, 0.85);
                    scr_audio_play_ui("cancel");
                    if (audio_exists(snd_impact_armor)) scr_audio_play_sfx(snd_impact_armor, 0.65, 0.05);
                }
                weld_points[build_mg_weld_idx] = true;
                build_mg_weld_idx++;
                build_mg_weld_ring_r = 44.0;
                build_mg_weld_cooldown = 10;
                if (build_mg_weld_idx >= 4) {
                    weld_advance_stage((build_mg_weld_score >= 7) ? 2 : ((build_mg_weld_score >= 4) ? 1 : 0));
                }
            }
        }
    } else if (build_mg_stage == 1) {
        // Stage 2: Leg Actuator Gyro Balance (Hold decaying pressure in Green Band 62-84% for 2.5s; >=92% Blowout!)
        build_mg_leg_charge = max(0, build_mg_leg_charge - 0.36);
        var _pump = -1;
        if (keyboard_check_pressed(ord("A")) || keyboard_check_pressed(vk_left)) _pump = 0;
        else if (keyboard_check_pressed(ord("D")) || keyboard_check_pressed(vk_right)) _pump = 1;
        if (_pump != -1) {
            if (_pump != build_mg_last_leg) {
                build_mg_leg_charge = min(100, build_mg_leg_charge + 14);
                build_mg_last_leg = _pump;
                scr_audio_play_sfx(snd_mech_servo, 0.55, 0.08);
            } else {
                build_mg_leg_charge = max(0, build_mg_leg_charge - 9);
                build_mg_trigger_feedback("REPEAT -9%", c_red, 640, 286, 0.75);
                scr_audio_play_ui("cancel");
                if (audio_exists(snd_impact_armor)) scr_audio_play_sfx(snd_impact_armor, 0.65, 0.05);
            }
        }
        if (build_mg_leg_charge >= 92) {
            // Hydraulic Redline Blowout!
            build_mg_leg_charge = 52;
            build_mg_gyro_hold = max(0, build_mg_gyro_hold - 45);
            build_mg_trigger_feedback("BLOWOUT! -45", c_red, 640, 286, 1.15);
            if (audio_exists(snd_alarm_critical)) scr_audio_play_sfx(snd_alarm_critical, 0.70, 0.04);
        } else if (build_mg_leg_charge >= 62 && build_mg_leg_charge <= 84) {
            build_mg_gyro_hold++;
            if (build_mg_gyro_hold >= 150) {
                build_mg_trigger_feedback("GYRO LOCKED!", c_lime, 640, 286, 1.1);
                if (audio_exists(snd_ui_confirm)) scr_audio_play_sfx(snd_ui_confirm, 0.80, 0.03);
                weld_advance_stage(2);
            }
        }
    } else if (build_mg_stage == 2) {
        // Stage 3: 5x4 Optic Targeting Grid + Relocating Target + Decoy Ghost
        build_mg_tgt_ttl--;
        if (build_mg_tgt_ttl <= 0) {
            build_mg_tgt_c = irandom(4);
            build_mg_tgt_r = irandom(3);
            if (build_mg_tgt_c == build_mg_grid_c && build_mg_tgt_r == build_mg_grid_r) build_mg_tgt_c = (build_mg_tgt_c + 2) mod 5;
            build_mg_decoy_c = (build_mg_tgt_c + 2) mod 5;
            build_mg_decoy_r = (build_mg_tgt_r + 1) mod 4;
            build_mg_tgt_ttl = 165;
            scr_audio_play_ui("hover");
        }
        var _dc = (keyboard_check_pressed(ord("D")) || keyboard_check_pressed(vk_right)) - (keyboard_check_pressed(ord("A")) || keyboard_check_pressed(vk_left));
        var _dr = (keyboard_check_pressed(ord("S")) || keyboard_check_pressed(vk_down)) - (keyboard_check_pressed(ord("W")) || keyboard_check_pressed(vk_up));
        if (_dc != 0 || _dr != 0) {
            build_mg_grid_c = clamp(build_mg_grid_c + _dc, 0, 4);
            build_mg_grid_r = clamp(build_mg_grid_r + _dr, 0, 3);
            var _tx_fb = 475 + build_mg_grid_c * 66 + 31;
            var _ty_fb = 264 + build_mg_grid_r * 52 + 24;
            scr_audio_play_ui("click");
            if (build_mg_grid_c == build_mg_decoy_c && build_mg_grid_r == build_mg_decoy_r) {
                weld_timer = max(1, weld_timer - 35);
                build_mg_decoy_c = (build_mg_decoy_c + 3) mod 5;
                build_mg_trigger_feedback("ECM DECOY! -0.6s", make_color_rgb(210, 90, 255), _tx_fb, _ty_fb, 0.95);
                scr_audio_play_ui("cancel");
                if (audio_exists(snd_alarm_critical)) scr_audio_play_sfx(snd_alarm_critical, 0.60, 0.05);
            } else if (build_mg_grid_c == build_mg_tgt_c && build_mg_grid_r == build_mg_tgt_r) {
                build_mg_locks++;
                build_mg_trigger_feedback("TARGET LOCKED!", c_lime, _tx_fb, _ty_fb, 1.0);
                scr_audio_play_ui("select");
                if (audio_exists(snd_ui_confirm)) scr_audio_play_sfx(snd_ui_confirm, 0.78, 0.03);
                if (build_mg_locks >= 4) {
                    weld_advance_stage(2);
                } else {
                    var _nc = irandom(4); var _nr = irandom(3);
                    if (_nc == build_mg_grid_c && _nr == build_mg_grid_r) _nc = (_nc + 2) mod 5;
                    build_mg_tgt_c = _nc;
                    build_mg_tgt_r = _nr;
                    build_mg_decoy_c = (_nc + 2) mod 5;
                    build_mg_decoy_r = (_nr + 1) mod 4;
                    build_mg_tgt_ttl = 165;
                }
            }
        }
    } else if (build_mg_stage == 3) {
        // Stage 4: Reactor Core Nonlinear Thermal Surge (Hold [SPACE] or Mouse, release in Blue Band!)
        var _g_mx = device_mouse_x_to_gui(0);
        var _g_my = device_mouse_y_to_gui(0);
        if (mouse_check_button_pressed(mb_left) && point_in_rectangle(_g_mx, _g_my, 490, 375, 790, 425)) {
            build_mg_react_charging = true;
        }
        var _react_held = keyboard_check(vk_space) || (mouse_check_button(mb_left) && build_mg_react_charging);
        if (_react_held) {
            build_mg_react_charging = true;
            build_mg_react_val = min(1.0, build_mg_react_val + 0.011 + build_mg_react_val * 0.016);
            if (build_mg_react_val >= 1.0) {
                build_mg_react_charging = false;
                build_mg_trigger_feedback("THERMAL SPIKE!", c_red, 640, 311, 1.15);
                if (audio_exists(snd_alarm_critical)) scr_audio_play_sfx(snd_alarm_critical, 0.75, 0.03);
                weld_advance_stage(0); // Overheated!
            }
        } else if (build_mg_react_charging) {
            build_mg_react_charging = false;
            var _r3 = (build_mg_react_val >= 0.66 && build_mg_react_val <= 0.84) ? 2 : ((build_mg_react_val >= 0.48 && build_mg_react_val <= 0.94) ? 1 : 0);
            if (_r3 == 2) {
                build_mg_trigger_feedback("CORE PEAK! +1 AP", c_aqua, 640, 311, 1.1);
                if (audio_exists(snd_ui_confirm)) scr_audio_play_sfx(snd_ui_confirm, 0.85, 0.02);
            } else if (_r3 == 1) {
                build_mg_trigger_feedback("SURGE STABLE", c_yellow, 640, 311, 0.85);
                if (audio_exists(snd_impact_armor)) scr_audio_play_sfx(snd_impact_armor, 0.65, 0.05);
            } else {
                build_mg_trigger_feedback("THERMAL SPIKE!", c_red, 640, 311, 1.0);
                if (audio_exists(snd_alarm_critical)) scr_audio_play_sfx(snd_alarm_critical, 0.70, 0.04);
            }
            weld_advance_stage(_r3);
        }
    } else if (build_mg_stage == 4) {
        // Stage 5: 3-Shot Moving Crosshair Weapon Bore Zeroing!
        var _b_spd = 0.055 + build_mg_bore_shots * 0.018;
        build_mg_bore_phase += _b_spd;
        if (keyboard_check_pressed(vk_space)) {
            var _bx_off = sin(build_mg_bore_phase) * 145;
            var _by_off = sin(build_mg_bore_phase * 1.7) * 32;
            var _bdist = point_distance(0, 0, _bx_off, _by_off);
            var _pts = (_bdist <= 22) ? 2 : ((_bdist <= 48) ? 1 : 0);
            build_mg_bore_score += _pts;
            build_mg_bore_shots++;
            build_mg_bore_last_txt = (_pts == 2) ? "BULLSEYE! (+2)" : ((_pts == 1) ? "ON-TARGET (+1)" : "WIDE MISS (0)");
            array_push(build_mg_bore_marks, { dx: _bx_off, dy: _by_off, pts: _pts });
            scr_audio_play_sfx(snd_weapon_cannon_120mm, 0.85, 0.06);
            if (_pts == 2) {
                build_mg_trigger_feedback("BULLSEYE! +2", c_lime, 640 + _bx_off, 344 + _by_off, 1.1);
                if (audio_exists(snd_ui_confirm)) scr_audio_play_sfx(snd_ui_confirm, 0.82, 0.03);
            } else if (_pts == 1) {
                build_mg_trigger_feedback("HIT! +1", c_yellow, 640 + _bx_off, 344 + _by_off, 0.8);
                if (audio_exists(snd_impact_armor)) scr_audio_play_sfx(snd_impact_armor, 0.70, 0.05);
            } else {
                build_mg_trigger_feedback("WIDE MISS!", c_red, 640 + _bx_off, 344 + _by_off, 0.95);
                if (audio_exists(snd_alarm_critical)) scr_audio_play_sfx(snd_alarm_critical, 0.60, 0.04);
            }
            if (build_mg_bore_shots >= 3) {
                weld_advance_stage((build_mg_bore_score >= 5) ? 2 : ((build_mg_bore_score >= 3) ? 1 : 0));
            }
        }
    }
    if (weld_active && build_mg_stage < 5 && weld_timer <= 0) {
        var _to_r = 0;
        if (build_mg_stage == 0) _to_r = (build_mg_weld_score >= 4) ? 1 : 0;
        else if (build_mg_stage == 1) _to_r = (build_mg_gyro_hold >= 75) ? 1 : 0;
        else if (build_mg_stage == 2) _to_r = (build_mg_locks >= 2) ? 1 : 0;
        else if (build_mg_stage == 4) _to_r = (build_mg_bore_score >= 3) ? 1 : 0;
        weld_advance_stage(_to_r);
    }
    exit;
}
if (weld_active && build_mg_stage >= 5) {
    exit;
}
}

// Prompt Operator to calibrate USN-X Hephaestus lineage after prologue
if (!weld_active && !quench_active) {
    var _mach_blk = (variable_instance_exists(id, "part_machining_active") && part_machining_active) || (variable_instance_exists(id, "part_fab_drawer_open") && part_fab_drawer_open);
    var _salv_blk = (variable_instance_exists(id, "salvager_intro_active") && salvager_intro_active);
    var _pat_blk = (variable_instance_exists(id, "patron_summons_modal") && patron_summons_modal);
    var _deb_blk = (variable_instance_exists(id, "debrief_modal_open") && debrief_modal_open) || showing_victory_modal || showing_retire_modal || title_screen_active;
    var _gm_blk = (instance_exists(obj_GameManager) && ((variable_instance_exists(obj_GameManager, "last_battle_report") && !is_undefined(obj_GameManager.last_battle_report)) || (variable_instance_exists(obj_GameManager, "pending_victory_modal") && obj_GameManager.pending_victory_modal) || (variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over) || (variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && (variable_struct_get(obj_GameManager.flagship, "under_siege") ?? false))));
    var _fl_blk = (variable_instance_exists(id, "forge_lineage_intro_modal") && forge_lineage_intro_modal);
    if (!_mach_blk) {
        if (instance_exists(obj_GameManager) && obj_GameManager.has_completed_prologue && !obj_GameManager.has_calibrated_foundry && !scr_vn_is_active() && !intro_active && !_fl_blk && !_salv_blk && !_pat_blk && !_deb_blk && !_gm_blk) {
            scr_vn_start_episode("ep_foundry_calibration");
        } else if (instance_exists(obj_GameManager) && obj_GameManager.has_calibrated_foundry && !variable_instance_exists(obj_GameManager, "has_seen_syndicate_standdown") && !scr_vn_is_active() && !intro_active && !_fl_blk && !_salv_blk && !_pat_blk && !_deb_blk && !_gm_blk) {
            obj_GameManager.has_seen_syndicate_standdown = true;
            scr_vn_start_episode("ep_syndicate_standdown");
        } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_memorial_wake") && is_struct(obj_GameManager.pending_memorial_wake) && !scr_vn_is_active() && !intro_active && !_fl_blk && !title_screen_active && !_salv_blk && !_pat_blk && !_deb_blk && !_gm_blk) {
            var _mw_data = obj_GameManager.pending_memorial_wake;
            obj_GameManager.pending_memorial_wake = undefined;
            scr_vn_start_memorial_wake(_mw_data);
        }
    }
}

// Modal Freeze: If a Visual Novel cutscene is active, halt background HQ hotkeys/Space turn-advance
if (scr_vn_is_active()) {
    exit;
}

// 4. Global Hotkey Shortcuts (docs/09)
var _w2_audit_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_foundry_audit") && is_struct(obj_GameManager.pending_foundry_audit));
var _w2_peace_open = (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "pending_sol_peace_conference") && obj_FactionManager.pending_sol_peace_conference);
var _w2_crisis_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_crisis_modal") && obj_GameManager.pending_crisis_modal && variable_instance_exists(obj_GameManager, "active_faction_crisis") && is_struct(obj_GameManager.active_faction_crisis));
var _w2_raid_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_raid") && !is_undefined(obj_GameManager.pending_raid));
var _w2_sdef_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_sector_defense") && !is_undefined(obj_GameManager.pending_sector_defense));
var _evt_modal_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_event_popup") && !is_undefined(obj_GameManager.active_event_popup));
var _poach_modal_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_poaching_offer") && !is_undefined(obj_GameManager.pending_poaching_offer));
var _ult_modal_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_ultimatum") && is_struct(obj_GameManager.pending_ultimatum));
var _siege_modal_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && (obj_GameManager.flagship[$ "under_siege"] ?? false) && !(variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over));
var _game_over_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over);
var _high_prio_modal = ((variable_instance_exists(id, "salvager_intro_active") && salvager_intro_active)
    || (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "pending_peace_settlement") && is_struct(obj_FactionManager.pending_peace_settlement))
    || (variable_instance_exists(id, "forge_lineage_intro_modal") && forge_lineage_intro_modal)
    || (variable_instance_exists(id, "trial_showcase") && is_struct(trial_showcase) && trial_showcase.active)
    || (variable_instance_exists(id, "patron_summons_modal") && patron_summons_modal)
    || (variable_instance_exists(id, "audience_faction_id") && audience_faction_id != "")
    || (save_modal_mode != "")
    || (variable_instance_exists(id, "show_title_load_modal") && show_title_load_modal)
    || (variable_instance_exists(id, "alloy_spec_modal") && is_struct(alloy_spec_modal))
    || (variable_instance_exists(id, "stronghold_defeat_modal_open") && stronghold_defeat_modal_open)
    || (variable_instance_exists(id, "debrief_modal_open") && debrief_modal_open)
    || (variable_instance_exists(id, "auction_drawer_open") && auction_drawer_open)
    || (variable_instance_exists(id, "subcontract_modal_bp_id") && subcontract_modal_bp_id >= 0)
    || (variable_instance_exists(id, "hq_strike_modal_corp_id") && hq_strike_modal_corp_id != "")
    || (variable_instance_exists(id, "trial_picker_mech_idx") && trial_picker_mech_idx >= 0)
    || show_turn_briefing_modal
    || (variable_instance_exists(id, "extraction_result_modal") && is_struct(extraction_result_modal))
    || _evt_modal_open
    || _poach_modal_open
    || _ult_modal_open
    || _w2_audit_open
    || _w2_peace_open
    || _w2_crisis_open
    || _w2_raid_open
    || _w2_sdef_open
    || _siege_modal_open
    || _game_over_open
    || showing_victory_modal
    || showing_retire_modal
    || weld_active
    || quench_active
    || (variable_instance_exists(id, "part_machining_active") && part_machining_active)
    || (variable_instance_exists(id, "part_fab_drawer_open") && part_fab_drawer_open)
    || (!title_screen_active && intro_active));

if (!_high_prio_modal && !title_screen_active && !show_settings_modal && !(variable_instance_exists(id, "war_ledger_open") && war_ledger_open) && !(variable_instance_exists(id, "field_guide_open") && field_guide_open)) {
    if (keyboard_check_pressed(vk_f5)) {
        scr_save_game();
    }
    if (keyboard_check_pressed(vk_f9)) {
        scr_load_game();
    }
}
if (keyboard_check_pressed(vk_f1) || keyboard_check_pressed(ord("H"))) {
    if (variable_instance_exists(id, "field_guide_open") && field_guide_open) {
        field_guide_open = false;
        scr_audio_play_ui("select");
    } else if (active_tutorial_modal != "") {
        active_tutorial_modal = "";
        scr_audio_play_ui("select");
    } else if (!_high_prio_modal && !title_screen_active && !show_settings_modal && !(variable_instance_exists(id, "war_ledger_open") && war_ledger_open)) {
        active_tutorial_modal = "PMC_MANUAL";
        scr_audio_play_ui("click");
    }
}
if (keyboard_check_pressed(ord("L"))) {
    if (variable_instance_exists(id, "war_ledger_open") && war_ledger_open) {
        war_ledger_open = false;
        scr_audio_play_ui("cancel");
    } else if (show_turn_briefing_modal && !title_screen_active && !show_settings_modal && save_modal_mode == "" && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal && !(variable_instance_exists(id, "field_guide_open") && field_guide_open) && active_tutorial_modal == "" && !(variable_instance_exists(id, "trial_showcase") && is_struct(trial_showcase) && trial_showcase.active) && !(variable_instance_exists(id, "audience_faction_id") && audience_faction_id != "")) {
        show_turn_briefing_modal = false;
        scr_audio_play_ui("cancel");
    } else if (!_high_prio_modal && !title_screen_active && !show_settings_modal && !(variable_instance_exists(id, "field_guide_open") && field_guide_open) && active_tutorial_modal == "") {
        show_turn_briefing_modal = true;
        scr_audio_play_ui("click");
    }
}
// Mute audio toggle shortcut [M]
if (keyboard_check_pressed(ord("M"))) {
    var _now_muted = scr_audio_toggle_mute();
    show_toast(_now_muted ? "[AUDIO MUTED]" : "[AUDIO UNMUTED - " + string(floor(scr_audio_get_master_volume() * 100)) + "%]", _now_muted ? c_orange : c_lime);
}

// Settings modal toggle shortcut [O]
if (keyboard_check_pressed(ord("O"))) {
    if (show_settings_modal) {
        show_settings_modal = false;
        scr_audio_play_ui("cancel");
    } else if (!_high_prio_modal && !(variable_instance_exists(id, "war_ledger_open") && war_ledger_open) && !(variable_instance_exists(id, "field_guide_open") && field_guide_open)) {
        show_settings_modal = true;
        scr_audio_play_ui("click");
    }
}

var _esc_handled = false;
if (keyboard_check_pressed(vk_escape)) {
    if (show_settings_modal) {
        show_settings_modal = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "show_title_load_modal") && show_title_load_modal) {
        show_title_load_modal = false;
        save_modal_mode = "";
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (save_modal_mode != "") {
        save_modal_mode = "";
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (!title_screen_active && (_siege_modal_open || _game_over_open)) {
        // Neither Urgent Flagship Siege modal nor Game Over modal is dismissible via [ESC]
        _esc_handled = true;
    } else if (variable_instance_exists(id, "stronghold_defeat_modal_open") && stronghold_defeat_modal_open) {
        stronghold_defeat_modal_open = false;
        stronghold_defeat_acknowledged = true;
        earth_view_mode = "GLOBAL";
        stronghold_terrain_grid = undefined;
        stronghold_hex_units = [];
        stronghold_fog_grid = undefined;
        scr_audio_play_ui("cancel");
        scr_audio_play_location_bgm((active_tab == 0) ? "prototyping" : "hq");
        show_toast("SURVIVORS EVACUATED TO GLOBAL WAR ROOM.", make_color_rgb(255, 170, 50));
        _esc_handled = true;
    } else if (!title_screen_active && !showing_victory_modal && !showing_retire_modal && variable_instance_exists(id, "debrief_modal_open") && debrief_modal_open) {
        debrief_modal_open = false;
        debrief_report = undefined;
        scr_audio_play_ui("click");
        _esc_handled = true;
    } else if (!title_screen_active && !showing_victory_modal && !showing_retire_modal && variable_instance_exists(id, "extraction_result_modal") && is_struct(extraction_result_modal)) {
        extraction_result_modal = undefined;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "salvager_intro_active") && salvager_intro_active) {
        if (salvager_intro_slide > 0) {
            salvager_intro_slide = max(0, salvager_intro_slide - 1);
            scr_audio_play_ui("tab");
        }
        _esc_handled = true;
    } else if (variable_instance_exists(id, "forge_lineage_intro_modal") && forge_lineage_intro_modal) {
        forge_lineage_intro_modal = false;
        forge_lineage_intro_seen = true;
        legacy_xtier_hint_seen = true;
        crucible_preload_starter_xtier();
        scr_audio_play_ui("select");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "alloy_spec_modal") && is_struct(alloy_spec_modal)) {
        alloy_spec_modal = undefined;
        alloy_rename_active = false;
        scr_audio_play_ui("select");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "auction_drawer_open") && auction_drawer_open) {
        auction_drawer_open = false;
        scr_audio_play_ui("select");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "subcontract_modal_bp_id") && subcontract_modal_bp_id >= 0) {
        subcontract_modal_bp_id = -1;
        scr_audio_play_ui("select");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "audience_faction_id") && audience_faction_id != "") {
        audience_faction_id = "";
        audience_last_fid = "";
        scr_audio_play_ui("select");
        scr_audio_play_location_bgm((active_tab == 0) ? "prototyping" : "hq");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "field_guide_open") && field_guide_open) {
        field_guide_open = false;
        scr_audio_play_ui("select");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "war_ledger_open") && war_ledger_open) {
        war_ledger_open = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "patron_summons_modal") && patron_summons_modal) {
        patron_summons_modal = false;
        scr_audio_play_ui("select");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "trial_picker_mech_idx") && trial_picker_mech_idx >= 0) {
        trial_picker_mech_idx = -1;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (!title_screen_active && !showing_victory_modal && !showing_retire_modal && variable_instance_exists(id, "trial_showcase") && is_struct(trial_showcase) && trial_showcase.active) {
        var _ts_vt = variable_struct_exists(trial_showcase, "verdict_timer") ? trial_showcase.verdict_timer : 12;
        if (trial_showcase.stage == 4) {
            if (_ts_vt >= 6) {
                var _tel_paid = 0;
                if (instance_exists(obj_GameManager)) {
                    _tel_paid = obj_GameManager.claim_trial_telemetry_bonus(trial_showcase.mech_name, trial_showcase.won_flyoff ? 25000 : 15000);
                }
                if (trial_showcase.won_flyoff) {
                    show_toast("DECLINED CONTRACT -- KEPT " + string(trial_showcase.mech_name) + " EXCLUSIVE" + ((_tel_paid > 0) ? " (+25,000 Cr Telemetry Bonus)!" : " (telemetry already logged for this suit)."), make_color_rgb(180, 210, 240));
                } else {
                    show_toast((_tel_paid > 0) ? "TRIAL REJECTED -- +15,000 Cr TELEMETRY LOGGED. REFIT IN HANGAR & RETRY!" : "TRIAL REJECTED -- Telemetry already logged for this suit. Refit & retry!", make_color_rgb(255, 175, 85));
                }
                trial_showcase.active = false;
                scr_audio_play_ui("cancel");
                scr_audio_play_location_bgm("hq");
            }
        } else {
            trial_showcase.active = false;
            scr_audio_play_ui("cancel");
            scr_audio_play_location_bgm("hq");
            show_toast("TRIAL CANCELLED -- RETURNED TO HANGAR.", c_orange);
        }
        _esc_handled = true;
    } else if (scr_research_get_system() != undefined && variable_struct_exists(scr_research_get_system(), "dossier_tech_id") && scr_research_get_system().dossier_tech_id != "") {
        scr_research_get_system().dossier_tech_id = "";
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_crisis_modal") && obj_GameManager.pending_crisis_modal) {
        obj_GameManager.pending_crisis_modal = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (showing_victory_modal || (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "show_campaign_victory_modal") && obj_GameManager.show_campaign_victory_modal)) {
        showing_victory_modal = false;
        campaign_victory_shown = true;
        if (instance_exists(obj_GameManager)) {
            obj_GameManager.show_campaign_victory_modal = false;
            obj_GameManager.pending_victory_modal = false;
            obj_GameManager.campaign_victory_shown = true;
        }
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "hq_strike_modal_corp_id") && hq_strike_modal_corp_id != "") {
        hq_strike_modal_corp_id = "";
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (active_tutorial_modal != "" || show_turn_briefing_modal || showing_retire_modal || combat_modal_active || order_modal_active || order_dispatch_mode) {
        active_tutorial_modal = "";
        show_turn_briefing_modal = false;
        showing_retire_modal = false;
        if (instance_exists(obj_GameManager)) {
            obj_GameManager.career_summary = undefined;
        }
        combat_modal_active = false;
        order_modal_active = false;
        order_dispatch_mode = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (active_tab == 4 && flagship_subtab == 2 && espionage_brig_view_mode && rival_dossier_mode && rival_dossier_wire_active) {
        rival_dossier_wire_active = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "part_machining_active") && part_machining_active) {
        part_machining_active = false;
        part_machining_recipe = undefined;
        show_toast("PART MACHINING CANCELLED (NO RESOURCES SPENT)", c_orange);
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (variable_instance_exists(id, "part_fab_drawer_open") && part_fab_drawer_open) {
        part_fab_drawer_open = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (weld_active || quench_active) {
        if (quench_active) {
            quench_active = false;
            crucible_repeat_queue = 0;
            promote_pending_alloy_spec_modal();
            show_toast("CRUCIBLE QUENCH CANCELLED", c_orange);
            scr_audio_play_ui("cancel");
        } else if (weld_active) {
            if (build_mg_stage < 5) {
                weld_active = false;
                pending_unified_prototype = undefined;
                build_mg_react_charging = false;
                show_toast("PROTOTYPE CALIBRATION ABORTED (NO RESOURCES SPENT)", c_orange);
                scr_audio_play_ui("cancel");
            } else {
                weld_active = false;
                pending_unified_prototype = undefined;
                scr_audio_play_ui("confirm");
            }
        }
        _esc_handled = true;
    } else if (earth_view_mode == "STRONGHOLD") {
        earth_view_mode = "GLOBAL";
        scr_audio_play_ui("cancel");
        scr_audio_play_location_bgm("hq");
        _esc_handled = true;
    } else if (!title_screen_active && !_evt_modal_open && !_poach_modal_open && !_ult_modal_open && !_w2_audit_open && !_w2_peace_open && !_w2_crisis_open && !_w2_raid_open && !_w2_sdef_open && !showing_victory_modal) {
        show_settings_modal = true;
        scr_audio_play_ui("click");
        _esc_handled = true;
    } else if (title_screen_active) {
        _esc_handled = true;
    } else {
        active_tutorial_modal = "";
        show_turn_briefing_modal = false;
        showing_retire_modal = false;
        if (instance_exists(obj_GameManager)) {
            obj_GameManager.career_summary = undefined;
        }
        combat_modal_active = false;
        order_modal_active = false;
        order_dispatch_mode = false;
        scr_audio_play_ui("cancel");
    }
}

// Universal Number Keys 1-6 for Primary Tabs, Q/E for Subtabs (SPACE unbound from NEXT DAY >)
var _hq_modal_blocked = (title_screen_active || show_settings_modal || intro_active
    || (variable_instance_exists(id, "forge_lineage_intro_modal") && forge_lineage_intro_modal)
    || (variable_instance_exists(id, "salvager_intro_active") && salvager_intro_active)
    || (variable_instance_exists(id, "patron_summons_modal") && patron_summons_modal)
    || (variable_instance_exists(id, "war_ledger_open") && war_ledger_open)
    || (variable_instance_exists(id, "audience_faction_id") && audience_faction_id != "")
    || (variable_instance_exists(id, "field_guide_open") && field_guide_open)
    || (save_modal_mode != "")
    || (active_tutorial_modal != "")
    || show_turn_briefing_modal
    || (variable_instance_exists(id, "extraction_result_modal") && is_struct(extraction_result_modal))
    || (variable_instance_exists(id, "stronghold_defeat_modal_open") && stronghold_defeat_modal_open)
    || (variable_instance_exists(id, "debrief_modal_open") && debrief_modal_open)
    || (variable_instance_exists(id, "alloy_spec_modal") && is_struct(alloy_spec_modal))
    || (variable_instance_exists(id, "alloy_rename_active") && alloy_rename_active)
    || (variable_instance_exists(id, "pmc_callsign_edit_active") && pmc_callsign_edit_active)
    || (variable_instance_exists(id, "auction_drawer_open") && auction_drawer_open)
    || (variable_instance_exists(id, "subcontract_modal_bp_id") && subcontract_modal_bp_id >= 0)
    || (variable_instance_exists(id, "hq_strike_modal_corp_id") && hq_strike_modal_corp_id != "")
    || (variable_instance_exists(id, "trial_picker_mech_idx") && trial_picker_mech_idx >= 0)
    || _evt_modal_open
    || _poach_modal_open
    || _ult_modal_open
    || _w2_audit_open
    || _w2_peace_open
    || _siege_modal_open
    || _game_over_open
    || showing_victory_modal
    || showing_retire_modal
    || weld_active
    || quench_active
    || (variable_instance_exists(id, "part_machining_active") && part_machining_active)
    || (variable_instance_exists(id, "part_fab_drawer_open") && part_fab_drawer_open)
    || (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_crisis_modal") && obj_GameManager.pending_crisis_modal && variable_instance_exists(obj_GameManager, "active_faction_crisis") && is_struct(obj_GameManager.active_faction_crisis))
    || _w2_raid_open
    || _w2_sdef_open
    || (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "pending_peace_settlement") && is_struct(obj_FactionManager.pending_peace_settlement))
    || (variable_instance_exists(id, "trial_showcase") && is_struct(trial_showcase) && trial_showcase.active));
if (!_hq_modal_blocked) {
    if (keyboard_check_pressed(ord("1"))) {
        if (instance_exists(obj_GameManager) && obj_GameManager.has_completed_tutorial) obj_GameManager.ensure_empty_hangar_starter();
        active_tab = 3; scr_audio_play_ui("tab"); scr_audio_play_location_bgm("hq");
    }
    if (keyboard_check_pressed(ord("2"))) { active_tab = 1; scr_audio_play_ui("tab"); scr_audio_play_location_bgm("hq"); }
    if (keyboard_check_pressed(ord("3"))) { active_tab = 0; scr_audio_play_ui("tab"); scr_audio_play_location_bgm("prototyping"); }
    if (keyboard_check_pressed(ord("4"))) { active_tab = 2; scr_audio_play_ui("tab"); scr_audio_play_location_bgm("hq"); }
    if (keyboard_check_pressed(ord("5"))) { active_tab = 4; scr_audio_play_ui("tab"); scr_audio_play_location_bgm("hq"); }
    if (keyboard_check_pressed(ord("6"))) { active_tab = 5; scr_audio_play_ui("tab"); scr_audio_play_location_bgm("hq"); }

    // Subtab Cycling Q and E
    if (keyboard_check_pressed(ord("Q"))) {
        if (active_tab == 3) territory_sphere_tab = (territory_sphere_tab - 1 + 3) % 3;
        else if (active_tab == 1) factory_subtab = (factory_subtab - 1 + 3) % 3;
        else if (active_tab == 0) rd_subtab = (rd_subtab - 1 + 3) % 3;
        else if (active_tab == 2) contracts_subtab = (contracts_subtab - 1 + 3) % 3;
        else if (active_tab == 4) flagship_subtab = (flagship_subtab - 1 + 3) % 3;
        else if (active_tab == 5) { pilot_deck_subtab = (pilot_deck_subtab - 1 + 5) % 5; pmc_callsign_edit_active = false; }
        scr_audio_play_ui("tab");
    }
    if (keyboard_check_pressed(ord("E")) && !(active_tab == 3 && earth_view_mode == "STRONGHOLD")) {
        if (active_tab == 3) territory_sphere_tab = (territory_sphere_tab + 1) % 3;
        else if (active_tab == 1) factory_subtab = (factory_subtab + 1) % 3;
        else if (active_tab == 0) rd_subtab = (rd_subtab + 1) % 3;
        else if (active_tab == 2) contracts_subtab = (contracts_subtab + 1) % 3;
        else if (active_tab == 4) flagship_subtab = (flagship_subtab + 1) % 3;
        else if (active_tab == 5) { pilot_deck_subtab = (pilot_deck_subtab + 1) % 5; pmc_callsign_edit_active = false; }
        scr_audio_play_ui("tab");
    }

    if (active_tab == 3 && (keyboard_check_pressed(ord("S")) || keyboard_check_pressed(ord("C")))) {
        var _sel_t_hk = (selected_territory_id != "") ? scr_territory_get(selected_territory_id) : undefined;
        var _hk_in_range = (!is_undefined(_sel_t_hk) && (!instance_exists(obj_GameManager) || obj_GameManager.get_hephaestus_hop_dist(_sel_t_hk.id) <= 2));
        if (!is_undefined(_sel_t_hk) && _hk_in_range && room_exists(rm_combat)) {
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.active_combat_context = {
                    sector_id: _sel_t_hk.id,
                    sector_name: _sel_t_hk.name,
                    region: _sel_t_hk.region,
                    subregion: _sel_t_hk.subregion,
                    controlling_faction: _sel_t_hk.controlling_faction,
                    defense_rating: _sel_t_hk.defense_rating,
                    garrison_unit: _sel_t_hk.garrison_unit,
                    is_invasion: (_sel_t_hk.controlling_faction != "pmc"),
                    mission_objective: scr_territory_get_mission_type(_sel_t_hk),
                    recon_active: (variable_struct_exists(_sel_t_hk, "recon_active") && _sel_t_hk.recon_active),
                    sabotaged_active: (variable_struct_exists(_sel_t_hk, "sabotaged_active") && _sel_t_hk.sabotaged_active),
                    origin_base_id: scr_territory_get_adjacent_pmc_base(_sel_t_hk.id)
                };
            }
            scr_audio_play_ui("confirm");
            room_goto(rm_combat);
        } else if (is_undefined(_sel_t_hk)) {
            scr_audio_play_ui("cancel");
            show_toast("SELECT A VALID WAR MAP SECTOR BEFORE LAUNCHING SORTIE!", c_orange);
        } else {
            scr_audio_play_ui("cancel");
            show_toast("OUT OF RANGE: Fly USN-X Hephaestus within 2 hops of " + _sel_t_hk.name + " first!", c_orange);
        }
    }

    // Goal G: K Hotkey to launch Apex Crisis Boss Sortie
    if (keyboard_check_pressed(ord("K"))) {
        launch_crisis_boss_sortie();
    }
}

// 50-Year AI Lineage Intro Modal Keyboard Proceed (Enter)
if (!title_screen_active && !show_settings_modal && variable_instance_exists(id, "forge_lineage_intro_modal") && forge_lineage_intro_modal) {
    if (keyboard_check_pressed(vk_enter)) {
        forge_lineage_intro_modal = false;
        forge_lineage_intro_seen = true;
        legacy_xtier_hint_seen = true;
        crucible_preload_starter_xtier();
        scr_audio_play_ui("confirm");
    }
}

// 5. Minigame 0: Real-Time Slider Alignment Computation
if (active_tab == 0 && rd_subtab == 1 && active_minigame == 0) {
    reactor_alignment_pct = clamp(100.0 - (abs(slider_freq - wave_target_freq) * 32.0 + abs(slider_amp - wave_target_amp) * 1.1 + abs(slider_phase - wave_target_phase) * 0.32), 0.0, 100.0);
}

// 6. Blueprint Archive Mouse Wheel Scrolling
if (active_tab == 0 && rd_subtab == 2) {
    if (mouse_wheel_up()) bp_archive_scroll = max(0, bp_archive_scroll - 1);
    if (mouse_wheel_down()) bp_archive_scroll += 1;
}

// 7. Metallurgy Codex, Periodic Table & Mining Nodes Mouse Wheel Scrolling
if (active_tab == 0 && rd_subtab == 0) {
    if (crucible_subview == 1) {
        if (mouse_wheel_up()) codex_scroll_offset = max(0, codex_scroll_offset - 1);
        if (mouse_wheel_down()) codex_scroll_offset += 1;
    } else if (crucible_subview == 2) {
        if (mouse_wheel_up()) pt_scroll_offset = max(0, pt_scroll_offset - 1);
        if (mouse_wheel_down()) pt_scroll_offset += 1;
    }
} else if (active_tab == 3 && war_subtab == 0) {
    if (war_map_mode == 1) {
        if (mouse_wheel_up()) mining_scroll_offset = max(0, mining_scroll_offset - 1);
        if (mouse_wheel_down()) mining_scroll_offset += 1;
        var _ms_max = 0;
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_mining_nodes_by_sphere")) {
            var _ms_list = obj_GameManager.get_mining_nodes_by_sphere(mining_sphere_filter);
            _ms_max = max(0, array_length(_ms_list) - 4);
        }
        mining_scroll_offset = clamp(mining_scroll_offset, 0, _ms_max);
    } else {
        if (mouse_wheel_up()) mining_scroll_offset = max(0, mining_scroll_offset - 1);
        if (mouse_wheel_down()) mining_scroll_offset += 1;
    }
} else if (active_tab == 3 && war_subtab == 2) {
    if (mouse_wheel_up()) diplo_cables_scroll_offset = max(0, diplo_cables_scroll_offset - 1);
    if (mouse_wheel_down()) diplo_cables_scroll_offset += 1;
} else if (active_tab == 2 && contracts_subtab == 2) {
    if (mouse_wheel_up()) trade_scroll_offset = max(0, trade_scroll_offset - 1);
    if (mouse_wheel_down()) trade_scroll_offset += 1;
} else if (!_hq_modal_blocked && active_tab == 4 && flagship_subtab == 2 && espionage_brig_view_mode && rival_dossier_mode) {
    if (mouse_wheel_up() && rival_dossier_page > 0) {
        rival_dossier_page = 0;
        scr_audio_play_ui("tab");
    }
    if (mouse_wheel_down() && rival_dossier_page < 1) {
        rival_dossier_page = 1;
        scr_audio_play_ui("tab");
    }
}
// 8. Update Active Hyperlane Transits (Shin Gihren's Greed Strike Wings)
for (var ti = array_length(active_transits) - 1; ti >= 0; ti--) {
    var _tr = active_transits[ti];
    _tr.progress += _tr.speed;

    // Thruster wake particles
    if (random(1.0) < 0.35) {
        var _px = lerp(_tr.origin_x, _tr.target_x, _tr.progress);
        var _py = lerp(_tr.origin_y, _tr.target_y, _tr.progress);
        array_push(spark_particles, {
            x: _px + random_range(-4, 4),
            y: _py + random_range(-4, 4),
            vx: random_range(-0.5, 0.5),
            vy: random_range(-0.5, 0.5),
            life: 0.5,
            col: _tr.is_combat ? make_color_rgb(255, 90, 80) : make_color_rgb(0, 220, 255)
        });
    }

    if (_tr.progress >= 1.0) {
        scr_territory_resolve_transit_arrival(_tr);
        array_delete(active_transits, ti, 1);
    }
}

// 9. Order Dispatch / Combat Modals Keyboard Dismiss
if (!_esc_handled && keyboard_check_pressed(vk_escape)) {
    if (combat_modal_active) {
        combat_modal_active = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (order_modal_active) {
        order_modal_active = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    } else if (order_dispatch_mode) {
        order_dispatch_mode = false;
        scr_audio_play_ui("cancel");
        _esc_handled = true;
    }
}

// Stronghold View Zoom-Out via ESC
if (!_esc_handled && keyboard_check_pressed(vk_escape)) {
    if (earth_view_mode == "STRONGHOLD") {
        earth_view_mode = "GLOBAL";
        scr_audio_play_ui("cancel");
        scr_audio_play_location_bgm("hq");
    }
}

// =========================================================================
// 10. Shin Gihren's Greed Hex Tactical Turn / Keyboard Shortcuts
// =========================================================================
if (earth_view_mode == "STRONGHOLD") {
    // Press Space or E to Advance Cycle / End Turn
    if (keyboard_check_pressed(vk_space) || keyboard_check_pressed(ord("E"))) {
        if (!is_undefined(stronghold_terrain_grid) && array_length(stronghold_hex_units) > 0) {
            scr_audio_play_phase_horn();
            var _new_log = scr_stronghold_advance_turn(active_stronghold_id, stronghold_hex_units, stronghold_terrain_grid, hex_tactical_turn);
            for (var li = 0; li < array_length(_new_log); li++) {
                array_push(stronghold_combat_log, _new_log[li]);
            }
            while (array_length(stronghold_combat_log) > 10) {
                array_delete(stronghold_combat_log, 0, 1);
            }
            hex_tactical_turn++;
            selected_hex_unit_id = "";
            reachable_hexes = {};
            scr_hex_update_fog_of_war(stronghold_fog_grid, stronghold_hex_units, stronghold_terrain_grid);
        }
    }
    
    // Press G to toggle Hex Grid mesh
    if (keyboard_check_pressed(ord("G"))) {
        hex_grid_enabled = !hex_grid_enabled;
        scr_audio_play_ui("click");
    }

    // Press F to toggle Prometheus Flux Fog of War
    if (keyboard_check_pressed(ord("F"))) {
        fog_of_war_enabled = !fog_of_war_enabled;
        scr_audio_play_ui("click");
    }
}
