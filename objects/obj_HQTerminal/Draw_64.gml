/// @description obj_HQTerminal Draw GUI Event - UNIFIED COMMAND DECK & SHIN GIHREN'S GREED WAR MAP
// High-clarity, retro-tactical Galactic Theater Map & Multi-Deck PMC Management Sim

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();
var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);
var _raw_click = mouse_check_button_pressed(mb_left);
var _raw_down = mouse_check_button(mb_left);

draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_alpha(1.0);

var _siege_modal_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && (obj_GameManager.flagship[$ "under_siege"] ?? false) && !(variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over));
var _game_over_open = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over);
var _modal_blocking = (title_screen_active || intro_active || show_commander_modal || show_settings_modal || save_modal_mode != "" || scr_vn_is_active() || _siege_modal_open || _game_over_open || showing_victory_modal || showing_retire_modal || (variable_instance_exists(id, "trial_showcase") && trial_showcase.active) || (variable_instance_exists(id, "alloy_spec_modal") && is_struct(alloy_spec_modal)) || (variable_instance_exists(id, "salvager_intro_active") && salvager_intro_active) || (variable_instance_exists(id, "patron_summons_modal") && patron_summons_modal) || (variable_instance_exists(id, "war_ledger_open") && war_ledger_open) || (variable_instance_exists(id, "audience_faction_id") && audience_faction_id != "") || (variable_instance_exists(id, "field_guide_open") && field_guide_open) || (variable_instance_exists(id, "stronghold_defeat_modal_open") && stronghold_defeat_modal_open) || (variable_instance_exists(id, "debrief_modal_open") && debrief_modal_open) || (variable_instance_exists(id, "auction_drawer_open") && auction_drawer_open) || (variable_instance_exists(id, "subcontract_modal_bp_id") && subcontract_modal_bp_id >= 0) || (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_foundry_audit") && is_struct(obj_GameManager.pending_foundry_audit)) || (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "pending_sol_peace_conference") && obj_FactionManager.pending_sol_peace_conference) || (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_crisis_modal") && obj_GameManager.pending_crisis_modal && variable_instance_exists(obj_GameManager, "active_faction_crisis") && is_struct(obj_GameManager.active_faction_crisis)) || (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_raid") && !is_undefined(obj_GameManager.pending_raid)));
var _click = _modal_blocking ? false : _raw_click;
var _down = _modal_blocking ? false : _raw_down;

var _sx = random_range(-crucible_shake, crucible_shake);

// Check Return from rm_combat Tactical Sortie (defer consumption if a higher-priority modal is open, except Game Over)
var _defer_lbr_consume = (!_game_over_open && (title_screen_active || show_settings_modal || save_modal_mode != "" || scr_vn_is_active() || _siege_modal_open || showing_victory_modal || showing_retire_modal));
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "last_battle_report") && !is_undefined(obj_GameManager.last_battle_report) && !_defer_lbr_consume) {
    var _lbr = obj_GameManager.last_battle_report;
    if (_game_over_open) {
        debrief_report = undefined;
        debrief_modal_open = false;
    } else {
        debrief_report = _lbr;
        debrief_modal_open = true;
    }
    if (_lbr.is_win) {
        show_toast("* TACTICAL VICTORY! " + string_upper(_lbr.sector_name) + " CONQUERED VIA MANUAL SORTIE! *", make_color_rgb(255, 215, 60));
        scr_audio_play_ui("confirm");
        if (variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 3) {
            obj_GameManager.has_completed_prologue = true;
            obj_GameManager.advance_tutorial_step();
            debrief_modal_open = false;
            patron_summons_modal = true;
            show_toast("* SYNDICATE RAIDERS FLED IN PANIC! ALL 3 SUPERPOWERS ARE HAILING THE HEPHAESTUS! *", make_color_rgb(255, 215, 70));
        } else if (variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 4) {
            obj_GameManager.advance_tutorial_step();
            show_toast("* OPERATION GROUNDWORK COMPLETE! COMMISSION CONFIRMED *", make_color_rgb(60, 240, 140));
        }
        // Sync win directly to Stronghold grid if sortie originated here
        if (variable_struct_exists(_lbr, "sector_id") && _lbr.sector_id == active_stronghold_id && earth_view_mode == "STRONGHOLD") {
            if (!is_undefined(stronghold_terrain_grid)) {
                for (var vc = 0; vc < 16; vc++) {
                    for (var vr = 0; vr < 10; vr++) {
                        if (stronghold_terrain_grid[vc][vr].terrain_type == "BASE_FACILITY" && (stronghold_terrain_grid[vc][vr].is_core || stronghold_terrain_grid[vc][vr].sub_type == "CORE_BUNKER")) {
                            stronghold_terrain_grid[vc][vr].is_captured = true;
                            stronghold_terrain_grid[vc][vr].controlling_faction = "pmc";
                        }
                    }
                }
            }
            for (var vu = 0; vu < array_length(stronghold_hex_units); vu++) {
                if (stronghold_hex_units[vu].faction != "pmc") {
                    stronghold_hex_units[vu].hp = 0;
                }
            }
        }
    } else {
        show_toast("SORTIE WITHDRAWAL: Forces withdrew from " + string_upper(_lbr.sector_name) + ".", make_color_rgb(255, 90, 80));
        scr_audio_play_ui("cancel");
    }
    obj_GameManager.last_battle_report = undefined;
}

var _sy = random_range(-crucible_shake, crucible_shake);

if (!title_screen_active) {
// =========================================================================
// 1. BACKDROP & COORDINATE GRID
// =========================================================================
draw_set_color(make_color_rgb(8, 12, 18));
draw_rectangle(0, 0, _gw, _gh, false);

if (active_tab != 3) {
    var _loc_bg = (active_tab == 0 || active_tab == 1 || active_tab == 5) ? spr_loc_hangar_bay : spr_loc_war_room;
    if (sprite_exists(_loc_bg)) {
        draw_sprite_ext(_loc_bg, 0, 0, 0, _gw / 1024.0, _gh / 576.0, 0, c_white, 0.24);
    }
}

// Tactical Coordinate Grid
draw_set_color(make_color_rgb(16, 24, 36));
for (var gx = 0; gx < _gw; gx += 48) draw_line(gx, 0, gx, _gh);
for (var gy = 0; gy < _gh; gy += 48) draw_line(0, gy, _gw, gy);

// =========================================================================
// 2. PERSISTENT TOP COMMAND BAR & HQ DECK SWITCHER (y: 6 to 54)
// =========================================================================
var _top_y = 6;
var _top_h = 48;
draw_set_color(make_color_rgb(12, 18, 28));
draw_rectangle(16 + _sx, _top_y + _sy, _gw - 16 + _sx, _top_y + _top_h + _sy, false);
draw_set_color(make_color_rgb(35, 60, 95));
draw_rectangle(16 + _sx, _top_y + _sy, _gw - 16 + _sx, _top_y + _top_h + _sy, true);

// Left Accent Line
draw_set_color(make_color_rgb(0, 220, 255));
draw_rectangle(16 + _sx, _top_y + _sy, 20 + _sx, _top_y + _top_h + _sy, false);

// Economic & Cycle Ticker
var _gm = instance_exists(obj_GameManager) ? obj_GameManager : undefined;

// PMC Title (click to open Commander Dossier)
var _pmc_hdr_hov = (_mx >= 18 && _mx <= 176 && _my >= _top_y && _my <= _top_y + _top_h);
if (_pmc_hdr_hov && _click) {
    show_commander_modal = true;
    intro_page = 1;
    scr_audio_play_ui("click");
}
draw_set_color(_pmc_hdr_hov ? c_white : make_color_rgb(0, 240, 255));
draw_text_transformed(26 + _sx, _top_y + 8 + _sy, "IRON RIDGE PMC", 0.90, 0.90, 0);
draw_set_color(make_color_rgb(140, 175, 215));
draw_text_transformed(26 + _sx, _top_y + 26 + _sy, "COMMAND DECK // HQ", 0.75, 0.75, 0);
if (!is_undefined(_gm) && variable_instance_exists(_gm, "get_pmc_karma_alignment")) {
    draw_set_color(make_color_rgb(255, 215, 80));
    draw_text_transformed(26 + _sx, _top_y + 37 + _sy, "[" + _gm.get_pmc_karma_alignment() + "]", 0.58, 0.58, 0);
}
var _funds_val = !is_undefined(_gm) ? _gm.funds : 100000;
var _turn_val = !is_undefined(_gm) ? _gm.current_turn : 1;
var _year_val = !is_undefined(_gm) ? _gm.current_cycle_year : 214;
var _day_val = !is_undefined(_gm) ? _gm.current_cycle_day : 1;

// Format Funds String with commas
var _f_str = string(_funds_val);
var _f_len = string_length(_f_str);
var _funds_formatted = "";
for (var _fi = 1; _fi <= _f_len; _fi++) {
    _funds_formatted += string_char_at(_f_str, _fi);
    if ((_f_len - _fi) % 3 == 0 && _fi != _f_len) _funds_formatted += ",";
}
_funds_formatted += " Cr";

// Funds & Tritium Fuel Readout (Goal A Logistics -- Compacted to prevent Top Bar overlap)
draw_set_color(make_color_rgb(14, 28, 20));
draw_rectangle(164 + _sx, _top_y + 6 + _sy, 294 + _sx, _top_y + _top_h - 6 + _sy, false);
draw_set_color(make_color_rgb(30, 90, 50));
draw_rectangle(164 + _sx, _top_y + 6 + _sy, 294 + _sx, _top_y + _top_h - 6 + _sy, true);
draw_set_color(make_color_rgb(80, 240, 140));
draw_text_transformed(170 + _sx, _top_y + 9 + _sy, _funds_formatted, 0.80, 0.80, 0);
var _trit_amt = max(0, (!is_undefined(_gm) && variable_struct_exists(_gm.inventory.raw_materials, "mat_tritium")) ? _gm.inventory.raw_materials.mat_tritium : 0);
if (!is_undefined(_gm) && variable_struct_exists(_gm.inventory.raw_materials, "mat_tritium") && _gm.inventory.raw_materials.mat_tritium < 0) _gm.inventory.raw_materials.mat_tritium = 0;
draw_set_color(make_color_rgb(130, 210, 255));
var _roy_tot = (!is_undefined(_gm) && variable_instance_exists(_gm, "alloy_patent_royalties")) ? _gm.alloy_patent_royalties : 0;
if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "mass_production_contracts")) {
    var _rfks = ["faction_a", "faction_b", "faction_c", "faction_d"];
    for (var _rfi = 0; _rfi < 4; _rfi++) {
        if (variable_struct_exists(obj_FactionManager.mass_production_contracts, _rfks[_rfi])) {
            var _rmp = variable_struct_get(obj_FactionManager.mass_production_contracts, _rfks[_rfi]);
            if (_rmp.replaced) _roy_tot += (variable_struct_get(_rmp, "royalty_per_turn") ?? 0);
        }
    }
}
draw_text_transformed(170 + _sx, _top_y + 25 + _sy, "FUEL:" + string(_trit_amt) + ((_roy_tot > 0) ? (" | +" + string(floor(_roy_tot / 1000)) + "k/T") : "x Trit"), 0.66, 0.66, 0);

// Calendar & Supply Readiness Readout (Goal A & C -- Ends cleanly at x=418)
var _is_starved = (!is_undefined(_gm) && variable_instance_exists(_gm, "supply_starvation") && _gm.supply_starvation);
draw_set_color(_is_starved ? make_color_rgb(36, 16, 20) : make_color_rgb(20, 26, 38));
draw_rectangle(298 + _sx, _top_y + 6 + _sy, 418 + _sx, _top_y + _top_h - 6 + _sy, false);
draw_set_color(_is_starved ? make_color_rgb(220, 60, 60) : make_color_rgb(45, 70, 105));
draw_rectangle(298 + _sx, _top_y + 6 + _sy, 418 + _sx, _top_y + _top_h - 6 + _sy, true);
draw_set_color(make_color_rgb(255, 215, 80));
draw_text_transformed(304 + _sx, _top_y + 9 + _sy, "Y" + string(_year_val) + " D" + string(_day_val) + " [T" + string(_turn_val) + "]", 0.78, 0.78, 0);

if (_is_starved) {
    draw_set_color(make_color_rgb(255, 70, 70));
    draw_text_transformed(304 + _sx, _top_y + 25 + _sy, "! SUPPLY LOW", 0.68, 0.68, 0);
} else {
    var _fs_orb = (!is_undefined(_gm) && variable_struct_exists(_gm.flagship, "current_sphere")) ? _gm.flagship.current_sphere : "Earth";
    draw_set_color(make_color_rgb(80, 240, 160));
    draw_text_transformed(304 + _sx, _top_y + 25 + _sy, "OK | " + string_copy(_fs_orb, 1, 8), 0.68, 0.68, 0);
}

// --- HQ DECK NAVIGATION SWITCHER TABS (Zero-Overlap Geometry: x=426..930) ---
var _core_decks = [
    { id: 3, name: "[1] WAR MAP" },
    { id: 1, name: "[2] HANGAR" },
    { id: 0, name: "[3] R&D FORGE" }
];
var _adv_decks = [
    { id: 2, name: "[4] CONTRACTS" },
    { id: 4, name: "[5] FLAGSHIP" },
    { id: 5, name: "[6] PILOTS" }
];
var _decks = show_advanced_ops
    ? [_core_decks[0], _core_decks[1], _core_decks[2], _adv_decks[0], _adv_decks[1], _adv_decks[2]]
    : _core_decks;
var _d_x0 = 426;
var _d_w = show_advanced_ops ? 74 : 108;
var _d_gap = 3;
var _d_h = 36;
var _d_y = _top_y + 6;

for (var di = 0; di < array_length(_decks); di++) {
    var _deck = _decks[di];
    var _bx = _d_x0 + di * (_d_w + _d_gap);
    var _is_cur = (active_tab == _deck.id);
    var _dhov = (!weld_active && _mx >= _bx && _mx <= _bx + _d_w && _my >= _d_y && _my <= _d_y + _d_h);
    
    if (_dhov && _click) {
        if (active_tab != _deck.id) {
            active_tab = _deck.id;
            scr_audio_play_ui("tab");
            if (active_tab == 0) scr_audio_play_location_bgm("prototyping");
            else scr_audio_play_location_bgm("hq");
        }
    }
    
    draw_set_color(_is_cur ? make_color_rgb(24, 60, 96) : (_dhov ? make_color_rgb(18, 38, 62) : make_color_rgb(10, 16, 26)));
    draw_rectangle(_bx + _sx, _d_y + _sy, _bx + _d_w + _sx, _d_y + _d_h + _sy, false);
    draw_set_color(_is_cur ? make_color_rgb(0, 240, 255) : (_dhov ? make_color_rgb(100, 200, 255) : make_color_rgb(35, 65, 95)));
    draw_rectangle(_bx + _sx, _d_y + _sy, _bx + _d_w + _sx, _d_y + _d_h + _sy, true);
    
    if (_is_cur) {
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_rectangle(_bx + _sx, _d_y + _sy, _bx + _d_w + _sx, _d_y + 3 + _sy, false);
    }
    
    draw_set_color(_is_cur ? c_white : (_dhov ? make_color_rgb(200, 230, 255) : make_color_rgb(150, 180, 210)));
    var _dt_sc = min(0.80, (_d_w - 8) / max(1, string_width(_deck.name)));
    draw_text_transformed(_bx + 4 + _sx, _d_y + 11 + _sy, _deck.name, _dt_sc, _dt_sc, 0);

    // Tutorial Pulse Bracket on Target Deck
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_active") && obj_GameManager.tutorial_active && !obj_GameManager.has_completed_tutorial) {
        var _is_tgt_deck = false;
        var _cur_st = obj_GameManager.tutorial_step;
        if (_cur_st == 1 && _deck.id == 0) _is_tgt_deck = true;
        else if (_cur_st == 2 && _deck.id == 1) _is_tgt_deck = true;
        else if (_cur_st == 3 && _deck.id == 3) _is_tgt_deck = true;
        if (_is_tgt_deck) {
            var _bpulse = 0.5 + 0.5 * sin(current_time * 0.007);
            var _glow_col = make_color_rgb(255, floor(160 + 80 * _bpulse), 40);
            draw_set_color(_glow_col);
            draw_rectangle(_bx - 2 + _sx, _d_y - 2 + _sy, _bx + _d_w + 2 + _sx, _d_y + _d_h + 2 + _sy, true);
            draw_rectangle(_bx - 1 + _sx, _d_y - 1 + _sy, _bx + _d_w + 1 + _sx, _d_y + _d_h + 1 + _sy, true);
        }
    }
}

// [+ MORE] / [- LESS] Toggle Button right after active deck tabs (Max right edge = 930 < 934)
var _ops_x = _d_x0 + array_length(_decks) * (_d_w + _d_gap);
var _ops_w = show_advanced_ops ? 42 : 66;
var _ops_hov = (!weld_active && _mx >= _ops_x && _mx <= _ops_x + _ops_w && _my >= _d_y && _my <= _d_y + _d_h);
if (_ops_hov && _click) {
    show_advanced_ops = !show_advanced_ops;
    scr_audio_play_ui("tab");
}
draw_set_color(_ops_hov ? make_color_rgb(35, 65, 95) : make_color_rgb(16, 28, 42));
draw_rectangle(_ops_x + _sx, _d_y + _sy, _ops_x + _ops_w + _sx, _d_y + _d_h + _sy, false);
draw_set_color(show_advanced_ops ? make_color_rgb(255, 195, 60) : make_color_rgb(90, 170, 230));
draw_rectangle(_ops_x + _sx, _d_y + _sy, _ops_x + _ops_w + _sx, _d_y + _d_h + _sy, true);
draw_set_color(c_white);
var _ops_lbl = show_advanced_ops ? "LESS" : "+MORE";
var _ops_sc = min(0.74, (_ops_w - 6) / max(1, string_width(_ops_lbl)));
draw_text_transformed(_ops_x + 4 + _sx, _d_y + 11 + _sy, _ops_lbl, _ops_sc, _ops_sc, 0);

// --- TOP RIGHT ACTION BUTTONS (934 .. 1348, zero overlap) ---
// 1. Advance Day Button
var _adv_x = 934;
var _adv_w = 96;
var _adv_hov = (!weld_active && _mx >= _adv_x && _mx <= _adv_x + _adv_w && _my >= _d_y && _my <= _d_y + _d_h);
if (_adv_hov && _click && !is_undefined(_gm)) {
    _gm.end_turn();
}
draw_set_color(_adv_hov ? make_color_rgb(20, 70, 40) : make_color_rgb(12, 38, 22));
draw_rectangle(_adv_x + _sx, _d_y + _sy, _adv_x + _adv_w + _sx, _d_y + _d_h + _sy, false);
draw_set_color(_adv_hov ? make_color_rgb(80, 255, 150) : make_color_rgb(45, 190, 100));
draw_rectangle(_adv_x + _sx, _d_y + _sy, _adv_x + _adv_w + _sx, _d_y + _d_h + _sy, true);
draw_set_color(c_white);
draw_text_transformed(_adv_x + 6 + _sx, _d_y + 11 + _sy, "NEXT DAY >", 0.74, 0.74, 0);

// 2. Quick Battle Button (Game Master Decision: Launches selected sector with full context, or jumps to War Map)
var _sort_x = 1034;
var _sort_w = 78;
var _sort_hov = (!weld_active && _mx >= _sort_x && _mx <= _sort_x + _sort_w && _my >= _d_y && _my <= _d_y + _d_h);
if (_sort_hov && _click) {
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 3) {
        obj_GameManager.tutorial_step = 4;
    }
    var _sel_t = (selected_territory_id != "") ? scr_territory_get(selected_territory_id) : undefined;
    if (active_tab == 3 && !is_undefined(_sel_t) && room_exists(rm_combat)) {
        if (instance_exists(obj_GameManager)) {
            obj_GameManager.active_combat_context = {
                sector_id: _sel_t.id,
                sector_name: _sel_t.name,
                region: _sel_t.region,
                subregion: _sel_t.subregion,
                controlling_faction: _sel_t.controlling_faction,
                defense_rating: _sel_t.defense_rating,
                garrison_unit: _sel_t.garrison_unit,
                is_invasion: (_sel_t.controlling_faction != "pmc"),
                mission_objective: scr_territory_get_mission_type(_sel_t),
                recon_active: (variable_struct_exists(_sel_t, "recon_active") && _sel_t.recon_active),
                sabotaged_active: (variable_struct_exists(_sel_t, "sabotaged_active") && _sel_t.sabotaged_active),
                origin_base_id: scr_territory_get_adjacent_pmc_base(_sel_t.id)
            };
        }
        scr_audio_play_ui("confirm");
        room_goto(rm_combat);
    } else {
        active_tab = 3;
        scr_audio_play_ui("tab");
        show_toast("SELECT A SECTOR ON WAR MAP, THEN CLICK ATTACK!", make_color_rgb(255, 215, 70));
    }
}
draw_set_color(_sort_hov ? make_color_rgb(80, 50, 10) : make_color_rgb(38, 24, 8));
draw_rectangle(_sort_x + _sx, _d_y + _sy, _sort_x + _sort_w + _sx, _d_y + _d_h + _sy, false);
draw_set_color(_sort_hov ? make_color_rgb(255, 210, 60) : make_color_rgb(210, 150, 40));
draw_rectangle(_sort_x + _sx, _d_y + _sy, _sort_x + _sort_w + _sx, _d_y + _d_h + _sy, true);
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 3) {
    var _spulse = 0.5 + 0.5 * sin(current_time * 0.008);
    draw_set_color(make_color_rgb(255, floor(170 + 80 * _spulse), 40));
    draw_rectangle(_sort_x - 2 + _sx, _d_y - 2 + _sy, _sort_x + _sort_w + 2 + _sx, _d_y + _d_h + 2 + _sy, true);
}
draw_set_color(make_color_rgb(255, 225, 120));
draw_text_transformed(_sort_x + 9 + _sx, _d_y + 11 + _sy, "BATTLE!", 0.78, 0.78, 0);

// 3. Save / Load / Audio / Options Buttons (Clean player-facing HUD; [F7] still opens Debug Hub)
var _sv_x = 1116;
var _sv_w = 54;
var _sv_hov = (!weld_active && _mx >= _sv_x && _mx <= _sv_x + _sv_w && _my >= _d_y && _my <= _d_y + _d_h);
if (_sv_hov && _click) {
    var _is_im = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "campaign_difficulty") && obj_GameManager.campaign_difficulty == "IRONMAN");
    if (_is_im) {
        scr_save_game("pmc_autosave.json", false);
    } else {
        open_save_modal("SAVE");
    }
    _raw_click = false;
    _click = false;
    scr_audio_play_ui("click");
}
draw_set_color(_sv_hov ? make_color_rgb(24, 58, 86) : make_color_rgb(14, 30, 46));
draw_rectangle(_sv_x + _sx, _d_y + _sy, _sv_x + _sv_w + _sx, _d_y + _d_h + _sy, false);
draw_set_color(_sv_hov ? make_color_rgb(100, 210, 255) : make_color_rgb(55, 120, 165));
draw_rectangle(_sv_x + _sx, _d_y + _sy, _sv_x + _sv_w + _sx, _d_y + _d_h + _sy, true);
draw_set_color(c_white);
draw_text_transformed(_sv_x + 8 + _sx, _d_y + 11 + _sy, "SAVE", 0.76, 0.76, 0);

var _ld_x = 1174;
var _ld_w = 54;
var _ld_hov = (!weld_active && _mx >= _ld_x && _mx <= _ld_x + _ld_w && _my >= _d_y && _my <= _d_y + _d_h);
if (_ld_hov && _click) {
    open_save_modal("LOAD");
    _raw_click = false;
    _click = false;
    scr_audio_play_ui("click");
}
draw_set_color(_ld_hov ? make_color_rgb(24, 58, 86) : make_color_rgb(14, 30, 46));
draw_rectangle(_ld_x + _sx, _d_y + _sy, _ld_x + _ld_w + _sx, _d_y + _d_h + _sy, false);
draw_set_color(_ld_hov ? make_color_rgb(100, 210, 255) : make_color_rgb(55, 120, 165));
draw_rectangle(_ld_x + _sx, _d_y + _sy, _ld_x + _ld_w + _sx, _d_y + _d_h + _sy, true);
draw_set_color(c_white);
draw_text_transformed(_ld_x + 8 + _sx, _d_y + 11 + _sy, "LOAD", 0.76, 0.76, 0);

var _mute_x = 1232;
var _mute_w = 56;
var _is_aud_muted = scr_audio_is_muted();
var _mute_hov = (!weld_active && _mx >= _mute_x && _mx <= _mute_x + _mute_w && _my >= _d_y && _my <= _d_y + _d_h);
if (_mute_hov && _click) {
    var _nm = scr_audio_toggle_mute();
    show_toast(_nm ? "[AUDIO MUTED]" : "[AUDIO UNMUTED]", _nm ? c_orange : c_lime);
}
draw_set_color(_mute_hov ? (_is_aud_muted ? make_color_rgb(70, 22, 22) : make_color_rgb(20, 60, 40)) : (_is_aud_muted ? make_color_rgb(40, 14, 14) : make_color_rgb(12, 32, 22)));
draw_rectangle(_mute_x + _sx, _d_y + _sy, _mute_x + _mute_w + _sx, _d_y + _d_h + _sy, false);
draw_set_color(_mute_hov ? (_is_aud_muted ? make_color_rgb(255, 100, 100) : make_color_rgb(100, 255, 160)) : (_is_aud_muted ? make_color_rgb(220, 60, 60) : make_color_rgb(50, 190, 100)));
draw_rectangle(_mute_x + _sx, _d_y + _sy, _mute_x + _mute_w + _sx, _d_y + _d_h + _sy, true);
draw_set_color(_is_aud_muted ? make_color_rgb(255, 130, 130) : make_color_rgb(130, 255, 170));
draw_text_transformed(_mute_x + 6 + _sx, _d_y + 11 + _sy, _is_aud_muted ? "MUTED" : "AUDIO", 0.76, 0.76, 0);

var _cfg_x = 1292;
var _cfg_w = 46;
var _cfg_hov = (!weld_active && _mx >= _cfg_x && _mx <= _cfg_x + _cfg_w && _my >= _d_y && _my <= _d_y + _d_h);
if (_cfg_hov && _click) {
    show_settings_modal = !show_settings_modal;
    scr_audio_play_ui("click");
}
draw_set_color(_cfg_hov ? make_color_rgb(20, 48, 70) : make_color_rgb(12, 22, 34));
draw_rectangle(_cfg_x + _sx, _d_y + _sy, _cfg_x + _cfg_w + _sx, _d_y + _d_h + _sy, false);
draw_set_color(_cfg_hov ? make_color_rgb(100, 220, 255) : make_color_rgb(55, 130, 190));
draw_rectangle(_cfg_x + _sx, _d_y + _sy, _cfg_x + _cfg_w + _sx, _d_y + _d_h + _sy, true);
draw_set_color(make_color_rgb(120, 220, 255));
draw_text_transformed(_cfg_x + 4 + _sx, _d_y + 11 + _sy, "MENU", 0.74, 0.74, 0);

// Pass I: [?] Tactical & Foundry Field Guide Button
var _hlp_x = 1341;
var _hlp_w = 21;
var _hlp_hov = (!weld_active && _mx >= _hlp_x && _mx <= _hlp_x + _hlp_w && _my >= _d_y && _my <= _d_y + _d_h);
if (_hlp_hov && _click) {
    field_guide_open = !field_guide_open;
    scr_audio_play_ui("click");
}
draw_set_color(field_guide_open ? make_color_rgb(45, 70, 25) : (_hlp_hov ? make_color_rgb(25, 50, 75) : make_color_rgb(12, 22, 34)));
draw_rectangle(_hlp_x + _sx, _d_y + _sy, _hlp_x + _hlp_w + _sx, _d_y + _d_h + _sy, false);
draw_set_color(field_guide_open ? make_color_rgb(255, 220, 70) : make_color_rgb(100, 220, 255));
draw_rectangle(_hlp_x + _sx, _d_y + _sy, _hlp_x + _hlp_w + _sx, _d_y + _d_h + _sy, true);
draw_set_color(make_color_rgb(255, 225, 90));
draw_text_transformed(_hlp_x + 6 + _sx, _d_y + 10 + _sy, "?", 0.84, 0.84, 0);


if (active_tab == 3) {
// 3. CELESTIAL THEATER NAVIGATION TABS (y: 60 to 92)
// Option 1 is Space & Colonies (Player start!), Option 2 is Earth, Option 3 is Mars
// =========================================================================
var _theaters = [
    "[1. EARTH SPHERE // 10 CITADELS]",
    "[2. SPACE & COLONIES // 15 SECTORS]",
    "[3. MARS & ASTEROIDS // 8 REDOUBTS]"
];
var _th_x = 16;
var _th_y = 60;
var _th_w = 300;
var _th_h = 32;

for (var th = 0; th < 3; th++) {
    var _bx = _th_x + th * (_th_w + 10);
    var _is_act = (territory_sphere_tab == th);
    var _th_hov = (_mx >= _bx && _mx <= _bx + _th_w && _my >= _th_y && _my <= _th_y + _th_h);

    if (_th_hov && _click) {
        territory_sphere_tab = th;
        scr_audio_play_ui("tab");
        if (th == 0) selected_territory_id = "earth_granite_redoubt";
        else if (th == 1) selected_territory_id = "space_kepler_haven";
        else if (th == 2) selected_territory_id = "mars_olympus_caldera";
    }

    draw_set_color(_is_act ? make_color_rgb(28, 62, 98) : (_th_hov ? make_color_rgb(18, 38, 62) : make_color_rgb(12, 18, 28)));
    draw_rectangle(_bx + _sx, _th_y + _sy, _bx + _th_w + _sx, _th_y + _th_h + _sy, false);
    draw_set_color(_is_act ? make_color_rgb(0, 240, 255) : (_th_hov ? make_color_rgb(100, 200, 255) : make_color_rgb(40, 70, 105)));
    draw_rectangle(_bx + _sx, _th_y + _sy, _bx + _th_w + _sx, _th_y + _th_h + _sy, true);

    if (_is_act) {
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_rectangle(_bx + _sx, _th_y + _th_h - 3 + _sy, _bx + _th_w + _sx, _th_y + _th_h + _sy, false);
    }

    draw_set_color(_is_act ? c_white : make_color_rgb(160, 190, 220));
    var _th_sc = min(0.92, (_th_w - 20) / max(1, string_width(_theaters[th])));
    draw_text_transformed(_bx + 10 + _sx, _th_y + 9 + _sy, _theaters[th], _th_sc, _th_sc, 0);
}

// Current Region Key: 0 = EARTH, 1 = SPACE, 2 = MARS
var _region_str = (territory_sphere_tab == 0) ? "EARTH" : ((territory_sphere_tab == 1) ? "SPACE" : "MARS");

// Mobile Foundry Ship Orbital Transfer Jump / Status Pill (x: 948..1350, y: 60..92)
if (instance_exists(obj_GameManager)) {
    obj_GameManager.ensure_flagship_nav_fields();
    var _fs_hdr = obj_GameManager.flagship;
    var _fs_dock_t = scr_territory_get(_fs_hdr.current_sector_id);
    var _fs_in_view = (!is_undefined(_fs_dock_t) && _fs_dock_t.region == _region_str);
    var _oj_x = 946; var _oj_w = _gw - _oj_x - 16;
    if (!_fs_in_view) {
        var _oj_hov = point_in_rectangle(_mx, _my, _oj_x, _th_y, _oj_x + _oj_w, _th_y + _th_h);
        var _can_oj = (!_fs_hdr.moved_this_turn && obj_GameManager.get_raw_material("mat_tritium") >= 2);
        if (_oj_hov && _click) {
            var _jres = obj_GameManager.jump_hephaestus_sphere(_region_str);
            show_toast(_jres.msg, _jres.ok ? c_lime : c_orange);
            if (!_jres.ok) scr_audio_play_ui("cancel");
            else selected_territory_id = obj_GameManager.flagship.current_sector_id;
        }
        var _oj_lbl = _fs_hdr.moved_this_turn ? "HEPHAESTUS MOVED (NEXT DAY TO JUMP)" : ">> ORBITAL JUMP HEPHAESTUS HERE (-2 FUEL) <<";
        scr_draw_snes_button(_oj_x, _th_y, _oj_w, _th_h, _oj_lbl, _oj_hov, false, _can_oj ? make_color_rgb(0, 235, 255) : make_color_rgb(130, 145, 165));
    } else {
        var _hdr_siege = (_fs_hdr[$ "under_siege"] ?? false);
        var _hdr_pulse = 0.55 + 0.45 * sin(current_time * 0.012);
        var _hdr_crim = make_color_rgb(255, floor(45 + 35 * _hdr_pulse), floor(45 + 35 * _hdr_pulse));
        draw_set_color(_hdr_siege ? make_color_rgb(48, 12, 16) : make_color_rgb(12, 22, 34));
        draw_rectangle(_oj_x, _th_y, _oj_x + _oj_w, _th_y + _th_h, false);
        draw_set_color(_hdr_siege ? _hdr_crim : (_fs_hdr.boarding_alert ? make_color_rgb(255, 70, 70) : make_color_rgb(255, 215, 60)));
        draw_rectangle(_oj_x, _th_y, _oj_x + _oj_w, _th_y + _th_h, true);
        var _mv_str = _fs_hdr.moved_this_turn ? "MOVED" : ("READY (" + string(obj_GameManager.get_hephaestus_max_hops()) + " HOPS)");
        var _th_pct_s = " | THREAT:" + string(_fs_hdr.interception_threat) + "%";
        draw_set_color(_hdr_siege ? _hdr_crim : (_fs_hdr.boarding_alert ? make_color_rgb(255, 95, 95) : make_color_rgb(255, 225, 100)));
        var _hdr_fs_lbl = _hdr_siege ? "HEPHAESTUS: ! UNDER SIEGE !" : ("HEPHAESTUS: " + _mv_str + _th_pct_s);
        draw_text_transformed(_oj_x + 10, _th_y + 9, _hdr_fs_lbl, 0.72, 0.72, 0);
    }
}

// =========================================================================
// 4. MAIN INTERACTIVE TACTICAL RADAR CANVAS (x: 16 to 970, y: 98 to 694)
// =========================================================================

var _rad_x = 16;
var _rad_y = 98;
var _rad_w = 954;
var _rad_h = 524;

// --- ORDER DISPATCH STATUS RIBBON ---
if (order_dispatch_mode) {
    var _ob_y = _th_y + _th_h + 4;
    draw_set_color(make_color_rgb(160, 120, 10));
    draw_rectangle(_rad_x, _ob_y, _rad_x + _rad_w, _ob_y + 24, false);
    draw_set_color(make_color_rgb(255, 220, 60));
    draw_rectangle(_rad_x, _ob_y, _rad_x + _rad_w, _ob_y + 24, true);
    draw_set_color(c_white);
    var _od_msg = ">> TACTICAL DISPATCH MODE ACTIVE: SELECT AN ADJACENT CONNECTED NODE ALONG HYPERLANE TO ISSUE SQUADRON DIRECTIVE   [ESC TO CANCEL]";
    var _od_sc = min(0.84, (_rad_w - 24) / max(1, string_width(_od_msg)));
    draw_text_transformed(_rad_x + 12, _ob_y + 5, _od_msg, _od_sc, _od_sc, 0);
}

var _panel_title = _region_str + " THEATER TACTICAL RADAR";
if (_region_str == "EARTH" && earth_view_mode == "GLOBAL") {
    _panel_title = "EARTH SPHERE // GLOBAL STRATEGIC WORLD MAP";
} else if (earth_view_mode == "GLOBAL") {
    _panel_title = _region_str + " THEATER // GLOBAL STRATEGIC OVERVIEW";
} else {
    var _active_sh = scr_stronghold_get_layout(active_stronghold_id);
    _panel_title = "STRATEGIC STRONGHOLD // " + string_upper(_active_sh.stronghold_name);
}
scr_draw_snes_panel(_rad_x, _rad_y, _rad_w, _rad_h, _panel_title, make_color_rgb(60, 180, 240), true);

// Compact [WAR LEDGER] Button in War Map Canvas Header (Left of TAC-COM // OK so zero overlap!)
if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "war_demographics")) {
    var _wl_w = 220;
    var _wl_x = _rad_x + _rad_w - _wl_w - 138;
    var _wl_y = _rad_y + 9;
    var _wl_hov = point_in_rectangle(_mx, _my, _wl_x, _wl_y, _wl_x + _wl_w, _wl_y + 22);
    if (_wl_hov && _click) {
        war_ledger_open = !war_ledger_open;
        if (war_ledger_open) war_ledger_view = "LEDGER";
        scr_audio_play_ui("tab");
    }
    var _cas_s = obj_FactionManager.format_pop_m(obj_FactionManager.global_casualties_m);
    scr_draw_snes_button(_wl_x, _wl_y, _wl_w, 22, "[WAR LEDGER | CAS: " + _cas_s + "]", _wl_hov, war_ledger_open, make_color_rgb(255, 195, 70));
}

var _fm = instance_exists(obj_FactionManager) ? obj_FactionManager : undefined;
var _mars_locked = (_region_str == "MARS" && (!is_undefined(_fm) && !_fm.mars_unlocked));

if (_mars_locked) {
    // Red Crypt Blackout
    draw_set_color(make_color_rgb(24, 10, 14));
    draw_rectangle(_rad_x + 12, _rad_y + 26, _rad_x + _rad_w - 12, _rad_y + _rad_h - 12, false);
    draw_set_color(make_color_rgb(180, 40, 50));
    draw_rectangle(_rad_x + 12, _rad_y + 26, _rad_x + _rad_w - 12, _rad_y + _rad_h - 12, true);

    draw_set_color(make_color_rgb(255, 60, 60));
    var _mb_hdr = "! THARSIS SENSOR BLACKOUT // PROTOCOL OMEGA ACTIVE !";
    draw_text_transformed(_rad_x + 40, _rad_y + 60, _mb_hdr, min(1.0, (_rad_w - 80) / max(1, string_width(_mb_hdr))), 1.0, 0);
    draw_set_color(c_white);
    var _mb_l1 = "The Martian theater is currently offline. Long-range telemetry indicates";
    var _mb_l2 = "the Tharsis Revolutionary Front is gathering military forces in underground calderas.";
    var _mb_l3 = "Reconnaissance satellite links will initialize upon Year 215 or manual override.";
    draw_text_transformed(_rad_x + 40, _rad_y + 90, _mb_l1, min(1.0, (_rad_w - 80) / max(1, string_width(_mb_l1))), 1.0, 0);
    draw_text_transformed(_rad_x + 40, _rad_y + 110, _mb_l2, min(1.0, (_rad_w - 80) / max(1, string_width(_mb_l2))), 1.0, 0);
    draw_text_transformed(_rad_x + 40, _rad_y + 130, _mb_l3, min(1.0, (_rad_w - 80) / max(1, string_width(_mb_l3))), 1.0, 0);

    var _ovr_x = _rad_x + 40;
    var _ovr_y = _rad_y + 180;
    var _ovr_w = 340;
    var _ovr_h = 42;
    var _ovr_hov = (_mx >= _ovr_x && _mx <= _ovr_x + _ovr_w && _my >= _ovr_y && _my <= _ovr_y + _ovr_h);
    if (_ovr_hov && _click) {
        scr_territory_unlock_mars();
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_ovr_x, _ovr_y, _ovr_w, _ovr_h, ">> OVERRIDE SENSOR LOCK // REVEAL MARS >>", _ovr_hov, false, make_color_rgb(255, 80, 80));
} else {
    if (_region_str == "EARTH" && earth_view_mode == "STRONGHOLD") {
        // =========================================================================
        // SHIN GIHREN'S GREED 16x10 HEX TACTICAL OVERLAY & MOVEMENT ENGINE
        // Dedicated Stronghold Base Map with Terrain Costs, MP, and Turn Cycles
        // =========================================================================
        var _sh_layout = scr_stronghold_get_layout(active_stronghold_id);
        var _bg_spr = asset_get_index(_sh_layout.map_sprite_name);
        if (_bg_spr == -1 || !sprite_exists(_bg_spr)) _bg_spr = spr_map_earth_theater;

        if (sprite_exists(_bg_spr)) {
            draw_sprite_stretched_ext(_bg_spr, 0, _rad_x + 12, _rad_y + 26, _rad_w - 24, _rad_h - 38, c_white, 0.76);
        }

        // Radar Scan Coordinates Grid Lines
        draw_set_color(make_color_rgb(18, 30, 46));
        draw_set_alpha(0.5);
        for (var gx = _rad_x + 40; gx < _rad_x + _rad_w - 20; gx += 64) {
            draw_line(gx, _rad_y + 26, gx, _rad_y + _rad_h - 12);
        }
        for (var gy = _rad_y + 40; gy < _rad_y + _rad_h - 12; gy += 48) {
            draw_line(_rad_x + 12, gy, _rad_x + _rad_w - 12, gy);
        }
        draw_set_alpha(1.0);

        // Ensure Hex Grid Terrain, Units, and Fog of War Initialized for Stronghold
        if (is_undefined(stronghold_terrain_grid) || array_length(stronghold_hex_units) == 0 || is_undefined(stronghold_fog_grid)) {
            stronghold_terrain_grid = scr_hex_get_stronghold_terrain(active_stronghold_id);
            stronghold_hex_units = scr_hex_get_stronghold_units(active_stronghold_id);
            stronghold_fog_grid = scr_hex_init_fog_of_war();
            scr_hex_update_fog_of_war(stronghold_fog_grid, stronghold_hex_units, stronghold_terrain_grid);
            selected_hex_unit_id = "";
            reachable_hexes = {};
        }

        // =========================================================================
        // CITADEL LIBERATION CHECK (Grand Campaign Hegemony - Phase 5)
        // =========================================================================
        if (!stronghold_victory_modal_open && !stronghold_victory_acknowledged && !is_undefined(stronghold_terrain_grid)) {
            var _core_captured = false;
            var _opfor_alive = 0;
            
            // Check if Core Reactor / Bunker is captured by PMC
            for (var vc = 0; vc < 16; vc++) {
                for (var vr = 0; vr < 10; vr++) {
                    var _vf = stronghold_terrain_grid[vc][vr];
                    if (_vf.terrain_type == "BASE_FACILITY" && (_vf.is_core || _vf.sub_type == "CORE_BUNKER")) {
                        if (_vf.is_captured || _vf.controlling_faction == "pmc") {
                            _core_captured = true;
                        }
                    }
                }
            }
            
            // Count active OPFOR units
            for (var vu = 0; vu < array_length(stronghold_hex_units); vu++) {
                var _vunit = stronghold_hex_units[vu];
                if (_vunit.faction != "pmc" && _vunit.hp > 0) {
                    _opfor_alive++;
                }
            }
            
            if (_core_captured || (_opfor_alive == 0 && array_length(stronghold_hex_units) > 0)) {
                stronghold_victory_modal_open = true;
                scr_audio_play_bgm(bgm_victory_fanfare, 300, false);
                scr_audio_play_facility_capture();
                
                var _v_sh = scr_stronghold_get_layout(active_stronghold_id);
                var _eliminated = 0;
                for (var vu = 0; vu < array_length(stronghold_hex_units); vu++) {
                    if (stronghold_hex_units[vu].faction != "pmc" && stronghold_hex_units[vu].hp <= 0) {
                        _eliminated++;
                    }
                }
                
                var _fac_secured = 0;
                var _fac_total = 0;
                for (var vc = 0; vc < 16; vc++) {
                    for (var vr = 0; vr < 10; vr++) {
                        if (stronghold_terrain_grid[vc][vr].terrain_type == "BASE_FACILITY") {
                            _fac_total++;
                            if (stronghold_terrain_grid[vc][vr].controlling_faction == "pmc") {
                                _fac_secured++;
                            }
                        }
                    }
                }
                
                stronghold_victory_data = {
                    stronghold_id: active_stronghold_id,
                    stronghold_name: _v_sh.stronghold_name,
                    turns_elapsed: hex_tactical_turn,
                    spoils_credits: 50000,
                    spoils_alloys: 25,
                    rep_gain: 15,
                    opfor_eliminated: _eliminated,
                    facilities_secured: _fac_secured,
                    facilities_total: _fac_total
                };
            }
        }

        // =========================================================================
        // CITADEL DEFEAT & EVACUATION CHECK (Allied PMC Losses - Lead QA)
        // =========================================================================
        if (!stronghold_victory_modal_open && !stronghold_defeat_modal_open && !stronghold_defeat_acknowledged && !is_undefined(stronghold_terrain_grid) && array_length(stronghold_hex_units) > 0) {
            var _pmc_alive = 0;
            var _pmc_total = 0;
            for (var vu = 0; vu < array_length(stronghold_hex_units); vu++) {
                var _vunit = stronghold_hex_units[vu];
                if (_vunit.faction == "pmc") {
                    _pmc_total++;
                    if (_vunit.hp > 0) {
                        _pmc_alive++;
                    }
                }
            }
            
            if (_pmc_total > 0 && _pmc_alive == 0) {
                stronghold_defeat_modal_open = true;
                scr_audio_play_location_bgm("defeat");
                scr_audio_play_ui("cancel");
                
                var _v_sh = scr_stronghold_get_layout(active_stronghold_id);
                var _opfor_alive_cnt = 0;
                for (var vu = 0; vu < array_length(stronghold_hex_units); vu++) {
                    if (stronghold_hex_units[vu].faction != "pmc" && stronghold_hex_units[vu].hp > 0) {
                        _opfor_alive_cnt++;
                    }
                }
                
                stronghold_defeat_data = {
                    stronghold_id: active_stronghold_id,
                    stronghold_name: _v_sh.stronghold_name,
                    turns_elapsed: hex_tactical_turn,
                    pmc_lost: _pmc_total,
                    opfor_remaining: _opfor_alive_cnt
                };
                
                show_toast("! TACTICAL DEFEAT: ALLIED SQUADRONS ELIMINATED! !", make_color_rgb(255, 90, 80));
            }
        }

        // Top Navigation Bar
        var _ret_x = _rad_x + 18;
        var _ret_y = _rad_y + 32;
        var _ret_w = 160;
        var _ret_h = 26;
        var _ret_hov = (_mx >= _ret_x && _mx <= _ret_x + _ret_w && _my >= _ret_y && _my <= _ret_y + _ret_h);
        if (_ret_hov && _click) {
            earth_view_mode = "GLOBAL";
            scr_audio_play_ui("cancel");
            scr_audio_play_location_bgm("hq");
        }
        scr_draw_snes_button(_ret_x, _ret_y, _ret_w, _ret_h, "<< MAP [ESC]", _ret_hov, false, make_color_rgb(0, 240, 255));

        // Stronghold Title Banner
        var _sb_x = _ret_x + _ret_w + 6;
        var _sb_w = 210;
        draw_set_color(make_color_rgb(10, 16, 26));
        draw_rectangle(_sb_x, _ret_y, _sb_x + _sb_w, _ret_y + _ret_h, false);
        draw_set_color(make_color_rgb(255, 215, 60));
        draw_rectangle(_sb_x, _ret_y, _sb_x + _sb_w, _ret_y + _ret_h, true);
        draw_set_color(make_color_rgb(255, 230, 100));
        var _sb_txt = "* " + string_upper(_sh_layout.stronghold_name);
        var _sb_sc = min(0.88, (_sb_w - 14) / max(1, string_width(_sb_txt)));
        draw_text_transformed(_sb_x + 7, _ret_y + 6, _sb_txt, _sb_sc, _sb_sc, 0);

        // Hex Grid Toggle Button [G]
        var _grid_btn_x = _sb_x + _sb_w + 6;
        var _grid_btn_w = 105;
        var _gb_hov = (_mx >= _grid_btn_x && _mx <= _grid_btn_x + _grid_btn_w && _my >= _ret_y && _my <= _ret_y + _ret_h);
        if (_gb_hov && _click) {
            hex_grid_enabled = !hex_grid_enabled;
            scr_audio_play_ui("click");
        }
        var _grid_label = hex_grid_enabled ? "GRID: [ON]" : "GRID: [OFF]";
        scr_draw_snes_button(_grid_btn_x, _ret_y, _grid_btn_w, _ret_h, _grid_label, _gb_hov, hex_grid_enabled, make_color_rgb(80, 220, 180));

        // Fog of War Toggle Button [F]
        var _fog_btn_x = _grid_btn_x + _grid_btn_w + 6;
        var _fog_btn_w = 115;
        var _fb_hov = (_mx >= _fog_btn_x && _mx <= _fog_btn_x + _fog_btn_w && _my >= _ret_y && _my <= _ret_y + _ret_h);
        if (_fb_hov && _click) {
            fog_of_war_enabled = !fog_of_war_enabled;
            scr_audio_play_ui("click");
        }
        var _fog_label = fog_of_war_enabled ? "FOG: [ON]" : "FOG: [OFF]";
        scr_draw_snes_button(_fog_btn_x, _ret_y, _fog_btn_w, _ret_h, _fog_label, _fb_hov, fog_of_war_enabled, make_color_rgb(180, 80, 220));

        // Cycle & Tactical Phase Indicator Badge
        var _ph_x = _fog_btn_x + _fog_btn_w + 6;
        var _ph_w = 120;
        draw_set_color(make_color_rgb(14, 22, 34));
        draw_rectangle(_ph_x, _ret_y, _ph_x + _ph_w, _ret_y + _ret_h, false);
        draw_set_color(make_color_rgb(0, 220, 255));
        draw_rectangle(_ph_x, _ret_y, _ph_x + _ph_w, _ret_y + _ret_h, true);
        draw_set_color(c_white);
        draw_text(_ph_x + 8, _ret_y + 5, "CYCLE " + string(hex_tactical_turn) + " // ALLIES");

        // Hover Detection for Hex Grid
        var _hex_pick = scr_screen_to_hex(_mx, _my, _rad_x, _rad_y);
        hovered_hex_c = _hex_pick.col;
        hovered_hex_r = _hex_pick.row;

        // Find Selected Unit
        var _sel_unit = undefined;
        var _sel_unit_idx = -1;
        for (var ui = 0; ui < array_length(stronghold_hex_units); ui++) {
            if (stronghold_hex_units[ui].id == selected_hex_unit_id && stronghold_hex_units[ui].hp > 0) {
                _sel_unit = stronghold_hex_units[ui];
                _sel_unit_idx = ui;
                break;
            }
        }
        if (is_undefined(_sel_unit)) {
            selected_hex_unit_id = "";
            reachable_hexes = {};
        }

        // Unit at Hovered Hex (if any)
        var _hov_unit = undefined;
        if (hovered_hex_c >= 0 && hovered_hex_r >= 0) {
            for (var ui = 0; ui < array_length(stronghold_hex_units); ui++) {
                var _u = stronghold_hex_units[ui];
                if (_u.hp > 0 && _u.col == hovered_hex_c && _u.row == hovered_hex_r) {
                    _hov_unit = _u;
                    break;
                }
            }
        }

        // Visibility of Hovered Hex
        var _hov_vis = 2;
        if (fog_of_war_enabled && !is_undefined(stronghold_fog_grid) && hovered_hex_c >= 0 && hovered_hex_r >= 0) {
            _hov_vis = stronghold_fog_grid[hovered_hex_c][hovered_hex_r];
        }

        // --- MOUSE CLICK INTERACTIONS ---
        if (_click && hovered_hex_c >= 0 && hovered_hex_r >= 0 && !stronghold_victory_modal_open && !stronghold_defeat_modal_open) {
            // Case 1: Clicked a friendly PMC unit -> Select or Cycle Stack & compute reachable hexes
            if (!is_undefined(_hov_unit) && _hov_unit.faction == "pmc") {
                // If this hex is already selected, cycle to next unit in the 6-unit stack!
                var _stack_units = [];
                for (var su = 0; su < array_length(stronghold_hex_units); su++) {
                    var _cu = stronghold_hex_units[su];
                    if (_cu.hp > 0 && _cu.col == hovered_hex_c && _cu.row == hovered_hex_r && _cu.faction == "pmc") {
                        array_push(_stack_units, _cu);
                    }
                }
                if (array_length(_stack_units) > 1 && !is_undefined(_sel_unit) && _sel_unit.col == hovered_hex_c && _sel_unit.row == hovered_hex_r) {
                    var _cur_idx = 0;
                    for (var si = 0; si < array_length(_stack_units); si++) {
                        if (_stack_units[si].id == selected_hex_unit_id) { _cur_idx = si; break; }
                    }
                    var _next_u = _stack_units[(_cur_idx + 1) % array_length(_stack_units)];
                    selected_hex_unit_id = _next_u.id;
                    _sel_unit = _next_u;
                    reachable_hexes = scr_hex_get_reachable(_next_u, stronghold_hex_units, stronghold_terrain_grid);
                    scr_audio_play_ui("tab");
                } else {
                    selected_hex_unit_id = _hov_unit.id;
                    _sel_unit = _hov_unit;
                    reachable_hexes = scr_hex_get_reachable(_hov_unit, stronghold_hex_units, stronghold_terrain_grid);
                    scr_audio_play_ui("click");
                }
            }
            // Case 2: Clicked an enemy unit while a friendly unit is selected and ready -> Skirmish attack (only if target is visible!)
            else if (!is_undefined(_hov_unit) && _hov_unit.faction != "pmc" && _hov_vis == 2 && !is_undefined(_sel_unit) && _sel_unit.status != "ENGAGED" && _sel_unit.current_mp >= 1) {
                var _dist_to_enemy = scr_hex_distance(_sel_unit.col, _sel_unit.row, hovered_hex_c, hovered_hex_r);
                if (_dist_to_enemy <= _sel_unit.range) {
                    var _terr_def = 10;
                    if (!is_undefined(stronghold_terrain_grid)) {
                        _terr_def = stronghold_terrain_grid[hovered_hex_c][hovered_hex_r].defense_bonus;
                    }
                    var _sk = scr_hex_resolve_skirmish(_sel_unit, _hov_unit, _terr_def, stronghold_hex_units);
                    _sel_unit.status = "ENGAGED";
                    _sel_unit.current_mp = 0;
                    reachable_hexes = {};
                    
                    var _sk_msg = "SQUADRON ENGAGE: " + _sel_unit.unit_label + " DEALT " + string(_sk.damage_dealt) + " DMG TO " + _hov_unit.unit_label;
                    if (_sk.defender_destroyed) _sk_msg += " [TARGET ELIMINATED!]";
                    array_push(stronghold_combat_log, _sk_msg);
                    while (array_length(stronghold_combat_log) > 10) array_delete(stronghold_combat_log, 0, 1);
                    scr_audio_play_skirmish_combat(_sel_unit, _hov_unit, _sk.defender_destroyed);
                }
            }
            // Case 3: Clicked an empty reachable hex -> Move unit and consume MP
            else if (is_undefined(_hov_unit) && !is_undefined(_sel_unit) && _sel_unit.current_mp > 0) {
                var _hkey = string(hovered_hex_c) + "_" + string(hovered_hex_r);
                if (variable_struct_exists(reachable_hexes, _hkey)) {
                    var _move_cost = variable_struct_get(reachable_hexes, _hkey);
                    _sel_unit.col = hovered_hex_c;
                    _sel_unit.row = hovered_hex_r;
                    _sel_unit.current_mp = max(0, _sel_unit.current_mp - _move_cost);
                    if (_sel_unit.current_mp <= 0) _sel_unit.status = "MOVED";
                    reachable_hexes = scr_hex_get_reachable(_sel_unit, stronghold_hex_units, stronghold_terrain_grid);
                    scr_audio_play_mech_stride(_sel_unit.unit_type);
                    
                    // Update Prometheus Flux Fog of War dynamically on movement!
                    var _spotted = scr_hex_update_fog_of_war(stronghold_fog_grid, stronghold_hex_units, stronghold_terrain_grid);
                    if (array_length(_spotted) > 0) {
                        scr_audio_play_radar_ping();
                        for (var spi = 0; spi < array_length(_spotted); spi++) {
                            array_push(stronghold_combat_log, ">> RADAR LOCK: REVEALED HOSTILE " + _spotted[spi] + "!");
                        }
                    }

                    array_push(stronghold_combat_log, _sel_unit.unit_label + " ADVANCED TO SECTOR [" + string(hovered_hex_c) + "," + string(hovered_hex_r) + "] (MP: " + string(_sel_unit.current_mp) + ")");
                    while (array_length(stronghold_combat_log) > 10) array_delete(stronghold_combat_log, 0, 1);
                } else {
                    // Clicked out of range -> deselect
                    selected_hex_unit_id = "";
                    reachable_hexes = {};
                }
            }
        }

        // Right-Click deselects
        if (mouse_check_button_pressed(mb_right) && !stronghold_victory_modal_open && !stronghold_defeat_modal_open) {
            selected_hex_unit_id = "";
            reachable_hexes = {};
        }

        // =====================================================================
        // PASS 1: DRAW 16x10 HEX GRID CELLS, TERRAIN & PROMETHEUS FLUX FOG OF WAR (GPU-BATCHED)
        // =====================================================================
        if (hex_grid_enabled) {
            var _sh_sx = _rad_x + 36;
            var _sh_sy = _rad_y + 42;
            var _sh_col_unexp = make_color_rgb(6, 10, 16);
            var _sh_bd_unexp  = make_color_rgb(20, 32, 48);
            var _sh_shroud    = make_color_rgb(8, 14, 22);
            var _sh_r_names   = (!is_undefined(_sel_unit) && _sel_unit.current_mp > 0) ? variable_struct_get_names(reachable_hexes) : [];
            var _sh_pulse_a   = 0.22 + 0.10 * sin(current_time * 0.008);

            // BATCH 1A: All 160 Terrain Fills + Fog Shrouds + Reachable Fills in ONE pr_trianglelist!
            draw_primitive_begin(pr_trianglelist);
            for (var c = 0; c < 16; c++) {
                var _hx = _sh_sx + c * 42;
                var _odd_y = ((c & 1) == 1) ? 24 : 0;
                for (var r = 0; r < 10; r++) {
                    var _hy = _sh_sy + r * 48 + _odd_y;
                    var _vis = (fog_of_war_enabled && !is_undefined(stronghold_fog_grid)) ? stronghold_fog_grid[c][r] : 2;
                    if (_vis == 0) {
                        draw_hex_batch_fill_verts(_hx, _hy, 26, _sh_col_unexp, 0.88);
                    } else {
                        var _cell = stronghold_terrain_grid[c][r];
                        var _fill_col = make_color_rgb(18, 30, 48);
                        var _fill_alpha = (_vis == 1) ? 0.18 : 0.26;
                        if (_cell.terrain_type == "WATER") {
                            _fill_col = make_color_rgb(12, 42, 85);
                            _fill_alpha = (_vis == 1) ? 0.32 : 0.48;
                        } else if (_cell.terrain_type == "FOREST") {
                            _fill_col = make_color_rgb(16, 55, 30);
                            _fill_alpha = (_vis == 1) ? 0.28 : 0.42;
                        } else if (_cell.terrain_type == "MOUNTAIN") {
                            _fill_col = make_color_rgb(52, 48, 62);
                            _fill_alpha = (_vis == 1) ? 0.35 : 0.50;
                        } else if (_cell.terrain_type == "CRATER" || _cell.terrain_type == "ROUGH") {
                            _fill_col = make_color_rgb(70, 32, 28);
                            _fill_alpha = (_vis == 1) ? 0.30 : 0.45;
                        } else if (_cell.terrain_type == "BASE_FACILITY") {
                            _fill_col = make_color_rgb(110, 85, 20);
                            _fill_alpha = 0.45;
                        }
                        draw_hex_batch_fill_verts(_hx, _hy, 26, _fill_col, _fill_alpha);
                        if (_vis == 1) {
                            draw_hex_batch_fill_verts(_hx, _hy, 26, _sh_shroud, 0.55);
                        }
                    }
                }
            }
            var _sh_reach_fill = make_color_rgb(0, 240, 200);
            for (var ri = 0; ri < array_length(_sh_r_names); ri++) {
                var _rkey = _sh_r_names[ri];
                var _under_pos = string_pos("_", _rkey);
                var _rc = real(string_copy(_rkey, 1, _under_pos - 1));
                var _rr = real(string_delete(_rkey, 1, _under_pos));
                draw_hex_batch_fill_verts(_sh_sx + _rc * 42, _sh_sy + _rr * 48 + (((_rc & 1) == 1) ? 24 : 0), 25, _sh_reach_fill, _sh_pulse_a);
            }
            draw_primitive_end();

            // BATCH 1B: All 160 Hex Outlines + Reachable Outlines in ONE pr_linelist!
            draw_primitive_begin(pr_linelist);
            for (var c = 0; c < 16; c++) {
                var _hx = _sh_sx + c * 42;
                var _odd_y = ((c & 1) == 1) ? 24 : 0;
                for (var r = 0; r < 10; r++) {
                    var _hy = _sh_sy + r * 48 + _odd_y;
                    var _vis = (fog_of_war_enabled && !is_undefined(stronghold_fog_grid)) ? stronghold_fog_grid[c][r] : 2;
                    if (_vis == 0) {
                        draw_hex_batch_line_verts(_hx, _hy, 26, _sh_bd_unexp, 0.35);
                    } else {
                        var _cell = stronghold_terrain_grid[c][r];
                        var _border_col = (_vis == 1) ? make_color_rgb(24, 45, 68) : make_color_rgb(32, 60, 90);
                        if (_cell.terrain_type == "WATER") _border_col = make_color_rgb(25, 80, 150);
                        else if (_cell.terrain_type == "FOREST") _border_col = make_color_rgb(35, 110, 60);
                        else if (_cell.terrain_type == "MOUNTAIN") _border_col = make_color_rgb(90, 85, 110);
                        else if (_cell.terrain_type == "CRATER" || _cell.terrain_type == "ROUGH") _border_col = make_color_rgb(140, 65, 55);
                        else if (_cell.terrain_type == "BASE_FACILITY") _border_col = make_color_rgb(255, 215, 60);
                        draw_hex_batch_line_verts(_hx, _hy, 26, _border_col, 0.35);
                    }
                }
            }
            var _sh_reach_bd = make_color_rgb(0, 255, 220);
            for (var ri = 0; ri < array_length(_sh_r_names); ri++) {
                var _rkey = _sh_r_names[ri];
                var _under_pos = string_pos("_", _rkey);
                var _rc = real(string_copy(_rkey, 1, _under_pos - 1));
                var _rr = real(string_delete(_rkey, 1, _under_pos));
                draw_hex_batch_line_verts(_sh_sx + _rc * 42, _sh_sy + _rr * 48 + (((_rc & 1) == 1) ? 24 : 0), 25, _sh_reach_bd, 0.75);
            }
            draw_primitive_end();

            // PASS 1C: Base Facility Icons & Capture Gauges (Only on visible BASE_FACILITY tiles)
            for (var c = 0; c < 16; c++) {
                var _hx = _sh_sx + c * 42;
                var _odd_y = ((c & 1) == 1) ? 24 : 0;
                for (var r = 0; r < 10; r++) {
                    var _vis = (fog_of_war_enabled && !is_undefined(stronghold_fog_grid)) ? stronghold_fog_grid[c][r] : 2;
                    if (_vis == 0) continue;
                    var _cell = stronghold_terrain_grid[c][r];
                    if (_cell.terrain_type == "BASE_FACILITY") {
                        var _hy = _sh_sy + r * 48 + _odd_y;
                        var _is_pmc = (_cell.controlling_faction == "pmc");
                        draw_set_color(_is_pmc ? make_color_rgb(255, 220, 80) : make_color_rgb(255, 80, 70));
                        draw_circle(_hx, _hy - 14, 4, false);
                        draw_set_color(_is_pmc ? make_color_rgb(255, 235, 140) : make_color_rgb(255, 160, 160));
                        draw_text(_hx - 14, _hy - 24, _is_pmc ? "PMC" : "BASE");

                        var _cprog = variable_struct_exists(_cell, "capture_progress") ? _cell.capture_progress : 0;
                        if (_cprog > 0 && _cprog < 100) {
                            var _cbar_w = 32;
                            var _cbar_h = 4;
                            var _cbar_x = _hx - _cbar_w * 0.5;
                            var _cbar_y = _hy + 18;
                            draw_set_color(make_color_rgb(10, 16, 24));
                            draw_rectangle(_cbar_x, _cbar_y, _cbar_x + _cbar_w, _cbar_y + _cbar_h, false);
                            draw_set_color(make_color_rgb(255, 215, 60));
                            draw_rectangle(_cbar_x, _cbar_y, _cbar_x + floor(_cbar_w * (_cprog / 100.0)), _cbar_y + _cbar_h, false);
                            draw_set_color(make_color_rgb(0, 240, 255));
                            draw_rectangle(_cbar_x, _cbar_y, _cbar_x + _cbar_w, _cbar_y + _cbar_h, true);
                        }
                    }
                }
            }

            // Sensor Radar Sweep Rings around Friendly PMC Units
            if (fog_of_war_enabled) {
                for (var ui = 0; ui < array_length(stronghold_hex_units); ui++) {
                    var _fu = stronghold_hex_units[ui];
                    if (_fu.faction == "pmc" && _fu.hp > 0) {
                        var _fx_s = _sh_sx + _fu.col * 42;
                        var _fy_s = _sh_sy + _fu.row * 48 + (((_fu.col & 1) == 1) ? 24 : 0);
                        var _fsr = variable_struct_exists(_fu, "sensor_range") ? _fu.sensor_range : 2;
                        var _s_rad = _fsr * 44;
                        draw_set_color(make_color_rgb(0, 240, 255));
                        draw_set_alpha(0.04 + 0.02 * sin(current_time * 0.005 + ui));
                        draw_circle(_fx_s, _fy_s, _s_rad, false);
                        draw_set_alpha(0.32);
                        draw_circle(_fx_s, _fy_s, _s_rad, true);
                        draw_set_alpha(1.0);
                    }
                }
            }

            // --- PASS 2: ROUTE TRAJECTORY LINE & MP BADGE TO HOVERED REACHABLE HEX ---
            if (!is_undefined(_sel_unit) && _sel_unit.current_mp > 0) {
                if (hovered_hex_c >= 0 && hovered_hex_r >= 0) {
                    var _chk_key = string(hovered_hex_c) + "_" + string(hovered_hex_r);
                    if (variable_struct_exists(reachable_hexes, _chk_key)) {
                        var _cost_val = variable_struct_get(reachable_hexes, _chk_key);
                        var _src_pos = scr_hex_get_screen_pos(_sel_unit.col, _sel_unit.row, _rad_x, _rad_y);
                        var _dst_pos = scr_hex_get_screen_pos(hovered_hex_c, hovered_hex_r, _rad_x, _rad_y);

                        draw_set_color(make_color_rgb(0, 240, 255));
                        draw_line_width(_src_pos.x, _src_pos.y, _dst_pos.x, _dst_pos.y, 2);
                        draw_circle(_dst_pos.x, _dst_pos.y, 5, false);

                        // MP Badge
                        var _badge_w = 46;
                        var _badge_h = 16;
                        draw_set_color(make_color_rgb(10, 16, 26));
                        draw_rectangle(_dst_pos.x - _badge_w/2, _dst_pos.y - 28, _dst_pos.x + _badge_w/2, _dst_pos.y - 28 + _badge_h, false);
                        draw_set_color(make_color_rgb(0, 240, 255));
                        draw_rectangle(_dst_pos.x - _badge_w/2, _dst_pos.y - 28, _dst_pos.x + _badge_w/2, _dst_pos.y - 28 + _badge_h, true);
                        draw_set_color(c_white);
                        draw_text(_dst_pos.x - _badge_w/2 + 4, _dst_pos.y - 27, "-" + string(_cost_val) + " MP");
                    }
                }

                // Attack Target Brackets around in-range Enemies (ONLY IF VISIBLE IN SENSORS!)
                for (var ui = 0; ui < array_length(stronghold_hex_units); ui++) {
                    var _eu = stronghold_hex_units[ui];
                    if (_eu.hp > 0 && _eu.faction != "pmc") {
                        var _eu_vis = (fog_of_war_enabled && !is_undefined(stronghold_fog_grid)) ? stronghold_fog_grid[_eu.col][_eu.row] : 2;
                        if (_eu_vis == 2) {
                            var _edist = scr_hex_distance(_sel_unit.col, _sel_unit.row, _eu.col, _eu.row);
                            if (_edist <= _sel_unit.range) {
                                var _epos = scr_hex_get_screen_pos(_eu.col, _eu.row, _rad_x, _rad_y);
                                var _t_pulse = 22 + 4 * sin(current_time * 0.012);
                                draw_set_color(make_color_rgb(255, 60, 70));
                                draw_circle(_epos.x, _epos.y, _t_pulse, true);
                                draw_text(_epos.x - 22, _epos.y - 28, "[TARGET]");
                            }
                        }
                    }
                }
            }

            // Hover Bracket on Mouse Hex
            if (hovered_hex_c >= 0 && hovered_hex_r >= 0) {
                var _hpos = scr_hex_get_screen_pos(hovered_hex_c, hovered_hex_r, _rad_x, _rad_y);
                draw_set_color(c_white);
                draw_set_alpha(0.65);
                scr_draw_hex_cell(_hpos.x, _hpos.y, 27, false);
                draw_set_alpha(1.0);
            }
        }

        // =====================================================================
        // PASS 3: DRAW TACTICAL UNITS & STACKS (Shin Gihren's Greed Battlegroups)
        // =====================================================================
        var _drawn_stacks = {};
        for (var ui = 0; ui < array_length(stronghold_hex_units); ui++) {
            var _lead_u = stronghold_hex_units[ui];
            if (_lead_u.hp <= 0) continue;

            var _skey = string(_lead_u.col) + "_" + string(_lead_u.row);
            if (variable_struct_exists(_drawn_stacks, _skey)) continue;
            _drawn_stacks[$ _skey] = true;

            // Gather all units in this stack
            var _stack_list = [];
            for (var su = 0; su < array_length(stronghold_hex_units); su++) {
                var _cand_u = stronghold_hex_units[su];
                if (_cand_u.hp > 0 && _cand_u.col == _lead_u.col && _cand_u.row == _lead_u.row) {
                    array_push(_stack_list, _cand_u);
                }
            }
            var _stack_size = array_length(_stack_list);

            var _u_vis = 2;
            if (fog_of_war_enabled && !is_undefined(stronghold_fog_grid) && _lead_u.faction != "pmc") {
                _u_vis = stronghold_fog_grid[_lead_u.col][_lead_u.row];
            }

            // Case A: Enemy is shrouded in deep Prometheus Flux Blackout (0) -> completely invisible!
            if (_u_vis == 0) continue;

            var _upos = scr_hex_get_screen_pos(_lead_u.col, _lead_u.row, _rad_x, _rad_y);
            var _is_u_sel = (selected_hex_unit_id == _lead_u.id);
            var _is_u_hov = (hovered_hex_c == _lead_u.col && hovered_hex_r == _lead_u.row);

            // Case B: Enemy in Explored Fog of War (1) -> draw as Sensor Contact Ghost!
            if (_u_vis == 1) {
                draw_set_color(make_color_rgb(255, 60, 70));
                draw_set_alpha(0.65 + 0.25 * sin(current_time * 0.015 + ui));
                draw_circle(_upos.x, _upos.y, 18, true);
                draw_set_color(make_color_rgb(180, 20, 30));
                draw_circle(_upos.x, _upos.y, 14, false);
                draw_set_color(c_white);
                draw_set_alpha(1.0);
                draw_text(_upos.x - 4, _upos.y - 7, "?");
                draw_set_color(make_color_rgb(255, 140, 140));
                draw_text(_upos.x - 22, _upos.y + 16, "CONTACT");
                continue;
            }

            // Case C: Fully Visible (2) -> Draw Battlegroup Counter
            // Gihren's Greed Stepped Depth Plinths (up to 6 units per stack)
            if (_stack_size >= 2) {
                for (var st = 2; st <= min(6, _stack_size); st++) {
                    draw_set_color(make_color_rgb(max(4, 16 - st * 2), max(6, 22 - st * 2), max(8, 30 - st * 2)));
                    draw_set_alpha(0.40 + st * 0.05);
                    draw_ellipse(_upos.x - 22 - st * 2, _upos.y - 10 - st * 3, _upos.x + 22 - st * 2, _upos.y + 10 - st * 3, false);
                }
                draw_set_alpha(1.0);
            }

            // Draw Leading Counter Plinth with stack size badge
            scr_draw_tactical_counter(_upos.x, _upos.y, _lead_u.faction, _lead_u.sprite_name, _stack_size, _is_u_sel, _is_u_hov, 0.95);

            // Selection Glowing Plinth Ring
            if (_is_u_sel) {
                draw_set_color(make_color_rgb(0, 240, 255));
                draw_circle(_upos.x, _upos.y + 4, 22 + 2 * sin(current_time * 0.01), true);
            }

            // HP Gauge Bar Underneath Counter (Frontline unit HP)
            var _hp_w = 32;
            var _hp_h = 4;
            var _hp_x = _upos.x - _hp_w / 2;
            var _hp_y = _upos.y + 16;
            draw_set_color(make_color_rgb(10, 16, 24));
            draw_rectangle(_hp_x, _hp_y, _hp_x + _hp_w, _hp_y + _hp_h, false);
            var _hp_pct = clamp(_lead_u.hp / _lead_u.max_hp, 0, 1.0);
            var _hp_col = make_color_rgb(60, 220, 100);
            if (_hp_pct < 0.35) _hp_col = make_color_rgb(255, 60, 60);
            else if (_hp_pct < 0.65) _hp_col = make_color_rgb(255, 200, 40);
            draw_set_color(_hp_col);
            draw_rectangle(_hp_x, _hp_y, _hp_x + floor(_hp_w * _hp_pct), _hp_y + _hp_h, false);
            draw_set_color(make_color_rgb(40, 60, 80));
            draw_rectangle(_hp_x, _hp_y, _hp_x + _hp_w, _hp_y + _hp_h, true);

            // MP Pips Above Counter (for Friendly PMC Units)
            if (_lead_u.faction == "pmc") {
                var _pip_start_x = _upos.x - floor((_lead_u.max_mp * 6) / 2);
                var _pip_y = _upos.y - 18;
                for (var _p_idx = 0; _p_idx < _lead_u.max_mp; _p_idx++) {
                    var _is_pip_ready = (_p_idx < _lead_u.current_mp);
                    draw_set_color(_is_pip_ready ? make_color_rgb(0, 240, 255) : make_color_rgb(40, 60, 80));
                    draw_rectangle(_pip_start_x + _p_idx * 6, _pip_y, _pip_start_x + _p_idx * 6 + 4, _pip_y + 3, false);
                }
            }
        }
        // =====================================================================
        // PASS 4: RIGHT-SIDE TACTICAL HUD & SATELLITE RADAR
        // =====================================================================
        var _hud_w = 216;
        var _hud_x = _rad_x + _rad_w - _hud_w - 16;

        // Top-Right Satellite Minimap Box
        var _mm_h = 112;
        var _mm_y = _rad_y + 32;
        draw_set_color(make_color_rgb(8, 14, 22));
        draw_rectangle(_hud_x, _mm_y, _hud_x + _hud_w, _mm_y + _mm_h, false);
        draw_set_color(make_color_rgb(45, 80, 125));
        draw_rectangle(_hud_x, _mm_y, _hud_x + _hud_w, _mm_y + _mm_h, true);

        if (_sh_layout.region == "MARS" && sprite_exists(spr_map_mars_theater)) {
            draw_sprite_stretched_ext(spr_map_mars_theater, 0, _hud_x + 2, _mm_y + 2, _hud_w - 4, _mm_h - 4, c_white, 0.85);
            draw_set_color(make_color_rgb(255, 90, 80));
            draw_text(_hud_x + 8, _mm_y + 6, "THARSIS ORBIT TELEMETRY");
        } else if (sprite_exists(spr_radar_earth_amber)) {
            draw_sprite_stretched_ext(spr_radar_earth_amber, 0, _hud_x + 2, _mm_y + 2, _hud_w - 4, _mm_h - 4, c_white, 0.85);
            draw_set_color(make_color_rgb(255, 215, 80));
            draw_text(_hud_x + 8, _mm_y + 6, "TERRESTRIAL SATELLITE");
        }

        var _mb = _sh_layout.minimap_box;
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_rectangle(_hud_x + _mb.x, _mm_y + _mb.y, _hud_x + _mb.x + _mb.w, _mm_y + _mb.y + _mb.h, true);
        draw_rectangle(_hud_x + _mb.x - 1, _mm_y + _mb.y - 1, _hud_x + _mb.x + _mb.w + 1, _mm_y + _mb.y + _mb.h + 1, true);

        // Middle: Tactical Unit & Hex Inspector Panel
        var _insp_y = _mm_y + _mm_h + 8;
        var _insp_h = 230;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_hud_x, _insp_y, _hud_x + _hud_w, _insp_y + _insp_h, false);
        draw_set_color(make_color_rgb(45, 85, 130));
        draw_rectangle(_hud_x, _insp_y, _hud_x + _hud_w, _insp_y + _insp_h, true);

        draw_set_color(make_color_rgb(20, 32, 50));
        draw_rectangle(_hud_x + 2, _insp_y + 2, _hud_x + _hud_w - 2, _insp_y + 22, false);
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_text(_hud_x + 8, _insp_y + 5, "TACTICAL SQUADRON INSPECTOR");

        if (!is_undefined(_sel_unit)) {
            // Check Battlegroup Stack at this hex
            var _cur_stack = [];
            var _comb_atk = 0;
            for (var su = 0; su < array_length(stronghold_hex_units); su++) {
                var _su = stronghold_hex_units[su];
                if (_su.hp > 0 && _su.col == _sel_unit.col && _su.row == _sel_unit.row && _su.faction == _sel_unit.faction) {
                    array_push(_cur_stack, _su);
                    _comb_atk += _su.attack;
                }
            }
            var _cur_stack_size = array_length(_cur_stack);

            // Selected Unit Profile
            draw_set_color(c_white);
            draw_text(_hud_x + 8, _insp_y + 28, string_copy(_sel_unit.name, 1, 20));
            draw_set_color(make_color_rgb(255, 215, 60));
            if (_cur_stack_size > 1) {
                draw_text(_hud_x + 8, _insp_y + 44, "BATTLEGROUP [" + string(_cur_stack_size) + "/6 UNITS]");
            } else {
                draw_text(_hud_x + 8, _insp_y + 44, _sel_unit.unit_label);
            }

            // Faction Banner
            var _fac_title = (_sel_unit.faction == "pmc") ? "PMC VANGUARD [ALLIED]" : "OPFOR GARRISON";
            draw_set_color((_sel_unit.faction == "pmc") ? make_color_rgb(0, 220, 255) : make_color_rgb(255, 90, 80));
            draw_text(_hud_x + 8, _insp_y + 60, _fac_title);

            // HP Bar
            draw_set_color(make_color_rgb(180, 210, 240));
            draw_text(_hud_x + 8, _insp_y + 78, "HULL INTEGRITY:");
            draw_set_color(make_color_rgb(60, 220, 100));
            draw_text(_hud_x + _hud_w - 60, _insp_y + 78, string(_sel_unit.hp) + "/" + string(_sel_unit.max_hp));

            var _ibar_w = _hud_w - 16;
            draw_set_color(make_color_rgb(20, 30, 42));
            draw_rectangle(_hud_x + 8, _insp_y + 94, _hud_x + 8 + _ibar_w, _insp_y + 101, false);
            draw_set_color(make_color_rgb(60, 220, 100));
            draw_rectangle(_hud_x + 8, _insp_y + 94, _hud_x + 8 + floor(_ibar_w * (_sel_unit.hp / _sel_unit.max_hp)), _insp_y + 101, false);

            // MP Bar
            draw_set_color(make_color_rgb(180, 210, 240));
            draw_text(_hud_x + 8, _insp_y + 106, "MOBILITY POINTS:");
            draw_set_color(make_color_rgb(0, 220, 255));
            draw_text(_hud_x + _hud_w - 60, _insp_y + 106, string(_sel_unit.current_mp) + "/" + string(_sel_unit.max_mp) + " MP");

            draw_set_color(make_color_rgb(20, 30, 42));
            draw_rectangle(_hud_x + 8, _insp_y + 122, _hud_x + 8 + _ibar_w, _insp_y + 129, false);
            draw_set_color(make_color_rgb(0, 220, 255));
            draw_rectangle(_hud_x + 8, _insp_y + 122, _hud_x + 8 + floor(_ibar_w * (_sel_unit.current_mp / _sel_unit.max_mp)), _insp_y + 129, false);

            // Combat Power Stats (Reflecting Combined Attack if Stacked)
            draw_set_color(make_color_rgb(220, 230, 245));
            if (_cur_stack_size > 1) {
                draw_text(_hud_x + 8, _insp_y + 138, "COMBINED ATK: " + string(_comb_atk) + " (STACK x" + string(_cur_stack_size) + ")");
            } else {
                draw_text(_hud_x + 8, _insp_y + 138, "ATK: " + string(_sel_unit.attack) + "  DEF: " + string(_sel_unit.defense) + "  RNG: " + string(_sel_unit.range) + " HEX");
            }

            // Status Badge
            var _st_col = (_sel_unit.status == "READY") ? make_color_rgb(80, 255, 140) : ((_sel_unit.status == "FORTIFIED") ? make_color_rgb(0, 220, 255) : make_color_rgb(180, 190, 205));
            draw_set_color(_st_col);
            draw_text(_hud_x + 8, _insp_y + 154, "STATUS: [" + _sel_unit.status + "]");

            // Hex Sector & Terrain Coordinates
            var _cur_terr = stronghold_terrain_grid[_sel_unit.col][_sel_unit.row];
            draw_set_color(make_color_rgb(160, 190, 220));
            draw_text(_hud_x + 8, _insp_y + 172, "SECTOR [" + string(_sel_unit.col) + "," + string(_sel_unit.row) + "]: " + _cur_terr.name);
            draw_set_color(make_color_rgb(255, 215, 60));
            draw_text(_hud_x + 8, _insp_y + 188, "TERRAIN COVER: +" + string(_cur_terr.defense_bonus) + "% DEF");

            if (_sel_unit.faction == "pmc") {
                // Tactical Action 1: Fortify Button
                var _can_fort = (_sel_unit.current_mp > 0 && _sel_unit.status != "FORTIFIED");
                var _fb_x = _hud_x + 8;
                var _fb_y = _insp_y + 204;
                var _fb_w = 96;
                var _fb_h = 22;
                var _fort_hov = (_mx >= _fb_x && _mx <= _fb_x + _fb_w && _my >= _fb_y && _my <= _fb_y + _fb_h);
                if (_fort_hov && _click && _can_fort) {
                    _sel_unit.defense += 15;
                    _sel_unit.status = "FORTIFIED";
                    _sel_unit.current_mp = 0;
                    reachable_hexes = {};
                    scr_audio_play_sfx(snd_hydraulic_press, 0.85, 0.05);
                    scr_audio_play_ui("confirm");
                    array_push(stronghold_combat_log, "TACTICAL: " + _sel_unit.unit_label + " DUG IN & FORTIFIED (+15 DEF)!");
                    while (array_length(stronghold_combat_log) > 10) array_delete(stronghold_combat_log, 0, 1);
                }
                scr_draw_snes_button(_fb_x, _fb_y, _fb_w, _fb_h, "FORTIFY", _fort_hov && _can_fort, (_sel_unit.status == "FORTIFIED"), _can_fort ? make_color_rgb(100, 220, 255) : make_color_rgb(100, 110, 120));

                // Tactical Action 2: Field Repair Button
                var _is_fac = (_cur_terr.terrain_type == "BASE_FACILITY" && _cur_terr.controlling_faction == "pmc");
                var _can_rep = (_is_fac && _sel_unit.hp < _sel_unit.max_hp && _sel_unit.current_mp > 0);
                var _rb_x = _hud_x + 108;
                var _rb_y = _insp_y + 204;
                var _rb_w = 98;
                var _rb_h = 22;
                var _rb_hov = (_mx >= _rb_x && _mx <= _rb_x + _rb_w && _my >= _rb_y && _my <= _rb_y + _rb_h);
                if (_rb_hov && _click && _can_rep) {
                    _sel_unit.hp = min(_sel_unit.max_hp, _sel_unit.hp + 25);
                    _sel_unit.status = "REPAIRED";
                    _sel_unit.current_mp = 0;
                    reachable_hexes = {};
                    scr_audio_play_sfx(snd_plasma_weld, 0.90, 0.08);
                    scr_audio_play_ui("confirm");
                    array_push(stronghold_combat_log, "DEPOT: " + _sel_unit.unit_label + " REPAIRED (+25 HP) AT " + _cur_terr.name);
                    while (array_length(stronghold_combat_log) > 10) array_delete(stronghold_combat_log, 0, 1);
                }
                var _rep_lbl = _is_fac ? "REPAIR" : "NO DEPOT";
                scr_draw_snes_button(_rb_x, _rb_y, _rb_w, _rb_h, _rep_lbl, _rb_hov && _can_rep, false, _can_rep ? make_color_rgb(80, 240, 140) : make_color_rgb(100, 110, 120));
            } else {
                draw_set_color(make_color_rgb(140, 180, 220));
                draw_text(_hud_x + 8, _insp_y + 206, "HOSTILE UNIT. FIRE TO ENGAGE.");
            }
        } else if (hovered_hex_c >= 0 && hovered_hex_r >= 0) {
            if (_hov_vis == 0) {
                // UNEXPLORED PROMETHEUS FLUX BLACKOUT TELEMETRY
                draw_set_color(make_color_rgb(255, 90, 80));
                draw_text(_hud_x + 8, _insp_y + 28, "SECTOR [" + string(hovered_hex_c) + "," + string(hovered_hex_r) + "]: BLACKOUT");
                draw_set_color(make_color_rgb(255, 215, 60));
                draw_text(_hud_x + 8, _insp_y + 46, "TERRAIN: ??? PROMETHEUS HAZE ???");

                draw_set_color(make_color_rgb(180, 210, 240));
                draw_text(_hud_x + 8, _insp_y + 70, "RADAR MASKING:");
                draw_set_color(make_color_rgb(255, 60, 70));
                draw_text(_hud_x + _hud_w - 55, _insp_y + 70, "98 %");

                draw_set_color(make_color_rgb(180, 210, 240));
                draw_text(_hud_x + 8, _insp_y + 90, "SENSOR SIGNAL:");
                draw_set_color(make_color_rgb(255, 90, 80));
                draw_text(_hud_x + _hud_w - 55, _insp_y + 90, "BLIND");

                draw_set_color(make_color_rgb(200, 220, 240));
                draw_text(_hud_x + 8, _insp_y + 118, "UNEXPLORED COMBAT SECTOR");
                draw_set_color(make_color_rgb(140, 180, 220));
                draw_text_ext(_hud_x + 8, _insp_y + 138, "Dense Prometheus Flux scattering obscures hostile signatures. Dispatch a high-sensor Scout Technical (Sensor 4) or Aero-Striker to illuminate sector.", 14, _hud_w - 16);
            } else {
                // Hovered Sector Telemetry (Explored Fog or Visible)
                var _ht = stronghold_terrain_grid[hovered_hex_c][hovered_hex_r];
                draw_set_color(c_white);
                draw_text(_hud_x + 8, _insp_y + 28, "GRID SECTOR [" + string(hovered_hex_c) + "," + string(hovered_hex_r) + "]");
                draw_set_color(make_color_rgb(255, 215, 60));
                draw_text(_hud_x + 8, _insp_y + 46, "TERRAIN: " + string_upper(_ht.name));

                draw_set_color(make_color_rgb(180, 210, 240));
                draw_text(_hud_x + 8, _insp_y + 70, "DEFENSE COVER:");
                draw_set_color(make_color_rgb(80, 240, 120));
                draw_text(_hud_x + _hud_w - 55, _insp_y + 70, "+" + string(_ht.defense_bonus) + " %");

                draw_set_color(make_color_rgb(180, 210, 240));
                draw_text(_hud_x + 8, _insp_y + 90, "MOVEMENT COST:");
                draw_set_color(make_color_rgb(0, 220, 255));
                draw_text(_hud_x + _hud_w - 55, _insp_y + 90, string(_ht.mp_cost) + " MP");

                if (_ht.terrain_type == "BASE_FACILITY") {
                    var _is_pmc_fac = (_ht.controlling_faction == "pmc");
                    draw_set_color(_is_pmc_fac ? make_color_rgb(255, 220, 80) : make_color_rgb(255, 90, 80));
                    draw_text(_hud_x + 8, _insp_y + 115, _is_pmc_fac ? "* PMC SECURED FACILITY" : "! HOSTILE DEFENSE REDOUBT");
                    draw_set_color(make_color_rgb(180, 210, 240));
                    draw_text(_hud_x + 8, _insp_y + 130, "NAME: " + string_copy(_ht.name, 1, 18));

                    var _cprog = variable_struct_exists(_ht, "capture_progress") ? _ht.capture_progress : 0;
                    draw_set_color(make_color_rgb(255, 215, 60));
                    draw_text(_hud_x + 8, _insp_y + 146, "SOVEREIGNTY GAUGE: " + string(_cprog) + " %");

                    draw_set_color(make_color_rgb(80, 255, 140));
                    draw_text(_hud_x + 8, _insp_y + 162, "PERKS: +20 HP REPAIRS | +40% DEF");
                } else {
                    draw_set_color(make_color_rgb(140, 175, 210));
                    draw_text(_hud_x + 8, _insp_y + 115, (_hov_vis == 1) ? "Explored sector under radar fog." : "Actively illuminated by sensors.");
                    draw_set_color(make_color_rgb(200, 220, 240));
                    draw_text(_hud_x + 8, _insp_y + 160, "SELECT ALLIED SQUADRON");
                    draw_text(_hud_x + 8, _insp_y + 178, "TO REVEAL MOVEMENT RANGE");
                }
            }
        } else {
            draw_set_color(make_color_rgb(200, 220, 240));
            draw_text(_hud_x + 8, _insp_y + 35, "* SHIN GIHREN'S GREED ENGINE");
            draw_set_color(make_color_rgb(140, 175, 210));
            draw_text_ext(_hud_x + 8, _insp_y + 58, "16x10 Hex Tactical Grid active. Select an allied Mobile Suit or Armor unit to deploy movement range and engage hostile defense positions.", 15, _hud_w - 16);
        }

        // Bottom Area: Skirmish Combat Log Box
        var _log_y = _insp_y + _insp_h + 8;
        var _log_h = 70;
        draw_set_color(make_color_rgb(8, 12, 18));
        draw_rectangle(_hud_x, _log_y, _hud_x + _hud_w, _log_y + _log_h, false);
        draw_set_color(make_color_rgb(35, 60, 95));
        draw_rectangle(_hud_x, _log_y, _hud_x + _hud_w, _log_y + _log_h, true);

        draw_set_color(make_color_rgb(255, 215, 60));
        draw_text(_hud_x + 6, _log_y + 4, "COMBAT TELEMETRY LOG:");

        var _log_start = max(0, array_length(stronghold_combat_log) - 3);
        var _ly = _log_y + 20;
        for (var li = _log_start; li < array_length(stronghold_combat_log); li++) {
            draw_set_color(make_color_rgb(170, 205, 240));
            draw_text(_hud_x + 6, _ly, string_copy(stronghold_combat_log[li], 1, 28));
            _ly += 15;
        }

        // Action Buttons: [>> END TURN / CYCLE]
        var _et_y = _log_y + _log_h + 8;
        var _et_h = 32;
        var _et_hov = (_mx >= _hud_x && _mx <= _hud_x + _hud_w && _my >= _et_y && _my <= _et_y + _et_h);
        if (_et_hov && _click) {
            scr_audio_play_phase_horn();
            var _new_log = scr_stronghold_advance_turn(active_stronghold_id, stronghold_hex_units, stronghold_terrain_grid, hex_tactical_turn);
            for (var li = 0; li < array_length(_new_log); li++) {
                array_push(stronghold_combat_log, _new_log[li]);
            }
            while (array_length(stronghold_combat_log) > 10) array_delete(stronghold_combat_log, 0, 1);
            hex_tactical_turn++;
            selected_hex_unit_id = "";
            reachable_hexes = {};
            scr_hex_update_fog_of_war(stronghold_fog_grid, stronghold_hex_units, stronghold_terrain_grid);
        }
        scr_draw_snes_button(_hud_x, _et_y, _hud_w, _et_h, ">> ADVANCE CYCLE [SPACE]", _et_hov, false, make_color_rgb(255, 215, 60));

        // Direct Combat Simulation Sortie Button
        var _sort_y = _et_y + _et_h + 6;
        var _sort_h = 28;
        var _sh_sort_hov = (_mx >= _hud_x && _mx <= _hud_x + _hud_w && _my >= _sort_y && _my <= _sort_y + _sort_h);
        if (_sh_sort_hov && _click && room_exists(rm_combat)) {
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.active_combat_context = {
                    sector_id: active_stronghold_id,
                    sector_name: _sh_layout.stronghold_name,
                    region: _sh_layout.region,
                    subregion: "Stronghold Hex Theater",
                    controlling_faction: "faction_b",
                    defense_rating: 85,
                    garrison_unit: "OPFOR Defense Garrison",
                    is_invasion: true,
                    origin_base_id: active_stronghold_id
                };
            }
            scr_audio_play_ui("confirm");
            room_goto(rm_combat);
        }
        scr_draw_snes_button(_hud_x, _sort_y, _hud_w, _sort_h, ">> ENTER COMBAT SIM", _sort_hov, false, make_color_rgb(255, 80, 80));
    } else {
        // =========================================================================
        // TIER 1: GLOBAL WORLD OVERVIEW (OR SPACE / MARS THEATERS)
        // =========================================================================
        var _bg_spr = -1;
        if (_region_str == "EARTH") {
            if (sprite_exists(spr_map_earth_global)) _bg_spr = spr_map_earth_global;
            else if (sprite_exists(spr_map_earth_theater)) _bg_spr = spr_map_earth_theater;
        } else if (_region_str == "SPACE") {
            if (sprite_exists(spr_map_space_theater)) _bg_spr = spr_map_space_theater;
        } else if (_region_str == "MARS") {
            if (sprite_exists(spr_map_mars_theater)) _bg_spr = spr_map_mars_theater;
        }

        // Deep planetary backdrop fill behind sprite (ensures no pitch-black void)
        var _base_fill = make_color_rgb(10, 20, 34);
        if (_region_str == "MARS") _base_fill = make_color_rgb(28, 12, 16);
        else if (_region_str == "SPACE") _base_fill = make_color_rgb(6, 10, 18);
        draw_set_color(_base_fill);
        draw_rectangle(_rad_x + 12, _rad_y + 34, _rad_x + _rad_w - 12, _rad_y + _rad_h - 12, false);

        if (_bg_spr != -1 && sprite_exists(_bg_spr)) {
            var _bg_alpha = (_region_str == "EARTH") ? 0.88 : 0.75;
            draw_sprite_stretched_ext(_bg_spr, 0, _rad_x + 12, _rad_y + 34, _rad_w - 24, _rad_h - 46, c_white, _bg_alpha);
        }

        // Tactical Radar Coordinate Grid Lines
        draw_set_color(make_color_rgb(18, 30, 46));
        draw_set_alpha(0.45);
        for (var gx = _rad_x + 40; gx < _rad_x + _rad_w - 20; gx += 64) {
            draw_line(gx, _rad_y + 26, gx, _rad_y + _rad_h - 12);
        }
        for (var gy = _rad_y + 40; gy < _rad_y + _rad_h - 12; gy += 48) {
            draw_line(_rad_x + 12, gy, _rad_x + _rad_w - 12, gy);
        }
        draw_set_alpha(1.0);

        // Range Radar Circles
        var _rcx = _rad_x + _rad_w / 2;
        var _rcy = _rad_y + _rad_h / 2;
        draw_set_color(make_color_rgb(22, 50, 75));
        draw_circle(_rcx, _rcy, 140, true);
        draw_circle(_rcx, _rcy, 250, true);

        var _is_global_earth = (_region_str == "EARTH" && earth_view_mode == "GLOBAL");
        var _gx_scale = (_rad_w - 24) / 1376.0;
        var _gy_scale = (_rad_h - 38) / 768.0;



        var _t_list = scr_territory_get_by_region(_region_str);

        // N3: War Map PMC Sector Logistics Summary Bar
        if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "territory_database")) {
            var _tdb = obj_FactionManager.territory_database;
            var _tkeys = variable_struct_get_names(_tdb);
            var _pmc_sec = 0; var _tot_cr_day = 0; var _tot_ore_day = 0;
            for (var lki = 0; lki < array_length(_tkeys); lki++) {
                var _lt = variable_struct_get(_tdb, _tkeys[lki]);
                if (_lt.controlling_faction == "pmc" && _lt.is_unlocked) {
                    _pmc_sec++;
                    var _lbon = scr_territory_get_supply_bonus_pct(_lt) + ((variable_struct_exists(_lt, "extractor_level") ? _lt.extractor_level : 0) * 25);
                    _tot_cr_day += _lt.daily_credits;
                    _tot_ore_day += round(_lt.daily_materials * (1.0 + _lbon / 100.0));
                }
            }
            var _log_w = 340;
            var _log_x = _rad_x + _rad_w - _log_w - 16;
            var _log_y = _rad_y + 36;
            draw_set_alpha(0.88);
            draw_set_color(make_color_rgb(10, 16, 26));
            draw_rectangle(_log_x, _log_y, _log_x + _log_w, _log_y + 20, false);
            draw_set_alpha(1.0);
            draw_set_color(make_color_rgb(70, 180, 240));
            draw_rectangle(_log_x, _log_y, _log_x + _log_w, _log_y + 20, true);
            draw_set_color(make_color_rgb(120, 240, 170));
            var _hub_txt = "PMC HUBS: " + string(_pmc_sec) + " | +" + string(floor(_tot_cr_day / 1000)) + "k Cr/d | +" + string(_tot_ore_day) + "kg Ore/d";
            draw_text_transformed(_log_x + 8, _log_y + 3, _hub_txt, min(0.70, (_log_w - 16) / max(1, string_width(_hub_txt))), 0.70, 0);
        }

        // Pass 1: Hyperlane Supply Lines & Disciplined Frontline Vectors
        for (var ti = 0; ti < array_length(_t_list); ti++) {
            var _t1 = _t_list[ti];
            var _np1 = get_war_node_pos(_t1, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
            var _tx1 = _np1.x;
            var _ty1 = _np1.y;

            for (var ci = 0; ci < array_length(_t1.connected_ids); ci++) {
                var _t2 = scr_territory_get(_t1.connected_ids[ci]);
                if (!is_undefined(_t2) && _t2.region == _region_str) {
                    // Eliminate bidirectional double rendering
                    if (_t1.id > _t2.id) continue;

                    var _np2 = get_war_node_pos(_t2, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
                    var _tx2 = _np2.x;
                    var _ty2 = _np2.y;
                    var _is_contested = (_t1.controlling_faction != _t2.controlling_faction);

                    if (_is_contested) {
                        // Clean, disciplined tactical frontline vector (Shin Gihren's Greed style)
                        draw_set_color(make_color_rgb(180, 48, 56));
                        draw_set_alpha(0.65);
                        draw_line_width(_tx1, _ty1, _tx2, _ty2, 2);
                        draw_set_alpha(1.0);

                        // Subtle midpoint tactical frontline marker pip
                        var _mx_mid = (_tx1 + _tx2) * 0.5;
                        var _my_mid = (_ty1 + _ty2) * 0.5;
                        draw_set_color(make_color_rgb(255, 80, 90));
                        draw_circle(_mx_mid, _my_mid, 3, false);
                        draw_set_color(make_color_rgb(180, 30, 40));
                        draw_circle(_mx_mid, _my_mid, 3, true);
                    } else {
                        // Allied / friendly supply line vector
                        draw_set_color(make_color_rgb(0, 160, 210));
                        draw_set_alpha(0.45);
                        draw_line_width(_tx1, _ty1, _tx2, _ty2, 1);
                        draw_set_alpha(1.0);
                    }
                }
            }
        }

        // Pass 1.5: Tactical Order Dispatch Hyperlane Vectors
        if (order_dispatch_mode && order_origin_id != "") {
            var _orig_t_ord = scr_territory_get(order_origin_id);
            if (!is_undefined(_orig_t_ord)) {
                var _npo = get_war_node_pos(_orig_t_ord, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
                var _ox = _npo.x;
                var _oy = _npo.y;

                for (var oi = 0; oi < array_length(_orig_t_ord.connected_ids); oi++) {
                    var _dest_t = scr_territory_get(_orig_t_ord.connected_ids[oi]);
                    if (!is_undefined(_dest_t) && _dest_t.region == _region_str) {
                        var _npd = get_war_node_pos(_dest_t, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
                        var _dx = _npd.x;
                        var _dy = _npd.y;

                        var _is_friendly = (_dest_t.controlling_faction == "pmc");
                        var _v_col = _is_friendly ? make_color_rgb(0, 240, 255) : make_color_rgb(255, 90, 80);

                        draw_set_color(_v_col);
                        draw_set_alpha(0.75 + 0.25 * sin(current_time * 0.008));
                        draw_line_width(_ox, _oy, _dx, _dy, 3);
                        draw_set_alpha(1.0);

                        var _flow = (current_time * 0.001) % 1.0;
                        var _cx = lerp(_ox, _dx, _flow);
                        var _cy = lerp(_oy, _dy, _flow);
                        draw_circle(_cx, _cy, 4, false);
                    }
                }
            }
        }

        // Pass 2: Interactive Territory Nodes
        var _hov_threat_t = undefined;
        var _hov_threat_x = 0;
        var _hov_threat_y = 0;
        for (var ti = 0; ti < array_length(_t_list); ti++) {
            var _t = _t_list[ti];
            var _np = get_war_node_pos(_t, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
            var _nx = _np.x;
            var _ny = _np.y;
            var _is_sel = (selected_territory_id == _t.id);
            var _is_front = scr_territory_is_frontline(_t.id);

            var _click_r = 34;
            var _hov = (_mx >= _nx - _click_r && _mx <= _nx + _click_r && _my >= _ny - _click_r && _my <= _ny + _click_r + 18);
            if (_hov && _is_front) {
                _hov_threat_t = _t;
                _hov_threat_x = _nx;
                _hov_threat_y = _ny;
            }

            if (_hov && _click) {
                if (order_dispatch_mode && order_origin_id != "") {
                    var _orig_check = scr_territory_get(order_origin_id);
                    var _is_connected = false;
                    if (!is_undefined(_orig_check)) {
                        for (var ci = 0; ci < array_length(_orig_check.connected_ids); ci++) {
                            if (_orig_check.connected_ids[ci] == _t.id) { _is_connected = true; break; }
                        }
                    }
                    if (_is_connected) {
                        order_target_id = _t.id;
                        order_operation_type = (_t.controlling_faction == "pmc") ? "REDEPLOY" : "ASSAULT";
                        order_modal_active = true;
                        scr_audio_play_ui("click");
                    } else if (_t.id == order_origin_id) {
                        order_dispatch_mode = false;
                        scr_audio_play_ui("cancel");
                    } else {
                        selected_territory_id = _t.id;
                        order_dispatch_mode = false;
                        scr_audio_play_ui("click");
                    }
                } else {
                    if (selected_territory_id == _t.id && variable_struct_exists(_t, "is_major_stronghold") && _t.is_major_stronghold) {
                        if (active_stronghold_id != _t.id) {
                            stronghold_terrain_grid = undefined;
                            stronghold_hex_units = [];
                            stronghold_fog_grid = undefined;
                            stronghold_victory_acknowledged = false;
                            stronghold_victory_claimed = false;
                            stronghold_victory_modal_open = false;
                        }
                        earth_view_mode = "STRONGHOLD";
                        active_stronghold_id = _t.id;
                        var _target_sh = scr_stronghold_get_layout(_t.id);
                        selected_subnode_id = (array_length(_target_sh.subnodes) > 0) ? _target_sh.subnodes[0].id : "";
                        scr_audio_play_ui("confirm");
                        scr_audio_play_location_bgm("combat");
                    } else {
                        selected_territory_id = _t.id;
                        scr_audio_play_ui("click");
                    }
                }
            }

            var _f_col = make_color_rgb(60, 140, 255);
            if (_t.controlling_faction == "faction_b") _f_col = make_color_rgb(40, 220, 180);
            else if (_t.controlling_faction == "faction_c") _f_col = make_color_rgb(255, 160, 40);
            else if (_t.controlling_faction == "faction_d") _f_col = make_color_rgb(180, 90, 240);
            else if (_t.controlling_faction == "faction_e") _f_col = make_color_rgb(120, 130, 240);
            else if (_t.controlling_faction == "faction_f") _f_col = make_color_rgb(240, 60, 60);
            else if (_t.controlling_faction == "pmc") _f_col = make_color_rgb(255, 215, 60);

            var _g_spec = scr_territory_get_garrison_spec(_t);

            // Translucent Tactical Hex Influence Cluster (GPU-batched into 1 pr_trianglelist!)
            var _cl_a = _is_front ? 0.24 : 0.14;
            draw_primitive_begin(pr_trianglelist);
            draw_hex_batch_fill_verts(_nx, _ny - 4, 22, _f_col, _cl_a);
            draw_hex_batch_fill_verts(_nx - 26, _ny - 18, 18, _f_col, _cl_a);
            draw_hex_batch_fill_verts(_nx + 26, _ny - 18, 18, _f_col, _cl_a);
            draw_hex_batch_fill_verts(_nx - 26, _ny + 12, 18, _f_col, _cl_a);
            draw_hex_batch_fill_verts(_nx + 26, _ny + 12, 18, _f_col, _cl_a);
            draw_primitive_end();

            // Living War Map Frontline Threat Ring & Resource Yield Badge (A2)
            if (_is_front && _t.controlling_faction == "pmc") {
                draw_set_color(make_color_rgb(255, 70, 70));
                draw_circle(_nx, _ny - 4, 30 + 2.5 * sin(current_time * 0.008), true);
            }
            // USN-X Hephaestus 2-Hop Transit & Sortie Range Ring
            if (instance_exists(obj_GameManager)) {
                var _h_dist_n = obj_GameManager.get_hephaestus_hop_dist(_t.id);
                if (_h_dist_n >= 1 && _h_dist_n <= obj_GameManager.get_hephaestus_max_hops()) {
                    draw_set_color(obj_GameManager.flagship.moved_this_turn ? make_color_rgb(70, 150, 180) : make_color_rgb(0, 235, 255));
                    draw_set_alpha(0.45 + 0.18 * sin(current_time * 0.006));
                    draw_circle(_nx, _ny - 4, 27, true);
                    draw_set_alpha(1.0);
                }
            }
            var _label_above = (_t.id == "space_halcyon_ring" || _t.id == "space_charybdis_gate" || _t.id == "space_selene_zenith");
            // Clean, Full Tactical Node Label (Full name displayed, clamped inside radar frame, zero collisions)
            var _node_label = string_upper(_t.name);
            var _text_scale = 0.65;
            var _sw = string_width(_node_label) * _text_scale;
            var _nb_w = _sw + 12;
            var _nb_h = 16;
            var _nb_y = _label_above ? (_ny - 36) : (_ny + 16);
            _nb_y = clamp(_nb_y, _rad_y + 38, _rad_y + _rad_h - _nb_h - 14);
            var _nb_x = clamp(_nx - floor(_nb_w / 2), _rad_x + 16, _rad_x + _rad_w - _nb_w - 16);

            if (_is_sel || _is_front) {
                var _m_tag = (_t.material_type == "mat_tungsten") ? "W" : ((_t.material_type == "mat_silica_carb") ? "C" : ((_t.material_type == "mat_tritium") ? "Tr" : "Fx"));
                var _yld_y = _label_above ? (_ny + 16) : min(_nb_y + _nb_h + 1, _rad_y + _rad_h - 13);
                draw_set_color(make_color_rgb(120, 240, 170));
                draw_text_transformed(clamp(_nx - 26, _rad_x + 16, _rad_x + _rad_w - 86), _yld_y, "+" + string(_t.daily_materials) + _m_tag + " +" + string(floor(_t.daily_credits / 1000)) + "k", 0.62, 0.62, 0);
            }

            // Order Dispatch Reticle Overlay
            if (order_dispatch_mode) {
                if (_t.id == order_origin_id) {
                    draw_set_color(make_color_rgb(255, 215, 60));
                    draw_circle(_nx, _ny - 4, 30, true);
                    draw_set_color(make_color_rgb(255, 230, 100));
                    draw_text_transformed(_nx - 36, _ny - 38, "[ORIGIN]", 0.8, 0.8, 0);
                } else {
                    var _orig_t_chk = scr_territory_get(order_origin_id);
                    var _conn = false;
                    if (!is_undefined(_orig_t_chk)) {
                        for (var cj = 0; cj < array_length(_orig_t_chk.connected_ids); cj++) {
                            if (_orig_t_chk.connected_ids[cj] == _t.id) { _conn = true; break; }
                        }
                    }
                    if (_conn) {
                        var _is_fr = (_t.controlling_faction == "pmc");
                        draw_set_color(_is_fr ? make_color_rgb(0, 240, 255) : make_color_rgb(255, 90, 80));
                        draw_circle(_nx, _ny - 4, 28 + 3 * sin(current_time * 0.01), true);
                        if (_hov) {
                            draw_set_color(make_color_rgb(12, 18, 28));
                            draw_rectangle(_nx - 54, _ny - 40, _nx + 54, _ny - 22, false);
                            draw_set_color(_is_fr ? make_color_rgb(80, 255, 140) : make_color_rgb(255, 100, 100));
                            draw_rectangle(_nx - 54, _ny - 40, _nx + 54, _ny - 22, true);
                            draw_text_transformed(_nx - 48, _ny - 37, _is_fr ? ">> REDEPLOY >>" : ">> ASSAULT >>", 0.75, 0.75, 0);
                        }
                    }
                }
            }
            scr_draw_tactical_counter(_nx, _ny - 4, _t.controlling_faction, _g_spec.unit_sprite_name, _g_spec.stack_count, _is_sel, _hov, 1.05);

            draw_set_color(make_color_rgb(8, 14, 22));
            draw_set_alpha(0.88);
            draw_rectangle(_nb_x, _nb_y, _nb_x + _nb_w, _nb_y + _nb_h, false);
            draw_set_alpha(1.0);
            draw_set_color(_is_sel ? make_color_rgb(0, 240, 255) : make_color_rgb(35, 60, 90));
            draw_rectangle(_nb_x, _nb_y, _nb_x + _nb_w, _nb_y + _nb_h, true);
            draw_set_color(_f_col);
            draw_rectangle(_nb_x + 1, _nb_y + 1, _nb_x + 3, _nb_y + _nb_h - 1, false);

            draw_set_color(_is_sel ? c_white : make_color_rgb(210, 230, 255));
            draw_text_transformed(_nb_x + 7, _nb_y + 1, _node_label, _text_scale, _text_scale, 0);
        }

        // =========================================================================
        // PASS 2.3: TOP-LAYER ACTIVE TARGETING RETICLE
        // =========================================================================
        var _sel_t_active = scr_territory_get(selected_territory_id);
        if (!is_undefined(_sel_t_active) && _sel_t_active.region == _region_str) {
            var _snp = get_war_node_pos(_sel_t_active, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
            var _snx = _snp.x;
            var _sny = _snp.y;

            draw_set_color(make_color_rgb(0, 240, 255));
            draw_circle(_snx, _sny - 4, 25, true);
            draw_line(_snx - 32, _sny - 4, _snx - 24, _sny - 4);
            draw_line(_snx + 24, _sny - 4, _snx + 32, _sny - 4);
            draw_line(_snx, _sny - 36, _snx, _sny - 28);
            draw_line(_snx, _sny + 20, _snx, _sny + 28);
        }

        // H3 + Q3: War Map Frontline Threat, Garrison Composition & Difficulty Preview Tooltip
        if (!is_undefined(_hov_threat_t)) {
            var _ht = _hov_threat_t;
            var _adj_foe_cnt = 0;
            var _adj_foe_str = 0;
            if (variable_struct_exists(_ht, "connected_ids") && is_array(_ht.connected_ids)) {
                for (var hci = 0; hci < array_length(_ht.connected_ids); hci++) {
                    var _h_adj = scr_territory_get(_ht.connected_ids[hci]);
                    if (!is_undefined(_h_adj) && _h_adj.controlling_faction != "pmc") {
                        _adj_foe_cnt++;
                        _adj_foe_str += _h_adj.defense_rating;
                    }
                }
            }
            var _amb_pct = 0;
            if (instance_exists(obj_NemesisManager) && variable_instance_exists(obj_NemesisManager, "get_incursion_probability")) {
                _amb_pct = round(obj_NemesisManager.get_incursion_probability());
            }
            var _hg_spec = scr_territory_get_garrison_spec(_ht);
            var _hg_unit = (is_struct(_hg_spec) && variable_struct_exists(_hg_spec, "unit_label")) ? _hg_spec.unit_label : _ht.garrison_unit;
            var _hg_cnt = (is_struct(_hg_spec) && variable_struct_exists(_hg_spec, "stack_count")) ? _hg_spec.stack_count : max(1, floor(_ht.defense_rating / 18));
            var _diff_lbl = "[LOW]";
            var _diff_col = make_color_rgb(90, 240, 130);
            if (_ht.defense_rating >= 85) {
                _diff_lbl = "[EXTREME]";
                _diff_col = make_color_rgb(255, 70, 70);
            } else if (_ht.defense_rating >= 70) {
                _diff_lbl = "[HIGH]";
                _diff_col = make_color_rgb(255, 145, 50);
            } else if (_ht.defense_rating >= 45) {
                _diff_lbl = "[MODERATE]";
                _diff_col = make_color_rgb(255, 220, 80);
            }

            var _ttw = 278;
            var _tth = 102;
            var _ttx = clamp(_hov_threat_x + 34, _rad_x + 8, _rad_x + _rad_w - _ttw - 8);
            var _tty = clamp(_hov_threat_y - 46, _rad_y + 8, _rad_y + _rad_h - _tth - 8);
            draw_set_alpha(0.94);
            draw_set_color(make_color_rgb(12, 18, 28));
            draw_rectangle(_ttx, _tty, _ttx + _ttw, _tty + _tth, false);
            draw_set_alpha(1.0);
            draw_set_color(_diff_col);
            draw_rectangle(_ttx, _tty, _ttx + _ttw, _tty + _tth, true);

            draw_set_color(make_color_rgb(255, 210, 90));
            draw_text_transformed(_ttx + 8, _tty + 6, string_copy(string_upper(_ht.name), 1, 20), 0.72, 0.72, 0);
            draw_set_halign(fa_right);
            draw_set_color(_diff_col);
            draw_text_transformed(_ttx + _ttw - 8, _tty + 6, _diff_lbl, 0.72, 0.72, 0);
            draw_set_halign(fa_left);

            draw_set_color(make_color_rgb(190, 225, 255));
            draw_text_transformed(_ttx + 8, _tty + 25, "Garrison: [" + string(_hg_cnt) + "x] " + string_copy(_hg_unit, 1, 24), 0.68, 0.68, 0);
            draw_set_color(make_color_rgb(160, 190, 215));
            draw_text_transformed(_ttx + 8, _tty + 43, "Holder: " + string_upper(format_display_label(_ht.controlling_faction)) + " | Def: " + string(_ht.defense_rating), 0.68, 0.68, 0);
            draw_set_color(make_color_rgb(255, 140, 120));
            draw_text_transformed(_ttx + 8, _tty + 61, "Hostile Links: " + string(_adj_foe_cnt) + " (Str: " + string(_adj_foe_str) + ")", 0.68, 0.68, 0);
            draw_set_color(_amb_pct > 0 ? make_color_rgb(255, 90, 220) : make_color_rgb(130, 210, 255));
            draw_text_transformed(_ttx + 8, _tty + 79, "Nemesis Ambush Risk: " + string(_amb_pct) + "%", 0.68, 0.68, 0);
        }

        // =========================================================================
        // PASS 2.2: PLAYER PMC FLAGSHIP // USN-X HEPHAESTUS (Physical Sector Node!)
        // =========================================================================
        var _gm_inst = instance_exists(obj_GameManager) ? obj_GameManager : undefined;
        var _show_flagship = false;
        var _fs_x = _rad_x + 90;
        var _fs_y = _rad_y + 44;

        if (!is_undefined(_gm_inst) && variable_struct_exists(_gm_inst, "flagship")) {
            _gm_inst.ensure_flagship_nav_fields();
            var _fs = _gm_inst.flagship;
            var _dock_node = scr_territory_get(_fs.current_sector_id);
            _show_flagship = (!is_undefined(_dock_node) && _dock_node.region == _region_str);

            if (_show_flagship) {
                var _dnp = get_war_node_pos(_dock_node, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
                var _dx_n = _dnp.x;
                var _dy_n = _dnp.y;
                _fs_x = _dx_n;
                _fs_y = max(_rad_y + 44, _dy_n - 34);

                // Smooth orbital glide animation from previous sector
                if (_fs.anim_t < 1.0 && _fs.anim_from_sector != "") {
                    var _from_node = scr_territory_get(_fs.anim_from_sector);
                    if (!is_undefined(_from_node) && _from_node.region == _region_str) {
                        var _fnp = get_war_node_pos(_from_node, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
                        var _fx_n = _fnp.x;
                        var _fy_n = _fnp.y;
                        _fs_x = lerp(_fx_n, _dx_n, _fs.anim_t);
                        _fs_y = lerp(max(_rad_y + 44, _fy_n - 34), max(_rad_y + 44, _dy_n - 34), _fs.anim_t);
                    }
                    _fs.anim_t = min(1.0, _fs.anim_t + 0.06);
                }

                var _fs_hov = (_mx >= _fs_x - 24 && _mx <= _fs_x + 146 && _my >= _fs_y - 16 && _my <= _fs_y + 16);
                var _fs_sel = (selected_territory_id == "pmc_flagship_hephaestus");

                if (_fs_hov && _click) {
                    selected_territory_id = "pmc_flagship_hephaestus";
                    scr_audio_play_ui("confirm");
                }

                // Pass G: USN-X Hephaestus Orbital Vector Trail from previous sector
                if (_fs.anim_from_sector != "") {
                    var _tr_node = scr_territory_get(_fs.anim_from_sector);
                    if (!is_undefined(_tr_node) && _tr_node.region == _region_str) {
                        var _tnp = get_war_node_pos(_tr_node, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth);
                        var _tx0 = _tnp.x;
                        var _ty0 = _tnp.y;
                        draw_set_color(make_color_rgb(0, 235, 255));
                        draw_set_alpha(0.35 + 0.20 * sin(current_time * 0.008));
                        draw_line_width(_tx0, _ty0 - 20, _fs_x, _fs_y, 2);
                        draw_circle(_tx0, _ty0 - 20, 4, false);
                        draw_set_alpha(1.0);
                    }
                }

                var _fs_siege = (_fs[$ "under_siege"] ?? false);
                var _fs_alert = (_fs_siege || _fs.boarding_alert);
                var _fs_sp = 0.55 + 0.45 * sin(current_time * 0.012);
                var _fs_crim = make_color_rgb(255, floor(40 + 40 * _fs_sp), floor(40 + 40 * _fs_sp));

                // Orbital Tether Line down to docked sector
                draw_set_color(_fs_siege ? _fs_crim : (_fs.boarding_alert ? make_color_rgb(255, 70, 70) : make_color_rgb(255, 215, 60)));
                draw_set_alpha(0.75);
                draw_line(_fs_x, _fs_y + 10, _dx_n, _dy_n - 10);
                draw_set_alpha(1.0);

                // Orbital Beacon Glow Ring
                draw_set_color(_fs_siege ? _fs_crim : (_fs.boarding_alert ? make_color_rgb(255, 60, 60) : make_color_rgb(255, 215, 60)));
                draw_set_alpha(0.45 + 0.25 * sin(current_time * 0.008));
                draw_circle(_fs_x, _fs_y, _fs_siege ? 21 : 17, true);
                draw_set_alpha(1.0);

                // Dreadnought Icon
                var _ship_spr = spr_mini_ship_hephaestus;
                if (!sprite_exists(_ship_spr)) _ship_spr = spr_mini_veh_dropship;
                if (sprite_exists(_ship_spr)) {
                    draw_sprite_ext(_ship_spr, 0, _fs_x, _fs_y, 0.85, 0.85, 0, c_white, 1.0);
                }

                // Sleek Orbital Tag
                var _fs_tag_w = 136;
                var _fs_tag_h = 18;
                draw_set_color(_fs_siege ? make_color_rgb(44, 10, 14) : make_color_rgb(10, 16, 26));
                draw_rectangle(_fs_x + 16, _fs_y - 9, _fs_x + 16 + _fs_tag_w, _fs_y - 9 + _fs_tag_h, false);
                draw_set_color(_fs_siege ? _fs_crim : (_fs.boarding_alert ? make_color_rgb(255, 75, 75) : (_fs_sel ? make_color_rgb(255, 220, 80) : (_fs_hov ? make_color_rgb(0, 240, 255) : make_color_rgb(60, 100, 140)))));
                draw_rectangle(_fs_x + 16, _fs_y - 9, _fs_x + 16 + _fs_tag_w, _fs_y - 9 + _fs_tag_h, true);
                draw_set_color(_fs_siege ? _fs_crim : (_fs.boarding_alert ? make_color_rgb(255, 75, 75) : make_color_rgb(255, 215, 60)));
                draw_rectangle(_fs_x + 16, _fs_y - 9, _fs_x + 19, _fs_y - 9 + _fs_tag_h, false);

                draw_set_color(_fs_siege ? _fs_crim : (_fs_alert ? make_color_rgb(255, 110, 110) : (_fs_sel ? c_white : make_color_rgb(220, 230, 245))));
                draw_text_transformed(_fs_x + 23, _fs_y - 6, _fs_siege ? "! UNDER SIEGE !" : (_fs.boarding_alert ? "! BOARDING ALERT !" : "USN-X HEPHAESTUS"), 0.68, 0.68, 0);
            }
        }
    }
}

// 5. SELECTED SECTOR TACTICAL DOSSIER (x: 982 to 1350, y: 98 to 694)
// With High-Impact Location Artwork Thumbnail!
// =========================================================================
var _dos_x = 982;
var _dos_y = 98;
var _dos_w = _gw - _dos_x - 16;
var _dos_h = _rad_h;

if (_region_str == "EARTH" && earth_view_mode == "STRONGHOLD") {
    var _sh_layout = scr_stronghold_get_layout(active_stronghold_id);
    var _cur_sn = scr_stronghold_get_subnode(active_stronghold_id, selected_subnode_id);
    if (is_undefined(_cur_sn)) {
        if (!is_undefined(_sh_layout) && variable_struct_exists(_sh_layout, "subnodes") && array_length(_sh_layout.subnodes) > 0) {
            _cur_sn = _sh_layout.subnodes[0];
            selected_subnode_id = _cur_sn.id;
        }
    }

    if (!is_undefined(_cur_sn)) {
        scr_draw_snes_panel(_dos_x, _dos_y, _dos_w, _dos_h, "STRONGHOLD SECTOR DOSSIER", make_color_rgb(255, 215, 60), true);

        // --- High-Impact Stronghold Spot Artwork Thumbnail ---
        var _thumb_x = _dos_x + 16;
        var _thumb_y = _dos_y + 34;
        var _thumb_w = _dos_w - 32;
        var _thumb_h = 62;

        var _loc_spr = -1;
        var _parent_t = scr_territory_get(active_stronghold_id);
        if (!is_undefined(_parent_t) && variable_struct_exists(_parent_t, "loc_sprite_name")) {
            _loc_spr = asset_get_index(_parent_t.loc_sprite_name);
        }
        if (_loc_spr == -1 || !sprite_exists(_loc_spr)) {
            _loc_spr = (_sh_layout.region == "MARS") ? spr_loc_mars_redoubt : spr_loc_earth_granite;
        }

        if (sprite_exists(_loc_spr)) {
            draw_set_color(make_color_rgb(10, 16, 24));
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + _thumb_w, _thumb_y + _thumb_h, false);
            draw_sprite_stretched(_loc_spr, 0, _thumb_x, _thumb_y, _thumb_w, _thumb_h);

            // Frame and Corner Brackets
            draw_set_color(make_color_rgb(255, 215, 60));
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + _thumb_w, _thumb_y + _thumb_h, true);
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + 16, _thumb_y + 4, false);
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + 4, _thumb_y + 16, false);
            draw_rectangle(_thumb_x + _thumb_w - 16, _thumb_y, _thumb_x + _thumb_w, _thumb_y + 4, false);
            draw_rectangle(_thumb_x + _thumb_w - 4, _thumb_y, _thumb_x + _thumb_w, _thumb_y + 16, false);

            // Surveillance Badge Overlay
            draw_set_color(make_color_rgb(12, 18, 28));
            draw_rectangle(_thumb_x + 6, _thumb_y + _thumb_h - 18, _thumb_x + 152, _thumb_y + _thumb_h - 3, false);
            draw_set_color(make_color_rgb(255, 215, 60));
            draw_rectangle(_thumb_x + 6, _thumb_y + _thumb_h - 18, _thumb_x + 152, _thumb_y + _thumb_h - 3, true);
            draw_set_color(make_color_rgb(255, 220, 90));
            draw_text_transformed(_thumb_x + 10, _thumb_y + _thumb_h - 16, "INFILTRATION FEED // SEC-02", 0.70, 0.70, 0);
        }

        // Subnode Name & Parent Stronghold (Scaled to fit without ANY cutoffs)
        var _content_y = _thumb_y + _thumb_h + 6;
        draw_set_color(make_color_rgb(255, 220, 90));
        draw_text_transformed(_dos_x + 16, _content_y, string_upper(_cur_sn.name), 0.85, 0.85, 0);
        draw_set_color(make_color_rgb(140, 175, 210));
        draw_text_transformed(_dos_x + 16, _content_y + 16, string_copy(_sh_layout.stronghold_name, 1, 28) + " // " + _cur_sn.sub_type, 0.72, 0.72, 0);

        // --- GARRISON BATTLEGROUP TAC-CARD ---
        var _gcard_y = _content_y + 34;
        var _gcard_h = 48;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_dos_x + 16, _gcard_y, _dos_x + _dos_w - 16, _gcard_y + _gcard_h, false);
        draw_set_color(make_color_rgb(40, 75, 115));
        draw_rectangle(_dos_x + 16, _gcard_y, _dos_x + _dos_w - 16, _gcard_y + _gcard_h, true);

        scr_draw_tactical_counter(_dos_x + 44, _gcard_y + 24, _cur_sn.controlling_faction, _cur_sn.unit_sprite_name, _cur_sn.stack_count, true, false, 1.0);

        draw_set_color(c_white);
        draw_text_transformed(_dos_x + 74, _gcard_y + 6, string_upper(_cur_sn.unit_label), 0.78, 0.78, 0);
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_text_transformed(_dos_x + 74, _gcard_y + 20, "SQUADRON STRENGTH: [" + string(_cur_sn.stack_count) + "] UNITS", 0.72, 0.72, 0);
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text_transformed(_dos_x + 74, _gcard_y + 33, _cur_sn.is_core ? "* PRIMARY HQ REACTOR" : "FORWARD DEFENSE PERIMETER", 0.70, 0.70, 0);

        // Controller Box
        var _box_y = _gcard_y + 54;
        var _f_col = make_color_rgb(60, 140, 255);
        var _owner_name = "Federal Terran Garrison";
        if (_cur_sn.controlling_faction == "pmc") {
            _f_col = make_color_rgb(255, 215, 60);
            _owner_name = "PMC Vanguard (Player)";
        } else if (_cur_sn.controlling_faction == "faction_b") {
            _f_col = make_color_rgb(40, 220, 180);
            _owner_name = "Colony Liberation League";
        } else if (_cur_sn.controlling_faction == "faction_c") {
            _f_col = make_color_rgb(255, 140, 40);
            _owner_name = "Kurogane Zaibatsu";
        }

        draw_set_color(make_color_rgb(14, 22, 32));
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + _dos_w - 16, _box_y + 38, false);
        draw_set_color(_f_col);
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + _dos_w - 16, _box_y + 38, true);
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + 20, _box_y + 38, false);

        draw_set_color(_f_col);
        draw_text_transformed(_dos_x + 24, _box_y + 5, "CONTROLLER: " + _owner_name, 0.74, 0.74, 0);
        draw_set_color(make_color_rgb(80, 255, 140));
        draw_text_transformed(_dos_x + 24, _box_y + 20, "BASE SECTOR FORTIFICATION BONUS: +" + string(_cur_sn.defense_rating) + " DEF", 0.72, 0.72, 0);

        // Fortification Rating Bar
        var _def_y = _box_y + 44;
        draw_set_color(make_color_rgb(200, 220, 245));
        draw_text_transformed(_dos_x + 16, _def_y, "PERIMETER FORTIFICATION: " + string(_cur_sn.defense_rating) + " / 100", 0.74, 0.74, 0);

        var _dbar_w = _dos_w - 32;
        draw_set_color(make_color_rgb(20, 28, 40));
        draw_rectangle(_dos_x + 16, _def_y + 15, _dos_x + 16 + _dbar_w, _def_y + 23, false);
        var _dfill = floor(_dbar_w * (_cur_sn.defense_rating / 100.0));
        draw_set_color(make_color_rgb(255, 215, 60));
        draw_rectangle(_dos_x + 16, _def_y + 15, _dos_x + 16 + _dfill, _def_y + 23, false);
        draw_set_color(make_color_rgb(50, 80, 120));
        draw_rectangle(_dos_x + 16, _def_y + 15, _dos_x + 16 + _dbar_w, _def_y + 23, true);

        // Tactical Description Brief
        var _f_alert_y = _def_y + 28;
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text_ext_transformed(_dos_x + 16, _f_alert_y, _cur_sn.desc, 13, floor((_dos_w - 32) / 0.70), 0.70, 0.70, 0);

        // --- DIRECT ACTIONS (Anchored to bottom) ---
        var _act_w = _dos_w - 32;
        var _act_y = _dos_y + _dos_h - 78;
        var _sort_sec_y = _dos_y + _dos_h - 40;

        // Fortify Subnode
        var _fort_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _act_w && _my >= _act_y && _my <= _act_y + 32);
        if (_fort_hov && _click) {
            _cur_sn.defense_rating = min(100, _cur_sn.defense_rating + 10);
            show_toast(">> SUBNODE FORTIFIED (+10 DEF) >>", make_color_rgb(80, 240, 140));
            scr_audio_play_ui("confirm");
        }
        scr_draw_snes_button(_dos_x + 16, _act_y, _act_w, 32, "FORTIFY PERIMETER (+10 DEF)", _fort_hov, false, make_color_rgb(80, 240, 140));

        // Sortie Combat Squad Here
        var _sort_sec_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _act_w && _my >= _sort_sec_y && _my <= _sort_sec_y + 34);
        if (_sort_sec_hov && _click && room_exists(rm_combat)) {
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.active_combat_context = {
                    sector_id: _cur_sn.id,
                    sector_name: _cur_sn.name,
                    region: "EARTH",
                    subregion: "Granite Deep Stronghold",
                    controlling_faction: _cur_sn.controlling_faction,
                    defense_rating: _cur_sn.defense_rating,
                    garrison_unit: _cur_sn.unit_label,
                    is_invasion: (_cur_sn.controlling_faction != "pmc"),
                    origin_base_id: active_stronghold_id
                };
            }
            scr_audio_play_ui("confirm");
            room_goto(rm_combat);
        }
        var _fat_cnt = get_fatigued_sortie_count();
        var _dep_lbl = (_fat_cnt > 0) ? (">> DEPLOY SQUAD [" + string(_fat_cnt) + " FATIGUED!] <<") : ">> DEPLOY SQUAD TO SECTOR <<";
        var _dep_col = (_fat_cnt > 0) ? make_color_rgb(255, 175, 60) : make_color_rgb(255, 100, 100);
        scr_draw_snes_button(_dos_x + 16, _sort_sec_y, _act_w, 34, _dep_lbl, _sort_sec_hov, false, _dep_col);
    }
} else {
    if (selected_territory_id == "pmc_flagship_hephaestus") {
        scr_draw_snes_panel(_dos_x, _dos_y, _dos_w, _dos_h, "PMC FLAGSHIP COMMAND DECK", make_color_rgb(255, 215, 60), true);

        var _thumb_x = _dos_x + 16;
        var _thumb_y = _dos_y + 34;
        var _thumb_w = _dos_w - 32;
        var _thumb_h = 122;

        var _f_spr = spr_loc_war_room;
        if (!sprite_exists(_f_spr)) _f_spr = spr_loc_hangar_bay;
        if (sprite_exists(_f_spr)) {
            draw_set_color(make_color_rgb(10, 16, 24));
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + _thumb_w, _thumb_y + _thumb_h, false);
            draw_sprite_stretched(_f_spr, 0, _thumb_x, _thumb_y, _thumb_w, _thumb_h);

            draw_set_color(make_color_rgb(255, 215, 60));
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + _thumb_w, _thumb_y + _thumb_h, true);

            draw_set_color(make_color_rgb(12, 18, 28));
            draw_rectangle(_thumb_x + 8, _thumb_y + _thumb_h - 22, _thumb_x + 190, _thumb_y + _thumb_h - 4, false);
            draw_set_color(make_color_rgb(255, 215, 60));
            draw_rectangle(_thumb_x + 8, _thumb_y + _thumb_h - 22, _thumb_x + 190, _thumb_y + _thumb_h - 4, true);
            draw_text(_thumb_x + 12, _thumb_y + _thumb_h - 19, "WARSHIP BRIDGE // USN-X");

            var _fs_ph = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_campaign_phase_status"))
                ? obj_GameManager.get_campaign_phase_status()
                : { phase_num: 1, phase_name: "SURVIVAL & FOUNDATION" };
            var _fs_ph_bx = _thumb_x + _thumb_w - 92;
            var _fs_ph_by = _thumb_y + 4;
            var _fs_ph_hov = point_in_rectangle(_mx, _my, _fs_ph_bx, _fs_ph_by, _thumb_x + _thumb_w - 4, _fs_ph_by + 16);
            if (_fs_ph_hov && _click) {
                war_ledger_open = true;
                war_ledger_view = "HORIZON";
                scr_audio_play_ui("tab");
            }
            draw_set_color(_fs_ph_hov ? make_color_rgb(26, 48, 72) : make_color_rgb(12, 18, 28));
            draw_rectangle(_fs_ph_bx, _fs_ph_by, _thumb_x + _thumb_w - 4, _fs_ph_by + 16, false);
            draw_set_color(make_color_rgb(255, 215, 75));
            draw_rectangle(_fs_ph_bx, _fs_ph_by, _thumb_x + _thumb_w - 4, _fs_ph_by + 16, true);
            draw_text_transformed(_fs_ph_bx + 6, _fs_ph_by + 2, "PHASE " + string(_fs_ph.phase_num) + "/3", 0.68, 0.68, 0);
        }

        var _content_y = _thumb_y + _thumb_h + 8;
        draw_set_color(make_color_rgb(255, 220, 90));
        draw_text(_dos_x + 16, _content_y, "USN-X HEPHAESTUS");
        draw_set_color(make_color_rgb(140, 200, 255));
        draw_text(_dos_x + 16, _content_y + 18, "PRE-WAR EXPERIMENTAL FOUNDRY DREADNOUGHT");

        // Flagship Tac-Card
        var _gcard_y = _content_y + 36;
        var _gcard_h = 64;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_dos_x + 16, _gcard_y, _dos_x + _dos_w - 16, _gcard_y + _gcard_h, false);
        draw_set_color(make_color_rgb(210, 160, 40));
        draw_rectangle(_dos_x + 16, _gcard_y, _dos_x + _dos_w - 16, _gcard_y + _gcard_h, true);

        if (sprite_exists(spr_mini_ship_hephaestus)) {
            draw_sprite_ext(spr_mini_ship_hephaestus, 0, _dos_x + 46, _gcard_y + 32, 1.0, 1.0, 0, c_white, 1.0);
        } else if (sprite_exists(spr_mini_veh_dropship)) {
            draw_sprite_stretched(spr_mini_veh_dropship, 0, _dos_x + 22, _gcard_y + 10, 48, 48);
        }

        var _gm_f = instance_exists(obj_GameManager) ? obj_GameManager : undefined;
        var _fs_data = (!is_undefined(_gm_f) && variable_struct_exists(_gm_f, "flagship")) ? _gm_f.flagship : undefined;

        draw_set_color(c_white);
        draw_text(_dos_x + 82, _gcard_y + 8, "PMC FLAGSHIP COMMAND");
        draw_set_color(make_color_rgb(0, 240, 255));
        var _cur_sph = !is_undefined(_fs_data) ? string_upper(_fs_data.current_sphere) : "EARTH SPHERE";
        draw_text(_dos_x + 82, _gcard_y + 24, "STATION: " + _cur_sph);
        draw_set_color(make_color_rgb(80, 255, 140));
        draw_text(_dos_x + 82, _gcard_y + 42, "HULL INTEGRITY: 100% [8,500 HP]");

        // Sovereign Banner Box
        var _box_y = _content_y + 108;
        draw_set_color(make_color_rgb(14, 22, 32));
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + _dos_w - 16, _box_y + 44, false);
        draw_set_color(make_color_rgb(255, 215, 60));
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + _dos_w - 16, _box_y + 44, true);
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + 20, _box_y + 44, false);

        draw_set_color(make_color_rgb(255, 220, 80));
        var _role_txt = "ROLE: MOBILE PMC HEADQUARTERS & FOUNDRY";
        draw_text_transformed(_dos_x + 24, _box_y + 6, _role_txt, min(0.76, (_dos_w - 44) / max(1, string_width(_role_txt))), 0.76, 0);
        draw_set_color(make_color_rgb(100, 240, 255));
        var _fab_t = !is_undefined(_fs_data) ? _fs_data.upgrades.fabrication_tier : 1;
        var _min_t = !is_undefined(_fs_data) ? _fs_data.upgrades.mining_tier : 1;
        var _harv_txt = "FABRICATION TIER " + string(_fab_t) + " // HARVEST BOOST: +" + string(_min_t * 25) + "%";
        draw_text_transformed(_dos_x + 24, _box_y + 24, _harv_txt, min(0.76, (_dos_w - 44) / max(1, string_width(_harv_txt))), 0.76, 0);

        // Strategic Description -> Live Mobile HQ Telemetry (Docked Sector, Fuel, Threat)
        var _lore_box_y = _box_y + 52;
        draw_set_color(make_color_rgb(14, 20, 30));
        draw_rectangle(_dos_x + 16, _lore_box_y, _dos_x + _dos_w - 16, _lore_box_y + 92, false);
        draw_set_color(make_color_rgb(40, 70, 100));
        draw_rectangle(_dos_x + 16, _lore_box_y, _dos_x + _dos_w - 16, _lore_box_y + 92, true);
        var _dk_t = (!is_undefined(_fs_data) && variable_struct_exists(_fs_data, "current_sector_id")) ? scr_territory_get(_fs_data.current_sector_id) : undefined;
        var _dk_nm = !is_undefined(_dk_t) ? string_upper(_dk_t.name) : "EARTH ORBIT";
        var _trit_f = !is_undefined(_gm_f) ? _gm_f.get_raw_material("mat_tritium") : 0;
        var _ithr = (!is_undefined(_fs_data) && variable_struct_exists(_fs_data, "interception_threat")) ? _fs_data.interception_threat : 0;
        var _dk_line = "DOCKED: " + _dk_nm;
        draw_set_color(make_color_rgb(200, 220, 245));
        draw_text_transformed(_dos_x + 22, _lore_box_y + 8, _dk_line, min(0.76, (_dos_w - 44) / max(1, string_width(_dk_line))), 0.76, 0);
        var _fuel_line = "TRITIUM FUEL: " + string(_trit_f) + "x | MOVE: " + ((!is_undefined(_fs_data) && _fs_data.moved_this_turn) ? "USED" : "READY (1-2 HOPS)");
        draw_set_color(make_color_rgb(110, 235, 255));
        draw_text_transformed(_dos_x + 22, _lore_box_y + 26, _fuel_line, min(0.70, (_dos_w - 44) / max(1, string_width(_fuel_line))), 0.70, 0);
        var _thr_line = "HOSTILE INTERCEPTION THREAT: " + string(_ithr) + "%";
        draw_set_color(_ithr >= 75 ? make_color_rgb(255, 85, 85) : make_color_rgb(255, 200, 80));
        draw_text_transformed(_dos_x + 22, _lore_box_y + 46, _thr_line, min(0.70, (_dos_w - 44) / max(1, string_width(_thr_line))), 0.70, 0);
        var _tb_w = _dos_w - 48;
        draw_set_color(make_color_rgb(24, 18, 22));
        draw_rectangle(_dos_x + 22, _lore_box_y + 64, _dos_x + 22 + _tb_w, _lore_box_y + 74, false);
        draw_set_color(_ithr >= 75 ? make_color_rgb(255, 70, 70) : make_color_rgb(255, 185, 60));
        draw_rectangle(_dos_x + 22, _lore_box_y + 64, _dos_x + 22 + floor(_tb_w * (_ithr / 100.0)), _lore_box_y + 74, false);
        draw_set_color(make_color_rgb(70, 95, 130));
        draw_rectangle(_dos_x + 22, _lore_box_y + 64, _dos_x + 22 + _tb_w, _lore_box_y + 74, true);

        // Action Buttons: Siege Defense / Boarding Defense / Emergency Fuel Siphon / Flagship Deck
        var _btn_y = _dos_y + _dos_h - 102;
        var _btn_w = _dos_w - 32;
        var _dos_under_siege = (!is_undefined(_fs_data) && (_fs_data[$ "under_siege"] ?? false));
        if (_dos_under_siege) {
            var _sd_fid = string(_fs_data[$ "siege_attacker"] ?? "faction_a");
            var _sd_fnm = string(_fs_data[$ "siege_attacker_name"] ?? format_display_label(_sd_fid));
            var _sd_hov = point_in_rectangle(_mx, _my, _dos_x + 16, _btn_y, _dos_x + 16 + _btn_w, _btn_y + 40);
            if (_sd_hov && _click && room_exists(rm_combat)) {
                obj_GameManager.active_combat_context = {
                    sector_id: _fs_data.current_sector_id,
                    sector_name: "USN-X HEPHAESTUS // EXTERIOR HULL",
                    region: "SPACE",
                    subregion: "Flagship Exterior Hull",
                    controlling_faction: _sd_fid,
                    defense_rating: 95,
                    garrison_unit: _sd_fnm + " Boarding Armada",
                    is_invasion: false,
                    is_flagship_siege: true,
                    mission_objective: "ELIMINATE",
                    origin_base_id: _fs_data.current_sector_id
                };
                scr_audio_play_ui("confirm");
                scr_audio_play_location_bgm("flagship_siege");
                room_goto(rm_combat);
            }
            scr_draw_snes_button(_dos_x + 16, _btn_y, _btn_w, 40, ">> ! UNDER SIEGE ! DEPLOY HULL DEFENSE <<", _sd_hov, false, make_color_rgb(255, 65, 65));
        } else if (!is_undefined(_fs_data) && variable_struct_exists(_fs_data, "boarding_alert") && _fs_data.boarding_alert) {
            var _bd_hov = point_in_rectangle(_mx, _my, _dos_x + 16, _btn_y, _dos_x + 16 + _btn_w, _btn_y + 40);
            if (_bd_hov && _click && room_exists(rm_combat)) {
                _fs_data.boarding_alert = false;
                _fs_data.interception_threat = 0;
                obj_GameManager.active_combat_context = {
                    sector_id: _fs_data.current_sector_id,
                    sector_name: "USN-X HEPHAESTUS // BOARDING DEFENSE",
                    region: "SPACE",
                    subregion: "Orbital Interception",
                    controlling_faction: "faction_c",
                    defense_rating: 35,
                    garrison_unit: "Syndicate Raider Boarding Party",
                    is_invasion: false,
                    mission_objective: "HOLD_LINE",
                    recon_active: true,
                    sabotaged_active: false,
                    origin_base_id: _fs_data.current_sector_id
                };
                scr_audio_play_location_bgm("boarding");
                room_goto(rm_combat);
            }
            scr_draw_snes_button(_dos_x + 16, _btn_y, _btn_w, 40, ">> REPEL PIRATE BOARDERS! <<", _bd_hov, false, make_color_rgb(255, 75, 75));
        } else {
            var _btn1_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _btn_w && _my >= _btn_y && _my <= _btn_y + 38);
            if (_btn1_hov && _click && !is_undefined(_gm_f)) {
                _gm_f.emergency_fuel_siphon();
                show_toast("EMERGENCY SIPHON: +2x Tritium Fuel gathered (1 day elapsed).", c_aqua);
            }
            scr_draw_snes_button(_dos_x + 16, _btn_y, _btn_w, 38, "EMERGENCY FUEL SIPHON (+2 FUEL / END TURN)", _btn1_hov, false, make_color_rgb(80, 220, 255));
        }

        var _btn2_y = _btn_y + 46;
        var _btn2_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _btn_w && _my >= _btn2_y && _my <= _btn2_y + 38);
        if (_btn2_hov && _click) {
            active_tab = 4;
            flagship_subtab = 0;
            scr_audio_play_ui("confirm");
        }
        scr_draw_snes_button(_dos_x + 16, _btn2_y, _btn_w, 38, ">> ENTER FLAGSHIP UPGRADES (TAB 5) >>", _btn2_hov, false, make_color_rgb(255, 215, 60));
    } else {
        var _cur_t = scr_territory_get(selected_territory_id);
        if (is_undefined(_cur_t)) {
            var _fallback_list = scr_territory_get_by_region(_region_str);
            if (array_length(_fallback_list) > 0) {
                _cur_t = _fallback_list[0];
                selected_territory_id = _cur_t.id;
            }
        }

    if (!is_undefined(_cur_t)) {
        scr_draw_snes_panel(_dos_x, _dos_y, _dos_w, _dos_h, "TACTICAL SECTOR DOSSIER", make_color_rgb(100, 200, 255), true);

        // --- High-Impact Location Spot Artwork Thumbnail ---
        var _thumb_x = _dos_x + 16;
        var _thumb_y = _dos_y + 26;
        var _thumb_w = _dos_w - 32;
        var _thumb_h = 68;

        var _loc_spr = -1;
        if (variable_struct_exists(_cur_t, "loc_sprite_name")) {
            _loc_spr = asset_get_index(_cur_t.loc_sprite_name);
        }
        if (_loc_spr == -1 || !sprite_exists(_loc_spr)) {
            _loc_spr = spr_loc_colony_cylinder;
        }

        if (sprite_exists(_loc_spr)) {
            draw_set_color(make_color_rgb(10, 16, 24));
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + _thumb_w, _thumb_y + _thumb_h, false);
            draw_sprite_stretched(_loc_spr, 0, _thumb_x, _thumb_y, _thumb_w, _thumb_h);

            // Frame and Corner Brackets
            draw_set_color(make_color_rgb(0, 220, 255));
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + _thumb_w, _thumb_y + _thumb_h, true);
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + 16, _thumb_y + 4, false);
            draw_rectangle(_thumb_x, _thumb_y, _thumb_x + 4, _thumb_y + 16, false);
            draw_rectangle(_thumb_x + _thumb_w - 16, _thumb_y, _thumb_x + _thumb_w, _thumb_y + 4, false);
            draw_rectangle(_thumb_x + _thumb_w - 4, _thumb_y, _thumb_x + _thumb_w, _thumb_y + 16, false);

            // Surveillance Badge Overlay + Compact Phase Horizon Badge
            draw_set_color(make_color_rgb(12, 18, 28));
            draw_rectangle(_thumb_x + 6, _thumb_y + _thumb_h - 18, _thumb_x + 152, _thumb_y + _thumb_h - 3, false);
            draw_set_color(make_color_rgb(0, 240, 255));
            draw_rectangle(_thumb_x + 6, _thumb_y + _thumb_h - 18, _thumb_x + 152, _thumb_y + _thumb_h - 3, true);
            draw_set_color(make_color_rgb(0, 240, 255));
            draw_text_transformed(_thumb_x + 10, _thumb_y + _thumb_h - 16, "RECON TELEMETRY // SEC-01", 0.70, 0.70, 0);

            var _dos_ph = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_campaign_phase_status"))
                ? obj_GameManager.get_campaign_phase_status()
                : { phase_num: 1, phase_name: "SURVIVAL & FOUNDATION" };
            var _ph_bx0 = _thumb_x + _thumb_w - 92;
            var _ph_by0 = _thumb_y + 4;
            var _ph_hov0 = point_in_rectangle(_mx, _my, _ph_bx0, _ph_by0, _thumb_x + _thumb_w - 4, _ph_by0 + 16);
            if (_ph_hov0 && _click) {
                war_ledger_open = true;
                war_ledger_view = "HORIZON";
                scr_audio_play_ui("tab");
            }
            draw_set_color(_ph_hov0 ? make_color_rgb(26, 48, 72) : make_color_rgb(12, 18, 28));
            draw_rectangle(_ph_bx0, _ph_by0, _thumb_x + _thumb_w - 4, _ph_by0 + 16, false);
            draw_set_color(make_color_rgb(255, 215, 75));
            draw_rectangle(_ph_bx0, _ph_by0, _thumb_x + _thumb_w - 4, _ph_by0 + 16, true);
            draw_text_transformed(_ph_bx0 + 6, _ph_by0 + 2, "PHASE " + string(_dos_ph.phase_num) + "/3", 0.68, 0.68, 0);
        }

        // Sector Name & Subregion (Scaled to fit container without ANY cutoffs)
        var _content_y = _thumb_y + _thumb_h + 6;
        draw_set_color(make_color_rgb(255, 220, 90));
        draw_text_transformed(_dos_x + 16, _content_y, string_upper(_cur_t.name), 0.85, 0.85, 0);
        draw_set_color(make_color_rgb(140, 175, 210));
        draw_text_transformed(_dos_x + 16, _content_y + 16, _cur_t.region + " // " + _cur_t.subregion, 0.72, 0.72, 0);

        // --- GARRISON BATTLEGROUP TAC-CARD ---
        var _gcard_y = _content_y + 34;
        var _gcard_h = 48;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_dos_x + 16, _gcard_y, _dos_x + _dos_w - 16, _gcard_y + _gcard_h, false);
        draw_set_color(make_color_rgb(40, 75, 115));
        draw_rectangle(_dos_x + 16, _gcard_y, _dos_x + _dos_w - 16, _gcard_y + _gcard_h, true);

        var _cur_g_spec = scr_territory_get_garrison_spec(_cur_t);
        scr_draw_tactical_counter(_dos_x + 44, _gcard_y + 24, _cur_t.controlling_faction, _cur_g_spec.unit_sprite_name, _cur_g_spec.stack_count, true, false, 1.0);

        draw_set_color(c_white);
        draw_text_transformed(_dos_x + 74, _gcard_y + 6, string_upper(_cur_g_spec.unit_label), 0.78, 0.78, 0);
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_text_transformed(_dos_x + 74, _gcard_y + 20, "SQUADRON STRENGTH: [" + string(_cur_g_spec.stack_count) + "] UNITS", 0.72, 0.72, 0);
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text_transformed(_dos_x + 74, _gcard_y + 33, string_copy(_cur_t.garrison_unit, 1, 32), 0.70, 0.70, 0);

        // Controlling Faction Identification
        var _owner_name = "Independent";
        var _f_col = make_color_rgb(60, 140, 255);
        if (_cur_t.controlling_faction == "pmc") {
            _owner_name = "PMC Sovereign Dominion (Player)";
            _f_col = make_color_rgb(255, 215, 60);
        } else if (!is_undefined(_fm) && variable_struct_exists(_fm.factions, _cur_t.controlling_faction)) {
            var _fentry = variable_struct_get(_fm.factions, _cur_t.controlling_faction);
            if (!is_undefined(_fentry)) {
                _owner_name = _fentry.name + " (" + _fentry.short_name + ")";
            }
            if (_cur_t.controlling_faction == "faction_b") _f_col = make_color_rgb(40, 220, 180);
            else if (_cur_t.controlling_faction == "faction_c") _f_col = make_color_rgb(255, 140, 40);
            else if (_cur_t.controlling_faction == "faction_d") _f_col = make_color_rgb(180, 90, 240);
            else if (_cur_t.controlling_faction == "faction_e") _f_col = make_color_rgb(120, 130, 240);
            else if (_cur_t.controlling_faction == "faction_f") _f_col = make_color_rgb(240, 60, 60);
        }

        // Sovereign Banner Box
        var _box_y = _gcard_y + 54;
        draw_set_color(make_color_rgb(14, 22, 32));
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + _dos_w - 16, _box_y + 38, false);
        draw_set_color(_f_col);
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + _dos_w - 16, _box_y + 38, true);
        draw_rectangle(_dos_x + 16, _box_y, _dos_x + 20, _box_y + 38, false);

        draw_set_color(_f_col);
        draw_text_transformed(_dos_x + 24, _box_y + 5, "CONTROLLER: " + _owner_name, 0.74, 0.74, 0);
        var _sup_bon = scr_territory_get_supply_bonus_pct(_cur_t);
        var _ext_lvl = variable_struct_exists(_cur_t, "extractor_level") ? _cur_t.extractor_level : 0;
        var _ext_bon = _ext_lvl * 25;
        var _tot_bon = _sup_bon + _ext_bon;
        var _sup_str = (_tot_bon > 0) ? (" [+" + string(_tot_bon) + "% ORE]") : "";
        draw_set_color(make_color_rgb(80, 255, 140));
        draw_text_transformed(_dos_x + 24, _box_y + 20, "DAILY YIELD: +" + string(_cur_t.daily_credits) + " Cr / +" + string(_cur_t.daily_materials) + "kg " + string_upper(_cur_t.material_type) + _sup_str, 0.72, 0.72, 0);

        // Fortification Rating Bar
        var _def_y = _box_y + 44;
        draw_set_color(make_color_rgb(200, 220, 245));
        draw_text_transformed(_dos_x + 16, _def_y, "DEFENSE FORTIFICATION: " + string(_cur_t.defense_rating) + " / 100", 0.74, 0.74, 0);

        var _dbar_w = _dos_w - 32;
        draw_set_color(make_color_rgb(20, 28, 40));
        draw_rectangle(_dos_x + 16, _def_y + 15, _dos_x + 16 + _dbar_w, _def_y + 23, false);
        var _dfill = floor(_dbar_w * (_cur_t.defense_rating / 100.0));
        draw_set_color(make_color_rgb(0, 220, 255));
        draw_rectangle(_dos_x + 16, _def_y + 15, _dos_x + 16 + _dfill, _def_y + 23, false);
        draw_set_color(make_color_rgb(50, 80, 120));
        draw_rectangle(_dos_x + 16, _def_y + 15, _dos_x + 16 + _dbar_w, _def_y + 23, true);

        // Frontline Combat Alert & Adjacent Hostile Threat Readout (A2)
        var _is_front = scr_territory_is_frontline(_cur_t.id);
        var _adj_hostiles = 0;
        if (variable_struct_exists(_cur_t, "connected_ids")) {
            for (var hi = 0; hi < array_length(_cur_t.connected_ids); hi++) {
                var _nt = scr_territory_get(_cur_t.connected_ids[hi]);
                if (!is_undefined(_nt) && _nt.controlling_faction != _cur_t.controlling_faction) _adj_hostiles++;
            }
        }
        var _f_alert_y = _def_y + 28;
        var _threat_str = (_is_front && _cur_t.controlling_faction == "pmc") ? ("! THREAT: CRITICAL (" + string(_adj_hostiles) + " ADJACENT HOSTILE)") : (_is_front ? "* CONTESTED FRONTLINE BATTLEGROUND" : "+ SECURE TERRITORIAL SECTOR");
        if (_is_front && instance_exists(obj_NemesisManager) && variable_instance_exists(obj_NemesisManager, "active_nemeses") && array_length(obj_NemesisManager.active_nemeses) > 0) {
            var _amb_pct = min(45, 5 + array_length(obj_NemesisManager.active_nemeses) * 3);
            _threat_str += " | AMBUSH: " + string(_amb_pct) + "%";
        }
        draw_set_color(_is_front ? make_color_rgb(255, 80, 80) : make_color_rgb(80, 220, 140));
        draw_text_transformed(_dos_x + 16, _f_alert_y, _threat_str, 0.70, 0.70, 0);

        // Tactical Lore Brief & Strategic Asset (Dynamic height so Strategic Asset never collides with lore)
        var _lore_wrap_w = floor((_dos_w - 32) / 0.70);
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text_ext_transformed(_dos_x + 16, _f_alert_y + 16, _cur_t.lore_brief, 14, _lore_wrap_w, 0.70, 0.70, 0);
        var _lore_h = ceil(string_height_ext(_cur_t.lore_brief, 14, _lore_wrap_w) * 0.70);

        draw_set_color(make_color_rgb(255, 215, 80));
        draw_text_ext_transformed(_dos_x + 16, _f_alert_y + 22 + _lore_h, "Strategic Asset: " + _cur_t.strategic_value, 14, _lore_wrap_w, 0.70, 0.70, 0);

        // Sector Holder Manpower & Conscription Law Readout
        if (!is_undefined(_fm) && variable_instance_exists(_fm, "war_demographics") && variable_struct_exists(_fm.war_demographics, _cur_t.controlling_faction)) {
            var _swd = variable_struct_get(_fm.war_demographics, _cur_t.controlling_faction);
            var _law_y = _f_alert_y + 40 + _lore_h;
            draw_set_color(_swd.conscription_lvl >= 3 ? make_color_rgb(255, 95, 85) : make_color_rgb(130, 220, 255));
            draw_text_transformed(_dos_x + 16, _law_y, "MANPOWER: " + _fm.format_pop_m(_swd.mp_m) + " | " + _fm.get_conscription_label(_swd.conscription_lvl), 0.66, 0.66, 0);
        }

        // --- SECTOR DIRECT ACTIONS (UI Redesign Pass 3: 1 Clear Primary CTA + [+ SECTOR OPS] Drawer) ---
        var _act_w = _dos_w - 32;
        var _has_stronghold = (variable_struct_exists(_cur_t, "is_major_stronghold") && _cur_t.is_major_stronghold);

        var _sort_sec_y = _dos_y + _dos_h - 40;  // Y: 618 (Primary CTA at bottom)
        var _ops_tog_y  = _dos_y + _dos_h - 70;  // Y: 588 ([+ SECTOR OPS] drawer toggle)

        var _wm_ops_lbl = warmap_ops_open
            ? "[- HIDE SECTOR OPS]"
            : (_cur_t.controlling_faction == "pmc" ? "[+ SECTOR OPS: FORTIFY / OUTPOST / ORDER]" : "[+ SECTOR OPS: RECON / SABOTAGE / INVADE]");
        var _wm_tog_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _act_w && _my >= _ops_tog_y && _my <= _ops_tog_y + 24);
        if (_wm_tog_hov && _click) {
            warmap_ops_open = !warmap_ops_open;
            scr_audio_play_ui("tab");
        }
        scr_draw_snes_button(_dos_x + 16, _ops_tog_y, _act_w, 24, _wm_ops_lbl, _wm_tog_hov, warmap_ops_open, make_color_rgb(110, 195, 240));

        if (warmap_ops_open) {
            var _act_y    = _ops_tog_y - 38;
            var _sh_btn_y = _ops_tog_y - 74;
            var _ops_top_y = _has_stronghold ? (_sh_btn_y - 42) : (_sh_btn_y - 8);
            // Opaque dark drawer backdrop so expanded buttons never visually clash with sector lore
            draw_set_color(make_color_rgb(10, 16, 26));
            draw_rectangle(_dos_x + 10, _ops_top_y, _dos_x + _dos_w - 10, _ops_tog_y - 2, false);
            draw_set_color(make_color_rgb(65, 130, 185));
            draw_rectangle(_dos_x + 10, _ops_top_y, _dos_x + _dos_w - 10, _ops_tog_y - 2, true);

            if (_has_stronghold) {
                var _sh_btn_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _act_w && _my >= _sh_btn_y && _my <= _sh_btn_y + 30);
                if (_sh_btn_hov && _click) {
                    if (active_stronghold_id != _cur_t.id) {
                        stronghold_terrain_grid = undefined;
                        stronghold_hex_units = [];
                        stronghold_fog_grid = undefined;
                        stronghold_victory_acknowledged = false;
                        stronghold_victory_claimed = false;
                        stronghold_victory_modal_open = false;
                    }
                    earth_view_mode = "STRONGHOLD";
                    active_stronghold_id = _cur_t.id;
                    var _target_sh = scr_stronghold_get_layout(_cur_t.id);
                    selected_subnode_id = (array_length(_target_sh.subnodes) > 0) ? _target_sh.subnodes[0].id : "";
                    scr_audio_play_ui("confirm");
                    scr_audio_play_location_bgm("combat");
                }
                scr_draw_snes_button(_dos_x + 16, _sh_btn_y, _act_w, 30, "ENTER BASE MAP (HEX THEATER) >>", _sh_btn_hov, false, make_color_rgb(255, 215, 60));
            }

            if (_cur_t.controlling_faction == "pmc") {
                // Dispatch Squadron Order Button
                var _disp_y = _has_stronghold ? (_sh_btn_y - 34) : _sh_btn_y;
                var _disp_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _act_w && _my >= _disp_y && _my <= _disp_y + 30);
                if (_disp_hov && _click) {
                    order_dispatch_mode = !order_dispatch_mode;
                    order_origin_id = _cur_t.id;
                    scr_audio_play_ui(order_dispatch_mode ? "confirm" : "cancel");
                }
                scr_draw_snes_button(_dos_x + 16, _disp_y, _act_w, 30, order_dispatch_mode ? "CANCEL DISPATCH MODE" : "DISPATCH SQUADRON ORDER", _disp_hov, order_dispatch_mode, make_color_rgb(0, 240, 255));

                // Fortify Sector & Upgrade Extractor Buttons (G1)
                var _half_w = floor((_act_w - 8) * 0.5);
                var _fort_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _half_w && _my >= _act_y && _my <= _act_y + 32);
                if (_fort_hov && _click) {
                    scr_territory_fortify(_cur_t.id);
                }
                scr_draw_snes_button(_dos_x + 16, _act_y, _half_w, 32, "FORTIFY (+10 DEF: 25K)", _fort_hov, false, make_color_rgb(80, 240, 140));

                var _ext_x = _dos_x + 16 + _half_w + 8;
                var _ext_hov = (_mx >= _ext_x && _mx <= _ext_x + _half_w && _my >= _act_y && _my <= _act_y + 32);
                var _cur_ext = variable_struct_exists(_cur_t, "extractor_level") ? _cur_t.extractor_level : 0;
                if (_ext_hov && _click) {
                    scr_territory_upgrade_extractor(_cur_t.id);
                }
                scr_draw_snes_button(_ext_x, _act_y, _half_w, 32, (_cur_ext >= 3) ? "OUTPOST [MAX LVL 3]" : ("OUTPOST L" + string(_cur_ext + 1) + " (+25% ORE)"), _ext_hov, false, make_color_rgb(255, 200, 70));
            } else {
                // Strategic Pre-Sortie Operations: Orbital Recon (8K) & Supply Sabotage (12K)
                var _ops_y = _has_stronghold ? (_sh_btn_y - 34) : _sh_btn_y;
                var _ops_hw = floor((_act_w - 8) * 0.5);
                var _has_rec = variable_struct_exists(_cur_t, "recon_active") && _cur_t.recon_active;
                var _has_sab = variable_struct_exists(_cur_t, "sabotaged_active") && _cur_t.sabotaged_active;
                var _rec_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _ops_hw && _my >= _ops_y && _my <= _ops_y + 30);
                if (_rec_hov && _click) scr_territory_orbital_recon(_cur_t.id);
                scr_draw_snes_button(_dos_x + 16, _ops_y, _ops_hw, 30, _has_rec ? "RECON: ON (+10%)" : "RECON (8K)", _rec_hov, _has_rec, _has_rec ? make_color_rgb(80, 230, 180) : make_color_rgb(90, 190, 255));

                var _sab_x = _dos_x + 16 + _ops_hw + 8;
                var _sab_hov = (_mx >= _sab_x && _mx <= _sab_x + _ops_hw && _my >= _ops_y && _my <= _ops_y + 30);
                if (_sab_hov && _click) scr_territory_sabotage_supply(_cur_t.id);
                scr_draw_snes_button(_sab_x, _ops_y, _ops_hw, 30, _has_sab ? "SABOTAGED (-15% HP)" : "SABOTAGE (12K)", _sab_hov, _has_sab, _has_sab ? make_color_rgb(255, 190, 70) : make_color_rgb(255, 130, 70));

                // Hostile Sector Invasion Assault Button with Smart Adjacent Base Routing
                var _raid_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _act_w && _my >= _act_y && _my <= _act_y + 32);
                if (_raid_hov && _click) {
                    var _adj_pmc = scr_territory_get_adjacent_pmc_base(_cur_t.id);
                    if (_adj_pmc != "") {
                        order_origin_id = _adj_pmc;
                        order_target_id = _cur_t.id;
                        order_operation_type = "ASSAULT";
                        order_modal_active = true;
                        scr_audio_play_ui("confirm");
                    } else {
                        show_toast("CANNOT INVADE: NO CONNECTED PMC STAGING BASE! ADVANCE STEP-BY-STEP.", make_color_rgb(255, 140, 40));
                        scr_audio_play_ui("cancel");
                    }
                }
                scr_draw_snes_button(_dos_x + 16, _act_y, _act_w, 32, "STRATEGIC INVASION ORDER (5K)", _raid_hov, false, make_color_rgb(255, 180, 60));
            }
        }

        // Mobile Foundry Ship Transit Button (Fly Hephaestus to this sector if within 1..max_hops)
        var _hep_hops = instance_exists(obj_GameManager) ? obj_GameManager.get_hephaestus_hop_dist(_cur_t.id) : 0;
        var _hep_max = instance_exists(obj_GameManager) ? obj_GameManager.get_hephaestus_max_hops() : 2;
        var _in_sortie_range = (_hep_hops <= 2);
        var _fly_y = _ops_tog_y - 30;
        if (!warmap_ops_open && instance_exists(obj_GameManager)) {
            if (_hep_hops == 0) {
                draw_set_color(make_color_rgb(255, 215, 60));
                draw_text_transformed(_dos_x + 16, _fly_y + 6, "* USN-X HEPHAESTUS DOCKED HERE (+25% LOCAL DRILL)", 0.68, 0.68, 0);
            } else if (_hep_hops <= _hep_max) {
                var _fly_hov = point_in_rectangle(_mx, _my, _dos_x + 16, _fly_y, _dos_x + 16 + _act_w, _fly_y + 25);
                if (_fly_hov && _click) {
                    var _mres = obj_GameManager.move_hephaestus_to_sector(_cur_t.id);
                    show_toast(_mres.msg, _mres.ok ? c_lime : c_orange);
                    if (!_mres.ok) scr_audio_play_ui("cancel");
                }
                var _fly_lbl = obj_GameManager.flagship.moved_this_turn
                    ? ("HEPHAESTUS MOVED THIS TURN (" + string(_hep_hops) + " HOP)")
                    : (">> FLY HEPHAESTUS HERE (-" + string(_hep_hops) + " FUEL) <<");
                scr_draw_snes_button(_dos_x + 16, _fly_y, _act_w, 25, _fly_lbl, _fly_hov, false, obj_GameManager.flagship.moved_this_turn ? make_color_rgb(130, 145, 165) : make_color_rgb(0, 235, 255));
            } else {
                draw_set_color(make_color_rgb(255, 165, 80));
                var _rng_txt = (_hep_hops >= 99) ? "HEPHAESTUS IN ANOTHER SPHERE (USE ORBITAL JUMP ABOVE)" : ("TOO FAR FOR 1 MOVE (" + string(_hep_hops) + " HOPS -- FLY CLOSER FIRST)");
                draw_text_transformed(_dos_x + 16, _fly_y + 6, _rng_txt, 0.66, 0.66, 0);
            }
        }

        // Primary Action: Direct Sortie into Combat on this sector (Strict 2-Hop Proximity!)
        var _sort_sec_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _act_w && _my >= _sort_sec_y && _my <= _sort_sec_y + 34);
        if (_sort_sec_hov && _click && room_exists(rm_combat)) {
            if (!_in_sortie_range) {
                scr_audio_play_ui("cancel");
                show_toast("OUT OF RANGE: Fly USN-X Hephaestus within 2 hops of " + _cur_t.name + " first!", c_orange);
            } else {
                if (instance_exists(obj_GameManager)) {
                    var _ctx_obj = scr_territory_get_mission_type(_cur_t);
                    if (instance_exists(obj_FactionManager) && array_length(obj_FactionManager.active_contracts) > 0) {
                        var _c0 = obj_FactionManager.active_contracts[0];
                        var _ctitle = string_upper(_c0[$ "title"] ?? "");
                        if (string_pos("DEFEN", _ctitle) > 0 || string_pos("HOLD", _ctitle) > 0 || string_pos("GARRISON", _ctitle) > 0) _ctx_obj = "HOLD_LINE";
                        else if (string_pos("ESCORT", _ctitle) > 0 || string_pos("CONVOY", _ctitle) > 0 || string_pos("VIP", _ctitle) > 0) _ctx_obj = "ESCORT";
                        else if (string_pos("RAID", _ctitle) > 0 || string_pos("STRIKE", _ctitle) > 0 || string_pos("DEPOT", _ctitle) > 0 || string_pos("SABOTAGE", _ctitle) > 0) _ctx_obj = "DEMOLITION";
                    }
                    obj_GameManager.active_combat_context = {
                        sector_id: _cur_t.id,
                        sector_name: _cur_t.name,
                        region: _cur_t.region,
                        subregion: _cur_t.subregion,
                        controlling_faction: _cur_t.controlling_faction,
                        defense_rating: _cur_t.defense_rating,
                        garrison_unit: _cur_t.garrison_unit,
                        is_invasion: (_cur_t.controlling_faction != "pmc"),
                        mission_objective: _ctx_obj,
                        recon_active: (variable_struct_exists(_cur_t, "recon_active") && _cur_t.recon_active),
                        sabotaged_active: (variable_struct_exists(_cur_t, "sabotaged_active") && _cur_t.sabotaged_active),
                        origin_base_id: (order_dispatch_mode && order_origin_id != "") ? order_origin_id : scr_territory_get_adjacent_pmc_base(_cur_t.id)
                    };
                    if (_cur_t.controlling_faction != "pmc" && variable_instance_exists(obj_GameManager, "flag_bond_conflict_of_interest")) {
                        obj_GameManager.flag_bond_conflict_of_interest(_cur_t.controlling_faction);
                    }
                }
                scr_audio_play_ui("confirm");
                room_goto(rm_combat);
            }
        }
        // Pre-Sortie Compatibility & Loyalty Preview + 1-Click [PREP] Button
        var _loy_warn = "";
        var _bond_note = "";
        if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs") && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
            var _tf_norm = scr_normalize_faction_key(_cur_t.controlling_faction);
            var _sidxs = obj_GameManager.selected_sortie_indices;
            var _dml_p = obj_GameManager.inventory.deployable_mechs;
            var _rpl_p = obj_GameManager.facilities.roster_pilots;
            for (var si_p = 0; si_p < min(4, array_length(_sidxs)); si_p++) {
                var _mi_p = _sidxs[si_p];
                if (_mi_p < 0 || _mi_p >= array_length(_dml_p)) continue;
                var _dm_p = _dml_p[_mi_p];
                var _dp_nm = variable_struct_get(_dm_p, "assigned_pilot") ?? "";
                for (var pi_p = 0; pi_p < array_length(_rpl_p); pi_p++) {
                    if (_rpl_p[pi_p].name == _dp_nm) {
                        var _bc_p = scr_pilot_get_mech_bond(_rpl_p[pi_p], _dm_p.id);
                        var _hf_p = variable_struct_get(_rpl_p[pi_p], "home_faction") ?? "independent";
                        if (_hf_p != "independent" && _hf_p == _tf_norm && scr_pilot_get_bond_rank(_bc_p) < 2 && _loy_warn == "") {
                            _loy_warn = "! LOYALTY: " + _rpl_p[pi_p].callsign + " vs Home (-8 Morale)";
                        } else if (_bc_p == 2 && _bond_note == "") {
                            _bond_note = "* BOND: " + _rpl_p[pi_p].callsign + " 2/3 -> [ACE CUSTOM]!";
                        }
                        break;
                    }
                }
            }
        }
        if (_loy_warn != "") {
            draw_set_color(make_color_rgb(255, 165, 65));
            draw_text_transformed(_dos_x + 16, _sort_sec_y - 16, _loy_warn, 0.72, 0.72, 0);
        } else if (_bond_note != "") {
            draw_set_color(make_color_rgb(255, 220, 85));
            draw_text_transformed(_dos_x + 16, _sort_sec_y - 16, _bond_note, 0.72, 0.72, 0);
        }

        var _prep_w = 78;
        var _dep_w = _act_w - _prep_w - 6;
        var _prep_x = _dos_x + 16 + _dep_w + 6;
        var _prep_hov = (_mx >= _prep_x && _mx <= _prep_x + _prep_w && _my >= _sort_sec_y && _my <= _sort_sec_y + 34);
        if (_prep_hov && _click && instance_exists(obj_GameManager)) {
            var _prp = obj_GameManager.prep_sortie_squad();
            scr_audio_play_ui("confirm");
            show_toast("SQUAD PREPPED: " + string(_prp.assigned) + " Pilots Seated" + (_prp.repaired > 0 ? (" | " + string(_prp.repaired) + " Repaired (-" + string(_prp.cost) + " Cr)") : ""), c_lime);
        }
        _sort_sec_hov = (_mx >= _dos_x + 16 && _mx <= _dos_x + 16 + _dep_w && _my >= _sort_sec_y && _my <= _sort_sec_y + 34);
        var _fat_cnt = get_fatigued_sortie_count();
        var _sec_mtype = scr_territory_get_mission_type(_cur_t);
        var _m_tag = (_sec_mtype == "DEMOLITION") ? " [DEMOLITION +30k]" : ((_sec_mtype == "ESCORT") ? " [ESCORT +30k]" : ((_sec_mtype == "HOLD_LINE") ? " [HOLD LINE +30k]" : ""));
        var _base_dep_lbl = (_cur_t.controlling_faction == "pmc") ? (">> DEFEND" + _m_tag + " <<") : (">> ATTACK" + _m_tag + " <<");
        var _dep_lbl = !_in_sortie_range ? "[OUT OF RANGE <=2 HOPS]" : ((_fat_cnt > 0) ? (">> DEPLOY [" + string(_fat_cnt) + " FATIGUED!] <<") : _base_dep_lbl);
        var _dep_col = !_in_sortie_range ? make_color_rgb(145, 130, 110) : ((_fat_cnt > 0) ? make_color_rgb(255, 175, 60) : ((_cur_t.controlling_faction == "pmc") ? make_color_rgb(70, 220, 150) : make_color_rgb(255, 100, 90)));
        scr_draw_snes_button(_dos_x + 16, _sort_sec_y, _dep_w, 34, _dep_lbl, _sort_sec_hov, false, _dep_col);
        scr_draw_snes_button(_prep_x, _sort_sec_y, _prep_w, 34, "[PREP]", _prep_hov, false, make_color_rgb(100, 220, 255));
        }
    }
}

// =========================================================================
// 6. BOTTOM TERRITORY CONTROL BAR (y: 626 to 656 -- Zero overlap with Command Feed!)
// =========================================================================
var _bot_x = 16;
var _bot_y = 626;
var _bot_w = _gw - 32;
var _bot_h = 30;

draw_set_color(make_color_rgb(10, 16, 24));
draw_rectangle(_bot_x + _sx, _bot_y + _sy, _bot_x + _bot_w + _sx, _bot_y + _bot_h + _sy, false);
draw_set_color(make_color_rgb(35, 60, 90));
draw_rectangle(_bot_x + _sx, _bot_y + _sy, _bot_x + _bot_w + _sx, _bot_y + _bot_h + _sy, true);

if (!is_undefined(_fm)) {
    var _tc = _fm.territory_control;

    // Multi-Segment Color Bar
    var _bar_x = _bot_x + 14;
    var _bar_y = _bot_y + 5;
    var _bar_w = _bot_w - 28;
    var _bar_h = 12;

    draw_set_color(make_color_rgb(20, 25, 35));
    draw_rectangle(_bar_x, _bar_y, _bar_x + _bar_w, _bar_y + _bar_h, false);

    var _cx = _bar_x;
    var _f_defs = [
        ["TERRAN DEFENSE", _tc.terran_pct, make_color_rgb(60, 140, 255)],
        ["COLONY LEAGUE", _tc.colony_pct, make_color_rgb(40, 220, 180)],
        ["SYNDICATE", _tc.syndicate_pct, make_color_rgb(255, 160, 40)],
        ["KUROGANE ZAIBATSU", _tc.zaibatsu_pct, make_color_rgb(180, 90, 240)],
        ["SIDEREAL FLEET", _tc.astran_pct, make_color_rgb(120, 130, 240)],
        ["RED MARS", _tc.martian_pct, make_color_rgb(240, 60, 60)],
        ["PMC (PLAYER)", _tc.pmc_pct, make_color_rgb(255, 215, 60)]
    ];

    for (var bi = 0; bi < array_length(_f_defs); bi++) {
        var _bpct = _f_defs[bi][1];
        if (_bpct > 0) {
            var _bw = floor(_bar_w * (_bpct / 100.0));
            draw_set_color(_f_defs[bi][2]);
            draw_rectangle(_cx, _bar_y, _cx + _bw, _bar_y + _bar_h, false);
            _cx += _bw;
        }
    }
    draw_set_color(make_color_rgb(50, 80, 120));
    draw_rectangle(_bar_x, _bar_y, _bar_x + _bar_w, _bar_y + _bar_h, true);

    // Faction Readout Legend (Plain-English MAP CONTROL + YOU)
    draw_set_color(make_color_rgb(180, 210, 240));
    var _leg_str = "MAP CONTROL: Earth " + string(_tc.terran_pct) + "%  |  Colony " + string(_tc.colony_pct) + "%  |  Syndicate " + string(_tc.syndicate_pct) + "%  |  Zaibatsu " + string(_tc.zaibatsu_pct) + "%  |  Sidereal " + string(_tc.astran_pct) + "%  |  Mars " + string(_tc.martian_pct) + "%  |  YOU: " + string(_tc.pmc_pct) + "%";
    draw_text_transformed(_bar_x + 4, _bar_y + 15, _leg_str, 0.76, 0.76, 0);
}

// =========================================================================
    // =========================================================================
    // Pass 2.5: Active Hyperlane Transit Strike Wings (Shin Gihren's Greed Live March)
    // =========================================================================
    for (var tri = 0; tri < array_length(active_transits); tri++) {
        var _tr = active_transits[tri];
        var _curr_x = lerp(_tr.origin_x, _tr.target_x, _tr.progress);
        var _curr_y = lerp(_tr.origin_y, _tr.target_y, _tr.progress);
        
        // Glowing route vector
        draw_set_color(_tr.is_combat ? make_color_rgb(255, 80, 80) : make_color_rgb(0, 240, 255));
        draw_set_alpha(0.65);
        draw_line_width(_tr.origin_x, _tr.origin_y, _tr.target_x, _tr.target_y, 2);
        draw_set_alpha(1.0);
        
        // Moving Tactical Counter
        scr_draw_tactical_counter(_curr_x, _curr_y, "pmc", _tr.unit_sprite_name, _tr.stack_count, true, false, 0.95);
        
        // Status Tag
        draw_set_color(make_color_rgb(10, 16, 26));
        draw_rectangle(_curr_x - 48, _curr_y - 34, _curr_x + 48, _curr_y - 18, false);
        draw_set_color(_tr.is_combat ? make_color_rgb(255, 100, 100) : make_color_rgb(80, 220, 255));
        draw_rectangle(_curr_x - 48, _curr_y - 34, _curr_x + 48, _curr_y - 18, true);
        draw_set_color(c_white);
        draw_text(_curr_x - 42, _curr_y - 32, _tr.is_combat ? "ASSAULT WING" : "TRANSIT SQUAD");
    }




// =========================================================================
// TACTICAL ORDER CONFIRMATION MODAL (Shin Gihren's Greed Operation Directive)
// =========================================================================
if (order_modal_active) {
    var _omw = 640;
    var _omh = 420;
    var _omx = floor((_gw - _omw) / 2);
    var _omy = floor((_gh - _omh) / 2);
    
    draw_set_color(c_black);
    draw_set_alpha(0.75);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);
    
    scr_draw_snes_panel(_omx, _omy, _omw, _omh, "TACTICAL DISPATCH DIRECTIVE // VANGUARD ORDERS", make_color_rgb(0, 240, 255), true);
    
    var _o_t = scr_territory_get(order_origin_id);
    var _d_t = scr_territory_get(order_target_id);
    
    if (!is_undefined(_o_t) && !is_undefined(_d_t)) {
        // Vector Routing Display
        draw_set_color(make_color_rgb(14, 22, 34));
        draw_rectangle(_omx + 20, _omy + 36, _omx + _omw - 20, _omy + 90, false);
        draw_set_color(make_color_rgb(45, 80, 120));
        draw_rectangle(_omx + 20, _omy + 36, _omx + _omw - 20, _omy + 90, true);
        
        draw_set_color(make_color_rgb(255, 215, 60));
        draw_text(_omx + 30, _omy + 44, "STAGING BASE: " + string_upper(_o_t.name));
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_text(_omx + 30, _omy + 64, "===[ HYPERLANE TRANSIT VECTOR ]===> DESTINATION: " + string_upper(_d_t.name));
        
        // Squadron Tac-Card Preview
        var _g_spec = scr_territory_get_garrison_spec(_o_t);
        var _scard_y = _omy + 104;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_omx + 20, _scard_y, _omx + _omw - 20, _scard_y + 70, false);
        draw_set_color(make_color_rgb(35, 65, 100));
        draw_rectangle(_omx + 20, _scard_y, _omx + _omw - 20, _scard_y + 70, true);
        
        scr_draw_tactical_counter(_omx + 56, _scard_y + 44, "pmc", _g_spec.unit_sprite_name, _g_spec.stack_count, true, false, 1.2);
        draw_set_color(c_white);
        draw_text(_omx + 92, _scard_y + 14, "ASSIGNED SQUADRON: " + string_upper(_g_spec.unit_label) + " [" + string(_g_spec.stack_count) + " UNITS]");
        draw_set_color(make_color_rgb(80, 220, 140));
        draw_text(_omx + 92, _scard_y + 36, "OPERATION CLASSIFICATION: " + (order_operation_type == "ASSAULT" ? "INTERDICTION ASSAULT & SECTOR SEIZURE" : "LOGISTICAL FORCE REDEPLOYMENT"));
        
        // Combat Forecast & Logistics
        var _fc_y = _scard_y + 82;
        draw_set_color(make_color_rgb(14, 20, 30));
        draw_rectangle(_omx + 20, _fc_y, _omx + _omw - 20, _fc_y + 110, false);
        draw_set_color(make_color_rgb(45, 75, 110));
        draw_rectangle(_omx + 20, _fc_y, _omx + _omw - 20, _fc_y + 110, true);
        
        if (order_operation_type == "ASSAULT") {
            var _est_atk = (_g_spec.stack_count * 16) + 32;
            var _est_def = _d_t.defense_rating + 20;
            var _odds = clamp(floor((_est_atk / max(1, _est_atk + _est_def)) * 100), 15, 95);
            
            draw_set_color(make_color_rgb(255, 200, 80));
            draw_text(_omx + 32, _fc_y + 12, "COMBAT SIMULATION FORECAST (SHIN GIHREN'S GREED ALGORITHM):");
            draw_set_color(make_color_rgb(140, 220, 255));
            draw_text(_omx + 32, _fc_y + 34, "- Projectile & Kinetic Attack Power: ~" + string(_est_atk) + " pts");
            draw_set_color(make_color_rgb(255, 120, 120));
            draw_text(_omx + 32, _fc_y + 54, "- Target Fortification Envelope: " + string(_d_t.defense_rating) + " / 100 DEF");
            draw_set_color(make_color_rgb(80, 255, 150));
            draw_text(_omx + 32, _fc_y + 76, "- Projected Breakthrough Probability: " + string(_odds) + "%  |  Fuel & Munitions Cost: 15,000 Cr");
        } else {
            draw_set_color(make_color_rgb(80, 240, 140));
            draw_text(_omx + 32, _fc_y + 16, "REDEPLOYMENT TELEMETRY:");
            draw_set_color(make_color_rgb(180, 220, 255));
            draw_text(_omx + 32, _fc_y + 40, "- Zero casualty risk along secured sovereign hyperlane.");
            draw_text(_omx + 32, _fc_y + 64, "- Destination Fortification will be reinforced (+5 DEF).  |  Transit Cost: 5,000 Cr");
        }
        
        // Buttons
        var _btn_w = 188;
        var _btn_h = 40;
        var _by = _fc_y + 122;
        
        // 1. Auto-Simulate Dispatch Button
        var _exec_hov = (_mx >= _omx + 20 && _mx <= _omx + 20 + _btn_w && _my >= _by && _my <= _by + _btn_h);
        if (_exec_hov && _click) {
            var _is_comb = (order_operation_type == "ASSAULT");
            if (scr_territory_issue_order(order_origin_id, order_target_id, _g_spec.unit_sprite_name, _g_spec.stack_count, _is_comb)) {
                order_modal_active = false;
                order_dispatch_mode = false;
            }
        }
        scr_draw_snes_button(_omx + 20, _by, _btn_w, _btn_h, ">> AUTO-DISPATCH", _exec_hov, false, make_color_rgb(0, 240, 255));
        
        // 2. Manual Tactical Sortie Button (rm_combat)
        var _sort_bx = _omx + 20 + _btn_w + 14;
        var _sort_bw = 212;
        var _man_sort_hov = (_mx >= _sort_bx && _mx <= _sort_bx + _sort_bw && _my >= _by && _my <= _by + _btn_h);
        if (_man_sort_hov && _click && room_exists(rm_combat)) {
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.active_combat_context = {
                    sector_id: order_target_id,
                    sector_name: _d_t.name,
                    region: _d_t.region,
                    subregion: _d_t.subregion,
                    controlling_faction: _d_t.controlling_faction,
                    defense_rating: _d_t.defense_rating,
                    garrison_unit: _d_t.garrison_unit,
                    is_invasion: (_d_t.controlling_faction != "pmc"),
                    origin_base_id: order_origin_id
                };
                if (_d_t.controlling_faction != "pmc" && variable_instance_exists(obj_GameManager, "flag_bond_conflict_of_interest")) {
                    obj_GameManager.flag_bond_conflict_of_interest(_d_t.controlling_faction);
                }
            }
            order_modal_active = false;
            order_dispatch_mode = false;
            scr_audio_play_ui("confirm");
            room_goto(rm_combat);
        }
        scr_draw_snes_button(_sort_bx, _by, _sort_bw, _btn_h, ">> MANUAL SORTIE", _man_sort_hov, false, make_color_rgb(255, 215, 60));
        
        // 3. Abort Button
        var _abort_bx = _sort_bx + _sort_bw + 14;
        var _abort_bw = _omx + _omw - 20 - _abort_bx;
        var _can_hov = (_mx >= _abort_bx && _mx <= _abort_bx + _abort_bw && _my >= _by && _my <= _by + _btn_h);
        if ((_can_hov && _click) || keyboard_check_pressed(vk_escape)) {
            order_modal_active = false;
            order_dispatch_mode = false;
            scr_audio_play_ui("cancel");
        }
        scr_draw_snes_button(_abort_bx, _by, _abort_bw, _btn_h, "X ABORT", _can_hov, false, make_color_rgb(255, 90, 80));
    }
}

// =========================================================================
// COMBAT ACTION REPORT MODAL (Round-by-Round Battle Resolution Ledger)
// =========================================================================
if (combat_modal_active) {
    var _cmw = 640;
    var _cmh = 390;
    var _cmx = floor((_gw - _cmw) / 2);
    var _cmy = floor((_gh - _cmh) / 2);
    
    draw_set_color(c_black);
    draw_set_alpha(0.80);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);
    
    var _c_col = combat_report.is_victory ? make_color_rgb(255, 215, 60) : make_color_rgb(255, 80, 80);
    scr_draw_snes_panel(_cmx, _cmy, _cmw, _cmh, combat_report.title, _c_col, true);
    
    // Status Banner
    draw_set_color(make_color_rgb(14, 20, 30));
    draw_rectangle(_cmx + 20, _cmy + 36, _cmx + _cmw - 20, _cmy + 84, false);
    draw_set_color(_c_col);
    draw_rectangle(_cmx + 20, _cmy + 36, _cmx + _cmw - 20, _cmy + 84, true);
    draw_rectangle(_cmx + 20, _cmy + 36, _cmx + 25, _cmy + 84, false);
    
    draw_set_color(_c_col);
    draw_text(_cmx + 36, _cmy + 44, combat_report.is_victory ? "* TACTICAL VICTORY: SECTOR SECURED & SOVEREIGNTY CLAIMED *" : "! OPERATION REPELLED: TACTICAL WITHDRAWAL INITIATED");
    draw_set_color(make_color_rgb(180, 210, 240));
    draw_text(_cmx + 36, _cmy + 62, combat_report.origin_name + " ===> " + combat_report.target_name);
    
    // Round Ledger Lines
    var _led_y = _cmy + 96;
    draw_set_color(make_color_rgb(10, 16, 24));
    draw_rectangle(_cmx + 20, _led_y, _cmx + _cmw - 20, _led_y + 190, false);
    draw_set_color(make_color_rgb(40, 65, 95));
    draw_rectangle(_cmx + 20, _led_y, _cmx + _cmw - 20, _led_y + 190, true);
    
    draw_set_color(make_color_rgb(0, 220, 255));
    draw_text(_cmx + 32, _led_y + 12, "BATTLE ACTION LOG // COMBAT RESOLUTION LEDGER:");
    
    for (var ri = 0; ri < array_length(combat_report.rounds); ri++) {
        draw_set_color(make_color_rgb(200, 225, 250));
        draw_text(_cmx + 32, _led_y + 36 + ri * 26, "- " + combat_report.rounds[ri]);
    }
    
    draw_set_color(combat_report.is_victory ? make_color_rgb(80, 240, 140) : make_color_rgb(255, 140, 80));
    draw_text(_cmx + 32, _led_y + 145, combat_report.result_text);
    
    // Dismiss Button
    var _dbtn_w = 260;
    var _dbtn_h = 38;
    var _dby = _cmy + _cmh - 52;
    var _dbx = _cmx + floor((_cmw - _dbtn_w) / 2);
    var _d_hov = (_mx >= _dbx && _mx <= _dbx + _dbtn_w && _my >= _dby && _my <= _dby + _dbtn_h);
    if ((_d_hov && _click) || keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) {
        combat_modal_active = false;
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_dbx, _dby, _dbtn_w, _dbtn_h, ">> ACKNOWLEDGE REPORT [ESC/ENTER] >>", _d_hov, false, _c_col);
}

// =========================================================================
// STRONGHOLD CITADEL LIBERATION VICTORY MODAL (Grand Campaign Hegemony - Phase 5)
// =========================================================================
if (stronghold_victory_modal_open && !is_undefined(stronghold_victory_data)) {
    var _vmw = 720;
    var _vmh = 440;
    var _vmx = floor((_gw - _vmw) / 2);
    var _vmy = floor((_gh - _vmh) / 2);
    
    // Dimmed tactical blackout overlay
    draw_set_color(c_black);
    draw_set_alpha(0.85);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);
    
    var _gold_col = make_color_rgb(255, 215, 60);
    var _cyan_col = make_color_rgb(0, 240, 255);
    var _green_col = make_color_rgb(80, 240, 140);
    
    scr_draw_snes_panel(_vmx, _vmy, _vmw, _vmh, "* THEATER CITADEL LIBERATED // PMC SOVEREIGNTY SECURED *", _gold_col, true);
    
    // Triumphant Banner Card
    draw_set_color(make_color_rgb(18, 24, 36));
    draw_rectangle(_vmx + 20, _vmy + 36, _vmx + _vmw - 20, _vmy + 98, false);
    draw_set_color(_gold_col);
    draw_rectangle(_vmx + 20, _vmy + 36, _vmx + _vmw - 20, _vmy + 98, true);
    draw_rectangle(_vmx + 20, _vmy + 36, _vmx + 26, _vmy + 98, false);
    
    draw_set_color(_gold_col);
    draw_text_transformed(_vmx + 38, _vmy + 44, "* " + string_upper(stronghold_victory_data.stronghold_name) + " SECURED *", 1.15, 1.15, 0);
    draw_set_color(make_color_rgb(200, 225, 255));
    draw_text(_vmx + 38, _vmy + 68, "REGIONAL OPFOR NEUTRALIZED  -  SECTOR SOVEREIGNTY FLIPPED TO PMC ALLIANCE");
    
    // Left Column: Campaign Intel Dossier
    var _inf_x = _vmx + 20;
    var _inf_y = _vmy + 108;
    var _inf_w = 330;
    var _inf_h = 240;
    draw_set_color(make_color_rgb(10, 16, 24));
    draw_rectangle(_inf_x, _inf_y, _inf_x + _inf_w, _inf_y + _inf_h, false);
    draw_set_color(make_color_rgb(40, 65, 95));
    draw_rectangle(_inf_x, _inf_y, _inf_x + _inf_w, _inf_y + _inf_h, true);
    
    draw_set_color(_cyan_col);
    draw_text(_inf_x + 12, _inf_y + 12, "STRATEGIC BATTLE DOSSIER:");
    
    draw_set_color(make_color_rgb(180, 210, 240));
    draw_text(_inf_x + 12, _inf_y + 40, "- Operational Duration: Cycle " + string(stronghold_victory_data.turns_elapsed) + " Concluded");
    draw_text(_inf_x + 12, _inf_y + 66, "- Hostile Garrison: " + string(stronghold_victory_data.opfor_eliminated) + " Mechs Defeated");
    draw_text(_inf_x + 12, _inf_y + 92, "- Facility Infrastructure: " + string(stronghold_victory_data.facilities_secured) + "/" + string(stronghold_victory_data.facilities_total) + " Intact");
    draw_text(_inf_x + 12, _inf_y + 118, "- Prometheus Flux Dispersal: Complete Recon Achieved");
    draw_text(_inf_x + 12, _inf_y + 144, "- Local Air Superiority: Allied Control");
    
    draw_set_color(_green_col);
    draw_text(_inf_x + 12, _inf_y + 180, "TERRITORY STATUS: 100% PMC CONTROL");
    draw_set_color(make_color_rgb(150, 190, 220));
    draw_text(_inf_x + 12, _inf_y + 204, "Global War Map updated with PMC Gold Crest.");
    
    // Right Column: Spoils of War & Material Requisition
    var _sp_x = _vmx + 365;
    var _sp_y = _vmy + 108;
    var _sp_w = 335;
    var _sp_h = 240;
    draw_set_color(make_color_rgb(12, 18, 28));
    draw_rectangle(_sp_x, _sp_y, _sp_x + _sp_w, _sp_y + _sp_h, false);
    draw_set_color(make_color_rgb(60, 90, 130));
    draw_rectangle(_sp_x, _sp_y, _sp_x + _sp_w, _sp_y + _sp_h, true);
    
    draw_set_color(_gold_col);
    draw_text(_sp_x + 12, _sp_y + 12, "SPOILS OF WAR // CONTRACT BOUNTY:");
    
    // Spoils item 1: Treasury Credits
    draw_set_color(make_color_rgb(20, 32, 48));
    draw_rectangle(_sp_x + 12, _sp_y + 40, _sp_x + _sp_w - 12, _sp_y + 85, false);
    draw_set_color(_gold_col);
    draw_rectangle(_sp_x + 12, _sp_y + 40, _sp_x + _sp_w - 12, _sp_y + 85, true);
    draw_set_color(_gold_col);
    draw_text(_sp_x + 22, _sp_y + 48, "+50,000 CREDITS (CR)");
    draw_set_color(make_color_rgb(180, 210, 240));
    draw_text(_sp_x + 22, _sp_y + 66, "Transferred to Iron Ridge PMC Treasury.");
    
    // Spoils item 2: Alloys
    draw_set_color(make_color_rgb(20, 32, 48));
    draw_rectangle(_sp_x + 12, _sp_y + 95, _sp_x + _sp_w - 12, _sp_y + 140, false);
    draw_set_color(_cyan_col);
    draw_rectangle(_sp_x + 12, _sp_y + 95, _sp_x + _sp_w - 12, _sp_y + 140, true);
    draw_set_color(_cyan_col);
    draw_text(_sp_x + 22, _sp_y + 103, "+25x VANGUARD COMPOSITE ALLOY");
    draw_set_color(make_color_rgb(180, 210, 240));
    draw_text(_sp_x + 22, _sp_y + 121, "Directly credited to Foundry Sintering Bay.");
    
    // Spoils item 3: Hegemony standing
    draw_set_color(make_color_rgb(20, 32, 48));
    draw_rectangle(_sp_x + 12, _sp_y + 150, _sp_x + _sp_w - 12, _sp_y + 195, false);
    draw_set_color(_green_col);
    draw_rectangle(_sp_x + 12, _sp_y + 150, _sp_x + _sp_w - 12, _sp_y + 195, true);
    draw_set_color(_green_col);
    draw_text(_sp_x + 22, _sp_y + 158, "+15% REGIONAL HEGEMONY STANDING");
    draw_set_color(make_color_rgb(180, 210, 240));
    draw_text(_sp_x + 22, _sp_y + 176, "Allied superbloc contracts boosted.");
    
    // Action Buttons:
    // Button 1: [* CLAIM REWARDS & RETURN TO WAR MAP *]
    var _btn_w = 320;
    var _btn_h = 42;
    var _btn1_x = _vmx + 20;
    var _btn_y = _vmy + _vmh - 60;
    var _b1_hov = (_mx >= _btn1_x && _mx <= _btn1_x + _btn_w && _my >= _btn_y && _my <= _btn_y + _btn_h);
    
    if (_b1_hov && _click) {
        // Disburse rewards to singleton managers
        if (!stronghold_victory_claimed) {
            stronghold_victory_claimed = true;
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.funds += stronghold_victory_data.spoils_credits;
                obj_GameManager.add_alloy("alloy_vanguard_comp", stronghold_victory_data.spoils_alloys);
                obj_GameManager.total_sorties_won += 1;
            }
            var _t = scr_territory_get(active_stronghold_id);
            if (!is_undefined(_t)) {
                _t.controlling_faction = "pmc";
            }
            var _sh_layout = scr_stronghold_get_layout(active_stronghold_id);
            _sh_layout.controlling_faction = "pmc";
            for (var sni = 0; sni < array_length(_sh_layout.subnodes); sni++) {
                _sh_layout.subnodes[sni].controlling_faction = "pmc";
            }
        }
        stronghold_victory_modal_open = false;
        stronghold_victory_acknowledged = true;
        earth_view_mode = "GLOBAL";
        scr_audio_play_ui("confirm");
        scr_audio_play_location_bgm("hq");
        show_toast("CITADEL CONQUERED! +50k CR & +25 ALLOY CREDITED!", _gold_col);
    }
    scr_draw_snes_button(_btn1_x, _btn_y, _btn_w, _btn_h, "* CLAIM SPOILS & RETURN TO WAR MAP >>", _b1_hov, false, _gold_col);
    
    // Button 2: [PATROL SECTOR]
    var _btn2_x = _vmx + _vmw - _btn_w - 20;
    var _b2_hov = (_mx >= _btn2_x && _mx <= _btn2_x + _btn_w && _my >= _btn_y && _my <= _btn_y + _btn_h);
    
    if (_b2_hov && _click) {
        if (!stronghold_victory_claimed) {
            stronghold_victory_claimed = true;
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.funds += stronghold_victory_data.spoils_credits;
                obj_GameManager.add_alloy("alloy_vanguard_comp", stronghold_victory_data.spoils_alloys);
                obj_GameManager.total_sorties_won += 1;
            }
            var _t = scr_territory_get(active_stronghold_id);
            if (!is_undefined(_t)) {
                _t.controlling_faction = "pmc";
            }
            var _sh_layout = scr_stronghold_get_layout(active_stronghold_id);
            _sh_layout.controlling_faction = "pmc";
            for (var sni = 0; sni < array_length(_sh_layout.subnodes); sni++) {
                _sh_layout.subnodes[sni].controlling_faction = "pmc";
            }
        }
        stronghold_victory_modal_open = false;
        stronghold_victory_acknowledged = true;
        scr_audio_play_ui("confirm");
        show_toast("CITADEL CONQUERED! ALLIED FORCES MAINTAINING PATROL.", _cyan_col);
    }
    scr_draw_snes_button(_btn2_x, _btn_y, _btn_w, _btn_h, "REMAIN IN THEATER TO PATROL BASE >>", _b2_hov, false, _cyan_col);
}

// =========================================================================
// STRONGHOLD CITADEL DEFEAT & EVACUATION MODAL (Phase 5 Extension - Lead QA)
// =========================================================================
if (stronghold_defeat_modal_open && !is_undefined(stronghold_defeat_data)) {
    var _dmw = 680;
    var _dmh = 400;
    var _dmx = floor((_gw - _dmw) / 2);
    var _dmy = floor((_gh - _dmh) / 2);
    
    // Dimmed tactical blackout overlay
    draw_set_color(c_black);
    draw_set_alpha(0.85);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);
    
    var _red_col = make_color_rgb(255, 80, 80);
    var _amber_col = make_color_rgb(255, 170, 50);
    var _light_red = make_color_rgb(255, 140, 140);
    
    scr_draw_snes_panel(_dmx, _dmy, _dmw, _dmh, "! OPERATION COMPROMISED // TACTICAL EVACUATION !", _red_col, true);
    
    // Alert Banner Card
    draw_set_color(make_color_rgb(28, 14, 18));
    draw_rectangle(_dmx + 20, _dmy + 36, _dmx + _dmw - 20, _dmy + 98, false);
    draw_set_color(_red_col);
    draw_rectangle(_dmx + 20, _dmy + 36, _dmx + _dmw - 20, _dmy + 98, true);
    draw_rectangle(_dmx + 20, _dmy + 36, _dmx + 26, _dmy + 98, false);
    
    draw_set_color(_red_col);
    draw_text_transformed(_dmx + 38, _dmy + 44, "! CITADEL ASSAULT REPELLED // ALLIED SQUADRONS LOST !", 1.05, 1.05, 0);
    draw_set_color(make_color_rgb(240, 200, 205));
    draw_text(_dmx + 38, _dmy + 68, "REGIONAL DEFENSE GARRISON OVERWHELMED PMC FORCES  -  WITHDRAWAL MANDATORY");
    
    // Left Column: Casualty & Tactical Loss Assessment
    var _dinf_x = _dmx + 20;
    var _dinf_y = _dmy + 108;
    var _dinf_w = 310;
    var _dinf_h = 210;
    draw_set_color(make_color_rgb(18, 10, 14));
    draw_rectangle(_dinf_x, _dinf_y, _dinf_x + _dinf_w, _dinf_y + _dinf_h, false);
    draw_set_color(make_color_rgb(95, 40, 50));
    draw_rectangle(_dinf_x, _dinf_y, _dinf_x + _dinf_w, _dinf_y + _dinf_h, true);
    
    draw_set_color(_amber_col);
    draw_text(_dinf_x + 12, _dinf_y + 12, "TACTICAL CASUALTY REPORT:");
    
    draw_set_color(make_color_rgb(240, 190, 195));
    draw_text(_dinf_x + 12, _dinf_y + 40, "- Operational Duration: Cycle " + string(stronghold_defeat_data.turns_elapsed));
    draw_text(_dinf_x + 12, _dinf_y + 66, "- Allied Casualties: " + string(stronghold_defeat_data.pmc_lost) + " Strike Wings Lost");
    draw_text(_dinf_x + 12, _dinf_y + 92, "- Hostiles Active: " + string(stronghold_defeat_data.opfor_remaining) + " Enemy Units Intact");
    draw_text(_dinf_x + 12, _dinf_y + 118, "- Dropship Status: Emergency Orbit Extraction");
    draw_text(_dinf_x + 12, _dinf_y + 144, "- Theater Sovereignty: Enemy Fortified");
    
    draw_set_color(_red_col);
    draw_text(_dinf_x + 12, _dinf_y + 176, "SECTOR SECURED BY HOSTILE GARRISON");
    
    // Right Column: Strategic Doctrine & Regroup Orders
    var _dsp_x = _dmx + 345;
    var _dsp_y = _dmy + 108;
    var _dsp_w = 315;
    var _dsp_h = 210;
    draw_set_color(make_color_rgb(18, 12, 16));
    draw_rectangle(_dsp_x, _dsp_y, _dsp_x + _dsp_w, _dsp_y + _dsp_h, false);
    draw_set_color(make_color_rgb(90, 50, 60));
    draw_rectangle(_dsp_x, _dsp_y, _dsp_x + _dsp_w, _dsp_y + _dsp_h, true);
    
    draw_set_color(_light_red);
    draw_text(_dsp_x + 12, _dsp_y + 12, "REGROUP & REARMAMENT INSTRUCTIONS:");
    
    draw_set_color(make_color_rgb(220, 200, 210));
    draw_text_ext(_dsp_x + 12, _dsp_y + 40, "Vanguard strike platoons have been evacuated via high-altitude dropship.\n\nReturn to the Prototyping Bay to produce reinforced Mobile Suits or deploy orbital artillery before attempting another assault on this citadel.", 16, _dsp_w - 24);
    
    // Action Button: [<< EVACUATE TO WORLD MAP [ESC] <<]
    var _ebtn_w = 340;
    var _ebtn_h = 42;
    var _ebtn_x = _dmx + floor((_dmw - _ebtn_w) / 2);
    var _ebtn_y = _dmy + _dmh - 58;
    var _eb_hov = (_mx >= _ebtn_x && _mx <= _ebtn_x + _ebtn_w && _my >= _ebtn_y && _my <= _ebtn_y + _ebtn_h);
    
    if ((_eb_hov && _raw_click) || keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_enter)) {
        stronghold_defeat_modal_open = false;
        stronghold_defeat_acknowledged = true;
        earth_view_mode = "GLOBAL";
        stronghold_terrain_grid = undefined;
        stronghold_hex_units = [];
        stronghold_fog_grid = undefined;
        scr_audio_play_ui("cancel");
        scr_audio_play_location_bgm("hq");
        show_toast("SURVIVORS EVACUATED TO GLOBAL WAR ROOM.", _amber_col);
    }
    scr_draw_snes_button(_ebtn_x, _ebtn_y, _ebtn_w, _ebtn_h, "<< EVACUATE TO GLOBAL WAR MAP [ESC] <<", _eb_hov, false, _red_col);
}

// =========================================================================
// COHESIVE HEARTBEAT: LIVE COMMAND FEED (3 Timed Opportunity Cards: y 662..730)
// Connects War Map <-> Hangar Mech Builder <-> Crucible <-> Combat!
// =========================================================================
if (earth_view_mode == "GLOBAL" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "ensure_command_feed")) {
    var _gm_cf = obj_GameManager;
    _gm_cf.ensure_command_feed();
    var _cf_x = 16;
    var _cf_y = 662;
    var _cf_w = 954;
    var _cf_h = 68;
    var _cf_gap = 8;
    var _cf_cnt = min(4, array_length(_gm_cf.command_feed));
    var _card_w = (_cf_cnt > 0) ? floor((_cf_w - _cf_gap * (_cf_cnt - 1)) / _cf_cnt) : _cf_w;
    var _cf_blocked = (show_settings_modal || show_turn_briefing_modal || debrief_modal_open || scr_vn_is_active() || title_screen_active || show_commander_modal || _modal_blocking);

    for (var ci = 0; ci < _cf_cnt; ci++) {
        var _cc = _gm_cf.command_feed[ci];
        if (!is_struct(_cc)) continue;
        var _cx = _cf_x + ci * (_card_w + _cf_gap);
        var _cy = _cf_y;
        var _is_done = (_cc[$ "completed"] ?? false);

        var _accent = make_color_rgb(255, 95, 85); // Red = Urgent Sortie
        var _badge  = "SORTIE";
        if (_cc.type == "MECH_ORDER") { _accent = make_color_rgb(255, 205, 65); _badge = "MECH ORDER"; }
        else if (_cc.type == "FLASHPOINT") { _accent = make_color_rgb(75, 215, 255); _badge = "FLASHPOINT"; }
        else if (_cc.type == "AUCTION") { _accent = make_color_rgb(205, 130, 255); _badge = "AUCTION"; }
        if (_is_done) _accent = make_color_rgb(80, 195, 110);

        draw_set_color(_is_done ? make_color_rgb(12, 24, 18) : make_color_rgb(12, 18, 28));
        draw_rectangle(_cx, _cy, _cx + _card_w, _cy + _cf_h, false);
        draw_set_color(_accent);
        draw_rectangle(_cx, _cy, _cx + _card_w, _cy + _cf_h, true);
        draw_rectangle(_cx, _cy, _cx + 4, _cy + _cf_h, false);

        // Top row: Badge + Countdown Timer (auto-clamped so timer never clips right border!)
        var _t_str = _is_done ? "COMPLETE +" : (string(_cc.turns_left) + "T LEFT");
        var _cf_head = "[" + _badge + "] " + _cc.title;
        draw_set_color(_accent);
        draw_text_transformed(_cx + 10, _cy + 4, _cf_head, min(0.70, (_card_w - 92) / max(1, string_width(_cf_head))), 0.70, 0);
        draw_set_color(_is_done ? make_color_rgb(100, 240, 140) : ((_cc.turns_left <= 1) ? make_color_rgb(255, 90, 80) : make_color_rgb(255, 220, 110)));
        draw_text_transformed(_cx + _card_w - 76, _cy + 4, _t_str, 0.68, 0.68, 0);

        // Subtitle
        draw_set_color(make_color_rgb(190, 212, 235));
        var _sub_s = _cc.subtitle;
        draw_text_transformed(_cx + 10, _cy + 21, _sub_s, min(0.68, (_card_w - 18) / max(1, string_width(_sub_s))), 0.68, 0);

        // Action Button (1-click bridge!)
        var _ab_x = _cx + 10;
        var _ab_y = _cy + 39;
        var _ab_w = _card_w - 20;
        var _ab_h = 23;
        var _ab_hov = (!_cf_blocked && !_is_done && _mx >= _ab_x && _mx <= _ab_x + _ab_w && _my >= _ab_y && _my <= _ab_y + _ab_h);

        var _btn_lbl = "COMPLETED -- NEXT TURN FOR NEW OP";
        var _btn_col = make_color_rgb(80, 160, 100);

        if (!_is_done) {
            if (_cc.type == "SORTIE") {
                _btn_lbl = ">> DEPLOY NOW (+" + string(_cc.reward_cr div 1000) + "k BONUS) <<";
                _btn_col = make_color_rgb(255, 110, 85);
                if (_ab_hov && _click && room_exists(rm_combat)) {
                    var _st_sec = scr_territory_get(_cc.sector_id);
                    _gm_cf.active_combat_context = {
                        sector_id: _cc.sector_id,
                        sector_name: !is_undefined(_st_sec) ? _st_sec.name : _cc.title,
                        region: !is_undefined(_st_sec) ? _st_sec.region : "SPACE",
                        subregion: !is_undefined(_st_sec) ? _st_sec.subregion : "ORBIT",
                        controlling_faction: _cc.faction_id,
                        defense_rating: !is_undefined(_st_sec) ? _st_sec.defense_rating : 40,
                        garrison_unit: !is_undefined(_st_sec) ? _st_sec.garrison_unit : "Raider Squadron",
                        is_invasion: true,
                        mission_objective: !is_undefined(_st_sec) ? scr_territory_get_mission_type(_st_sec) : "ELIMINATE",
                        endless_mode: variable_struct_get(_cc, "endless_mode") ?? "",
                        boss_phase: variable_struct_get(_cc, "boss_phase") ?? 1,
                        reward_cr: variable_struct_get(_cc, "reward_cr") ?? 0,
                        reward_alloy: variable_struct_get(_cc, "reward_alloy") ?? "",
                        reward_alloy_qty: variable_struct_get(_cc, "reward_alloy_qty") ?? 0,
                        reward_dopant: variable_struct_get(_cc, "reward_dopant") ?? "",
                        reward_dopant_qty: variable_struct_get(_cc, "reward_dopant_qty") ?? 0,
                        command_feed_idx: ci,
                        command_feed_bonus_cr: _cc.reward_cr
                    };
                    if (_cc.faction_id != "pmc" && variable_instance_exists(_gm_cf, "flag_bond_conflict_of_interest")) {
                        _gm_cf.flag_bond_conflict_of_interest(_cc.faction_id);
                    }
                    _cc.completed = true;
                    _gm_cf.add_funds(_cc.reward_cr);
                    _gm_cf.add_raw_material("mat_titanium", _cc.reward_ore);
                    scr_audio_play_ui("confirm");
                    room_goto(rm_combat);
                }
            } else if (_cc.type == "AUCTION") {
                _btn_lbl = ">> OPEN AUCTION (+10k BID) <<";
                _btn_col = make_color_rgb(205, 130, 255);
                if (_ab_hov && _click) {
                    auction_drawer_open = true;
                    scr_audio_play_ui("click");
                }
            } else if (_cc.type == "MECH_ORDER") {
                var _match_m = _gm_cf.find_matching_order_mech(_cc);
                if (_match_m >= 0) {
                    _btn_lbl = "* DELIVER MECH NOW (+" + string(_cc.reward_cr div 1000) + "k Cr) *";
                    _btn_col = make_color_rgb(100, 245, 145);
                    if (_ab_hov && _click) {
                        if (_gm_cf.deliver_command_mech_order(ci)) {
                            show_toast("ORDER DELIVERED! +" + string(_cc.reward_cr) + " Cr & +" + string(_cc.reward_rep) + " Rep!", c_lime);
                            scr_audio_play_ui("confirm");
                        }
                    }
                } else {
                    _btn_lbl = ">> BUILD IN HANGAR MECH BUILDER <<";
                    _btn_col = make_color_rgb(255, 205, 70);
                    if (_ab_hov && _click) {
                        active_tab = 1;
                        factory_subtab = 1;
                        scr_audio_play_ui("tab");
                        show_toast("MECH ORDER PINNED: " + _cc.req_lbl, make_color_rgb(255, 215, 75));
                    }
                }
            } else if (_cc.type == "FLASHPOINT") {
                var _can_fp = (_cc.cost_cr <= 0 || _gm_cf.funds >= _cc.cost_cr);
                _btn_lbl = (_cc.cost_cr > 0) ? ("CLAIM DEAL (-" + string(_cc.cost_cr div 1000) + "k Cr)") : "CLAIM FREE INTEL (+18k Cr)";
                _btn_col = _can_fp ? make_color_rgb(80, 220, 255) : make_color_rgb(150, 80, 80);
                if (_ab_hov && _click) {
                    if (_gm_cf.accept_command_flashpoint(ci)) {
                        if ((variable_struct_get(_cc, "deal_kind") ?? "") == "ANTITRUST_LOBBY") {
                            _gm_cf.antitrust_threat_pending = false;
                        }
                        show_toast("FLASHPOINT CLAIMED: " + _cc.title, c_aqua);
                        scr_audio_play_ui("confirm");
                    } else {
                        show_toast("NEED " + string(_cc.cost_cr) + " Cr FOR THIS DEAL!", c_red);
                        scr_audio_play_ui("cancel");
                    }
                }
            }
        }
        scr_draw_snes_button(_ab_x, _ab_y, _ab_w, _ab_h, _btn_lbl, _ab_hov, _is_done, _btn_col);
    }
}

// --- ACTIVE FACTION DESPERATION CRISIS ALERT PILL (Bottom-Right Slot: x 982..1350, y 662..730; zero overlap with War Map / [WAR LEDGER]) ---
if (instance_exists(obj_GameManager) && is_struct(obj_GameManager.active_faction_crisis)) {
    var _cr_b = obj_GameManager.active_faction_crisis;
    var _cr_x = 982;
    var _cr_y = 662;
    var _cr_w = _gw - _cr_x - 16;
    var _cr_h = 68;
    var _cr_pulse = 0.72 + 0.28 * sin(current_time * 0.01);
    var _cr_hov = (!_modal_blocking && point_in_rectangle(_mx, _my, _cr_x, _cr_y, _cr_x + _cr_w, _cr_y + _cr_h));
    draw_set_color(make_color_rgb(floor((_cr_hov ? 195 : 145) * _cr_pulse), 20, 26));
    draw_rectangle(_cr_x, _cr_y, _cr_x + _cr_w, _cr_y + _cr_h, false);
    draw_set_color(_cr_hov ? c_white : make_color_rgb(255, 200, 70));
    draw_rectangle(_cr_x, _cr_y, _cr_x + _cr_w, _cr_y + _cr_h, true);
    draw_set_color(make_color_rgb(255, 215, 80));
    draw_rectangle(_cr_x, _cr_y, _cr_x + 4, _cr_y + _cr_h, false);
    draw_set_color(make_color_rgb(255, 220, 100));
    draw_text_transformed(_cr_x + 10, _cr_y + 5, "! DESPERATION CRISIS (" + string(_cr_b.turns_left) + "T LEFT) !", 0.74, 0.74, 0);
    draw_set_color(c_white);
    var _cr_sub = _cr_b.title + " // " + _cr_b.faction_name;
    draw_text_transformed(_cr_x + 10, _cr_y + 22, _cr_sub, min(0.68, (_cr_w - 20) / max(1, string_width(_cr_sub))), 0.68, 0);
    scr_draw_snes_button(_cr_x + 10, _cr_y + 41, _cr_w - 20, 21, ">> CLICK TO INTERVENE / RESOLVE <<", _cr_hov, false, make_color_rgb(255, 200, 70));
    if (_cr_hov && _click) {
        obj_GameManager.pending_crisis_modal = true;
        scr_audio_play_ui("confirm");
    }
}

}
else {
// =========================================================================
// 4. MAIN WORKSPACE PANELS (Clean Full-Width Gihren's Greed Layout)
// =========================================================================
var _pan_x = 16;
var _pan_y = 64;
var _pan_w = _gw - 32; // 1334 px
var _pan_h = _gh - _pan_y - 42; // 662 px

draw_set_color(make_color_rgb(12, 18, 26));
draw_rectangle(_pan_x + _sx, _pan_y + _sy, _pan_x + _pan_w + _sx, _pan_y + _pan_h + _sy, false);
draw_set_color(make_color_rgb(30, 50, 75));
draw_rectangle(_pan_x + _sx, _pan_y + _sy, _pan_x + _pan_w + _sx, _pan_y + _pan_h + _sy, true);

// -------------------------------------------------------------------------
// TAB 0: R&D LAB // ALLOY CHEMISTRY & PROTOTYPING MINIGAMES (Docs 02 & 03)
// -------------------------------------------------------------------------

if (active_tab == 0) {
    // Retired orphaned rd_subtab == 1 (Legacy Harmonic/Limb Stress benches replaced by Hangar 3.0 Assembly Minigame!)
    if (rd_subtab == 1) rd_subtab = 0;
    var _sub_tabs = [
        { id: 0, label: "[1. ALLOY CRUCIBLE]" },
        { id: 2, label: "[2. BLUEPRINT ARCHIVE]" },
        { id: 3, label: "[3. TECH RESEARCH TREE]" }
    ];
    var _sub_w = floor((_pan_w - 52) / 3);
    var _sub_y = _pan_y + 8;
    for (var stb = 0; stb < 3; stb++) {
        var _stbx = _pan_x + 16 + stb * (_sub_w + 10);
        var _stb_id = _sub_tabs[stb].id;
        var _stb_active = (rd_subtab == _stb_id);
        var _stb_hov = (_mx >= _stbx && _mx <= _stbx + _sub_w && _my >= _sub_y && _my <= _sub_y + 28);
        if (_stb_hov && _click) { rd_subtab = _stb_id; scr_audio_play_ui("click"); }

        draw_set_color(_stb_active ? make_color_rgb(30, 70, 110) : (_stb_hov ? make_color_rgb(20, 40, 60) : make_color_rgb(14, 22, 32)));
        draw_rectangle(_stbx + _sx, _sub_y + _sy, _stbx + _sub_w + _sx, _sub_y + 28 + _sy, false);
        draw_set_color(_stb_active ? make_color_rgb(100, 200, 255) : make_color_rgb(45, 75, 110));
        draw_rectangle(_stbx + _sx, _sub_y + _sy, _stbx + _sub_w + _sx, _sub_y + 28 + _sy, true);
        draw_set_color(_stb_active ? c_white : make_color_rgb(160, 190, 220));
        draw_text(_stbx + 14 + _sx, _sub_y + 6 + _sy, _sub_tabs[stb].label);
    }

    // ---------------------------------------------------------------------
    // SUB-TAB 0: CRUCIBLE ALLOY SYNTHESIS (docs/02_alloy_chemistry.md)
    // ---------------------------------------------------------------------
    if (rd_subtab == 0) {
        var _c_x = _pan_x + 20;
        var _c_y = _pan_y + 44;
        var _c_w = 680;
        var _c_h = _pan_h - 56;

        draw_set_color(make_color_rgb(8, 12, 16));
        draw_rectangle(_c_x + _sx, _c_y + _sy, _c_x + _c_w + _sx, _c_y + _c_h + _sy, false);
        draw_set_color(make_color_rgb(40, 65, 95));
        draw_rectangle(_c_x + _sx, _c_y + _sy, _c_x + _c_w + _sx, _c_y + _c_h + _sy, true);

        draw_set_color(make_color_rgb(100, 210, 255));
        draw_text_transformed(_c_x + 16 + _sx, _c_y + 12 + _sy, "CRUCIBLE: 1. LOAD ORE -> 2. MATCH TEMP/PSI -> 3. COOK", 0.88, 0.88, 0);

        // Crucible Tutorial Button on Header
        var _tut_btn_w = 104;
        var _tut_btn_x = _c_x + _c_w - _tut_btn_w - 12;
        var _tut_btn_y = _c_y + 8;
        var _tut_hov = (_mx >= _tut_btn_x && _mx <= _tut_btn_x + _tut_btn_w && _my >= _tut_btn_y && _my <= _tut_btn_y + 26);
        if (_tut_hov && _click) active_tutorial_modal = "CRUCIBLE";
        draw_set_color(_tut_hov ? make_color_rgb(80, 55, 20) : make_color_rgb(40, 28, 12));
        draw_rectangle(_tut_btn_x, _tut_btn_y, _tut_btn_x + _tut_btn_w, _tut_btn_y + 26, false);
        draw_set_color(make_color_rgb(255, 180, 60));
        draw_rectangle(_tut_btn_x, _tut_btn_y, _tut_btn_x + _tut_btn_w, _tut_btn_y + 26, true);
        draw_set_color(c_white);
        draw_text_transformed(_tut_btn_x + 10, _tut_btn_y + 6, "[?] GUIDE", 0.88, 0.88, 0);

        // Chamber Visualizer (16-Bit Front Mission Animated Thermal Furnace)
        var _win_x = _c_x + 24;
        var _win_y = _c_y + 44;
        var _win_w = 260;
        var _win_h = 220;

        // 1. Heavy Industrial Beveled Frame Housing
        scr_draw_snes_panel(_win_x + _sx, _win_y + _sy, _win_w, _win_h, "THERMAL CORE", make_color_rgb(255, 120, 40), true);

        // 2. High-Temperature Quartz Observation Viewport
        var _qz_x = _win_x + 10 + _sx;
        var _qz_y = _win_y + 34 + _sy;
        var _qz_w = _win_w - 20;
        var _qz_h = _win_h - 44;

        draw_set_color(make_color_rgb(8, 12, 16));
        draw_rectangle(_qz_x, _qz_y, _qz_x + _qz_w, _qz_y + _qz_h, false);

        // Heat Incandescence Glow Dynamics (blended with actual molten alloy hex chemistry!)
        var _temp_norm = clamp((crucible_temp_c - 25.0) / 4975.0, 0, 1);
        var _glow_r = lerp(45, 255, _temp_norm);
        var _glow_g = lerp(20, 200, clamp((_temp_norm - 0.2) * 1.25, 0, 1));
        var _glow_b = lerp(15, 255, clamp((_temp_norm - 0.7) * 3.3, 0, 1));
        var _core_glow_col = make_color_rgb(_glow_r, _glow_g, _glow_b);
        var _tot_in_qz = crucible_batch.mat_tungsten + crucible_batch.mat_silica_carb + crucible_batch.mat_tritium + crucible_batch.mat_syn_flux;
        if (_tot_in_qz > 0) {
            var _molten_mix = scr_get_alloy_procedural_color(crucible_batch, crucible_temp_c, crucible_pressure_psi);
            _core_glow_col = merge_color(_molten_mix, _core_glow_col, 0.45);
        }

        // Convection Molten Magma Bed (Undulating Wave Layer)
        var _bed_h = 32 + (_temp_norm * 40);
        var _bed_y = _qz_y + _qz_h - _bed_h;
        for (var bx = 0; bx < _qz_w; bx += 4) {
            var _wave_off = sin((current_time * 0.004) + (bx * 0.08)) * (3 + _temp_norm * 4);
            var _wave_top = clamp(_bed_y + _wave_off, _qz_y + 10, _qz_y + _qz_h - 2);
            draw_set_color(_core_glow_col);
            draw_set_alpha(0.75 + _temp_norm * 0.25);
            draw_rectangle(_qz_x + bx, _wave_top, _qz_x + bx + 3, _qz_y + _qz_h, false);
        }
        draw_set_alpha(1.0);

        // Radial Thermal Corona in Center
        draw_set_color(_core_glow_col);
        draw_set_alpha(0.20 + _temp_norm * 0.55);
        draw_circle(_qz_x + _qz_w / 2, _qz_y + _qz_h / 2, 28 + _temp_norm * 42, false);
        draw_set_alpha(1.0);

        // Dynamic Procedural Elemental Reaction Sparks
        var _spark_col = make_color_rgb(255, 140, 40);
        if (crucible_batch.mat_tritium > 0) _spark_col = make_color_rgb(0, 245, 255);
        else if (crucible_batch.mat_syn_flux > 0) _spark_col = make_color_rgb(255, 185, 50);
        else if (crucible_batch.mat_tungsten > 0) _spark_col = make_color_rgb(230, 240, 255);
        else if (crucible_batch.mat_silica_carb > 0) _spark_col = make_color_rgb(110, 140, 175);

        var _total_loaded = crucible_batch.mat_tungsten + crucible_batch.mat_silica_carb + crucible_batch.mat_tritium + crucible_batch.mat_syn_flux;
        var _spark_count = clamp(_total_loaded * 3 + floor(_temp_norm * 8), 4, 16);

        gpu_set_blendmode(bm_add);
        for (var sp = 0; sp < _spark_count; sp++) {
            var _sp_seed = sp * 73 + floor(current_time * 0.06);
            var _sp_norm_y = frac((current_time * 0.0012) + (sp / _spark_count));
            var _sp_x = _qz_x + 8 + ((_sp_seed mod (_qz_w - 16)));
            var _sp_y = _qz_y + _qz_h - (_sp_norm_y * (_qz_h - 10));

            if (sprite_exists(spr_fx_spark)) {
                draw_sprite_ext(spr_fx_spark, (current_time div 80) mod 4, _sp_x, _sp_y, 0.35, 0.35, sp * 45, _spark_col, 0.85);
            } else {
                draw_set_color(_spark_col);
                draw_set_alpha(0.85);
                draw_circle(_sp_x, _sp_y, 2, false);
                draw_set_alpha(1.0);
            }
        }
        gpu_set_blendmode(bm_normal);

        // Top Pressure Relief Steam Vents
        if (crucible_shake > 0 || crucible_pressure_psi > 6000.0) {
            draw_set_color(c_white);
            draw_set_alpha(0.40);
            for (var sv = 0; sv < 3; sv++) {
                var _svx = _qz_x + 20 + sv * 40;
                draw_line(_svx, _qz_y + 4, _svx + random_range(-4, 4), _qz_y + 24);
            }
            draw_set_alpha(1.0);
        }

        // Live Isometric Crystal Lattice Microstructure Preview (Top-Right of Thermal Core!)
        if (_tot_in_qz > 0) {
            var _clx = _qz_x + _qz_w - 30;
            var _cly = _qz_y + 28;
            var _cl_jit = (volatility_meter > 40) ? sin(current_time * 0.04) * 2.5 : 0;
            var _cl_col = (crucible_dopant_id != "") ? crucible_dopant_col : make_color_rgb(100, 235, 255);
            draw_set_color(make_color_rgb(10, 16, 26));
            draw_rectangle(_clx - 24, _cly - 22, _clx + 24, _cly + 24, false);
            draw_set_color(_cl_col);
            draw_rectangle(_clx - 24, _cly - 22, _clx + 24, _cly + 24, true);
            // Draw crisp isometric lattice wireframe (BCC / HCP / FCC)
            var _r_lat = 13;
            for (var _li = 0; _li < 6; _li++) {
                var _a1 = _li * 60 + current_time * 0.03;
                var _a2 = (_li + 1) * 60 + current_time * 0.03;
                draw_line(_clx + lengthdir_x(_r_lat, _a1) + _cl_jit, _cly + lengthdir_y(_r_lat * 0.65, _a1), _clx + lengthdir_x(_r_lat, _a2) + _cl_jit, _cly + lengthdir_y(_r_lat * 0.65, _a2));
                draw_circle(_clx + lengthdir_x(_r_lat, _a1) + _cl_jit, _cly + lengthdir_y(_r_lat * 0.65, _a1), 2, false);
            }
            draw_set_color(c_white);
            draw_circle(_clx, _cly, 2, false);
        }

        // 3-Mode Quench Bath FX Overlay (Oil Smoke / Cryo-LN2 Frost / Plasma Arc / Magnetic Pulse)
        if (variable_instance_exists(id, "quench_fx_timer") && quench_fx_timer > 0) {
            var _qfa = clamp(quench_fx_timer / 34.0, 0, 1);
            if (quench_fx_mode == "CRYO_LN2" || quench_fx_mode == "CRYO_QUENCH") {
                draw_set_alpha(_qfa * 0.55);
                draw_set_color(make_color_rgb(120, 235, 255));
                draw_rectangle(_qz_x, _qz_y, _qz_x + _qz_w, _qz_y + floor(_qz_h * (1.0 - _qfa * 0.4)), false);
            } else if (quench_fx_mode == "PLASMA_ANNEAL" || quench_fx_mode == "PLASMA_SINTERING") {
                draw_set_alpha(_qfa * 0.70);
                draw_set_color(make_color_rgb(205, 110, 255));
                draw_line_width(_qz_x, _qz_y + _qz_h * _qfa, _qz_x + _qz_w, _qz_y + _qz_h * _qfa, 6);
            } else if (quench_fx_mode == "MAGNETIC_PULSE" || quench_fx_mode == "VACUUM_INDUCTION") {
                draw_set_alpha(_qfa * 0.75);
                draw_set_color(make_color_rgb(90, 245, 215));
                draw_circle(_qz_x + _qz_w * 0.5, _qz_y + _qz_h * 0.5, (1.0 - _qfa) * 90, true);
            } else {
                draw_set_alpha(_qfa * 0.48);
                draw_set_color(make_color_rgb(255, 175, 70));
                draw_rectangle(_qz_x, _qz_y, _qz_x + _qz_w, _qz_y + _qz_h, false);
            }
            draw_set_alpha(1.0);
        }

        // Viewport Inner Border & Bevel
        draw_set_color(make_color_rgb(20, 28, 38));
        draw_rectangle(_qz_x, _qz_y, _qz_x + _qz_w, _qz_y + _qz_h, true);
        draw_set_color(make_color_rgb(70, 95, 125));
        draw_rectangle(_qz_x - 1, _qz_y - 1, _qz_x + _qz_w + 1, _qz_y + _qz_h + 1, true);

        // =====================================================================
        // Segmented SNES LED Gauges (Front Mission / Gihren's Greed Telemetry)
        // =====================================================================
        var _gauge_x = _win_x + _win_w + 24;
        var _gauge_y = _win_y;
        var _gw_w = 280;

        // 1. Temperature Gauge
        var _temp_col = (crucible_temp_c >= 2200 && crucible_temp_c <= 2500) ? c_lime : ((crucible_temp_c >= 4000 && crucible_temp_c <= 4950) ? c_aqua : ((crucible_temp_c > 2500 && crucible_temp_c < 4000) ? make_color_rgb(255, 180, 80) : make_color_rgb(255, 100, 60)));
        draw_set_color(c_white);
        draw_text(_gauge_x, _gauge_y, "CHAMBER TEMPERATURE:");
        draw_set_color(_temp_col);
        draw_text(_gauge_x, _gauge_y + 18, string(floor(crucible_temp_c)) + " °C  [OP RANGE: 1700 - 4950°C]");
        scr_draw_snes_gauge(_gauge_x, _gauge_y + 38, _gw_w, 16, crucible_temp_c, 5000.0, _temp_col, -1, 6);

        // 2. Pressure Gauge
        var _psi_norm = clamp(crucible_pressure_psi / 10000.0, 0, 1);
        var _psi_col = (crucible_pressure_psi > 1200 && crucible_batch.mat_silica_carb > 0 && crucible_batch.mat_tritium == 0) ? c_red : ((crucible_pressure_psi >= 4000) ? make_color_rgb(100, 240, 255) : make_color_rgb(120, 200, 255));
        draw_set_color(c_white);
        draw_text(_gauge_x, _gauge_y + 64, "PRESSURE CHAMBER:");
        draw_set_color(_psi_col);
        draw_text(_gauge_x, _gauge_y + 82, string(floor(crucible_pressure_psi)) + " PSI  [VAC <800 | COMP >4000]");
        scr_draw_snes_gauge(_gauge_x, _gauge_y + 102, _gw_w, 16, crucible_pressure_psi, 10000.0, _psi_col, -1, 6);

        // 3. Volatility Gauge
        var _vol_col = (volatility_meter > 70) ? c_red : ((volatility_meter > 35) ? c_yellow : c_lime);
        draw_set_color(c_white);
        draw_text(_gauge_x, _gauge_y + 128, "CHEMICAL VOLATILITY:");
        draw_set_color(_vol_col);
        draw_text(_gauge_x, _gauge_y + 146, string(floor(volatility_meter)) + " %  [BREACH LIMIT: 90%]");

        if (volatility_meter > 70) {
            scr_draw_snes_hazard_bar(_gauge_x, _gauge_y + 164, _gw_w, 8, true);
            scr_draw_snes_gauge(_gauge_x, _gauge_y + 174, _gw_w, 14, volatility_meter, 100.0, _vol_col, -1, 6);
        } else {
            scr_draw_snes_gauge(_gauge_x, _gauge_y + 166, _gw_w, 16, volatility_meter, 100.0, _vol_col, -1, 6);
        }

        // Discrete Step Thermal & Pressure Controls
        var _act_y = _win_y + _win_h + 18;
        var _abw = 136;
        var _abh = 36;

        // + HEAT
        var _h1_hov = (_mx >= _win_x && _mx <= _win_x + _abw && _my >= _act_y && _my <= _act_y + _abh);
        if (_h1_hov && _click) crucible_heat(400);
        draw_set_color(_h1_hov ? make_color_rgb(90, 35, 15) : make_color_rgb(45, 18, 10));
        draw_rectangle(_win_x, _act_y, _win_x + _abw, _act_y + _abh, false);
        draw_set_color(make_color_rgb(255, 110, 40));
        draw_rectangle(_win_x, _act_y, _win_x + _abw, _act_y + _abh, true);
        draw_set_color(c_white);
        draw_text_transformed(_win_x + 14, _act_y + 10, "+400C HEAT", 0.88, 0.88, 0);

        // - COOL
        var _c1_x = _win_x + _abw + 10;
        var _c1_hov = (_mx >= _c1_x && _mx <= _c1_x + _abw && _my >= _act_y && _my <= _act_y + _abh);
        if (_c1_hov && _click) crucible_cool(400);
        draw_set_color(_c1_hov ? make_color_rgb(20, 60, 90) : make_color_rgb(14, 30, 48));
        draw_rectangle(_c1_x, _act_y, _c1_x + _abw, _act_y + _abh, false);
        draw_set_color(make_color_rgb(80, 180, 255));
        draw_rectangle(_c1_x, _act_y, _c1_x + _abw, _act_y + _abh, true);
        draw_set_color(c_white);
        draw_text_transformed(_c1_x + 14, _act_y + 10, "-400C COOL", 0.88, 0.88, 0);

        // + COMPRESS
        var _p1_x = _c1_x + _abw + 10;
        var _p1_hov = (_mx >= _p1_x && _mx <= _p1_x + _abw && _my >= _act_y && _my <= _act_y + _abh);
        if (_p1_hov && _click) crucible_compress(800);
        draw_set_color(_p1_hov ? make_color_rgb(60, 35, 75) : make_color_rgb(30, 18, 42));
        draw_rectangle(_p1_x, _act_y, _p1_x + _abw, _act_y + _abh, false);
        draw_set_color(make_color_rgb(180, 100, 240));
        draw_rectangle(_p1_x, _act_y, _p1_x + _abw, _act_y + _abh, true);
        draw_set_color(c_white);
        draw_text_transformed(_p1_x + 18, _act_y + 10, "+800 PSI", 0.88, 0.88, 0);

        // - VENT PRESSURE
        var _v1_x = _p1_x + _abw + 10;
        var _v1_hov = (_mx >= _v1_x && _mx <= _v1_x + _abw && _my >= _act_y && _my <= _act_y + _abh);
        if (_v1_hov && _click) crucible_vent();
        draw_set_color(_v1_hov ? make_color_rgb(25, 75, 70) : make_color_rgb(14, 38, 35));
        draw_rectangle(_v1_x, _act_y, _v1_x + _abw, _act_y + _abh, false);
        draw_set_color(make_color_rgb(60, 220, 200));
        draw_rectangle(_v1_x, _act_y, _v1_x + _abw, _act_y + _abh, true);
        draw_set_color(c_white);
        draw_text_transformed(_v1_x + 14, _act_y + 10, "VENT VALVES", 0.88, 0.88, 0);

        // Raw Material Hopper Section + Drill Resonance Extraction Button
        var _hop_y = _act_y + _abh + 18;
        draw_set_color(make_color_rgb(240, 210, 100));
        draw_text(_win_x, _hop_y, "BATCH INGREDIENT HOPPER & WAREHOUSE LOADING:");
        var _dr_x = _win_x + 444;
        var _dr_hov = (_mx >= _dr_x && _mx <= _dr_x + 150 && _my >= _hop_y - 4 && _my <= _hop_y + 18);
        if (_dr_hov && _click && !quench_active) drill_start_extraction();
        scr_draw_snes_button(_dr_x, _hop_y - 4, 150, 22, "[DRILL ORE -250Cr]", _dr_hov, false, make_color_rgb(240, 180, 60));

        var _mats = ["mat_tungsten", "mat_silica_carb", "mat_tritium", "mat_syn_flux"];
        var _mat_names = ["Tungsten (W)", "Silica Carbide", "Tritium (Tr)", "Flux (Fx)"];
        var _mat_sprs = [spr_icon_tungsten, spr_icon_silica, spr_icon_tritium, spr_icon_flux];

        for (var mi = 0; mi < 4; mi++) {
            var _mx_box = _win_x + mi * 148;
            var _my_box = _hop_y + 24;

            draw_set_color(make_color_rgb(14, 20, 28));
            draw_rectangle(_mx_box, _my_box, _mx_box + 138, _my_box + 76, false);
            draw_set_color(make_color_rgb(35, 55, 80));
            draw_rectangle(_mx_box, _my_box, _mx_box + 138, _my_box + 76, true);

            // Material Icon
            if (sprite_exists(_mat_sprs[mi])) {
                draw_sprite_ext(_mat_sprs[mi], 0, _mx_box + 8, _my_box + 8, 0.45, 0.45, 0, c_white, 1.0);
            }

            draw_set_color(c_white);
            var _mn_sc = min(0.84, 84 / max(1, string_width(_mat_names[mi])));
            draw_text_transformed(_mx_box + 46, _my_box + 6, _mat_names[mi], _mn_sc, _mn_sc, 0);
            var _m_loaded = variable_struct_get(crucible_batch, _mats[mi]);
            var _m_owned = instance_exists(obj_GameManager) ? obj_GameManager.get_raw_material(_mats[mi]) : 0;
            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text_transformed(_mx_box + 46, _my_box + 20, "In: " + string(_m_loaded) + " | Own: " + string(_m_owned), 0.72, 0.72, 0);

            // Load Button
            var _lb_y = _my_box + 46;
            var _lb_hov = (_mx >= _mx_box + 8 && _mx <= _mx_box + 130 && _my >= _lb_y && _my <= _lb_y + 24);
            if (_lb_hov && _click) crucible_load_mat(_mats[mi]);
            scr_draw_snes_button(_mx_box + 8, _lb_y, 122, 24, "[+1 LOAD]", _lb_hov, false, make_color_rgb(60, 200, 100));
        }

        // Action: Purge & Execute Synthesis / Thermal Quench Minigame
        var _exec_y = _hop_y + 112;
        var _purg_hov = (_mx >= _win_x && _mx <= _win_x + 150 && _my >= _exec_y && _my <= _exec_y + 38);
        if (_purg_hov && _click) { quench_active = false; crucible_purge_hopper(); }
        scr_draw_snes_button(_win_x, _exec_y, 150, 38, "[PURGE HOPPER]", _purg_hov, false, make_color_rgb(240, 80, 80));

        var _syn_btn_x = _win_x + 158;
        var _syn_btn_w = 326;
        var _syn_hov = (_mx >= _syn_btn_x && _mx <= _syn_btn_x + _syn_btn_w && _my >= _exec_y && _my <= _exec_y + 38);
        if (_syn_hov && _click) {
            if (quench_active) crucible_resolve_quench();
            else crucible_start_quench_cook();
        }
        var _ft_ui = instance_exists(obj_GameManager) ? obj_GameManager.get_forge_upgrade_tier() : 0;
        var _batch_cnt = (_ft_ui >= 5) ? 5 : 3;
        var _ck3_x = _syn_btn_x + 332;
        var _ck3_w = 104;
        var _ck3_hov = (_mx >= _ck3_x && _mx <= _ck3_x + _ck3_w && _my >= _exec_y && _my <= _exec_y + 38);
        if (_ck3_hov && _click && !quench_active) {
            var _ok_x3 = true;
            if (instance_exists(obj_GameManager)) {
                var _ck_keys = ["mat_tungsten", "mat_silica_carb", "mat_tritium", "mat_syn_flux"];
                var _tot_load = 0;
                for (var cki = 0; cki < 4; cki++) {
                    var _req_one = variable_struct_get(crucible_batch, _ck_keys[cki]);
                    _tot_load += _req_one;
                    if (_req_one > 0 && obj_GameManager.get_raw_material(_ck_keys[cki]) < _req_one * (_batch_cnt - 1)) {
                        _ok_x3 = false;
                    }
                }
                if (_tot_load <= 0) _ok_x3 = false;
            }
            if (_ok_x3) {
                crucible_repeat_queue = _batch_cnt - 1;
                crucible_start_quench_cook();
                show_toast("CRUCIBLE AUTO-REPEAT: " + string(_batch_cnt) + "x Batch Sequence Started!", c_lime);
            } else {
                show_toast("COOK x" + string(_batch_cnt) + ": Load hopper & ensure " + string(_batch_cnt) + "x raw ore stock!", c_orange);
            }
        }
        scr_draw_snes_button(_ck3_x, _exec_y, _ck3_w, 38, (crucible_repeat_queue > 0) ? ("AUTO: +" + string(crucible_repeat_queue)) : ("[COOK x" + string(_batch_cnt) + "]"), _ck3_hov, (crucible_repeat_queue > 0), make_color_rgb(240, 180, 60));
        if (quench_active) {
            // Draw interactive Thermal Quench Timing Bar inside the button (Lv.2+ widens S-sweet spot!)
            draw_set_color(make_color_rgb(18, 24, 34));
            draw_rectangle(_syn_btn_x, _exec_y, _syn_btn_x + _syn_btn_w, _exec_y + 38, false);
            draw_set_color(make_color_rgb(150, 115, 25));
            draw_rectangle(_syn_btn_x + _syn_btn_w * 0.28, _exec_y + 3, _syn_btn_x + _syn_btn_w * 0.72, _exec_y + 35, false);
            var _q_gl = (_ft_ui >= 2) ? 0.38 : 0.42;
            var _q_gh = (_ft_ui >= 2) ? 0.62 : 0.58;
            draw_set_color(make_color_rgb(40, 190, 95));
            draw_rectangle(_syn_btn_x + _syn_btn_w * _q_gl, _exec_y + 3, _syn_btn_x + _syn_btn_w * _q_gh, _exec_y + 35, false);
            // Moving Cursor Needle
            var _q_cx = _syn_btn_x + quench_cursor * _syn_btn_w;
            draw_set_color(c_white);
            draw_rectangle(_q_cx - 3, _exec_y, _q_cx + 3, _exec_y + 38, false);
            draw_set_color(c_yellow);
            draw_rectangle(_syn_btn_x, _exec_y, _syn_btn_x + _syn_btn_w, _exec_y + 38, true);
            var _q_lbl = (quench_mode == "DRILL") ? "DRILL: [SPACE / CLICK] IN GREEN!" : ((quench_mode == "CENTRIFUGE") ? "PURIFY: [SPACE / CLICK] IN GREEN!" : "QUENCH: [SPACE / CLICK] IN GREEN!");
            var _q_sc = min(0.84, (_syn_btn_w - 16) / max(1, string_width(_q_lbl)));
            draw_set_color(c_white);
            draw_text_transformed(_syn_btn_x + 8, _exec_y + 12, _q_lbl, _q_sc, _q_sc, 0);
        } else {
            scr_draw_snes_button(_syn_btn_x, _exec_y, _syn_btn_w, 38, ">> COOK & QUENCH ALLOY (" + format_display_label(crucible_process_method) + ") <<", _syn_hov, false, make_color_rgb(60, 240, 120));
        }

        // Primary Quench Bath Bar (4 Tactile Quench Modes) + Rare Element Dopant Socket!
        var _qb_y = _exec_y + 42;
        var _q_baths = [
            { id: "OIL_QUENCH",     lbl: "OIL +ARM",   col: make_color_rgb(255, 175, 70) },
            { id: "CRYO_LN2",       lbl: "CRYO -WT",   col: make_color_rgb(95, 235, 255) },
            { id: "PLASMA_ANNEAL",  lbl: "PLASMA +HT", col: make_color_rgb(210, 125, 255) },
            { id: "MAGNETIC_PULSE", lbl: "MAG +RAM",   col: make_color_rgb(95, 245, 185) }
        ];
        for (var _qbi = 0; _qbi < 4; _qbi++) {
            var _qbx = _win_x + _qbi * 102;
            var _qbe = _q_baths[_qbi];
            var _qb_sel = (crucible_process_method == _qbe.id);
            var _qb_hov = (_mx >= _qbx && _mx <= _qbx + 98 && _my >= _qb_y && _my <= _qb_y + 22);
            if (_qb_hov && _click && !quench_active) {
                crucible_process_method = _qbe.id;
                scr_audio_play_ui("select");
            }
            scr_draw_snes_button(_qbx, _qb_y, 98, 22, _qbe.lbl, _qb_hov, _qb_sel, _qbe.col);
        }
        // Rare Element Dopant Socket (right side of Quench Bar)
        var _dp_x = _win_x + 412;
        var _dp_w = 182;
        var _dp_hov = (_mx >= _dp_x && _mx <= _dp_x + _dp_w && _my >= _qb_y && _my <= _qb_y + 22);
        if (_dp_hov && _click && !quench_active) {
            if (crucible_dopant_id != "") crucible_eject_dopant();
            else { crucible_subview = 2; scr_audio_play_ui("tab"); }
        }
        scr_draw_snes_button(_dp_x, _qb_y, _dp_w, 22, (crucible_dopant_id != "") ? ("DOPANT: " + crucible_dopant_label + " [X]") : "DOPANT (118)", _dp_hov, (crucible_dopant_id != ""), (crucible_dopant_id != "") ? crucible_dopant_col : make_color_rgb(130, 195, 235));

        // Advanced Metallurgy Drawer Toggle + Direct Next-Step Hangar Shortcut
        var _adv_tog_y = _qb_y + 26;
        var _adv_tog_w = 180;
        var _adv_tog_hov = (_mx >= _win_x && _mx <= _win_x + _adv_tog_w && _my >= _adv_tog_y && _my <= _adv_tog_y + 24);
        if (_adv_tog_hov && _click) {
            crucible_advanced_open = !crucible_advanced_open;
            scr_audio_play_ui("tab");
        }
        scr_draw_snes_button(_win_x, _adv_tog_y, _adv_tog_w, 24, crucible_advanced_open ? "[- HIDE ADVANCED]" : "[+ ADVANCED OPS]", _adv_tog_hov, crucible_advanced_open, make_color_rgb(110, 195, 240));

        var _to_hg_x = _win_x + 190;
        var _to_hg_w = 240;
        var _to_hg_hov = (_mx >= _to_hg_x && _mx <= _to_hg_x + _to_hg_w && _my >= _adv_tog_y && _my <= _adv_tog_y + 24);
        if (_to_hg_hov && _click) {
            active_tab = 1;
            factory_subtab = 1; // Jump straight into [2. QUICK BUILD & PILOTS]
            scr_audio_play_ui("tab");
            scr_audio_play_location_bgm("hq");
        }
        scr_draw_snes_button(_to_hg_x, _adv_tog_y, _to_hg_w, 24, "NEXT: BUILD MECH IN HANGAR >>", _to_hg_hov, false, make_color_rgb(70, 225, 140));

        if (crucible_advanced_open) {
        // Refinery Purity & Process Method Bar (Schedule 1 Mixing + Extraction Loop)
        var _pm_y = _adv_tog_y + 28;
        var _gm_ref = instance_exists(obj_GameManager) ? obj_GameManager : undefined;
        var _ctier = !is_undefined(_gm_ref) ? (_gm_ref.facilities.crucible_tier ?? 1) : 1;
        var _mtier = (!is_undefined(_gm_ref) && variable_struct_exists(_gm_ref, "research_tracks")) ? (_gm_ref.research_tracks.mining_tier ?? 1) : 1;
        var _p_methods = [
            { id: "ARC_SMELT", lbl: "ARC SMELT", ok: true },
            { id: "VACUUM_INDUCTION", lbl: "VACUUM IND", ok: (_ctier >= 1) },
            { id: "PLASMA_SINTERING", lbl: "PLASMA", ok: (_ctier >= 2) },
            { id: "CRYO_QUENCH", lbl: "CRYO-QUENCH", ok: (_mtier >= 2 || _ctier >= 2) }
        ];
        for (var pm = 0; pm < 4; pm++) {
            var _pmx = _win_x + pm * 102;
            var _pme = _p_methods[pm];
            var _pm_sel = (crucible_process_method == _pme.id);
            var _pm_hov = (_mx >= _pmx && _mx <= _pmx + 98 && _my >= _pm_y && _my <= _pm_y + 22);
            if (_pm_hov && _click) {
                if (_pme.ok) { crucible_process_method = _pme.id; scr_audio_play_ui("select"); }
                else show_toast("LOCKED: Upgrade Crucible / Mining R&D Tier!", c_orange);
            }
            scr_draw_snes_button(_pmx, _pm_y, 98, 22, _pme.ok ? _pme.lbl : ("LCK:" + _pme.lbl), _pm_hov, _pm_sel, _pme.ok ? make_color_rgb(80, 190, 255) : make_color_rgb(140, 70, 70));
        }

        // Refinery Method + Slag Recovery Button (Unified with 5-Tier Forge Upgrade Track!)
        var _ref_names = ["CRUSH 1.0x", "LEACH 1.12x", "CENTRI 1.25x"];
        var _ref_x = _win_x + 412;
        var _ref_hov = (_mx >= _ref_x && _mx <= _ref_x + 92 && _my >= _pm_y && _my <= _pm_y + 22);
        var _ft_ref = instance_exists(obj_GameManager) ? obj_GameManager.get_forge_upgrade_tier() : 0;
        if (_ref_hov && _click) {
            var _next_ref = (refinery_method_idx + 1) mod 3;
            if (_next_ref == 0 || (_next_ref == 1 && _ft_ref >= 2) || (_next_ref == 2 && _ft_ref >= 4)) {
                refinery_method_idx = _next_ref;
                refinery_purity_mult = (refinery_method_idx == 2) ? 1.25 : ((refinery_method_idx == 1) ? 1.12 : 1.0);
                scr_audio_play_ui("select");
            } else {
                refinery_method_idx = 0;
                refinery_purity_mult = 1.0;
                show_toast((_next_ref == 1) ? "ACID LEACH LOCKED: Upgrade Forge to Lv.2!" : "CENTRIFUGE LOCKED: Upgrade Forge to Lv.4!", c_orange);
            }
        }
        scr_draw_snes_button(_ref_x, _pm_y, 92, 22, _ref_names[refinery_method_idx], _ref_hov, false, make_color_rgb(200, 170, 70));

        var _slg_x = _win_x + 508;
        var _slg_hov = (_mx >= _slg_x && _mx <= _slg_x + 86 && _my >= _pm_y && _my <= _pm_y + 22);
        if (_slg_hov && _click && !quench_active) centrifuge_start_purge();
        scr_draw_snes_button(_slg_x, _pm_y, 86, 22, "[PURIFY]", _slg_hov, false, make_color_rgb(100, 230, 210));

        // H1 + G2: Overclock Toggle + 1-Click Crucible Recipe Presets Row
        var _h1_y = _pm_y + 26;
        var _oc_x = _win_x;
        var _oc_w = 138;
        var _oc_hov = (_mx >= _oc_x && _mx <= _oc_x + _oc_w && _my >= _h1_y && _my <= _h1_y + 22);
        if (_oc_hov && _click) {
            crucible_overclock_enabled = !crucible_overclock_enabled;
            scr_audio_play_ui(crucible_overclock_enabled ? "confirm" : "click");
            show_toast(crucible_overclock_enabled ? "CATALYST OVERCLOCK ON: +S-Grade Odds & +2 Yield (High Instability)!" : "CATALYST OVERCLOCK OFF: Standard Thermal Stability.", crucible_overclock_enabled ? make_color_rgb(255, 160, 60) : c_aqua);
        }
        scr_draw_snes_button(_oc_x, _h1_y, _oc_w, 22, crucible_overclock_enabled ? "[OVERCLOCK: ON]" : "[OVERCLOCK: OFF]", _oc_hov, crucible_overclock_enabled, crucible_overclock_enabled ? make_color_rgb(255, 140, 50) : make_color_rgb(130, 160, 190));

        var _codex_presets = scr_alloy_codex_get_all();
        var _preset_defaults = [
            { name: "VANGUARD", process_method: "ARC_SMELT", raw_inputs: { mat_tungsten: 2, mat_silica_carb: 1, mat_syn_flux: 1, mat_tritium: 0 } },
            { name: "AEROSTEEL", process_method: "VACUUM_INDUCTION", raw_inputs: { mat_tungsten: 1, mat_silica_carb: 2, mat_syn_flux: 1, mat_tritium: 0 } },
            { name: "HYPERION", process_method: "PLASMA_SINTERING", raw_inputs: { mat_tungsten: 1, mat_silica_carb: 1, mat_syn_flux: 1, mat_tritium: 1 } }
        ];
        for (var pr = 0; pr < 3; pr++) {
            var _pr_item = (pr < array_length(_codex_presets) && variable_struct_exists(_codex_presets[pr], "raw_inputs")) ? _codex_presets[pr] : _preset_defaults[pr];
            var _prx = _win_x + 144 + pr * 150;
            var _pr_hov = (_mx >= _prx && _mx <= _prx + 146 && _my >= _h1_y && _my <= _h1_y + 22);
            if (_pr_hov && _click) {
                crucible_purge_hopper();
                var _pri = _pr_item.raw_inputs;
                var _pr_keys = ["mat_tungsten", "mat_silica_carb", "mat_tritium", "mat_syn_flux"];
                for (var pk = 0; pk < 4; pk++) {
                    var _pneed = variable_struct_exists(_pri, _pr_keys[pk]) ? variable_struct_get(_pri, _pr_keys[pk]) : 0;
                    for (var pj = 0; pj < _pneed; pj++) crucible_load_mat(_pr_keys[pk]);
                }
                if (variable_struct_exists(_pr_item, "process_method")) crucible_process_method = _pr_item.process_method;
                scr_audio_play_ui("select");
                show_toast("PRESET LOADED: " + string_upper(string_copy(_pr_item.name, 1, 14)), c_aqua);
            }
            scr_draw_snes_button(_prx, _h1_y, 146, 22, "P" + string(pr + 1) + ": " + string_copy(string_upper(_pr_item.name), 1, 11), _pr_hov, false, make_color_rgb(95, 195, 240));
        }
        } // end crucible_advanced_open

        // =========================================================================
        // RIGHT PANEL: CHROMATIC ALLOY METALLURGY CODEX & LIVE COLOR PREVIEW (DOC 14)
        // =========================================================================
        var _met_x = _c_x + _c_w + 20;
        var _met_y = _c_y;
        var _met_w = _pan_w - (_c_w + 40);
        var _met_h = _c_h;

        draw_set_color(make_color_rgb(8, 12, 16));
        draw_rectangle(_met_x + _sx, _met_y + _sy, _met_x + _met_w + _sx, _met_y + _met_h + _sy, false);
        draw_set_color(make_color_rgb(40, 65, 95));
        draw_rectangle(_met_x + _sx, _met_y + _sy, _met_x + _met_w + _sx, _met_y + _met_h + _sy, true);

        // TOP SUBVIEW SELECTOR: [1. FURNACE] | [2. CODEX] | [3. ELEMENTS (118)]
        var _c_views = [
            "[1. FURNACE]",
            "[2. CODEX (" + string(array_length(scr_alloy_codex_get_all())) + ")]",
            "[3. ELEMENTS (118)]"
        ];
        var _cv_w = (_met_w - 40) / 3;
        for (var cv = 0; cv < 3; cv++) {
            var _cvx = _met_x + 16 + cv * (_cv_w + 8);
            var _cv_active = (crucible_subview == cv);
            var _cv_hov = (_mx >= _cvx && _mx <= _cvx + _cv_w && _my >= _met_y + 8 && _my <= _met_y + 34);
            if (_cv_hov && _click) crucible_subview = cv;

            draw_set_color(_cv_active ? make_color_rgb(35, 75, 120) : (_cv_hov ? make_color_rgb(20, 40, 65) : make_color_rgb(12, 18, 26)));
            draw_rectangle(_cvx, _met_y + 8, _cvx + _cv_w, _met_y + 34, false);
            draw_set_color(_cv_active ? make_color_rgb(100, 220, 255) : make_color_rgb(45, 75, 105));
            draw_rectangle(_cvx, _met_y + 8, _cvx + _cv_w, _met_y + 34, true);
            draw_set_color(_cv_active ? c_white : make_color_rgb(160, 190, 220));
            var _cv_sc = min(0.86, (_cv_w - 14) / max(1, string_width(_c_views[cv])));
            draw_text_transformed(_cvx + 8, _met_y + 14, _c_views[cv], _cv_sc, _cv_sc, 0);
        }

        // --- SUBVIEW 0: LIVE STOICHIOMETRIC REACTION PREVIEW & 8 MASTER ALLOYS ---
        if (crucible_subview == 0) {
            // 1. Detect Target Canonical Sintering Alloy from Current Batch
            var _tgt_name = "PROCEDURAL METALLURGICAL DISCOVERY";
            var _tgt_tier = "TIER ?";
            var _tgt_t_min = 1500; var _tgt_t_max = 5000;
            var _tgt_p_min = 0; var _tgt_p_max = 10000;
            var _tgt_bonus = "Combinatorial Material Exploration";
            var _tgt_purity = 95;
            var _is_known_tgt = false;

            if (crucible_batch.mat_tungsten == 2 && crucible_batch.mat_silica_carb == 1 && crucible_batch.mat_syn_flux == 0 && crucible_batch.mat_tritium == 0) {
                _tgt_name = "VANGUARD COMPOSITE ARMOR"; _tgt_tier = "TIER 1";
                _tgt_t_min = 2200; _tgt_t_max = 2500; _tgt_p_min = 0; _tgt_p_max = 1200;
                _tgt_bonus = "+30% Kinetic Defense Plating"; _tgt_purity = 99; _is_known_tgt = true;
            } else if (crucible_batch.mat_tritium >= 1 && crucible_batch.mat_syn_flux >= 1 && crucible_batch.mat_tungsten >= 1 && crucible_batch.mat_silica_carb == 0) {
                _tgt_name = "HYPERION SUPERCONDUCTOR MATRIX"; _tgt_tier = "TIER 2";
                _tgt_t_min = 4000; _tgt_t_max = 4600; _tgt_p_min = 4000; _tgt_p_max = 10000;
                _tgt_bonus = "Apex Tokamak Core Superconductor"; _tgt_purity = 98; _is_known_tgt = true;
            } else if (crucible_batch.mat_silica_carb >= 1 && crucible_batch.mat_syn_flux >= 2 && crucible_batch.mat_tungsten == 0 && crucible_batch.mat_tritium == 0) {
                _tgt_name = "AEROSTEEL VERNIER FLUX"; _tgt_tier = "TIER 2";
                _tgt_t_min = 1800; _tgt_t_max = 2250; _tgt_p_min = 0; _tgt_p_max = 1200;
                _tgt_bonus = "Lightweight High-G Thruster Shell"; _tgt_purity = 97; _is_known_tgt = true;
            } else if (crucible_batch.mat_tungsten >= 3 && crucible_batch.mat_silica_carb >= 1 && crucible_batch.mat_syn_flux >= 1 && crucible_batch.mat_tritium == 0) {
                _tgt_name = "ADAMANTINE HEAVY CARBIDE"; _tgt_tier = "TIER 3";
                _tgt_t_min = 3000; _tgt_t_max = 3550; _tgt_p_min = 3000; _tgt_p_max = 10000;
                _tgt_bonus = "Superheavy Ballistic Deflection"; _tgt_purity = 98; _is_known_tgt = true;
            } else if (crucible_batch.mat_tungsten >= 3 && crucible_batch.mat_syn_flux >= 2 && crucible_batch.mat_tritium >= 1 && crucible_batch.mat_silica_carb == 0) {
                _tgt_name = "REACTIVE DAMASCUS COMPOSITE"; _tgt_tier = "TIER 5";
                _tgt_t_min = 3400; _tgt_t_max = 3800; _tgt_p_min = 4500; _tgt_p_max = 7000;
                _tgt_bonus = "+35% Explosive Kinetic Deflection"; _tgt_purity = 99; _is_known_tgt = true;
            } else if (crucible_batch.mat_tungsten >= 1 && crucible_batch.mat_tritium >= 2 && crucible_batch.mat_syn_flux >= 2 && crucible_batch.mat_silica_carb == 0) {
                _tgt_name = "TACHYON SUPERALLOY MATRIX"; _tgt_tier = "APEX 5";
                _tgt_t_min = 4600; _tgt_t_max = 4950; _tgt_p_min = 8000; _tgt_p_max = 10000;
                _tgt_bonus = "+40% Energy Weapon Output Conduit"; _tgt_purity = 99; _is_known_tgt = true;
            } else if (crucible_batch.mat_silica_carb >= 3 && crucible_batch.mat_syn_flux >= 2 && crucible_batch.mat_tungsten == 0 && crucible_batch.mat_tritium == 0) {
                _tgt_name = "LUNAR AEROGEL MATRIX"; _tgt_tier = "TIER 4";
                _tgt_t_min = 1700; _tgt_t_max = 2100; _tgt_p_min = 0; _tgt_p_max = 800;
                _tgt_bonus = "-40% Chassis Mass / +50% Heat Venting"; _tgt_purity = 96; _is_known_tgt = true;
            } else if (crucible_batch.mat_tungsten >= 3 && crucible_batch.mat_silica_carb >= 1 && crucible_batch.mat_tritium >= 2 && crucible_batch.mat_syn_flux == 0) {
                _tgt_name = "SOL FERRITE HIGH-PERMEABILITY"; _tgt_tier = "TIER 5";
                _tgt_t_min = 4100; _tgt_t_max = 4400; _tgt_p_min = 5500; _tgt_p_max = 8500;
                _tgt_bonus = "+45% Railgun Velocity & Shield Pierce"; _tgt_purity = 98; _is_known_tgt = true;
            }

            // For custom experimental mixes, compute the TRUE safe/optimal target window!
            var _pw_tgt = scr_alloy_get_target_window(crucible_batch);
            if (!_is_known_tgt) {
                _tgt_t_min = _pw_tgt.t_min;
                _tgt_t_max = _pw_tgt.t_max;
                _tgt_p_min = _pw_tgt.p_min;
                _tgt_p_max = _pw_tgt.p_max;
            }
            var _temp_ok = (crucible_temp_c >= _tgt_t_min && crucible_temp_c <= _tgt_t_max);
            var _psi_ok = (crucible_pressure_psi >= _tgt_p_min && crucible_pressure_psi <= _tgt_p_max);
            var _ft_lv = instance_exists(obj_GameManager) ? obj_GameManager.get_forge_upgrade_tier() : 0;
            var _ft_cur_sp = instance_exists(obj_GameManager) ? obj_GameManager.get_forge_upgrade_spec(_ft_lv) : { name: "Derelict Furnace" };

            // 2. Render Live Stoichiometric Reaction Plaque (Unified 5-Tier Forge Hardware Upgrade Track!)
            var _bw_y = _met_y + 44;
            scr_draw_snes_panel(_met_x + 16, _bw_y, _met_w - 32, 132, "FORGE LV." + string(_ft_lv) + " // " + string_upper(_ft_cur_sp.name), make_color_rgb(100, 220, 255), true);

            // Ingot Swatch Preview + Explicit "SWATCH" Label
            scr_draw_alloy_swatch(_met_x + 28, _bw_y + 38, 110, 56, crucible_batch);
            draw_set_color(make_color_rgb(160, 200, 235));
            draw_text_transformed(_met_x + 56, _bw_y + 98, "SWATCH", 0.70, 0.70, 0);

            var _cur_hex = scr_alloy_get_hex(crucible_batch);
            var _batch_tot = crucible_batch.mat_tungsten + crucible_batch.mat_silica_carb + crucible_batch.mat_tritium + crucible_batch.mat_syn_flux;

            // Target Alloy Header & Classification (auto-scaled so long names never overflow plaque)
            var _tgt_hdr = _tgt_name + " [" + _tgt_tier + "]";
            draw_set_color(make_color_rgb(255, 215, 80));
            draw_text_transformed(_met_x + 150, _bw_y + 34, _tgt_hdr, min(0.84, (_met_w - 172) / max(1, string_width(_tgt_hdr))), 0.84, 0);

            // Unified 5-Tier Sensor Readout: Lv.0 Blind | Lv.1-3 Directional Hints | Lv.4-5 Exact Optimal Windows!
            var _stat_t_str = "";
            var _stat_p_str = "";
            if (_batch_tot <= 0) {
                _stat_t_str = "[TEMP: LOAD ORE FIRST]";
                _stat_p_str = "[PRESS: STANDBY]";
            } else if (_ft_lv == 0 && !_is_known_tgt) {
                _stat_t_str = "[TEMP: BLIND -- UPGRADE LV.1]";
                _stat_p_str = "[PRESS: UNCALIBRATED]";
            } else if (_ft_lv < 4 && !_is_known_tgt) {
                var _t_gap = (crucible_temp_c < _tgt_t_min) ? (_tgt_t_min - crucible_temp_c) : ((crucible_temp_c > _tgt_t_max) ? (crucible_temp_c - _tgt_t_max) : 0);
                _stat_t_str = _temp_ok ? "[TEMP: * SWEET SPOT *]" : ((crucible_temp_c < _tgt_t_min) ? ((_t_gap > 600) ? "[TEMP: COLD ++ HEAT UP]" : "[TEMP: WARMER + HEAT]") : "[TEMP: TOO HOT - COOL]");
                _stat_p_str = _psi_ok ? "[PRESS: * LOCKED *]" : ((crucible_pressure_psi < _tgt_p_min) ? "[PRESS: HIGHER PSI +]" : "[PRESS: VENT PSI -]");
            } else {
                _stat_t_str = _temp_ok ? ("[TEMP: OPTIMAL " + string(floor(crucible_temp_c)) + "°C]") : ((crucible_temp_c < _tgt_t_min) ? ("[NEED " + string(_tgt_t_min) + "-" + string(_tgt_t_max) + "°C +]") : ("[OVER " + string(_tgt_t_max) + "°C -]"));
                _stat_p_str = _psi_ok ? "[PRESS: OPTIMAL]" : ((crucible_pressure_psi < _tgt_p_min) ? ("[NEED >" + string(_tgt_p_min) + " PSI +]") : ("[LIMIT <" + string(_tgt_p_max) + " PSI -]"));
            }

            draw_set_color(_temp_ok ? c_lime : make_color_rgb(255, 160, 60));
            draw_text_transformed(_met_x + 150, _bw_y + 52, _stat_t_str, min(0.76, 215 / max(1, string_width(_stat_t_str))), 0.76, 0);

            draw_set_color(_psi_ok ? c_lime : make_color_rgb(255, 120, 60));
            draw_text_transformed(_met_x + 372, _bw_y + 52, _stat_p_str, min(0.76, (_met_w - 392) / max(1, string_width(_stat_p_str))), 0.76, 0);

            draw_set_color(make_color_rgb(160, 205, 235));
            draw_text_transformed(_met_x + 150, _bw_y + 70, "Ratio: W:" + string(crucible_batch.mat_tungsten) + " C:" + string(crucible_batch.mat_silica_carb) + " Tr:" + string(crucible_batch.mat_tritium) + " Fx:" + string(crucible_batch.mat_syn_flux) + ((crucible_dopant_id != "") ? (" + " + crucible_dopant_label) : "") + " | " + _cur_hex, 0.72, 0.72, 0);

            // Live Pre-Cook Metallurgy Delta Preview (Shows projected Armor, Density, Vent & Active Trait!)
            if (_batch_tot > 0) {
                var _dry = scr_alloy_discovery_analyze(crucible_batch, crucible_temp_c, crucible_pressure_psi, crucible_process_method, refinery_purity_mult, crucible_dopant_id);
                draw_set_color(_dry.is_failure ? make_color_rgb(255, 110, 85) : make_color_rgb(100, 245, 165));
                var _prev_txt = _dry.is_failure ? "WARN: UNSTABLE SLAG -- ADJUST TEMP/PSI!" : ("ARM:" + string(_dry.armor_hp) + " | DENS:" + string(_dry.density_g_cm3) + " | VENT:" + string(_dry.thermal_rate) + " | [" + format_display_label(_dry.primary_trait) + "]");
                draw_text_transformed(_met_x + 150, _bw_y + 87, _prev_txt, min(0.70, (_met_w - 170) / max(1, string_width(_prev_txt))), 0.70, 0);
            } else {
                draw_set_color(make_color_rgb(100, 240, 160));
                draw_text_transformed(_met_x + 150, _bw_y + 87, "LOAD ORE + PICK QUENCH BATH + OPTIONAL DOPANT TO PREVIEW STATS", min(0.70, (_met_w - 170) / max(1, string_width("LOAD ORE + PICK QUENCH BATH + OPTIONAL DOPANT TO PREVIEW STATS"))), 0.70, 0);
            }

            // Unified 5-Tier Forge Upgrade Button (Lv.0 -> Lv.5) + [AUTO-TUNE] cleanly inside panel (zero header overlap!)
            if (_ft_lv < 5 && instance_exists(obj_GameManager)) {
                var _nxt_sp = obj_GameManager.get_forge_upgrade_spec(_ft_lv + 1);
                var _up_w = (_ft_lv >= 4) ? 204 : 234;
                var _up_x = _met_x + 150;
                var _up_y = _bw_y + 104;
                var _up_hov = (_mx >= _up_x && _mx <= _up_x + _up_w && _my >= _up_y && _my <= _up_y + 22);
                if (_up_hov && _click) {
                    var _ures = obj_GameManager.upgrade_forge_hardware();
                    show_toast(_ures.msg, _ures.ok ? c_lime : c_orange);
                    if (_ures.ok) {
                        var _n_lv = obj_GameManager.get_forge_upgrade_tier();
                        if (_n_lv == 2 && refinery_method_idx < 1) { refinery_method_idx = 1; refinery_purity_mult = 1.12; }
                        else if (_n_lv == 4 && refinery_method_idx < 2) { refinery_method_idx = 2; refinery_purity_mult = 1.25; }
                    } else {
                        scr_audio_play_ui("cancel");
                    }
                }
                scr_draw_snes_button(_up_x, _up_y, _up_w, 22, "UPGRADE LV." + string(_nxt_sp.tier) + " (" + string(_nxt_sp.cost_cr div 1000) + "k Cr + " + string(_nxt_sp.w) + " W)", _up_hov, false, make_color_rgb(255, 205, 70));
            }
            if (_ft_lv >= 4) {
                var _at_x = (_ft_lv < 5) ? (_met_x + 362) : (_met_x + 150);
                var _at_y = _bw_y + 104;
                var _at_hov = (_mx >= _at_x && _mx <= _at_x + 116 && _my >= _at_y && _my <= _at_y + 22);
                if (_at_hov && _click) {
                    crucible_temp_c = floor((_tgt_t_min + _tgt_t_max) * 0.5);
                    crucible_pressure_psi = floor((_tgt_p_min + _tgt_p_max) * 0.5);
                    chamber_glow_alpha = clamp(crucible_temp_c / 4500.0, 0.0, 1.0);
                    scr_audio_play_ui("select");
                    show_toast("LV.4 AUTO-TELEMETRY TUNED TO EXACT OPTIMUM!", c_aqua);
                }
                scr_draw_snes_button(_at_x, _at_y, 116, 22, "[AUTO-TUNE]", _at_hov, false, make_color_rgb(80, 240, 255));
            }

            // 3. Pure Discovery Puzzle Master Blueprint Grid (Locked until discovered by hand -> then 1-click [RE-COOK]!)
            var _cdx_y = _bw_y + 140;
            draw_set_color(make_color_rgb(100, 210, 255));
            draw_text_transformed(_met_x + 16, _cdx_y, "MASTER FORMULAS -- EXPERIMENT TO DISCOVER (SOLVED CARDS AUTO-LOAD):", 0.78, 0.78, 0);

            var _known_alloys = [
                { id: "alloy_vanguard_comp",      name: "Vanguard Composite", formula: "2W+1C | 2425°C | 800 PSI",  hint: "Hint: 2x Tungsten + Silica, Medium Heat", role: "+30% Kinetic Armor",  w: 2, c: 1, tr: 0, fx: 0, t_set: 2425, p_set: 800 },
                { id: "alloy_hyperion_matrix",    name: "Hyperion Matrix",    formula: "1W+2Tr+1Fx | 4.3k°C | 4.5k", hint: "Hint: Tungsten + Heavy Tritium + Flux, High Heat/PSI", role: "Tokamak Core",        w: 1, c: 0, tr: 2, fx: 1, t_set: 4300, p_set: 4500 },
                { id: "alloy_aerosteel_flux",     name: "Aerosteel Flux",     formula: "1C+2Fx | 2.0k°C | 800 PSI",  hint: "Hint: Silica + 2x Flux, Low Heat/PSI", role: "Lightweight High-G",  w: 0, c: 1, tr: 0, fx: 2, t_set: 2050, p_set: 800 },
                { id: "alloy_adamantine_carbide", name: "Adamantine Carbide", formula: "3W+1C+1Fx | 3.3k°C | 3.4k",  hint: "Hint: Heavy Tungsten + Silica + Flux, High PSI", role: "Superheavy AP Armor", w: 3, c: 1, tr: 0, fx: 1, t_set: 3300, p_set: 3400 },
                { id: "alloy_reactive_damascus",  name: "Reactive Damascus",  formula: "3W+2Fx+1Tr | 3.6k°C | 3.0k", hint: "Hint: 3x Tungsten + Flux + Tritium, Hot", role: "+35% Kinetic Deflect",w: 3, c: 0, tr: 1, fx: 2, t_set: 3600, p_set: 3000 },
                { id: "alloy_tachyon_superalloy", name: "Tachyon Matrix",     formula: "1W+2Tr+2Fx | 4.8k°C | 4.5k", hint: "Hint: Balanced Tritium + Flux + W, Extreme Heat", role: "+40% Energy Weapon",  w: 1, c: 0, tr: 2, fx: 2, t_set: 4800, p_set: 4500 },
                { id: "alloy_lunar_aerogel",      name: "Lunar Aerogel",      formula: "3C+2Fx | 1.9k°C | 600 PSI",  hint: "Hint: Pure Silica + Flux, Low Vacuum PSI", role: "-40% Mass / Venting", w: 0, c: 3, tr: 0, fx: 2, t_set: 1950, p_set: 600 },
                { id: "alloy_sol_ferrite",        name: "Sol Ferrite",        formula: "3W+1C+2Tr | 4.2k°C | 4.0k",  hint: "Hint: Heavy Tungsten + Silica + 2x Tritium", role: "+45% Railgun Pierce", w: 3, c: 1, tr: 2, fx: 0, t_set: 4200, p_set: 4000 }
            ];

            var _al_box_w = (_met_w - 48) / 2;
            var _al_box_h = 41;

            for (var ai = 0; ai < 8; ai++) {
                var _al = _known_alloys[ai];
                var _ax = _met_x + 16 + (ai mod 2) * (_al_box_w + 16);
                var _ay = _cdx_y + 18 + (ai div 2) * (_al_box_h + 5);
                var _al_hov = (_mx >= _ax && _mx <= _ax + _al_box_w && _my >= _ay && _my <= _ay + _al_box_h);
                var _al_own = instance_exists(obj_GameManager) ? obj_GameManager.get_alloy(_al.id) : 0;
                var _al_solved = (variable_instance_exists(id, "discovered_master_alloys") && variable_struct_exists(discovered_master_alloys, _al.id));

                if (_al_hov && _click && !quench_active) {
                    if (_al_solved) {
                        crucible_purge_hopper();
                        repeat (_al.w)  crucible_load_mat("mat_tungsten");
                        repeat (_al.c)  crucible_load_mat("mat_silica_carb");
                        repeat (_al.tr) crucible_load_mat("mat_tritium");
                        repeat (_al.fx) crucible_load_mat("mat_syn_flux");
                        crucible_temp_c = _al.t_set;
                        crucible_pressure_psi = _al.p_set;
                        volatility_meter = 0.0;
                        chamber_glow_alpha = clamp(crucible_temp_c / 4500.0, 0.0, 1.0);
                        show_toast("RE-COOK PRIMED: " + _al.name + " -- Add a Dopant or click COOK!", c_lime);
                        scr_audio_play_ui("select");
                    } else {
                        show_toast("UNDISCOVERED FORMULA -- " + _al.hint + "!", make_color_rgb(255, 210, 80));
                        scr_audio_play_ui("hover");
                    }
                }

                draw_set_color(_al_hov ? make_color_rgb(22, 38, 56) : (_al_solved ? make_color_rgb(12, 18, 26) : make_color_rgb(14, 15, 22)));
                draw_rectangle(_ax, _ay, _ax + _al_box_w, _ay + _al_box_h, false);
                draw_set_color(_al_hov ? make_color_rgb(100, 220, 255) : (_al_solved ? make_color_rgb(65, 165, 115) : make_color_rgb(55, 65, 85)));
                draw_rectangle(_ax, _ay, _ax + _al_box_w, _ay + _al_box_h, true);

                if (_al_solved) {
                    scr_draw_alloy_swatch(_ax + 6, _ay + 6, 32, 32, _al.id);
                    draw_set_color(make_color_rgb(240, 215, 100));
                    draw_text_transformed(_ax + 42, _ay + 3, _al.name, 0.78, 0.78, 0);
                    draw_set_color((_al_own > 0) ? make_color_rgb(90, 245, 145) : make_color_rgb(120, 140, 160));
                    draw_text_transformed(_ax + _al_box_w - 56, _ay + 3, "OWN:" + string(_al_own), 0.72, 0.72, 0);
                    draw_set_color(c_white);
                    draw_text_transformed(_ax + 42, _ay + 16, _al.formula, 0.70, 0.70, 0);
                    draw_set_color(make_color_rgb(100, 220, 255));
                    draw_text_transformed(_ax + 42, _ay + 29, _al.role, 0.72, 0.72, 0);
                } else {
                    draw_set_color(make_color_rgb(28, 34, 46));
                    draw_rectangle(_ax + 6, _ay + 6, _ax + 38, _ay + 38, false);
                    draw_set_color(make_color_rgb(160, 185, 215));
                    draw_text_transformed(_ax + 15, _ay + 14, "?", 1.1, 1.1, 0);
                    draw_set_color(make_color_rgb(185, 195, 215));
                    draw_text_transformed(_ax + 42, _ay + 3, "??? UNDISCOVERED", 0.76, 0.76, 0);
                    draw_set_color(make_color_rgb(235, 195, 95));
                    draw_text_transformed(_ax + 42, _ay + 16, _al.hint, min(0.66, (_al_box_w - 48) / max(1, string_width(_al.hint))), 0.66, 0);
                    draw_set_color(make_color_rgb(115, 175, 215));
                    draw_text_transformed(_ax + 42, _ay + 29, "Target: " + _al.role, 0.68, 0.68, 0);
                }
            }

            // 3. Persistent LAST FORGE RESULT & Instant Hangar Handoff Card (Replaces static filler text!)
            var _art_note_y = _cdx_y + 208;
            var _res_h = (_met_y + _met_h - 16) - _art_note_y;
            var _has_res = (variable_instance_exists(id, "crucible_last_result") && is_struct(crucible_last_result));
            var _res_ok = _has_res && crucible_last_result.ok;
            draw_set_color(_has_res ? (_res_ok ? make_color_rgb(12, 26, 20) : make_color_rgb(30, 14, 16)) : make_color_rgb(10, 16, 24));
            draw_rectangle(_met_x + 16, _art_note_y, _met_x + _met_w - 16, _art_note_y + _res_h, false);
            draw_set_color(_has_res ? (_res_ok ? make_color_rgb(80, 235, 140) : make_color_rgb(255, 85, 80)) : make_color_rgb(45, 75, 110));
            draw_rectangle(_met_x + 16, _art_note_y, _met_x + _met_w - 16, _art_note_y + _res_h, true);

            if (_has_res) {
                var _lr = crucible_last_result;
                if (_lr.ok && _lr.alloy_id != "") {
                    scr_draw_alloy_swatch(_met_x + 26, _art_note_y + 24, 52, 52, _lr.alloy_id);
                }
                var _tx0 = (_lr.ok && _lr.alloy_id != "") ? (_met_x + 88) : (_met_x + 28);
                var _lr_maxw = (_met_x + _met_w - 24) - _tx0;
                var _lr_hdr = _lr.ok ? ("* FORGED [" + _lr.grade + "-GRADE] +" + string(_lr.qty) + "x " + string_upper(_lr.name)) : ("X FORGE FAILED: " + string_upper(_lr.name));
                var _lr_sub = _lr.ok ? ("BONUS: " + _lr.msg + "  |  TOTAL IN STOCK: " + string(_lr.owned) + " INGOTS") : _lr.msg;
                draw_set_color(_lr.ok ? make_color_rgb(100, 255, 150) : make_color_rgb(255, 100, 90));
                draw_text_transformed(_tx0, _art_note_y + 8, _lr_hdr, min(0.82, _lr_maxw / max(1, string_width(_lr_hdr))), 0.82, 0);
                draw_set_color(c_white);
                draw_text_transformed(_tx0, _art_note_y + 30, _lr_sub, min(0.74, _lr_maxw / max(1, string_width(_lr_sub))), 0.74, 0);
                if (_lr.ok) {
                    var _bmb_x = _tx0;
                    var _bmb_y = _art_note_y + 52;
                    var _bmb_w = 240;
                    var _bmb_h = 28;
                    var _bmb_hov = (_mx >= _bmb_x && _mx <= _bmb_x + _bmb_w && _my >= _bmb_y && _my <= _bmb_y + _bmb_h);
                    if (_bmb_hov && _click) {
                        pending_builder_alloy_id = _lr.alloy_id;
                        active_tab = 1;
                        factory_subtab = 1;
                        scr_audio_play_ui("confirm");
                        show_toast("SELECTED IN MECH BUILDER: " + _lr.name + "!", c_lime);
                    }
                    scr_draw_snes_button(_bmb_x, _bmb_y, _bmb_w, _bmb_h, ">> USE IN MECH BUILDER <<", _bmb_hov, false, make_color_rgb(255, 205, 70));
                }
            } else {
                draw_set_color(make_color_rgb(220, 195, 95));
                draw_text_transformed(_met_x + 28, _art_note_y + 10, "LAST FORGE OUTPUT: READY TO SMELT", 0.82, 0.82, 0);
                draw_set_color(make_color_rgb(175, 205, 235));
                var _rdy_l1 = "1. Click any discovered Recipe Card above (or load ore manually) & match Temp/PSI.";
                var _rdy_l2 = "2. Click [COOK & QUENCH ALLOY] -> hit SPACE in the green zone for +2x S-Grade Yield!";
                draw_text_transformed(_met_x + 28, _art_note_y + 34, _rdy_l1, min(0.74, (_met_w - 56) / max(1, string_width(_rdy_l1))), 0.74, 0);
                draw_text_transformed(_met_x + 28, _art_note_y + 54, _rdy_l2, min(0.74, (_met_w - 56) / max(1, string_width(_rdy_l2))), 0.74, 0);
            }
        }
        // --- SUBVIEW 1: DISCOVERED ALLOY CODEX LOG ---
        else if (crucible_subview == 1) {
            var _codex_list = scr_alloy_codex_get_all();
            var _cdx_len = array_length(_codex_list);

            // 3 Rotating Spec-Driven Faction Metallurgy Tenders (Engineering Puzzles!)
            if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "alloy_spec_tenders")) {
                var _t_arr = obj_GameManager.alloy_spec_tenders;
                if (!variable_instance_exists(id, "codex_tender_idx")) codex_tender_idx = 0;
                var _td = _t_arr[codex_tender_idx mod array_length(_t_arr)];
                var _bx1 = _met_x + 16;
                var _by1 = _met_y + 38;
                var _bx2 = _met_x + _met_w - 16;
                var _by2 = _by1 + 26;
                draw_set_color(_td.done ? make_color_rgb(16, 36, 24) : make_color_rgb(38, 28, 14));
                draw_rectangle(_bx1, _by1, _bx2, _by2, false);
                draw_set_color(_td.done ? make_color_rgb(80, 220, 140) : make_color_rgb(255, 200, 60));
                draw_rectangle(_bx1, _by1, _bx2, _by2, true);

                // Cycle tender button on left ([TERRAN/COLONY/ZAIBATSU])
                var _tc_hov = (_mx >= _bx1 + 4 && _mx <= _bx1 + 88 && _my >= _by1 + 3 && _my <= _by2 - 3);
                if (_tc_hov && _click) { codex_tender_idx = (codex_tender_idx + 1) mod array_length(_t_arr); scr_audio_play_ui("tab"); }
                scr_draw_snes_button(_bx1 + 4, _by1 + 3, 84, 20, _td.fac_lbl + " [>]", _tc_hov, false, make_color_rgb(110, 195, 255));

                var _b_txt = _td.done
                    ? ("TENDER COMPLETE (" + _td.fac_lbl + " | +" + string(_td.pay) + " Cr)")
                    : (_td.title + " -> +" + string(_td.pay div 1000) + "k Cr");
                draw_set_color(_td.done ? make_color_rgb(120, 255, 160) : make_color_rgb(255, 225, 120));
                draw_text_transformed(_bx1 + 94, _by1 + 6, _b_txt, min(0.70, (_bx2 - _bx1 - 246) / max(1, string_width(_b_txt))), 0.70, 0);

                if (!_td.done) {
                    var _match_code = "";
                    for (var _mci = 0; _mci < _cdx_len; _mci++) {
                        var _mc = _codex_list[_mci];
                        var _mct = (variable_struct_exists(_mc, "traits") && is_array(_mc.traits)) ? _mc.traits : [];
                        var _has_t = (array_get_index(_mct, _td.req_trait) != -1);
                        if (_has_t && obj_GameManager.get_alloy(_mc.code) >= _td.req_qty) { _match_code = _mc.code; break; }
                    }
                    var _dl_x = _bx2 - 144;
                    var _dl_hov = (_mx >= _dl_x && _mx <= _bx2 - 6 && _my >= _by1 + 3 && _my <= _by2 - 3);
                    if (_dl_hov && _click) {
                        if (_match_code != "" && obj_GameManager.spend_alloy(_match_code, _td.req_qty)) {
                            _td.done = true;
                            obj_GameManager.add_funds(_td.pay);
                            obj_GameManager.add_raw_material(_td.bonus_dopant, 2);
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing(_td.fac_id, _td.rep);
                            scr_audio_play_sfx(snd_ui_stamp, 1.0, 0.0);
                            show_toast("* TENDER FULFILLED (" + _td.fac_lbl + "): +" + string(_td.pay) + " Cr, +" + string(_td.rep) + " Rep & +2 Rare Dopant! *", c_lime);
                        } else {
                            scr_audio_play_ui("cancel");
                            show_toast("FORGE 3x ALLOY WITH [" + _td.req_trait + "] TO FULFILL TENDER!", c_orange);
                        }
                    }
                    scr_draw_snes_button(_dl_x, _by1 + 3, 138, 20, (_match_code != "") ? ">> DELIVER 3x <<" : "[NEED 3x SPEC]", _dl_hov, false, (_match_code != "") ? make_color_rgb(80, 220, 140) : make_color_rgb(130, 110, 80));
                }
            }

            draw_set_color(make_color_rgb(100, 220, 255));
            var _cdx_hdr = "DISCOVERED ALLOY CODEX // CATALOGED FORMULAS (" + string(_cdx_len) + "):";
            draw_text_transformed(_met_x + 16, _met_y + 68, _cdx_hdr, min(0.76, (_met_w - 190) / max(1, string_width(_cdx_hdr))), 0.76, 0);

            // M3: 1-Click [SELL SURPLUS] (>2x stock)
            var _ss_x = _met_x + _met_w - 166;
            var _ss_y = _met_y + 66;
            var _ss_hov = (_mx >= _ss_x && _mx <= _ss_x + 150 && _my >= _ss_y && _my <= _ss_y + 20);
            if (_ss_hov && _click && instance_exists(obj_GameManager)) {
                var _tot_sold = 0;
                var _tot_cr = 0;
                for (var ssi = 0; ssi < _cdx_len; ssi++) {
                    var _ss_it = _codex_list[ssi];
                    var _ss_stk = obj_GameManager.get_alloy(_ss_it.code);
                    if (_ss_stk > 2) {
                        var _exc = _ss_stk - 2;
                        if (obj_GameManager.spend_alloy(_ss_it.code, _exc)) {
                            var _mkt_mult = 1.0 + scr_research_get_bonus("crucible_market");
                            var _unit_p = floor((8000 + (_ss_it.tier ?? 1) * 4000) * _mkt_mult);
                            _tot_sold += _exc;
                            _tot_cr += _exc * _unit_p;
                        }
                    }
                }
                if (_tot_sold > 0) {
                    obj_GameManager.add_funds(_tot_cr);
                    scr_audio_play_ui("confirm");
                    show_toast("SURPLUS LIQUIDATED: Sold " + string(_tot_sold) + "x ingots for +" + string(_tot_cr) + " Cr!", c_lime);
                } else {
                    scr_audio_play_ui("cancel");
                    show_toast("NO SURPLUS: Keep at least 2x ingots per formula.", c_yellow);
                }
            }
            scr_draw_snes_button(_ss_x, _ss_y, 150, 20, "[SELL SURPLUS >2x]", _ss_hov, false, make_color_rgb(240, 180, 60));

            var _cdx_card_h = 84;
            var _cdx_y_start = _met_y + 90;
            var _cdx_per_page = 4;
            codex_scroll_offset = clamp(codex_scroll_offset, 0, max(0, _cdx_len - _cdx_per_page));

            for (var ci = 0; ci < min(_cdx_per_page, _cdx_len); ci++) {
                var _cidx = ci + codex_scroll_offset;
                if (_cidx >= _cdx_len) break;
                var _al_item = _codex_list[_cidx];
                var _cy = _cdx_y_start + ci * (_cdx_card_h + 6);

                draw_set_color(make_color_rgb(14, 20, 30));
                draw_rectangle(_met_x + 16, _cy, _met_x + _met_w - 16, _cy + _cdx_card_h, false);
                draw_set_color(make_color_rgb(35, 60, 90));
                draw_rectangle(_met_x + 16, _cy, _met_x + _met_w - 16, _cy + _cdx_card_h, true);

                scr_draw_alloy_swatch(_met_x + 24, _cy + 10, 56, 64, _al_item.hex);

                var _cdx_inv_key = _al_item.code;
                if (_cdx_inv_key == "AL-W74-C6-MK1") _cdx_inv_key = "alloy_vanguard_comp";
                else if (_cdx_inv_key == "AL-H1-W74-MK2") _cdx_inv_key = "alloy_hyperion_matrix";
                else if (_cdx_inv_key == "AL-TT22-H1-MK2") _cdx_inv_key = "alloy_aerosteel_flux";
                else if (_cdx_inv_key == "AL-W74-C6-OS76-MK3") _cdx_inv_key = "alloy_adamantine_carbide";
                var _al_stock = instance_exists(obj_GameManager) ? max(obj_GameManager.get_alloy(_al_item.code), obj_GameManager.get_alloy(_cdx_inv_key)) : 0;
                var _sell_cr = 8000 + (_al_item.tier ?? 1) * 4000;

                var _cdx_tw = _met_w - 116;
                var _ln1 = _al_item.name + " [" + _al_item.code + "]";
                var _ln2 = "Armor HP: " + string(_al_item.armor_hp) + " | Diss: " + string(_al_item.thermal_rate) + " | Trait: " + (variable_struct_get(_al_item, "trait_name") ?? "Standard");
                var _ln3 = "Formula: " + _al_item.formula_summary + " | Stock: " + string(_al_stock) + "x";

                draw_set_color(make_color_rgb(240, 215, 100));
                draw_text_transformed(_met_x + 90, _cy + 5, _ln1, min(0.78, _cdx_tw / max(1, string_width(_ln1))), 0.78, 0);
                draw_set_color(c_white);
                draw_text_transformed(_met_x + 90, _cy + 21, _ln2, min(0.72, _cdx_tw / max(1, string_width(_ln2))), 0.72, 0);
                draw_set_color((_al_stock > 0) ? make_color_rgb(100, 240, 165) : make_color_rgb(110, 200, 240));
                draw_text_transformed(_met_x + 90, _cy + 36, _ln3, min(0.72, _cdx_tw / max(1, string_width(_ln3))), 0.72, 0);

                // Dedicated Bottom Action Row inside Card (Zero collision with text above!)
                var _rc_y = _cy + 54;
                var _rc_x = _met_x + 90;
                var _rc_hov = (_mx >= _rc_x && _mx <= _rc_x + 115 && _my >= _rc_y && _my <= _rc_y + 24);
                if (_rc_hov && _click && variable_struct_exists(_al_item, "raw_inputs")) {
                    crucible_purge_hopper();
                    var _ri = _al_item.raw_inputs;
                    var _rkeys = ["mat_tungsten", "mat_silica_carb", "mat_syn_flux", "mat_tritium"];
                    for (var rk = 0; rk < 4; rk++) {
                        var _rname = _rkeys[rk];
                        var _need = variable_struct_exists(_ri, _rname) ? variable_struct_get(_ri, _rname) : 0;
                        for (var rj = 0; rj < _need; rj++) crucible_load_mat(_rname);
                    }
                    if (variable_struct_exists(_al_item, "process_method")) crucible_process_method = _al_item.process_method;
                    crucible_subview = 0;
                    show_toast("LOADED FORMULA: " + _al_item.name + " -> Ready to Cook!", c_aqua);
                }
                scr_draw_snes_button(_rc_x, _rc_y, 115, 24, "[RE-COOK]", _rc_hov, false, make_color_rgb(80, 220, 140));

                var _sl_x = _rc_x + 122;
                var _sl_hov = (_mx >= _sl_x && _mx <= _sl_x + 115 && _my >= _rc_y && _my <= _rc_y + 24);
                if (_sl_hov && _click && instance_exists(obj_GameManager)) {
                    var _did_sell = obj_GameManager.spend_alloy(_al_item.code, 1) || obj_GameManager.spend_alloy(_cdx_inv_key, 1);
                    if (_did_sell) {
                        obj_GameManager.add_funds(_sell_cr);
                        scr_audio_play_ui("confirm");
                        show_toast("ARMS MARKET: Sold 1x " + _al_item.name + " for +" + string(_sell_cr) + " Cr!", c_yellow);
                    } else {
                        show_toast("NO STOCK: Cook 1x " + _al_item.name + " first to sell!", c_orange);
                    }
                }
                scr_draw_snes_button(_sl_x, _rc_y, 115, 24, "SELL +" + string(floor(_sell_cr / 1000)) + "k", _sl_hov, false, (_al_stock > 0) ? make_color_rgb(255, 200, 70) : make_color_rgb(100, 100, 110));

                var _th_x = _sl_x + 122;
                var _th_hov = (_mx >= _th_x && _mx <= _th_x + 112 && _my >= _rc_y && _my <= _rc_y + 24);
                if (_th_hov && _click) {
                    pending_builder_alloy_id = _cdx_inv_key;
                    active_tab = 1;
                    factory_subtab = 1;
                    scr_audio_play_ui("confirm");
                    show_toast("MECH BUILDER LOADED: " + _al_item.name + "!", c_lime);
                }
                scr_draw_snes_button(_th_x, _rc_y, 112, 24, "[TO BUILDER]", _th_hov, false, make_color_rgb(100, 190, 255));

                // 4th Action: License Patented Alloy to Superpower (+Upfront Cr + +8k/Turn Royalties + Arms Dealer Trait Risk!)
                var _lc_x = _th_x + 118;
                var _lc_w = (_met_x + _met_w - 22) - _lc_x;
                var _is_lic = (variable_struct_exists(_al_item, "licensed_to") && is_array(_al_item.licensed_to) && array_length(_al_item.licensed_to) > 0);
                var _lc_hov = (!_is_lic && _lc_w >= 80 && _mx >= _lc_x && _mx <= _lc_x + _lc_w && _my >= _rc_y && _my <= _rc_y + 24);
                if (_lc_hov && _click && instance_exists(obj_GameManager)) {
                    var _lic_pay = 85000 + (_al_item.tier ?? 1) * 25000;
                    var _lic_fac = "faction_a";
                    var _lic_fn = "Terran Coalition";
                    var _pt_t = variable_struct_get(_al_item, "primary_trait") ?? "KINETIC_RICOCHET";
                    if (_pt_t == "FEATHERWEIGHT_VERNIER") { _lic_fac = "faction_b"; _lic_fn = "Outer Colony League"; }
                    else if (_pt_t == "BEAM_AMPLIFIER" || _pt_t == "STEALTH_RAM") { _lic_fac = "faction_d"; _lic_fn = "Apex Zaibatsu"; }
                    obj_GameManager.add_funds(_lic_pay);
                    obj_GameManager.alloy_patent_royalties += 8000;
                    if (variable_struct_exists(obj_GameManager.licensed_faction_alloy_traits, _lic_fac)) {
                        array_push(variable_struct_get(obj_GameManager.licensed_faction_alloy_traits, _lic_fac), _pt_t);
                    }
                    _al_item.licensed_to = [_lic_fac];
                    _al_item.patented = true;
                    scr_audio_play_sfx(snd_ui_stamp, 1.0, 0.0);
                    show_toast("* PATENT LICENSED TO " + string_upper(_lic_fn) + ": +" + string(_lic_pay) + " Cr & +8k/Turn (Enemy units gain " + format_display_label(_pt_t) + "!) *", make_color_rgb(255, 210, 70));
                }
                if (_lc_w >= 80) {
                    scr_draw_snes_button(_lc_x, _rc_y, _lc_w, 24, _is_lic ? "[LICENSED *]" : "[LICENSE +85k+]", _lc_hov, _is_lic, _is_lic ? make_color_rgb(80, 195, 130) : make_color_rgb(235, 155, 255));
                }
            }

            if (_cdx_len > _cdx_per_page) {
                var _sc_y = _met_y + _met_h - 36;
                var _can_prev = (codex_scroll_offset > 0);
                var _can_next = (codex_scroll_offset + _cdx_per_page < _cdx_len);
                if (_can_prev && _click && _mx >= _met_x + 16 && _mx <= _met_x + 140 && _my >= _sc_y && _my <= _sc_y + 24) codex_scroll_offset -= 1;
                if (_can_next && _click && _mx >= _met_x + 160 && _mx <= _met_x + 280 && _my >= _sc_y && _my <= _sc_y + 24) codex_scroll_offset += 1;

                draw_set_color(_can_prev ? make_color_rgb(30, 70, 110) : make_color_rgb(14, 20, 28));
                draw_rectangle(_met_x + 16, _sc_y, _met_x + 140, _sc_y + 24, false);
                draw_set_color(make_color_rgb(80, 180, 255));
                draw_rectangle(_met_x + 16, _sc_y, _met_x + 140, _sc_y + 24, true);
                draw_set_color(c_white);
                draw_text(_met_x + 30, _sc_y + 4, "[PREV PAGE]");

                draw_set_color(_can_next ? make_color_rgb(30, 70, 110) : make_color_rgb(14, 20, 28));
                draw_rectangle(_met_x + 160, _sc_y, _met_x + 280, _sc_y + 24, false);
                draw_set_color(make_color_rgb(80, 180, 255));
                draw_rectangle(_met_x + 160, _sc_y, _met_x + 280, _sc_y + 24, true);
                draw_set_color(c_white);
                draw_text(_met_x + 175, _sc_y + 4, "[NEXT PAGE]");
            }
        }
        // --- SUBVIEW 2: 118-ELEMENT PERIODIC TABLE DATABASE ---
        else if (crucible_subview == 2) {
            var _pt_list = [];
            if (instance_exists(obj_GameManager)) _pt_list = obj_GameManager.get_all_materials();
            var _pt_len = array_length(_pt_list);

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_met_x + 16, _met_y + 44, "PERIODIC TABLE OF MINING MINERALS (" + string(_pt_len) + " ELEMENTS REGISTERED):");

            // Element list on left half of subview (compact width to leave 320px for detail dossier)
            var _pt_box_w = 260;
            var _pt_box_h = _met_h - 80;
            var _pt_x = _met_x + 16;
            var _pt_y = _met_y + 68;

            draw_set_color(make_color_rgb(12, 18, 26));
            draw_rectangle(_pt_x, _pt_y, _pt_x + _pt_box_w, _pt_y + _pt_box_h, false);
            draw_set_color(make_color_rgb(35, 55, 80));
            draw_rectangle(_pt_x, _pt_y, _pt_x + _pt_box_w, _pt_y + _pt_box_h, true);

            var _pt_vis = 8;
            for (var _pt_i = 0; _pt_i < min(_pt_vis, _pt_len); _pt_i++) {
                var _pidx = _pt_i + pt_scroll_offset;
                if (_pidx >= _pt_len) break;
                var _elem = _pt_list[_pidx];
                var _ey = _pt_y + 8 + _pt_i * 44;
                var _is_sel = (pt_selected_idx == _pidx);
                var _e_hov = (_mx >= _pt_x + 6 && _mx <= _pt_x + _pt_box_w - 6 && _my >= _ey && _my <= _ey + 40);
                if (_e_hov && _click) pt_selected_idx = _pidx;

                draw_set_color(_is_sel ? make_color_rgb(30, 65, 105) : (_e_hov ? make_color_rgb(20, 36, 55) : make_color_rgb(14, 20, 28)));
                draw_rectangle(_pt_x + 6, _ey, _pt_x + _pt_box_w - 6, _ey + 40, false);
                draw_set_color(_is_sel ? make_color_rgb(100, 220, 255) : make_color_rgb(35, 55, 80));
                draw_rectangle(_pt_x + 6, _ey, _pt_x + _pt_box_w - 6, _ey + 40, true);

                scr_draw_alloy_swatch(_pt_x + 12, _ey + 8, 26, 24, _elem.base_color_hex);

                draw_set_color(c_white);
                var _e_mat_id = "mat_" + string_replace_all(string_format(_elem.atomic_number, 3, 0), " ", "0") + "_" + string_lower(_elem.symbol);
                var _e_own = instance_exists(obj_GameManager) ? obj_GameManager.get_raw_material(_e_mat_id) : 0;
                draw_text_transformed(_pt_x + 46, _ey + 5, "#" + string(_elem.atomic_number) + " " + _elem.symbol + " - " + _elem.name, 0.80, 0.80, 0);
                draw_set_color((_e_own > 0) ? c_lime : make_color_rgb(135, 160, 185));
                draw_text_transformed(_pt_x + 46, _ey + 22, ((_e_own > 0) ? ("STOCK: " + string(_e_own) + "x | ") : "0x | ") + _elem.category, 0.70, 0.70, 0);
            }

            // Element Detail Dossier on Right side of subview
            var _dtl_x = _pt_x + _pt_box_w + 16;
            var _dtl_w = _met_w - (_pt_box_w + 48);
            var _dtl_y = _pt_y;
            draw_set_color(make_color_rgb(12, 18, 26));
            draw_rectangle(_dtl_x, _dtl_y, _dtl_x + _dtl_w, _dtl_y + _pt_box_h, false);
            draw_set_color(make_color_rgb(35, 55, 80));
            draw_rectangle(_dtl_x, _dtl_y, _dtl_x + _dtl_w, _dtl_y + _pt_box_h, true);

            if (_pt_len > 0 && pt_selected_idx < _pt_len) {
                var _sel_elem = _pt_list[pt_selected_idx];
                draw_set_color(make_color_rgb(240, 215, 100));
                draw_text(_dtl_x + 16, _dtl_y + 12, "#" + string(_sel_elem.atomic_number) + " " + _sel_elem.name + " (" + _sel_elem.symbol + ")");
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_dtl_x + 16, _dtl_y + 32, "Category: " + _sel_elem.category + " | Tier: " + string(_sel_elem.tier));

                scr_draw_alloy_swatch(_dtl_x + 16, _dtl_y + 56, 80, 50, _sel_elem.base_color_hex);

                draw_set_color(c_white);
                draw_text(_dtl_x + 108, _dtl_y + 56, "* Density: " + string(_sel_elem.density_g_cm3) + " g/cm3");
                draw_text(_dtl_x + 108, _dtl_y + 74, "* Tensile Strength: " + string(_sel_elem.tensile_mpa) + " MPa");
                draw_text(_dtl_x + 108, _dtl_y + 92, "* Melting Point: " + string(_sel_elem.melting_point_c) + " °C");

                draw_set_color(make_color_rgb(240, 210, 100));
                draw_text(_dtl_x + 16, _dtl_y + 120, "SOLAR HARVESTING LOCATIONS:");
                draw_set_color(make_color_rgb(180, 210, 240));
                var _dist_arr = _sel_elem.solar_distribution;
                for (var d = 0; d < min(3, array_length(_dist_arr)); d++) {
                    draw_text(_dtl_x + 24, _dtl_y + 140 + d * 18, "> " + string(_dist_arr[d]));
                }

                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_dtl_x + 16, _dtl_y + 205, "INDUSTRIAL MOBILE SUIT ROLE:");
                draw_set_color(c_white);
                draw_text_ext(_dtl_x + 16, _dtl_y + 225, _sel_elem.industrial_role, 16, _dtl_w - 32);

                draw_set_color(make_color_rgb(200, 205, 215));
                draw_text_ext(_dtl_x + 16, _dtl_y + 270, _sel_elem.lore_description, 16, _dtl_w - 32);

                // Interactive [LOAD AS DOPANT] Action (Strictly Mining-Gated: requires >= 1 stock!)
                var _sel_mid = "mat_" + string_replace_all(string_format(_sel_elem.atomic_number, 3, 0), " ", "0") + "_" + string_lower(_sel_elem.symbol);
                var _sel_own = instance_exists(obj_GameManager) ? obj_GameManager.get_raw_material(_sel_mid) : 0;
                var _ldp_y = _dtl_y + _pt_box_h - 46;
                var _ldp_hov = (_mx >= _dtl_x + 16 && _mx <= _dtl_x + _dtl_w - 16 && _my >= _ldp_y && _my <= _ldp_y + 34);
                if (_ldp_hov && _click) {
                    if (crucible_load_dopant(_sel_mid, _sel_elem.symbol + " (" + _sel_elem.name + ")", make_color_rgb(100, 235, 255))) {
                        crucible_subview = 0; // Jump straight back to Furnace with dopant armed!
                    }
                }
                scr_draw_snes_button(_dtl_x + 16, _ldp_y, _dtl_w - 32, 34, (_sel_own > 0) ? (">> LOAD " + _sel_elem.symbol + " AS CRUCIBLE DOPANT (HAVE: " + string(_sel_own) + ") <<") : ("MINE / DRILL " + _sel_elem.name + " TO LOAD AS DOPANT (HAVE: 0)"), _ldp_hov, false, (_sel_own > 0) ? make_color_rgb(70, 235, 145) : make_color_rgb(120, 130, 150));
            }
        }
    }
    // ---------------------------------------------------------------------
    // SUB-TAB 2: GHA-07 IRONCLAD SPECS & SORTIES (With Technical Schematic Art!)
    // ---------------------------------------------------------------------
    // ---------------------------------------------------------------------
    // SUB-TAB 2: MOBILE SUIT BLUEPRINT ARCHIVE & INVENTORY SCHEMATICS (DOCS 01, 12, 13, 14)
    // ---------------------------------------------------------------------
    else if (rd_subtab == 2) {
        var _s_x = _pan_x + 20;
        var _s_y = _pan_y + 40;
        var _s_w = _pan_w - 40;
        var _s_h = _pan_h - 56;

        // 1. TOP SOURCE SELECTOR BAR: Fleet Inventory vs Canonical Blueprints
        var _src_names = [
            "[1. PMC FLEET INVENTORY]",
            "[2. MASTER BLUEPRINT ARCHIVE (100+)]"
        ];
        var _src_w = 260;
        for (var sc = 0; sc < 2; sc++) {
            var _scx = _s_x + sc * (_src_w + 10);
            var _sc_active = (bp_archive_source == sc);
            var _sc_hov = (_mx >= _scx && _mx <= _scx + _src_w && _my >= _s_y && _my <= _s_y + 28);
            if (_sc_hov && _click) {
                bp_archive_source = sc;
                bp_archive_selected_idx = 0;
            }

            draw_set_color(_sc_active ? make_color_rgb(35, 75, 120) : (_sc_hov ? make_color_rgb(22, 42, 65) : make_color_rgb(14, 22, 34)));
            draw_rectangle(_scx, _s_y, _scx + _src_w, _s_y + 28, false);
            draw_set_color(_sc_active ? make_color_rgb(100, 220, 255) : make_color_rgb(45, 75, 110));
            draw_rectangle(_scx, _s_y, _scx + _src_w, _s_y + 28, true);
            draw_set_color(_sc_active ? c_white : make_color_rgb(160, 190, 220));
            draw_text(_scx + 10, _s_y + 6, _src_names[sc]);
        }

        // H2: Hangar Fleet Quick-Sort Filter Bar (active when bp_archive_source == 0)
        if (bp_archive_source == 0) {
            var _h_filters = [
                { id: "ALL", label: "ALL" },
                { id: "READY", label: "READY" },
                { id: "DAMAGED", label: "DAMAGED" },
                { id: "SORTIE", label: "SORTIE" }
            ];
            var _hf_x = _s_x + 2 * (_src_w + 10) + 12;
            var _hf_w = 104;
            for (var hf = 0; hf < array_length(_h_filters); hf++) {
                var _hfilt = _h_filters[hf];
                var _hfx = _hf_x + hf * (_hf_w + 8);
                var _hf_act = (hangar_fleet_filter == _hfilt.id);
                var _hf_hov = (_mx >= _hfx && _mx <= _hfx + _hf_w && _my >= _s_y && _my <= _s_y + 28);
                if (_hf_hov && _click) {
                    hangar_fleet_filter = _hfilt.id;
                    bp_archive_selected_idx = 0;
                    bp_archive_scroll = 0;
                    scr_audio_play_ui("select");
                }
                draw_set_color(_hf_act ? make_color_rgb(25, 65, 95) : (_hf_hov ? make_color_rgb(20, 42, 64) : make_color_rgb(14, 20, 30)));
                draw_rectangle(_hfx, _s_y, _hfx + _hf_w, _s_y + 28, false);
                draw_set_color(_hf_act ? make_color_rgb(100, 220, 255) : make_color_rgb(45, 70, 98));
                draw_rectangle(_hfx, _s_y, _hfx + _hf_w, _s_y + 28, true);
                draw_set_color(_hf_act ? c_white : make_color_rgb(160, 190, 220));
                draw_text(_hfx + 10, _s_y + 6, "[" + _hfilt.label + "]");
            }
        }
        // Faction Filter Bar (only active when bp_archive_source == 1)
        else if (bp_archive_source == 1) {
            var _f_filters = [
                { id: "all", label: "ALL (100+)" },
                { id: "faction_terran", label: "TERRAN" },
                { id: "faction_colony", label: "COLONY" },
                { id: "faction_syndicate", label: "SYNDICATE" },
                { id: "faction_zaibatsu", label: "ZAIBATSU" },
                { id: "player", label: "PMC LINE" }
            ];
            var _ff_x = _s_x + 2 * (_src_w + 10) + 12;
            var _ff_w = 95;
            for (var ff = 0; ff < array_length(_f_filters); ff++) {
                var _filt = _f_filters[ff];
                var _fx = _ff_x + ff * (_ff_w + 6);
                var _f_active = (bp_archive_faction_filter == _filt.id);
                var _f_hov = (_mx >= _fx && _mx <= _fx + _ff_w && _my >= _s_y && _my <= _s_y + 28);
                if (_f_hov && _click) {
                    bp_archive_faction_filter = _filt.id;
                    bp_archive_selected_idx = 0;
                }

                draw_set_color(_f_active ? make_color_rgb(60, 45, 20) : (_f_hov ? make_color_rgb(35, 28, 14) : make_color_rgb(16, 20, 26)));
                draw_rectangle(_fx, _s_y, _fx + _ff_w, _s_y + 28, false);
                draw_set_color(_f_active ? make_color_rgb(255, 180, 60) : make_color_rgb(45, 65, 90));
                draw_rectangle(_fx, _s_y, _fx + _ff_w, _s_y + 28, true);
                draw_set_color(_f_active ? c_white : make_color_rgb(160, 180, 200));
                draw_text(_fx + 8, _s_y + 6, _filt.label);
            }
        }

        // =====================================================================
        // DATA POPULATION & UNIT RESOLUTION
        // =====================================================================
        var _active_suit = undefined;
        var _unit_list = [];
        var _fleet_orig_idx = [];

        if (bp_archive_source == 0) {
            if (instance_exists(obj_GameManager)) {
                var _all_dm = obj_GameManager.inventory.deployable_mechs;
                for (var dm_i = 0; dm_i < array_length(_all_dm); dm_i++) {
                    var _dm_s = _all_dm[dm_i];
                    var _dm_cond = variable_struct_get(_dm_s, "current_condition_pct") ?? 1.0;
                    var _dm_in_s = (variable_instance_exists(obj_GameManager, "get_sortie_slot") && obj_GameManager.get_sortie_slot(dm_i) != -1);
                    var _keep = (hangar_fleet_filter == "ALL")
                        || (hangar_fleet_filter == "READY" && _dm_cond >= 0.99)
                        || (hangar_fleet_filter == "DAMAGED" && _dm_cond < 0.99)
                        || (hangar_fleet_filter == "SORTIE" && _dm_in_s);
                    if (_keep) {
                        array_push(_unit_list, _dm_s);
                        array_push(_fleet_orig_idx, dm_i);
                    }
                }
            }
        } else {
            if (instance_exists(obj_BlueprintManager)) {
                _unit_list = obj_BlueprintManager.get_blueprints_by_faction(bp_archive_faction_filter);
            }
        }

        var _list_len = array_length(_unit_list);
        var _real_sel_idx = bp_archive_selected_idx;
        if (_list_len > 0) {
            bp_archive_selected_idx = clamp(bp_archive_selected_idx, 0, _list_len - 1);
            _active_suit = _unit_list[bp_archive_selected_idx];
            if (bp_archive_source == 0 && bp_archive_selected_idx < array_length(_fleet_orig_idx)) {
                _real_sel_idx = _fleet_orig_idx[bp_archive_selected_idx];
            }
        }

        // =====================================================================
        // COLUMN 1: LEFT SELECTOR LIST (width: 260px)
        // =====================================================================
        var _col1_x = _s_x;
        var _col1_y = _s_y + 38;
        var _col1_w = 260;
        var _col1_h = _s_h - 44;

        draw_set_color(make_color_rgb(10, 15, 22));
        draw_rectangle(_col1_x, _col1_y, _col1_x + _col1_w, _col1_y + _col1_h, false);
        draw_set_color(make_color_rgb(35, 55, 80));
        draw_rectangle(_col1_x, _col1_y, _col1_x + _col1_w, _col1_y + _col1_h, true);

        // Header
        draw_set_color(make_color_rgb(100, 220, 255));
        var _header_lbl = (bp_archive_source == 0) ? "PMC INVENTORY FLEET (" + string(_list_len) + ")" : "BLUEPRINT REGISTRY (" + string(_list_len) + ")";
        draw_text(_col1_x + 12, _col1_y + 10, _header_lbl);

        // Items per page
        var _max_visible = 9;
        var _item_h = 56;
        var _item_y_start = _col1_y + 36;

        for (var ui = 0; ui < min(_max_visible, _list_len); ui++) {
            var _u_idx = ui + bp_archive_scroll;
            if (_u_idx >= _list_len) break;
            var _item = _unit_list[_u_idx];

            var _iy = _item_y_start + ui * (_item_h + 6);
            var _i_sel = (bp_archive_selected_idx == _u_idx);
            var _i_hov = (_mx >= _col1_x + 8 && _mx <= _col1_x + _col1_w - 8 && _my >= _iy && _my <= _iy + _item_h);

            if (_i_hov && _click) bp_archive_selected_idx = _u_idx;

            draw_set_color(_i_sel ? make_color_rgb(28, 60, 95) : (_i_hov ? make_color_rgb(18, 36, 55) : make_color_rgb(14, 20, 28)));
            draw_rectangle(_col1_x + 8, _iy, _col1_x + _col1_w - 8, _iy + _item_h, false);
            draw_set_color(_i_sel ? make_color_rgb(100, 220, 255) : make_color_rgb(35, 55, 80));
            draw_rectangle(_col1_x + 8, _iy, _col1_x + _col1_w - 8, _iy + _item_h, true);

            var _code = variable_struct_get(_item, "model_code") ?? (variable_struct_get(_item, "callsign") ?? _item.name);
            var _iname = variable_struct_get(_item, "name") ?? "Mobile Suit";
            var _hull_pct = floor((variable_struct_get(_item, "current_condition_pct") ?? 1.0) * 100);
            var _sub = (bp_archive_source == 0) ? ("HULL: " + string(_hull_pct) + "% | " + string(variable_struct_get(_item, "status") ?? "READY")) : ("Role: " + string(variable_struct_get(_item, "role") ?? "Assault"));

            draw_set_color(_i_sel ? c_white : make_color_rgb(220, 220, 220));
            draw_text(_col1_x + 16, _iy + 8, string_copy(_code + " // " + _iname, 1, 24));
            draw_set_color(make_color_rgb(100, 200, 255));
            draw_text(_col1_x + 16, _iy + 28, _sub);

            var _astat = variable_struct_get(_item, "adoption_status") ?? "standard_issue";
            var _stat_tag = "[STD]";
            var _stat_col = make_color_rgb(100, 220, 255);
            if (_astat == "adopted") { _stat_tag = "[ADOPTED]"; _stat_col = make_color_rgb(255, 215, 80); }
            else if (_astat == "replaced_by_player") { _stat_tag = "[PMC-REP]"; _stat_col = make_color_rgb(80, 255, 120); }
            else if (_astat == "replaced_by_competitor") { _stat_tag = "[CORP-REP]"; _stat_col = make_color_rgb(255, 140, 60); }
            else if (_astat == "contested") { _stat_tag = "[PMC]"; _stat_col = make_color_rgb(255, 240, 100); }
            else if (_astat == "phased_out") { _stat_tag = "[PHASED]"; _stat_col = make_color_rgb(140, 140, 140); }
            else if (_astat == "ace_custom") { _stat_tag = "[ACE]"; _stat_col = make_color_rgb(220, 150, 255); }

            draw_set_color(_stat_col);
            var _slot_tag = "";
            if (bp_archive_source == 0 && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_sortie_slot")) {
                var _ls = obj_GameManager.get_sortie_slot(_fleet_orig_idx[_u_idx]);
                if (_ls != -1 && _ls < array_length(squad_slot_roles)) {
                    _slot_tag = "[S" + string(_ls + 1) + ":" + string_copy(squad_slot_roles[_ls], 1, 3) + "] ";
                }
            }
            draw_text(_col1_x + _col1_w - 150, _iy + 28, _slot_tag + _stat_tag);
        }

        // Scroll navigation buttons if items > visible
        if (_list_len > _max_visible) {
            var _sc_btn_y = _col1_y + _col1_h - 32;
            var _can_up = (bp_archive_scroll > 0);
            var _can_dn = (bp_archive_scroll + _max_visible < _list_len);

            var _up_hov = (_mx >= _col1_x + 10 && _mx <= _col1_x + 140 && _my >= _sc_btn_y && _my <= _sc_btn_y + 24);
            var _dn_hov = (_mx >= _col1_x + 170 && _mx <= _col1_x + 300 && _my >= _sc_btn_y && _my <= _sc_btn_y + 24);

            if (_up_hov && _click && _can_up) bp_archive_scroll -= 1;
            if (_dn_hov && _click && _can_dn) bp_archive_scroll += 1;

            draw_set_color(_can_up ? (_up_hov ? make_color_rgb(40, 80, 120) : make_color_rgb(20, 40, 60)) : make_color_rgb(14, 18, 24));
            draw_rectangle(_col1_x + 10, _sc_btn_y, _col1_x + 140, _sc_btn_y + 24, false);
            draw_set_color(_can_up ? make_color_rgb(80, 180, 255) : make_color_rgb(30, 45, 60));
            draw_rectangle(_col1_x + 10, _sc_btn_y, _col1_x + 140, _sc_btn_y + 24, true);
            draw_set_color(_can_up ? c_white : make_color_rgb(100, 120, 140));
            draw_text(_col1_x + 30, _sc_btn_y + 4, "[PREV PAGE]");

            draw_set_color(_can_dn ? (_dn_hov ? make_color_rgb(40, 80, 120) : make_color_rgb(20, 40, 60)) : make_color_rgb(14, 18, 24));
            draw_rectangle(_col1_x + 170, _sc_btn_y, _col1_x + 300, _sc_btn_y + 24, false);
            draw_set_color(_can_dn ? make_color_rgb(80, 180, 255) : make_color_rgb(30, 45, 60));
            draw_rectangle(_col1_x + 170, _sc_btn_y, _col1_x + 300, _sc_btn_y + 24, true);
            draw_set_color(_can_dn ? c_white : make_color_rgb(100, 120, 140));
            draw_text(_col1_x + 190, _sc_btn_y + 4, "[NEXT PAGE]");
        }

        // =====================================================================
        // COLUMN 2: CENTER VISUAL & SCHEMATICS PRESENTATION (width: 460px)
        // =====================================================================
        var _col2_x = _col1_x + _col1_w + 14;
        var _col2_y = _col1_y;
        var _col2_w = 460;
        var _col2_h = _col1_h;

        draw_set_color(make_color_rgb(10, 15, 22));
        draw_rectangle(_col2_x, _col2_y, _col2_x + _col2_w, _col2_y + _col2_h, false);
        draw_set_color(make_color_rgb(35, 55, 80));
        draw_rectangle(_col2_x, _col2_y, _col2_x + _col2_w, _col2_y + _col2_h, true);

        // Center Sub-Mode Tabs
        var _c_submodes = [
            "[1. SPRITE]",
            "[2. SCHEMATIC]",
            "[3. ALLOY]",
            "[4. MODULES]"
        ];
        var _csm_w = (_col2_w - 32) / 4;
        for (var sm = 0; sm < 4; sm++) {
            var _smx = _col2_x + 16 + sm * _csm_w;
            var _sm_active = (bp_archive_view_mode == sm);
            var _sm_hov = (_mx >= _smx && _mx <= _smx + _csm_w - 6 && _my >= _col2_y + 10 && _my <= _col2_y + 36);
            if (_sm_hov && _click) bp_archive_view_mode = sm;

            draw_set_color(_sm_active ? make_color_rgb(30, 65, 105) : (_sm_hov ? make_color_rgb(18, 38, 60) : make_color_rgb(12, 18, 26)));
            draw_rectangle(_smx, _col2_y + 10, _smx + _csm_w - 6, _col2_y + 36, false);
            draw_set_color(_sm_active ? make_color_rgb(100, 220, 255) : make_color_rgb(40, 70, 100));
            draw_rectangle(_smx, _col2_y + 10, _smx + _csm_w - 6, _col2_y + 36, true);
            draw_set_color(_sm_active ? c_white : make_color_rgb(160, 190, 220));
            draw_text(_smx + 8, _col2_y + 16, _c_submodes[sm]);
        }

        if (!is_undefined(_active_suit)) {
            var _active_alloy_cost = variable_struct_get(_active_suit, "alloy_cost") ?? { tungsten: 40, silica: 20, flux: 10 };
            var _alloy_tint = scr_get_alloy_procedural_color(_active_alloy_cost);
            var _alloy_hex = scr_alloy_get_hex(_active_alloy_cost);

            // Sub-Mode 0: Tactical Sprite & Finish
            if (bp_archive_view_mode == 0) {
                var _spr = variable_struct_get(_active_suit, "associated_sprite") ?? spr_ms_ironclad_idle;
                if (!sprite_exists(_spr)) _spr = spr_ms_ironclad_idle;

                // Tactical Grid Pedestal
                var _ped_x = _col2_x + 24;
                var _ped_y = _col2_y + 48;
                var _ped_w = _col2_w - 48;
                var _ped_h = 360;

                draw_set_color(make_color_rgb(6, 10, 14));
                draw_rectangle(_ped_x, _ped_y, _ped_x + _ped_w, _ped_y + _ped_h, false);
                draw_set_color(make_color_rgb(25, 45, 65));
                draw_rectangle(_ped_x, _ped_y, _ped_x + _ped_w, _ped_y + _ped_h, true);

                // Grid lines
                draw_set_color(make_color_rgb(16, 28, 42));
                for (var gx = _ped_x; gx < _ped_x + _ped_w; gx += 40) draw_line(gx, _ped_y, gx, _ped_y + _ped_h);
                for (var gy = _ped_y; gy < _ped_y + _ped_h; gy += 40) draw_line(_ped_x, gy, _ped_x + _ped_w, gy);

                // Draw Sprite
                if (sprite_exists(_spr)) {
                    var _spr_w = sprite_get_width(_spr);
                    var _spr_h = sprite_get_height(_spr);
                    var _scale = clamp(260.0 / max(_spr_w, _spr_h), 0.6, 2.2);
                    var _draw_x = _ped_x + (_ped_w / 2) - (_spr_w * _scale / 2);
                    var _draw_y = _ped_y + (_ped_h / 2) - (_spr_h * _scale / 2);

                    draw_sprite_ext(_spr, 0, _draw_x, _draw_y, _scale, _scale, 0, c_white, 1.0);
                }

                // Swatch Banner underneath Pedestal
                var _sw_box_y = _ped_y + _ped_h + 16;
                draw_set_color(make_color_rgb(14, 20, 28));
                draw_rectangle(_ped_x, _sw_box_y, _ped_x + _ped_w, _sw_box_y + 70, false);
                draw_set_color(make_color_rgb(35, 60, 90));
                draw_rectangle(_ped_x, _sw_box_y, _ped_x + _ped_w, _sw_box_y + 70, true);

                scr_draw_alloy_swatch(_ped_x + 14, _sw_box_y + 12, 60, 46, _active_alloy_cost);

                draw_set_color(make_color_rgb(240, 210, 100));
                draw_text(_ped_x + 86, _sw_box_y + 12, "ARMOR ALLOY FINISH: " + string(variable_struct_get(_active_suit, "metal_type") ?? "Composite Laminate"));
                draw_set_color(c_white);
                draw_text(_ped_x + 86, _sw_box_y + 30, "Procedural Chromatic Signature: " + _alloy_hex);
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_ped_x + 86, _sw_box_y + 48, "Spectral Weights: W:" + string(variable_struct_get(_active_alloy_cost, "tungsten") ?? 0) + " | C:" + string(variable_struct_get(_active_alloy_cost, "silica") ?? 0) + " | Tr:" + string(variable_struct_get(_active_alloy_cost, "tritium") ?? 0) + " | Flux:" + string(variable_struct_get(_active_alloy_cost, "flux") ?? 0));
            }
            // Sub-Mode 1: Technical Schematics
            else if (bp_archive_view_mode == 1) {
                var _sch_x = _col2_x + 24;
                var _sch_y = _col2_y + 48;
                if (sprite_exists(spr_mech_schematic)) {
                    draw_sprite_ext(spr_mech_schematic, 0, _sch_x, _sch_y, 0.62, 0.62, 0, c_white, 0.95);
                }
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_sch_x + 12, _sch_y + 390, "TECHNICAL SCHEMATIC: Height: " + string(variable_struct_get(_active_suit, "height_meters") ?? 18.0) + "m | Combat Mass: " + string(variable_struct_get(_active_suit, "combat_weight_tonnes") ?? 85.0) + "t");
            }
            // Sub-Mode 2: Deep Alloy Swatch & Metallurgy Matrix
            else if (bp_archive_view_mode == 2) {
                var _mat_x = _col2_x + 24;
                var _mat_y = _col2_y + 48;
                draw_set_color(make_color_rgb(14, 20, 28));
                draw_rectangle(_mat_x, _mat_y, _mat_x + _col2_w - 48, _mat_y + 380, false);
                draw_set_color(make_color_rgb(40, 70, 105));
                draw_rectangle(_mat_x, _mat_y, _mat_x + _col2_w - 48, _mat_y + 380, true);

                draw_set_color(make_color_rgb(240, 215, 100));
                draw_text(_mat_x + 20, _mat_y + 16, "DEEP METALLURGICAL ALLOY ANALYSIS:");

                scr_draw_alloy_swatch(_mat_x + 20, _mat_y + 44, 180, 80, _active_alloy_cost);

                draw_set_color(c_white);
                draw_text(_mat_x + 220, _mat_y + 44, "Alloy Hex Code: " + _alloy_hex);
                draw_set_color(make_color_rgb(180, 210, 240));
                draw_text(_mat_x + 220, _mat_y + 66, "Tensile Modulus: High Impact Kinetic Deflection");
                draw_text(_mat_x + 220, _mat_y + 88, "Thermal Dissipation: " + string(variable_struct_get(_active_suit, "heat_dispersion_rate") ?? 30.0) + " °C / sec");
                draw_text(_mat_x + 220, _mat_y + 110, "Base Structure Integrity: " + string(variable_struct_get(_active_suit, "structure_hp") ?? 2000) + " HP");

                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_mat_x + 20, _mat_y + 145, "REQUISITE ELEMENTAL INGOT RATIOS (CRUCIBLE HOPPER):");
                var _cost_keys = variable_struct_get_names(_active_alloy_cost);
                for (var ck = 0; ck < array_length(_cost_keys); ck++) {
                    var _ckname = _cost_keys[ck];
                    var _cqty = variable_struct_get(_active_alloy_cost, _ckname);
                    draw_set_color(make_color_rgb(200, 220, 240));
                    draw_text(_mat_x + 20, _mat_y + 175 + ck * 24, "* " + string_upper(_ckname) + ": " + string(_cqty) + " Units");
                }
            }
            // Sub-Mode 3: Modular Components Inspector
            else if (bp_archive_view_mode == 3) {
                var _cmp_x = _col2_x + 24;
                var _cmp_y = _col2_y + 48;
                var _cnames = ["REACTOR", "LEGS", "WEAPON", "HEAD", "TORSO", "THRUSTER"];
                var _cbw = 110;
                for (var ci = 0; ci < 6; ci++) {
                    var _cbx = _cmp_x + ci * (_cbw + 8);
                    var _c_active = (selected_comp_idx == ci);
                    var _c_hov = (_mx >= _cbx && _mx <= _cbx + _cbw && _my >= _cmp_y && _my <= _cmp_y + 26);
                    if (_c_hov && _click) selected_comp_idx = ci;

                    draw_set_color(_c_active ? make_color_rgb(50, 100, 160) : (_c_hov ? make_color_rgb(30, 55, 85) : make_color_rgb(14, 22, 32)));
                    draw_rectangle(_cbx, _cmp_y, _cbx + _cbw, _cmp_y + 26, false);
                    draw_set_color(_c_active ? make_color_rgb(120, 240, 255) : make_color_rgb(40, 70, 100));
                    draw_rectangle(_cbx, _cmp_y, _cbx + _cbw, _cmp_y + 26, true);
                    draw_set_color(c_white);
                    draw_text(_cbx + 8, _cmp_y + 6, _cnames[ci]);
                }

                var _sel = comp_specs_data[selected_comp_idx];
                if (sprite_exists(_sel.sprite)) {
                    draw_sprite_ext(_sel.sprite, 0, _cmp_x, _cmp_y + 40, 0.82, 0.82, 0, c_white, 0.95);
                }
                var _cdx = _cmp_x + 280;
                var _cdy = _cmp_y + 40;
                draw_set_color(make_color_rgb(240, 210, 100));
                draw_text(_cdx, _cdy, "SLOT: " + _sel.slot + " // " + _sel.name);
                draw_set_color(make_color_rgb(180, 220, 255));
                draw_text(_cdx, _cdy + 24, "* Power: " + _sel.power_output);
                draw_text(_cdx, _cdy + 44, "* Mass / Load: " + _sel.dry_mass);
                draw_text(_cdx, _cdy + 64, "* Thermal: " + _sel.heat_dissipation);
                draw_text(_cdx, _cdy + 84, "* Alloy Cost: " + _sel.alloys);
                draw_set_color(make_color_rgb(200, 200, 210));
                draw_text_ext(_cdx, _cdy + 115, _sel.desc, 18, 420);
            }
        }

        // =====================================================================
        // COLUMN 3: RIGHT PANEL - SPECS, LORE, VARIANTS & ACTIONS (width: 530px)
        // =====================================================================
        var _col3_x = _col2_x + _col2_w + 14;
        var _col3_y = _col1_y;
        var _col3_w = _s_x + _s_w - _col3_x;
        var _col3_h = _col1_h;

        draw_set_color(make_color_rgb(10, 15, 22));
        draw_rectangle(_col3_x, _col3_y, _col3_x + _col3_w, _col3_y + _col3_h, false);
        draw_set_color(make_color_rgb(35, 55, 80));
        draw_rectangle(_col3_x, _col3_y, _col3_x + _col3_w, _col3_y + _col3_h, true);

        if (!is_undefined(_active_suit)) {
            var _rx = _col3_x + 16;
            var _ry = _col3_y + 12;

            // Unit Name & Classification
            draw_set_color(make_color_rgb(240, 215, 100));
            draw_text(_rx, _ry, string(variable_struct_get(_active_suit, "model_code") ?? "MS") + " " + string(variable_struct_get(_active_suit, "name") ?? "Mobile Suit"));
            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_rx, _ry + 20, "Role: " + string(variable_struct_get(_active_suit, "role") ?? "Assault") + " | Era: " + string(variable_struct_get(_active_suit, "era") ?? "Production"));

            // Column 3 Dossier Subtabs (Specs vs Global Stats vs Lore/Chronicle)
            var _dsub_names = ["[1. SPECS & WEAPONS]", "[2. GLOBAL STATS & ATTRITION]", "[3. HISTORICAL & DYNAMIC LORE]"];
            var _dsub_w = (_col3_w - 32) / 3;
            var _dsub_y = _ry + 42;
            for (var ds = 0; ds < 3; ds++) {
                var _dsx = _rx + ds * _dsub_w;
                var _ds_active = (bp_archive_dossier_tab == ds);
                var _ds_hov = (_mx >= _dsx && _mx <= _dsx + _dsub_w - 4 && _my >= _dsub_y && _my <= _dsub_y + 24);
                if (_ds_hov && _click) { bp_archive_dossier_tab = ds; scr_audio_play_ui("click"); }

                draw_set_color(_ds_active ? make_color_rgb(30, 65, 105) : (_ds_hov ? make_color_rgb(18, 38, 60) : make_color_rgb(12, 18, 26)));
                draw_rectangle(_dsx, _dsub_y, _dsx + _dsub_w - 4, _dsub_y + 24, false);
                draw_set_color(_ds_active ? make_color_rgb(100, 220, 255) : make_color_rgb(40, 70, 100));
                draw_rectangle(_dsx, _dsub_y, _dsx + _dsub_w - 4, _dsub_y + 24, true);
                draw_set_color(_ds_active ? c_white : make_color_rgb(150, 180, 210));
                draw_text(_dsx + 6, _dsub_y + 4, _dsub_names[ds]);
            }

            var _content_y = _dsub_y + 32;

            // =================================================================
            // TAB 0: CORE TECHNICAL SPECS & WEAPON LOADOUT
            // =================================================================
            if (bp_archive_dossier_tab == 0) {
                draw_set_color(c_white);
                draw_text(_rx, _content_y, "* Armor Rating: " + string(variable_struct_get(_active_suit, "armor_rating") ?? 850) + " HP");
                draw_text(_rx, _content_y + 20, "* Structure HP: " + string(variable_struct_get(_active_suit, "structure_hp") ?? 2000) + " HP");
                draw_text(_rx, _content_y + 40, "* Reactor Output: " + string(variable_struct_get(_active_suit, "power_output_mw") ?? 1200) + " MW (" + string(variable_struct_get(_active_suit, "reactor_type") ?? "Fusion Core") + ")");
                draw_text(_rx, _content_y + 60, "* Mobility: Walk " + string(variable_struct_get(_active_suit, "walk_speed_kph") ?? 40) + " km/h | Boost " + string(variable_struct_get(_active_suit, "boost_speed_kph") ?? 80) + " km/h");
                draw_text(_rx, _content_y + 80, "* Dimensions: Height " + string(variable_struct_get(_active_suit, "height_meters") ?? 18.0) + "m | Weight " + string(variable_struct_get(_active_suit, "combat_weight_tonnes") ?? 85.0) + "t");

                var _c_stats = undefined;
                if (instance_exists(obj_BlueprintManager)) {
                    _c_stats = obj_BlueprintManager.get_comprehensive_stats(_active_suit);
                }
                if (!is_undefined(_c_stats)) {
                    draw_set_color(make_color_rgb(255, 215, 80));
                    draw_text(_rx, _content_y + 104, "* Pilot Limit (Genkai): " + string(_c_stats.pilot_limit_pct) + "% | Propellant: " + string(_c_stats.propellant_max) + " EN");
                    var _disp_ter = (variable_struct_exists(_active_suit, "terrain") && is_struct(_active_suit.terrain)) ? _active_suit.terrain : _c_stats.terrain;
                    var _tl = variable_struct_exists(_disp_ter, "land") ? _disp_ter.land : (_disp_ter[$ "ground"] ?? "A");
                    var _tm = variable_struct_exists(_disp_ter, "mountain") ? _disp_ter.mountain : (_disp_ter[$ "trench"] ?? "B");
                    var _tw = variable_struct_exists(_disp_ter, "water") ? _disp_ter.water : "C";
                    var _ta = variable_struct_exists(_disp_ter, "air") ? _disp_ter.air : "B";
                    var _ts = variable_struct_exists(_disp_ter, "space") ? _disp_ter.space : "B";
                    draw_set_color(make_color_rgb(100, 220, 255));
                    draw_text(_rx, _content_y + 124, "* Theaters: LND:" + _tl + " MTN:" + _tm + " WTR:" + _tw + " AIR:" + _ta + " SPC:" + _ts + " | ECM: " + string(_c_stats.ecm_dispersion_pct) + "%");
                }

                var _arms_y = _content_y + 150;
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_rx, _arms_y, "ARMAMENT LOADOUT:");
                var _arms = variable_struct_get(_active_suit, "armament") ?? ["Autocannon", "Vulcan"];
                if (is_array(_arms)) {
                    for (var w = 0; w < min(3, array_length(_arms)); w++) {
                        draw_set_color(c_white);
                        draw_text(_rx + 10, _arms_y + 20 + w * 18, "> " + string(_arms[w]));
                    }
                }

                var _var_y = _arms_y + 84;
                draw_set_color(make_color_rgb(240, 210, 100));
                draw_text(_rx, _var_y, "PRODUCTION VARIANTS & DOCTRINES:");
                var _vars = variable_struct_get(_active_suit, "variants") ?? ["Standard Production", "Ace Refit"];
                if (is_array(_vars)) {
                    for (var v = 0; v < min(4, array_length(_vars)); v++) {
                        draw_set_color(make_color_rgb(180, 210, 240));
                        draw_text(_rx + 10, _var_y + 20 + v * 18, "[+] " + string(_vars[v]));
                    }
                }

                // Pillar 3: Field Repair Bay & Alloy Passive Readout for Hangar Fleet
                if (bp_archive_source == 0) {
                    var _rep_y = _var_y + 100;
                    var _cond_pct = variable_struct_get(_active_suit, "current_condition_pct") ?? 1.0;
                    var _cond_int = floor(_cond_pct * 100);
                    var _alloy_tag = variable_struct_get(_active_suit, "alloy_id") ?? "alloy_vanguard_comp";
                    var _b_mv = variable_struct_get(_active_suit, "move_bonus") ?? 0;
                    var _b_ac = variable_struct_get(_active_suit, "sensor_acc_bonus") ?? 0;
                    var _b_ap = variable_struct_get(_active_suit, "reactor_ap_bonus") ?? 0;
                    var _b_dm = floor((variable_struct_get(_active_suit, "wpn_dmg_bonus") ?? 0) * 100);
                    draw_set_color(make_color_rgb(130, 215, 255));
                    draw_text(_rx, _rep_y - 16, "ASSEMBLY: +" + string(_b_mv) + " MOV | +" + string(_b_ac) + "% ACC | +" + string(_b_ap) + " AP | +" + string(_b_dm) + "% DMG");
                    draw_text(_rx, _rep_y, "CHASSIS ALLOY: " + string_upper(_alloy_tag));
                    draw_set_color(_cond_pct < 0.99 ? make_color_rgb(255, 165, 80) : make_color_rgb(100, 255, 140));
                    draw_text(_rx, _rep_y + 18, "STRUCTURAL INTEGRITY: " + string(_cond_int) + "%");

                    // Research-Unlocked Munition & Subsystem Loadout Toggles
                    var _muns = scr_loadout_get_munitions();
                    var _subs = scr_loadout_get_subsystems();
                    var _cur_mun = scr_loadout_get_def(_muns, variable_struct_exists(_active_suit, "munition_id") ? _active_suit.munition_id : "STD");
                    var _cur_sub = scr_loadout_get_def(_subs, variable_struct_exists(_active_suit, "subsystem_id") ? _active_suit.subsystem_id : "NONE");

                    var _mx1 = _rx; var _my1 = _rep_y + 40; var _mw = 318; var _mh = 24;
                    var _mhov = point_in_rectangle(_mx, _my, _mx1, _my1, _mx1 + _mw, _my1 + _mh);
                    draw_set_color(_mhov ? make_color_rgb(45, 70, 105) : make_color_rgb(22, 32, 48));
                    draw_rectangle(_mx1, _my1, _mx1 + _mw, _my1 + _mh, false);
                    draw_set_color(make_color_rgb(100, 200, 255));
                    draw_rectangle(_mx1, _my1, _mx1 + _mw, _my1 + _mh, true);
                    draw_set_color(make_color_rgb(220, 240, 255));
                    draw_text(_mx1 + 8, _my1 + 4, "AMMO: " + _cur_mun.label + " (" + _cur_mun.desc + ")");
                    if (_mhov && _click) {
                        scr_loadout_cycle(_active_suit, "munition_id", _muns);
                        scr_audio_play_ui("click");
                    }

                    var _sx1 = _rx; var _sy1 = _rep_y + 68;
                    var _shov = point_in_rectangle(_mx, _my, _sx1, _sy1, _sx1 + _mw, _sy1 + _mh);
                    draw_set_color(_shov ? make_color_rgb(45, 70, 105) : make_color_rgb(22, 32, 48));
                    draw_rectangle(_sx1, _sy1, _sx1 + _mw, _sy1 + _mh, false);
                    draw_set_color(make_color_rgb(130, 230, 170));
                    draw_rectangle(_sx1, _sy1, _sx1 + _mw, _sy1 + _mh, true);
                    draw_set_color(make_color_rgb(220, 255, 235));
                    draw_text(_sx1 + 8, _sy1 + 4, "MOD: " + _cur_sub.label + " (" + _cur_sub.desc + ")");
                    if (_shov && _click) {
                        scr_loadout_cycle(_active_suit, "subsystem_id", _subs);
                        scr_audio_play_ui("click");
                    }

                    // Sortie Deployment Squad Toggle (4-Slot Picker)
                    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_sortie_slot")) {
                        var _s_slot = obj_GameManager.get_sortie_slot(_real_sel_idx);
                        var _sbx1 = _rx + 332;
                        var _sby1 = _rep_y + 40;
                        var _sbx2 = _sbx1 + 170;
                        var _sby2 = _sby1 + 28;
                        var _s_hov = point_in_rectangle(_mx, _my, _sbx1, _sby1, _sbx2, _sby2);
                        var _in_sortie = (_s_slot != -1);
                        draw_set_color(_in_sortie ? (_s_hov ? make_color_rgb(40, 110, 170) : make_color_rgb(20, 70, 120)) : (_s_hov ? make_color_rgb(60, 75, 90) : make_color_rgb(30, 38, 48)));
                        draw_rectangle(_sbx1, _sby1, _sbx2, _sby2, false);
                        draw_set_color(_in_sortie ? make_color_rgb(100, 220, 255) : make_color_rgb(150, 170, 190));
                        draw_rectangle(_sbx1, _sby1, _sbx2, _sby2, true);
                        draw_text(_sbx1 + 8, _sby1 + 6, _in_sortie ? ("SORTIE: SLOT #" + string(_s_slot + 1)) : "+ ASSIGN SORTIE");
                        if (_s_hov && mouse_check_button_pressed(mb_left)) {
                            obj_GameManager.toggle_sortie_mech(_real_sel_idx);
                            scr_audio_play_ui("click");
                        }
                        if (_in_sortie && _s_slot >= 0 && _s_slot < array_length(squad_slot_roles)) {
                            var _rlx1 = _sbx2 + 8;
                            var _rly1 = _sby1;
                            var _rlx2 = _rlx1 + 148;
                            var _rly2 = _sby2;
                            var _rl_hov = point_in_rectangle(_mx, _my, _rlx1, _rly1, _rlx2, _rly2);
                            var _cur_role = squad_slot_roles[_s_slot];
                            var _role_col = (_cur_role == "VANGUARD") ? make_color_rgb(255, 200, 70) : ((_cur_role == "SUPPORT") ? make_color_rgb(100, 230, 170) : make_color_rgb(110, 210, 255));
                            draw_set_color(_rl_hov ? make_color_rgb(45, 65, 90) : make_color_rgb(22, 32, 46));
                            draw_rectangle(_rlx1, _rly1, _rlx2, _rly2, false);
                            draw_set_color(_role_col);
                            draw_rectangle(_rlx1, _rly1, _rlx2, _rly2, true);
                            draw_text(_rlx1 + 8, _rly1 + 6, "ROLE: " + _cur_role);
                            if (_rl_hov && mouse_check_button_pressed(mb_left)) {
                                var _next_role = (_cur_role == "VANGUARD") ? "ASSAULT" : ((_cur_role == "ASSAULT") ? "SUPPORT" : "VANGUARD");
                                squad_slot_roles[_s_slot] = _next_role;
                                scr_audio_play_ui("click");
                                show_toast("SORTIE SLOT #" + string(_s_slot + 1) + " TAG: " + _next_role + " (Cosmetic)", _role_col);
                            }
                        }
                    }

                    if (_cond_pct < 0.99 && instance_exists(obj_GameManager)) {
                        var _dmg_pct = clamp(1.0 - _cond_pct, 0.01, 1.0);
                        var _rep_disc = clamp(1.0 - scr_research_get_bonus("ship_repair_disc"), 0.5, 1.0);
                        var _cred_cost = max(2000, floor(_dmg_pct * 45000 * _rep_disc));
                        var _tung_cost = max(2, ceil(_dmg_pct * 18));
                        var _cur_tung = variable_struct_exists(obj_GameManager.inventory.raw_materials, "mat_tungsten") ? obj_GameManager.inventory.raw_materials.mat_tungsten : 0;
                        var _can_rep = (obj_GameManager.funds >= _cred_cost && _cur_tung >= _tung_cost);

                        var _rbx1 = _rx;
                        var _rby1 = _rep_y + 98;
                        var _rbx2 = _rx + 318;
                        var _rby2 = _rby1 + 28;
                        var _r_hov = point_in_rectangle(_mx, _my, _rbx1, _rby1, _rbx2, _rby2);
                        draw_set_color(_can_rep ? (_r_hov ? make_color_rgb(45, 130, 80) : make_color_rgb(25, 80, 50)) : make_color_rgb(55, 30, 30));
                        draw_rectangle(_rbx1, _rby1, _rbx2, _rby2, false);
                        draw_set_color(_can_rep ? make_color_rgb(100, 255, 150) : make_color_rgb(200, 90, 90));
                        draw_rectangle(_rbx1, _rby1, _rbx2, _rby2, true);
                        draw_text(_rbx1 + 10, _rby1 + 6, "REPAIR HULL (" + string(_cred_cost) + " Cr + " + string(_tung_cost) + " Tungsten)");

                        if (_r_hov && mouse_check_button_pressed(mb_left) && _can_rep) {
                            if (obj_GameManager.repair_deployable_mech(_real_sel_idx)) {
                                if (variable_instance_exists(id, "show_toast")) {
                                    show_toast("Hull restored to 100% combat readiness!", c_lime);
                                }
                            }
                        }
                    }

                    // P3: 1-Click [REPAIR ALL FLEET] Button in Hangar
                    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs")) {
                        var _fl_dmg = 0;
                        var _fl_cost = 0;
                        var _fl_arr = obj_GameManager.inventory.deployable_mechs;
                        for (var fi = 0; fi < array_length(_fl_arr); fi++) {
                            if (is_struct(_fl_arr[fi])) {
                                var _fcp = variable_struct_get(_fl_arr[fi], "current_condition_pct") ?? 1.0;
                                if (_fcp < 0.99) {
                                    _fl_dmg++;
                                    var _f_disc = clamp(1.0 - scr_research_get_bonus("ship_repair_disc"), 0.5, 1.0);
                                    _fl_cost += max(2000, floor(clamp(1.0 - _fcp, 0.01, 1.0) * 45000 * _f_disc));
                                }
                            }
                        }
                        if (_fl_dmg > 0) {
                            var _rax1 = _rx + 460;
                            var _ray1 = _rep_y + 2;
                            var _ra_hov = point_in_rectangle(_mx, _my, _rax1, _ray1, _rax1 + 190, _ray1 + 26);
                            var _ra_ok = (obj_GameManager.funds >= _fl_cost);
                            if (_ra_hov && mouse_check_button_pressed(mb_left)) {
                                if (_ra_ok && obj_GameManager.spend_funds(_fl_cost)) {
                                    for (var fi2 = 0; fi2 < array_length(_fl_arr); fi2++) {
                                        if (is_struct(_fl_arr[fi2]) && (variable_struct_get(_fl_arr[fi2], "current_condition_pct") ?? 1.0) < 0.99) {
                                            _fl_arr[fi2].current_condition_pct = 1.0;
                                            _fl_arr[fi2].status = "READY";
                                        }
                                    }
                                    scr_audio_play_ui("confirm");
                                    show_toast("FLEET REPAIRED: " + string(_fl_dmg) + " Unit(s) (-" + string(_fl_cost) + " Cr)!", c_lime);
                                } else {
                                    scr_audio_play_ui("cancel");
                                    show_toast("NEED " + string(_fl_cost) + " Cr TO REPAIR FLEET!", c_red);
                                }
                            }
                            scr_draw_snes_button(_rax1, _ray1, 190, 26, "REPAIR ALL (" + string(_fl_cost) + " Cr)", _ra_hov, false, _ra_ok ? make_color_rgb(80, 230, 140) : make_color_rgb(160, 80, 80));
                        }
                    }

                    // L3: 4-Slot Sortie Squad Preview Strip
                    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_sortie_ids")) {
                        var _sq_y = (_cond_pct < 0.99) ? (_rep_y + 144) : (_rep_y + 114);
                        var _sq_w = 158;
                        draw_set_color(make_color_rgb(100, 220, 255));
                        draw_text_transformed(_rx, _sq_y - 14, "ACTIVE SORTIE SQUADRON (4 SLOTS):", 0.72, 0.72, 0);
                        var _s_ids = obj_GameManager.active_sortie_ids;
                        var _dm_arr = obj_GameManager.inventory.deployable_mechs;
                        for (var sq = 0; sq < 4; sq++) {
                            var _sqx = _rx + sq * (_sq_w + 6);
                            var _uid = (sq < array_length(_s_ids)) ? _s_ids[sq] : "";
                            var _found_m = undefined;
                            for (var dmi = 0; dmi < array_length(_dm_arr); dmi++) {
                                if (is_struct(_dm_arr[dmi]) && variable_struct_exists(_dm_arr[dmi], "id") && _dm_arr[dmi].id == _uid) {
                                    _found_m = _dm_arr[dmi];
                                    break;
                                }
                            }
                            var _rtag = (sq < array_length(squad_slot_roles)) ? squad_slot_roles[sq] : "ASSAULT";
                            draw_set_color(!is_undefined(_found_m) ? make_color_rgb(18, 34, 52) : make_color_rgb(12, 16, 22));
                            draw_rectangle(_sqx, _sq_y, _sqx + _sq_w, _sq_y + 34, false);
                            draw_set_color(!is_undefined(_found_m) ? make_color_rgb(70, 180, 240) : make_color_rgb(35, 50, 70));
                            draw_rectangle(_sqx, _sq_y, _sqx + _sq_w, _sq_y + 34, true);
                            draw_set_color(make_color_rgb(255, 210, 80));
                            draw_text_transformed(_sqx + 6, _sq_y + 3, "S" + string(sq + 1) + " [" + string_copy(_rtag, 1, 3) + "]", 0.68, 0.68, 0);
                            draw_set_color(!is_undefined(_found_m) ? c_white : make_color_rgb(110, 125, 145));
                            var _m_lbl = !is_undefined(_found_m) ? string_copy(_found_m.name, 1, 14) : "[EMPTY]";
                            draw_text_transformed(_sqx + 6, _sq_y + 17, _m_lbl, 0.68, 0.68, 0);
                        }
                    }
                } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "chassis_salvage_progress")) {
                    // Salvage Blueprint Reverse-Engineering Panel (bp_archive_source == 1)
                    var _rev_y = _var_y + 98;
                    var _bp_key = string(variable_struct_get(_active_suit, "id") ?? "");
                    var _bp_mtype = string(variable_struct_get(_active_suit, "mech_type") ?? _bp_key);
                    var _s_prog = 0;
                    if (variable_struct_exists(obj_GameManager.chassis_salvage_progress, _bp_key)) {
                        _s_prog = variable_struct_get(obj_GameManager.chassis_salvage_progress, _bp_key);
                    } else if (variable_struct_exists(obj_GameManager.chassis_salvage_progress, _bp_mtype)) {
                        _s_prog = variable_struct_get(obj_GameManager.chassis_salvage_progress, _bp_mtype);
                    }
                    var _s_unlk = (_s_prog >= 3)
                        || (variable_struct_exists(obj_GameManager.unlocked_foreign_chassis, _bp_key) && variable_struct_get(obj_GameManager.unlocked_foreign_chassis, _bp_key))
                        || (variable_struct_exists(obj_GameManager.unlocked_foreign_chassis, _bp_mtype) && variable_struct_get(obj_GameManager.unlocked_foreign_chassis, _bp_mtype));

                    draw_set_color(make_color_rgb(255, 210, 80));
                    draw_text(_rx, _rev_y, "REVERSE-ENGINEERING SALVAGE INTEL: [" + string(min(3, _s_prog)) + " / 3 WRECK CORES]");
                    draw_set_color(make_color_rgb(16, 22, 32));
                    draw_rectangle(_rx, _rev_y + 20, _rx + 320, _rev_y + 34, false);
                    draw_set_color(_s_unlk ? make_color_rgb(60, 220, 120) : make_color_rgb(64, 190, 255));
                    draw_rectangle(_rx, _rev_y + 20, _rx + floor(320 * clamp(_s_prog / 3.0, 0, 1)), _rev_y + 34, false);
                    draw_set_color(make_color_rgb(60, 90, 125));
                    draw_rectangle(_rx, _rev_y + 20, _rx + 320, _rev_y + 34, true);

                    if (_s_unlk) {
                        var _cur_tung_r = variable_struct_exists(obj_GameManager.inventory.raw_materials, "mat_tungsten") ? obj_GameManager.inventory.raw_materials.mat_tungsten : 0;
                        var _can_fab = (obj_GameManager.funds >= 18000 && _cur_tung_r >= 15);
                        var _fbx1 = _rx; var _fby1 = _rev_y + 42;
                        var _fb_hov = point_in_rectangle(_mx, _my, _fbx1, _fby1, _fbx1 + 320, _fby1 + 28);
                        scr_draw_snes_button(_fbx1, _fby1, 320, 28, "FABRICATE CHASSIS (18000 Cr + 15 Tung)", _fb_hov, false, _can_fab ? make_color_rgb(70, 220, 140) : make_color_rgb(160, 80, 80));
                        if (_fb_hov && _click) {
                            if (_can_fab && obj_GameManager.stamp_foreign_chassis(_active_suit)) {
                                scr_audio_play_ui("confirm");
                                show_toast("FABRICATED: " + string(_active_suit.name) + " [RE] added to Hangar!", c_lime);
                            } else {
                                scr_audio_play_ui("cancel");
                                show_toast("NEED 18,000 Cr + 15 Tungsten!", c_red);
                            }
                        }
                    } else {
                        draw_set_color(make_color_rgb(150, 170, 195));
                        draw_text(_rx, _rev_y + 42, "Destroy " + string(max(1, 3 - _s_prog)) + " more matching enemy unit(s) in combat to decode.");
                    }
                }
            }
            // =================================================================
            // TAB 1: GLOBAL PRODUCTION NUMBERS & ATTRITION TELEMETRY
            // =================================================================
            else if (bp_archive_dossier_tab == 1) {
                draw_set_color(make_color_rgb(255, 215, 80));
                draw_text(_rx, _content_y, "GLOBAL PRODUCTION & COMBAT SERVICE METRICS (SOL REGISTRY):");

                var _prod_num = variable_struct_get(_active_suit, "production_count") ?? 3200;
                var _act_num = variable_struct_get(_active_suit, "active_units") ?? 2100;
                var _cas_num = variable_struct_get(_active_suit, "casualty_count") ?? 1100;
                var _kill_num = variable_struct_get(_active_suit, "kill_count") ?? 1850;
                var _ratio = variable_struct_get(_active_suit, "combat_loss_ratio") ?? 0.59;
                var _surv = variable_struct_get(_active_suit, "survivability_rating") ?? 63;

                draw_set_color(c_white);
                draw_text(_rx, _content_y + 24, "* Total Units Manufactured: " + string(_prod_num) + " Units System-Wide");
                draw_text(_rx, _content_y + 44, "* Active in Frontline Service: " + string(_act_num) + " Operational Hulls");
                draw_text(_rx, _content_y + 64, "* Confirmed Combat Losses: " + string(_cas_num) + " Neutralized Hulls");
                draw_text(_rx, _content_y + 84, "* Confirmed Enemy Kills: " + string(_kill_num) + " Neutralized Targets");
                draw_text(_rx, _content_y + 104, "* Combat Loss / Kill Ratio: " + string(_ratio));

                // Survivability Meter Bar
                draw_text(_rx, _content_y + 128, "* Frontline Survivability Rating: " + string(_surv) + "%");
                var _bar_x = _rx + 240;
                var _bar_y = _content_y + 130;
                var _bar_w = 220;
                var _bar_h = 12;
                draw_set_color(make_color_rgb(20, 30, 40));
                draw_rectangle(_bar_x, _bar_y, _bar_x + _bar_w, _bar_y + _bar_h, false);
                var _fill_w = (_surv / 100.0) * _bar_w;
                var _surv_col = (_surv >= 65) ? make_color_rgb(80, 240, 120) : ((_surv >= 45) ? make_color_rgb(255, 200, 60) : make_color_rgb(255, 80, 80));
                draw_set_color(_surv_col);
                draw_rectangle(_bar_x, _bar_y, _bar_x + _fill_w, _bar_y + _bar_h, false);
                draw_set_color(make_color_rgb(80, 120, 160));
                draw_rectangle(_bar_x, _bar_y, _bar_x + _bar_w, _bar_y + _bar_h, true);

                // Military Procurement & Adoption State Banner
                var _ban_y = _content_y + 158;
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_rx, _ban_y, "MILITARY PROCUREMENT & ADOPTION STATUS:");

                var _astat = variable_struct_get(_active_suit, "adoption_status") ?? "standard_issue";
                var _rep_by = variable_struct_get(_active_suit, "replaced_by") ?? "";
                var _status_box_y = _ban_y + 22;

                var _s_col = make_color_rgb(14, 28, 42);
                var _s_border = make_color_rgb(40, 90, 140);
                var _s_title = "[STANDARD ISSUE DOCTRINE]";
                var _s_desc = "Primary active frontline warframe deployed across regular standing army garrisons.";

                if (_astat == "adopted") {
                    _s_col = make_color_rgb(36, 32, 12);
                    _s_border = make_color_rgb(240, 200, 60);
                    _s_title = "[* PROCUREMENT TENDER ADOPTED *]";
                    _s_desc = "Selected as premier doctrinal contract winner! Priority factory lines active.";
                } else if (_astat == "replaced_by_player") {
                    _s_col = make_color_rgb(14, 38, 22);
                    _s_border = make_color_rgb(80, 240, 120);
                    _s_title = "[! REPLACED BY PMC DREADNOUGHT BLUEPRINT !]";
                    _s_desc = "Official procurement canceled. Tooling converted to Player Model: '" + (_rep_by != "" ? _rep_by : "PMC Vanguard") + "'.";
                } else if (_astat == "replaced_by_competitor") {
                    _s_col = make_color_rgb(38, 18, 14);
                    _s_border = make_color_rgb(255, 120, 60);
                    _s_title = "[! REPLACED BY COMPETITOR R&D LINE !]";
                    _s_desc = "Phased out in favor of rival corporation: '" + (_rep_by != "" ? _rep_by : "Rival Model") + "'. Relegated to scrap reserves.";
                } else if (_astat == "contested") {
                    _s_col = make_color_rgb(30, 28, 14);
                    _s_border = make_color_rgb(255, 230, 90);
                    _s_title = "[CONTESTED PROTOTYPE TENDER]";
                    _s_desc = "Proprietary mercenary blueprint actively competing in Sol procurement fly-offs.";
                } else if (_astat == "phased_out") {
                    _s_col = make_color_rgb(18, 20, 24);
                    _s_border = make_color_rgb(120, 130, 140);
                    _s_title = "[PHASED OUT TO RESERVES]";
                    _s_desc = "Decommissioned from primary line service; maintained only by planetary militias.";
                }

                draw_set_color(_s_col);
                draw_rectangle(_rx, _status_box_y, _rx + _col3_w - 32, _status_box_y + 54, false);
                draw_set_color(_s_border);
                draw_rectangle(_rx, _status_box_y, _rx + _col3_w - 32, _status_box_y + 54, true);

                draw_set_color(_s_border);
                draw_text(_rx + 12, _status_box_y + 6, _s_title);
                draw_set_color(make_color_rgb(210, 225, 240));
                draw_text_ext(_rx + 12, _status_box_y + 22, _s_desc, 13, _col3_w - 56);

                // Primary Operational Theaters
                var _th_y = _status_box_y + 68;
                draw_set_color(make_color_rgb(240, 210, 100));
                draw_text(_rx, _th_y, "PRIMARY DEPLOYMENT THEATERS:");
                var _theaters = variable_struct_get(_active_suit, "primary_theaters") ?? ["Baikal Redoubt", "Low Earth Orbit Fortress"];
                if (is_array(_theaters)) {
                    for (var th = 0; th < array_length(_theaters); th++) {
                        draw_set_color(make_color_rgb(180, 210, 240));
                        draw_text(_rx + 12, _th_y + 20 + th * 18, "> " + string(_theaters[th]));
                    }
                }
            }
            // =================================================================
            // TAB 2: HISTORICAL DOSSIER & DYNAMIC PLAYTHROUGH CHRONICLE
            // =================================================================
            else if (bp_archive_dossier_tab == 2) {
                // Historical Development Dossier
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_rx, _content_y, "HISTORICAL DEVELOPMENT & TENDER ORIGIN:");
                draw_set_color(make_color_rgb(200, 215, 230));
                var _hlore = variable_struct_get(_active_suit, "historical_lore") ?? (variable_struct_get(_active_suit, "manufacturing_lore") ?? "Classified defense project.");
                draw_text_ext(_rx, _content_y + 20, _hlore, 16, _col3_w - 32);

                // Manufacturing Quirks
                var _q_y = _content_y + 115;
                draw_set_color(make_color_rgb(255, 200, 80));
                draw_text(_rx, _q_y, "MANUFACTURING QUIRKS & MAINTENANCE QUOTIDIAN:");
                draw_set_color(make_color_rgb(190, 205, 220));
                var _quirks = variable_struct_get(_active_suit, "manufacturing_quirks") ?? "Standard factory tolerances.";
                draw_text_ext(_rx, _q_y + 20, _quirks, 16, _col3_w - 32);

                // Battlefield Reputation
                var _rep_y = _q_y + 68;
                draw_set_color(make_color_rgb(255, 140, 60));
                draw_text(_rx, _rep_y, "PILOT COCKPIT REPUTATION & SLANG:");
                draw_set_color(make_color_rgb(190, 205, 220));
                var _rep = variable_struct_get(_active_suit, "battlefield_reputation") ?? "Known as reliable military hardware.";
                draw_text_ext(_rx, _rep_y + 20, _rep, 16, _col3_w - 32);

                // Dynamic Playthrough Service Chronicle
                var _chr_y = _rep_y + 68;
                draw_set_color(make_color_rgb(80, 255, 140));
                draw_text(_rx, _chr_y, "DYNAMIC SERVICE CHRONICLE (PLAYTHROUGH LOG):");

                var _chr_box_y = _chr_y + 20;
                var _chr_box_h = 92;
                draw_set_color(make_color_rgb(10, 16, 24));
                draw_rectangle(_rx, _chr_box_y, _rx + _col3_w - 32, _chr_box_y + _chr_box_h, false);
                draw_set_color(make_color_rgb(35, 65, 95));
                draw_rectangle(_rx, _chr_box_y, _rx + _col3_w - 32, _chr_box_y + _chr_box_h, true);

                var _chron = variable_struct_get(_active_suit, "dynamic_lore_chronicle") ?? ["[Cycle 1] Commissioned into active fleet service."];
                if (is_array(_chron)) {
                    var _max_chr_vis = 3;
                    var _chr_len = array_length(_chron);
                    bp_archive_chronicle_scroll = clamp(bp_archive_chronicle_scroll, 0, max(0, _chr_len - _max_chr_vis));

                    for (var ci = 0; ci < min(_max_chr_vis, _chr_len); ci++) {
                        var _c_idx = ci + bp_archive_chronicle_scroll;
                        if (_c_idx >= _chr_len) break;
                        var _centry = _chron[_c_idx];
                        draw_set_color(make_color_rgb(180, 230, 255));
                        draw_text_ext(_rx + 10, _chr_box_y + 8 + ci * 28, "[*] " + string(_centry), 14, _col3_w - 52);
                    }

                    if (_chr_len > _max_chr_vis) {
                        var _c_prev_hov = (_mx >= _rx + _col3_w - 130 && _mx <= _rx + _col3_w - 85 && _my >= _chr_y && _my <= _chr_y + 18);
                        var _c_next_hov = (_mx >= _rx + _col3_w - 80 && _mx <= _rx + _col3_w - 35 && _my >= _chr_y && _my <= _chr_y + 18);
                        if (_c_prev_hov && _click && bp_archive_chronicle_scroll > 0) bp_archive_chronicle_scroll--;
                        if (_c_next_hov && _click && bp_archive_chronicle_scroll + _max_chr_vis < _chr_len) bp_archive_chronicle_scroll++;

                        draw_set_color(_c_prev_hov ? make_color_rgb(60, 120, 180) : make_color_rgb(25, 45, 65));
                        draw_rectangle(_rx + _col3_w - 130, _chr_y, _rx + _col3_w - 85, _chr_y + 18, false);
                        draw_set_color(c_white);
                        draw_text(_rx + _col3_w - 125, _chr_y + 2, "< PREV");

                        draw_set_color(_c_next_hov ? make_color_rgb(60, 120, 180) : make_color_rgb(25, 45, 65));
                        draw_rectangle(_rx + _col3_w - 80, _chr_y, _rx + _col3_w - 35, _chr_y + 18, false);
                        draw_set_color(c_white);
                        draw_text(_rx + _col3_w - 75, _chr_y + 2, "NEXT >");
                    }
                }
            }

            // Action Buttons at Bottom
            var _act_y = _col3_y + _col3_h - 110;
            var _btn_w = _col3_w - 32;

            // Combat Sortie Button
            var _cb_hov = (_mx >= _rx && _mx <= _rx + _btn_w && _my >= _act_y && _my <= _act_y + 44);
            if (_cb_hov && _click && room_exists(rm_combat)) room_goto(rm_combat);
            draw_set_color(_cb_hov ? make_color_rgb(30, 95, 55) : make_color_rgb(18, 55, 30));
            draw_rectangle(_rx, _act_y, _rx + _btn_w, _act_y + 44, false);
            draw_set_color(make_color_rgb(80, 240, 120));
            draw_rectangle(_rx, _act_y, _rx + _btn_w, _act_y + 44, true);
            draw_set_color(c_white);
            draw_text(_rx + 16, _act_y + 14, ">> DEPLOY TO TACTICAL COMBAT (rm_combat) <<");

            // Animation Sandbox Button
            var _sb_y = _act_y + 52;
            var _sb_hov = (_mx >= _rx && _mx <= _rx + _btn_w && _my >= _sb_y && _my <= _sb_y + 44);
            if (_sb_hov && _click && room_exists(Room1)) room_goto(Room1);
            draw_set_color(_sb_hov ? make_color_rgb(160, 65, 20) : make_color_rgb(90, 32, 10));
            draw_rectangle(_rx, _sb_y, _rx + _btn_w, _sb_y + 44, false);
            draw_set_color(make_color_rgb(255, 140, 40));
            draw_rectangle(_rx, _sb_y, _rx + _btn_w, _sb_y + 44, true);
            draw_set_color(c_white);
            draw_text(_rx + 16, _sb_y + 14, ">> LIVE ANIMATION SANDBOX (Room1) <<");
        }
    }

    // ---------------------------------------------------------------------
    // SUB-TAB 3: HEARTS OF IRON IV STYLE RESEARCH TREE (Weapons, Reactors, Shields, Upgrades)
    // ---------------------------------------------------------------------
    else if (rd_subtab == 3) {
        scr_draw_research_tree_hoi4(_pan_x, _pan_y, _pan_w, _pan_h, _mx, _my, _click);
    }
}


else if (active_tab == 1) {
    // 3-Subtab Unified Hangar Architecture (Hangar 3.0)
    factory_subtab = clamp(factory_subtab, 0, 2);
    var _fsub_names = [
        "[1. MY FLEET & REFIT]",
        "[2. MECH BUILDER]",
        "[3. PILOTS & HIRING]"
    ];
    var _fsub_w = floor((_pan_w - 64) / 3);
    var _fsub_y = _pan_y + 8;
    for (var fst = 0; fst < 3; fst++) {
        var _fsx = _pan_x + 20 + fst * (_fsub_w + 12);
        var _fst_active = (factory_subtab == fst);
        var _fst_hov = (!weld_active && _mx >= _fsx && _mx <= _fsx + _fsub_w && _my >= _fsub_y && _my <= _fsub_y + 30);
        if (_fst_hov && _click) { factory_subtab = fst; scr_audio_play_ui("click"); }

        draw_set_color(_fst_active ? make_color_rgb(25, 55, 88) : (_fst_hov ? make_color_rgb(18, 38, 60) : make_color_rgb(12, 20, 32)));
        draw_rectangle(_fsx, _fsub_y, _fsx + _fsub_w, _fsub_y + 30, false);
        draw_set_color(_fst_active ? make_color_rgb(100, 220, 255) : make_color_rgb(45, 75, 110));
        draw_rectangle(_fsx, _fsub_y, _fsx + _fsub_w, _fsub_y + 30, true);
        draw_set_color(_fst_active ? c_white : make_color_rgb(160, 190, 220));
        var _fs_sc = min(0.94, (_fsub_w - 16) / max(1, string_width(_fsub_names[fst])));
        draw_text_transformed(_fsx + 8, _fsub_y + 7, _fsub_names[fst], _fs_sc, _fs_sc, 0);
    }

    if (factory_subtab == 0) {
        var _fl_x = _pan_x + 20;
        var _fl_y = _pan_y + 44;
        var _fl_lw = 700;
        var _fl_rw = _pan_w - _fl_lw - 56;
        var _fl_rx = _fl_x + _fl_lw + 16;

        scr_draw_snes_panel(_fl_x, _fl_y + 4, _fl_lw, 576, "MY MECH FLEET & MAINTENANCE BAY", make_color_rgb(80, 200, 255), false, 0.04);
        scr_draw_snes_panel(_fl_rx, _fl_y + 4, _fl_rw, 576, "ACTIVE 4-MECH SORTIE SQUAD & PREVIEW", make_color_rgb(255, 205, 70), false, 0.04);

        if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs")) {
            _gm = obj_GameManager;
            var _dmechs = _gm.inventory.deployable_mechs;
            var _dm_cnt = array_length(_dmechs);

            // Top Filter Bar + [REPAIR ALL FLEET] Button
            var _flt_modes = ["ALL", "READY", "DAMAGED", "SORTIE"];
            for (var fm = 0; fm < 4; fm++) {
                var _fmx = _fl_x + 16 + fm * 92;
                var _fmy = _fl_y + 38;
                var _fm_act = (hangar_fleet_filter == _flt_modes[fm]);
                var _fm_hov = (_mx >= _fmx && _mx <= _fmx + 86 && _my >= _fmy && _my <= _fmy + 26);
                if (_fm_hov && _click) { hangar_fleet_filter = _flt_modes[fm]; scr_audio_play_ui("click"); }
                scr_draw_snes_button(_fmx, _fmy, 86, 26, _flt_modes[fm], _fm_hov, _fm_act, _fm_act ? make_color_rgb(80, 230, 140) : make_color_rgb(100, 180, 240));
            }

            // Compute Total Repair All Cost
            var _rep_all_cr = 0;
            var _dmg_cnt = 0;
            for (var rd = 0; rd < _dm_cnt; rd++) {
                var _c_pct = variable_struct_exists(_dmechs[rd], "current_condition_pct") ? _dmechs[rd].current_condition_pct : 1.0;
                if (_c_pct < 0.99) {
                    _dmg_cnt++;
                    _rep_all_cr += max(1500, floor((1.0 - _c_pct) * 20000));
                }
            }
            var _ra_x = _fl_x + 400;
            var _ra_w = _fl_lw - 416;
            var _ra_hov = (_dmg_cnt > 0 && _mx >= _ra_x && _mx <= _ra_x + _ra_w && _my >= _fl_y + 38 && _my <= _fl_y + 64);
            if (_ra_hov && _click) {
                var _repaired = 0;
                for (var rp = 0; rp < _dm_cnt; rp++) {
                    if (_gm.repair_mech(rp)) _repaired++;
                }
                show_toast(_repaired > 0 ? ("REPAIRED " + string(_repaired) + " MECH(S) TO 100% HULL!") : "INSUFFICIENT CREDITS OR TUNGSTEN!", _repaired > 0 ? c_lime : c_red);
                scr_audio_play_ui(_repaired > 0 ? "confirm" : "cancel");
            }
            scr_draw_snes_button(_ra_x, _fl_y + 38, _ra_w, 26, _dmg_cnt > 0 ? ("REPAIR ALL (" + string(_dmg_cnt) + " DMG)") : "ALL MECHS 100% READY", _ra_hov, false, _dmg_cnt > 0 ? make_color_rgb(255, 195, 70) : make_color_rgb(70, 160, 110));

            // Filtered Mech List (Up to 7 cards cleanly)
            var _vis_indices = [];
            for (var fi = 0; fi < _dm_cnt; fi++) {
                var _m_it = _dmechs[fi];
                var _m_pct = variable_struct_exists(_m_it, "current_condition_pct") ? _m_it.current_condition_pct : 1.0;
                var _in_sq = (_gm.get_sortie_slot(fi) != -1);
                var _pass = (hangar_fleet_filter == "ALL")
                    || (hangar_fleet_filter == "READY" && _m_pct >= 0.99)
                    || (hangar_fleet_filter == "DAMAGED" && _m_pct < 0.99)
                    || (hangar_fleet_filter == "SORTIE" && _in_sq);
                if (_pass) array_push(_vis_indices, fi);
            }

            // Crisp Empty-Hangar CTA during True Zero-to-Hero Opening Arc!
            if (_dm_cnt == 0) {
                var _eh_y = _fl_y + 92;
                draw_set_color(make_color_rgb(14, 22, 34));
                draw_rectangle(_fl_x + 16, _eh_y, _fl_x + _fl_lw - 16, _eh_y + 150, false);
                draw_set_color(make_color_rgb(255, 200, 75));
                draw_rectangle(_fl_x + 16, _eh_y, _fl_x + _fl_lw - 16, _eh_y + 150, true);
                draw_set_color(make_color_rgb(255, 220, 85));
                draw_text_transformed(_fl_x + 30, _eh_y + 16, "BAY 1 EMPTY -- ZERO MOBILE SUITS ONLINE", 0.90, 0.90, 0);
                draw_set_color(make_color_rgb(200, 225, 245));
                draw_text_ext_transformed(_fl_x + 30, _eh_y + 44, "HEPHAESTUS FORGE OS: No combat frames detected in Hangar Bay 1. Open [2. MECH BUILDER] to assemble humanity's very first Mobile Suit!", 22, 540, 0.78, 0.78, 0);
                var _go_mb_hov = point_in_rectangle(_mx, _my, _fl_x + 30, _eh_y + 96, _fl_x + _fl_lw - 30, _eh_y + 136);
                if (_go_mb_hov && _click) { factory_subtab = 1; scr_audio_play_ui("tab"); }
                scr_draw_snes_button(_fl_x + 30, _eh_y + 96, _fl_lw - 60, 40, ">> OPEN [2. MECH BUILDER] TO FORGE FIRST BIPED <<", _go_mb_hov, false, make_color_rgb(70, 235, 145));
            }

            if (array_length(_vis_indices) == 0) {
                draw_set_color(make_color_rgb(160, 190, 220));
                draw_text(_fl_x + 20, _fl_y + 92, "No mechs match this filter. Click [2. MECH BUILDER] to forge a new mech!");
            } else {
                hangar_fleet_selected_idx = clamp(hangar_fleet_selected_idx, 0, max(0, _dm_cnt - 1));
                for (var vi = 0; vi < min(7, array_length(_vis_indices)); vi++) {
                    var _real_i = _vis_indices[vi];
                    var _dm = _dmechs[_real_i];
                    var _cy = _fl_y + 74 + vi * 68;
                    var _ch = 62;
                    var _is_sel = (hangar_fleet_selected_idx == _real_i);
                    var _sq_slot = _gm.get_sortie_slot(_real_i);
                    var _hp_p = variable_struct_exists(_dm, "current_condition_pct") ? _dm.current_condition_pct : 1.0;
                    var _card_hov = (_mx >= _fl_x + 16 && _mx <= _fl_x + _fl_lw - 16 && _my >= _cy && _my <= _cy + _ch);
                    if (_card_hov && _click && _mx < _fl_x + _fl_lw - 336) {
                        hangar_fleet_selected_idx = _real_i;
                        scr_audio_play_ui("click");
                    }

                    draw_set_color(_is_sel ? make_color_rgb(24, 48, 72) : (_card_hov ? make_color_rgb(18, 30, 46) : make_color_rgb(12, 18, 28)));
                    draw_rectangle(_fl_x + 16, _cy, _fl_x + _fl_lw - 16, _cy + _ch, false);
                    draw_set_color(_is_sel ? make_color_rgb(0, 230, 255) : (_sq_slot != -1 ? make_color_rgb(80, 210, 130) : make_color_rgb(40, 68, 100)));
                    draw_rectangle(_fl_x + 16, _cy, _fl_x + _fl_lw - 16, _cy + _ch, true);

                    var _m_name = variable_struct_get(_dm, "name") ?? "Mobile Suit";
                    var _m_grade = variable_struct_get(_dm, "quality_grade") ?? "B";
                    var _m_arm = variable_struct_get(_dm, "armor_rating") ?? 500;
                    var _m_cr = variable_struct_get(_dm, "combat_rating") ?? 250;
                    var _ap_lbl = variable_struct_get(_dm, "assigned_pilot") ?? "Unassigned";
                    draw_set_color(make_color_rgb(255, 220, 90));
                    var _mn_txt = _m_name + "  [" + string(_m_grade) + "]  RATING:" + string(_m_cr);
                    var _mn_sc = min(0.84, max(24, _fl_lw - 368) / max(1, string_width(_mn_txt)));
                    draw_text_transformed(_fl_x + 26, _cy + 6, _mn_txt, _mn_sc, _mn_sc, 0);
                    draw_set_color(_hp_p < 0.99 ? make_color_rgb(255, 140, 70) : make_color_rgb(100, 240, 160));
                    var _mh_txt = "HULL:" + string(floor(_hp_p * 100)) + "% | PILOT: " + _ap_lbl;
                    var _mh_sc = min(0.75, max(24, _fl_lw - 368) / max(1, string_width(_mh_txt)));
                    draw_text_transformed(_fl_x + 26, _cy + 25, _mh_txt, _mh_sc, _mh_sc, 0);

                    // Hull Bar
                    scr_draw_snes_gauge(_fl_x + 26, _cy + 44, 210, 10, floor(_hp_p * 100), 100, _hp_p < 0.5 ? c_red : (_hp_p < 0.99 ? c_orange : c_lime));

                    // 1-Click Pilot Picker Button (Cycles healthy hired pilots onto this mech)
                    var _pp_bx = _fl_x + _fl_lw - 328;
                    var _pp_hov = (_mx >= _pp_bx && _mx <= _pp_bx + 102 && _my >= _cy + 14 && _my <= _cy + 46);
                    if (_pp_hov && _click && variable_struct_exists(_gm.facilities, "roster_pilots")) {
                        var _healthy = [];
                        for (var hp_i = 0; hp_i < array_length(_gm.facilities.roster_pilots); hp_i++) {
                            var _hpl = _gm.facilities.roster_pilots[hp_i];
                            if (!is_struct(_hpl)) continue;
                            scr_pilot_ensure_stats(_hpl);
                            if (_hpl.is_alive && _hpl.status == "ACTIVE") array_push(_healthy, _hpl);
                        }
                        if (array_length(_healthy) > 0) {
                            var _cur_pi = -1;
                            for (var hq = 0; hq < array_length(_healthy); hq++) {
                                if (_healthy[hq].name == _ap_lbl) { _cur_pi = hq; break; }
                            }
                            var _next_p = _healthy[(_cur_pi + 1) mod array_length(_healthy)];
                            // Unseat pilot from any other mech first
                            for (var om = 0; om < _dm_cnt; om++) {
                                if ((variable_struct_get(_dmechs[om], "assigned_pilot") ?? "") == _next_p.name) {
                                    _dmechs[om].assigned_pilot = "Unassigned";
                                    _dmechs[om].assigned_pilot_id = "";
                                }
                            }
                            _dm.assigned_pilot = _next_p.name;
                            _dm.assigned_pilot_id = variable_struct_get(_next_p, "character_id") ?? (variable_struct_get(_next_p, "id") ?? "");
                            show_toast("ASSIGNED: " + _next_p.name + " [" + _next_p.rank + "] -> " + _m_name, c_aqua);
                            scr_audio_play_ui("confirm");
                        } else {
                            show_toast("NO HEALTHY PILOTS AVAILABLE!", c_red);
                            scr_audio_play_ui("cancel");
                        }
                    }
                    scr_draw_snes_button(_pp_bx, _cy + 14, 102, 32, _ap_lbl == "Unassigned" ? "+ PILOT" : "SWAP PILOT", _pp_hov, _ap_lbl != "Unassigned", _ap_lbl != "Unassigned" ? make_color_rgb(100, 215, 255) : make_color_rgb(180, 190, 210));

                    // Squad Toggle Button
                    var _sq_bx = _fl_x + _fl_lw - 220;
                    var _sq_hov = (_mx >= _sq_bx && _mx <= _sq_bx + 104 && _my >= _cy + 14 && _my <= _cy + 46);
                    if (_sq_hov && _click) {
                        _gm.toggle_sortie_mech(_real_i);
                        scr_audio_play_ui("select");
                    }
                    scr_draw_snes_button(_sq_bx, _cy + 14, 104, 32, _sq_slot != -1 ? ("IN SQUAD #" + string(_sq_slot + 1)) : "+ ADD SQUAD", _sq_hov, _sq_slot != -1, _sq_slot != -1 ? make_color_rgb(70, 230, 140) : make_color_rgb(100, 190, 245));

                    // Individual Repair Button
                    var _rp_bx = _fl_x + _fl_lw - 110;
                    var _rp_hov = (_hp_p < 0.99 && _mx >= _rp_bx && _mx <= _rp_bx + 86 && _my >= _cy + 14 && _my <= _cy + 46);
                    if (_rp_hov && _click) {
                        if (_gm.repair_mech(_real_i)) { show_toast("REPAIRED " + _m_name + "!", c_lime); scr_audio_play_ui("confirm"); }
                        else { show_toast("NEED MORE CREDITS OR TUNGSTEN!", c_red); scr_audio_play_ui("cancel"); }
                    }
                    scr_draw_snes_button(_rp_bx, _cy + 14, 86, 32, _hp_p < 0.99 ? "REPAIR" : "100% OK", _rp_hov, false, _hp_p < 0.99 ? make_color_rgb(255, 185, 65) : make_color_rgb(65, 110, 90));
                }
            }

            // Right Panel: Live Selected Mech Preview + 4-Slot Active Sortie Strip + Quick Actions
            if (_dm_cnt > 0) {
                var _sel_m = _dmechs[clamp(hangar_fleet_selected_idx, 0, _dm_cnt - 1)];
                var _s_spr = (variable_struct_exists(_sel_m, "sprite_asset") && !is_undefined(_sel_m.sprite_asset) && _sel_m.sprite_asset != -1) ? _sel_m.sprite_asset : ((string_pos("Ironclad", string(_sel_m.name)) > 0) ? spr_ms_ironclad_idle : spr_ms_pmc_aegis_visor);
                var _s_aid = variable_struct_exists(_sel_m, "alloy_id") ? _sel_m.alloy_id : "alloy_vanguard_comp";
                var _s_alloy_col = variable_struct_exists(_gm.alloy_catalog, _s_aid) ? variable_struct_get(_gm.alloy_catalog, _s_aid).color : c_white;
                var _s_pcol = variable_struct_get(_sel_m, "custom_paint_color") ?? -1;
                var _s_col = (_s_pcol != -1) ? _s_pcol : _s_alloy_col;

                draw_set_color(make_color_rgb(10, 16, 24));
                draw_rectangle(_fl_rx + 16, _fl_y + 38, _fl_rx + _fl_rw - 16, _fl_y + 236, false);
                draw_set_color(make_color_rgb(45, 85, 130));
                draw_rectangle(_fl_rx + 16, _fl_y + 38, _fl_rx + _fl_rw - 16, _fl_y + 236, true);
                scr_draw_animated_mobile_suit({ sprite_asset: _s_spr, name: _sel_m.name }, _fl_rx + floor(_fl_rw * 0.5), _fl_y + 188, 0.85, 1, "idle", -1, _s_col, "front");
                draw_set_color(make_color_rgb(255, 220, 90));
                var _rn_editing = (mech_name_edit_active && mech_name_edit_target == "fleet");
                var _sel_title = string_upper(_sel_m.name) + (_rn_editing ? "_" : "");
                var _st_sc0 = min(0.88, (_fl_rw - 140) / max(1, string_width(_sel_title)));
                draw_text_transformed(_fl_rx + 26, _fl_y + 44, _sel_title, _st_sc0, _st_sc0, 0);
                draw_set_color(make_color_rgb(140, 210, 245));
                draw_text_transformed(_fl_rx + 26, _fl_y + 62, "Class: " + string(_sel_m[$ "class"] ?? "Mobile Suit") + " | Grade: " + string(_sel_m[$ "quality_grade"] ?? "B"), 0.75, 0.75, 0);
                var _sel_legacy = variable_struct_get(_sel_m, "legacy_pilot_name") ?? "";
                if (_sel_legacy != "") {
                    draw_set_color(make_color_rgb(255, 215, 75));
                    draw_text_transformed(_fl_rx + 26, _fl_y + 78, "* LEGACY CHASSIS: " + string_upper(_sel_legacy) + " (+10 WILL)", 0.72, 0.72, 0);
                }
                // Pass C: Salvaged Enemy Ace Weapon/Part Installation
                var _sel_ace_mod = variable_struct_get(_sel_m, "salvaged_ace_mod") ?? "";
                if (_sel_ace_mod != "") {
                    draw_set_color(make_color_rgb(100, 245, 195));
                    draw_text_transformed(_fl_rx + 26, _fl_y + 94, "* ACE SALVAGE: " + _sel_ace_mod, 0.70, 0.70, 0);
                } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "salvaged_ace_parts")) {
                    var _free_part_idx = -1;
                    for (var spi = 0; spi < array_length(obj_GameManager.salvaged_ace_parts); spi++) {
                        if (obj_GameManager.salvaged_ace_parts[spi].equipped_mech_id == "") { _free_part_idx = spi; break; }
                    }
                    if (_free_part_idx != -1) {
                        var _eqp_x = _fl_rx + 26; var _eqp_y = _fl_y + 92;
                        var _eqp_hov = (_mx >= _eqp_x && _mx <= _eqp_x + 210 && _my >= _eqp_y && _my <= _eqp_y + 20);
                        if (_eqp_hov && _click) {
                            var _sel_mid_eq = array_get_index(obj_GameManager.inventory.deployable_mechs, _sel_m);
                            if (_sel_mid_eq != -1 && obj_GameManager.equip_salvaged_ace_part(_free_part_idx, _sel_mid_eq)) {
                                scr_audio_play_ui("confirm");
                                show_toast("INSTALLED ACE SALVAGE: " + obj_GameManager.salvaged_ace_parts[_free_part_idx].name, c_lime);
                            }
                        }
                        scr_draw_snes_button(_eqp_x, _eqp_y, 210, 20, "[+EQUIP ACE SALVAGE PART]", _eqp_hov, false, make_color_rgb(100, 245, 195));
                    }
                }
                // Pass H: Archeotech Core Installation + Black-Market Auction quick hook
                var _sel_arch_core = variable_struct_get(_sel_m, "archeotech_core_installed") ?? "";
                if (_sel_arch_core != "") {
                    draw_set_color(make_color_rgb(185, 130, 255));
                    draw_text_transformed(_fl_rx + 26, _fl_y + 110, "* CORE: " + _sel_arch_core, 0.68, 0.68, 0);
                } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "archeotech_cores_inventory") && is_array(obj_GameManager.archeotech_cores_inventory)) {
                    var _free_core_idx = -1;
                    for (var _aci = 0; _aci < array_length(obj_GameManager.archeotech_cores_inventory); _aci++) {
                        if (obj_GameManager.archeotech_cores_inventory[_aci].installed_mech_id == "") { _free_core_idx = _aci; break; }
                    }
                    if (_free_core_idx != -1) {
                        var _ac_x = _fl_rx + 26; var _ac_y = _fl_y + 114;
                        var _ac_hov = (_mx >= _ac_x && _mx <= _ac_x + 225 && _my >= _ac_y && _my <= _ac_y + 20);
                        if (_ac_hov && _click) {
                            var _sel_mid_ac = array_get_index(obj_GameManager.inventory.deployable_mechs, _sel_m);
                            if (_sel_mid_ac != -1 && obj_GameManager.install_archeotech_core(_free_core_idx, _sel_mid_ac)) {
                                scr_audio_play_ui("confirm");
                                show_toast("ARCHEOTECH CORE INSTALLED (+15 PWR / +12 HEAT / +150 ARM)!", c_fuchsia);
                            } else {
                                scr_audio_play_ui("cancel");
                                show_toast("NEED 4 ALLOY INGOTS TO INSTALL ARCHEOTECH CORE!", c_red);
                            }
                        }
                        scr_draw_snes_button(_ac_x, _ac_y, 225, 20, "[INSTALL ARCHEOTECH CORE]", _ac_hov, false, make_color_rgb(205, 130, 255));
                    }
                }
                if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "black_market_auction") && is_struct(obj_GameManager.black_market_auction)) {
                    var _hau_x = _fl_rx + _fl_rw - 166; var _hau_y = _fl_y + 70;
                    var _hau_hov = (_mx >= _hau_x && _mx <= _hau_x + 142 && _my >= _hau_y && _my <= _hau_y + 22);
                    if (_hau_hov && _click) { auction_drawer_open = true; scr_audio_play_ui("click"); }
                    scr_draw_snes_button(_hau_x, _hau_y, 142, 22, "[SHADOW AUCTION]", _hau_hov, false, make_color_rgb(205, 130, 255));
                }

                // Rename Button (top-right of preview card)
                var _rnb_x = _fl_rx + _fl_rw - 104;
                var _rnb_y = _fl_y + 44;
                var _rnb_hov = (_mx >= _rnb_x && _mx <= _rnb_x + 80 && _my >= _rnb_y && _my <= _rnb_y + 22);
                if (_rnb_hov && _click) {
                    mech_name_edit_target = "fleet";
                    mech_name_edit_active = !mech_name_edit_active;
                    keyboard_string = "";
                    scr_audio_play_ui("click");
                }
                scr_draw_snes_button(_rnb_x, _rnb_y, 80, 22, _rn_editing ? "DONE" : "RENAME", _rnb_hov, _rn_editing, _rn_editing ? c_lime : make_color_rgb(130, 200, 255));

                // Post-Build Refit Bar (3 crisp buttons: Primary Weapon | Melee Weapon | Custom Paint)
                var _rf_y = _fl_y + 206;
                var _rf_w = floor((_fl_rw - 56) / 3);
                var _rf_prim_ids = ["wp_starter_mg_90", "wp_kinetic_rifle", "wp_heavy_autocannon", "wp_beam_carbine"];
                var _rf_prim_lbl = ["90mm MG", "120mm Rifle", "Autocannon", "Beam Carbine"];
                var _rf_mel_ids  = ["wp_heat_hawk", "wp_cyber_mace", "wp_thermal_gladius", "wp_beam_saber"];
                var _rf_mel_lbl  = ["Heat Axe", "Cyber Mace", "Gladius", "Beam Saber"];
                if (!variable_struct_exists(_sel_m, "weapons") || !is_array(_sel_m.weapons) || array_length(_sel_m.weapons) < 2) {
                    _sel_m.weapons = ["wp_starter_mg_90", "wp_heat_hawk"];
                }
                var _cur_pi = max(0, array_get_index(_rf_prim_ids, _sel_m.weapons[0]));
                var _cur_mi = max(0, array_get_index(_rf_mel_ids, _sel_m.weapons[1]));
                var _cur_pid = variable_struct_get(_sel_m, "paint_id") ?? "paint_alloy";
                var _cur_pidx = 0;
                for (var pt_i = 0; pt_i < array_length(mech_paint_schemes); pt_i++) {
                    if (mech_paint_schemes[pt_i].id == _cur_pid) { _cur_pidx = pt_i; break; }
                }

                // Refit 1: Primary Weapon (shows exact upgrade cost on button!)
                var _rf1_x = _fl_rx + 22;
                var _rf1_nxt = (_cur_pi + 1) mod 4;
                var _rf1_cost = (_rf1_nxt > _cur_pi) ? 5000 : 0;
                var _rf1_can = (_rf1_cost == 0 || _gm.funds >= _rf1_cost);
                var _rf1_hov = (_mx >= _rf1_x && _mx <= _rf1_x + _rf_w && _my >= _rf_y && _my <= _rf_y + 24);
                if (_rf1_hov && _click) {
                    if (_rf1_cost == 0 || _gm.spend_funds(_rf1_cost)) {
                        _sel_m.weapons[0] = _rf_prim_ids[_rf1_nxt];
                        show_toast("REFIT PRIMARY: " + _rf_prim_lbl[_rf1_nxt] + (_rf1_cost > 0 ? " (-5,000 Cr)" : " (Reset Free)"), c_aqua);
                        scr_audio_play_sfx(snd_hydraulic_press, 0.75, 0.08);
                        for (var _ws = 0; _ws < 8; _ws++) array_push(spark_particles, { x: _fl_rx + floor(_fl_rw * 0.5) + irandom_range(-28, 28), y: _fl_y + 140 + irandom_range(-24, 24), vx: random_range(-3.2, 3.2), vy: random_range(-3.5, 0.5), life: 1.0 });
                    } else {
                        show_toast("NEED 5,000 Cr TO UPGRADE WEAPON!", c_red);
                        scr_audio_play_ui("cancel");
                    }
                }
                var _rf1_lbl = "WPN: " + _rf_prim_lbl[_cur_pi] + (_rf1_cost > 0 ? " (+5k)" : " (MAX)");
                scr_draw_snes_button(_rf1_x, _rf_y, _rf_w, 24, _rf1_lbl, _rf1_hov, false, _rf1_can ? make_color_rgb(255, 195, 70) : make_color_rgb(160, 75, 75));

                // Refit 2: Melee Weapon (shows exact upgrade cost on button!)
                var _rf2_x = _rf1_x + _rf_w + 6;
                var _rf2_nxt = (_cur_mi + 1) mod 4;
                var _rf2_cost = (_rf2_nxt > _cur_mi) ? 4000 : 0;
                var _rf2_can = (_rf2_cost == 0 || _gm.funds >= _rf2_cost);
                var _rf2_hov = (_mx >= _rf2_x && _mx <= _rf2_x + _rf_w && _my >= _rf_y && _my <= _rf_y + 24);
                if (_rf2_hov && _click) {
                    if (_rf2_cost == 0 || _gm.spend_funds(_rf2_cost)) {
                        _sel_m.weapons[1] = _rf_mel_ids[_rf2_nxt];
                        show_toast("REFIT MELEE: " + _rf_mel_lbl[_rf2_nxt] + (_rf2_cost > 0 ? " (-4,000 Cr)" : " (Reset Free)"), c_aqua);
                        scr_audio_play_sfx(snd_impact_armor, 0.72, 0.08);
                        for (var _ws2 = 0; _ws2 < 8; _ws2++) array_push(spark_particles, { x: _fl_rx + floor(_fl_rw * 0.5) + irandom_range(-28, 28), y: _fl_y + 140 + irandom_range(-24, 24), vx: random_range(-3.2, 3.2), vy: random_range(-3.5, 0.5), life: 1.0 });
                    } else {
                        show_toast("NEED 4,000 Cr TO UPGRADE MELEE!", c_red);
                        scr_audio_play_ui("cancel");
                    }
                }
                var _rf2_lbl = "MEL: " + _rf_mel_lbl[_cur_mi] + (_rf2_cost > 0 ? " (+4k)" : " (MAX)");
                scr_draw_snes_button(_rf2_x, _rf_y, _rf_w, 24, _rf2_lbl, _rf2_hov, false, _rf2_can ? make_color_rgb(130, 220, 255) : make_color_rgb(160, 75, 75));

                // Refit 3: Custom Paint Scheme (Free instant repaint!)
                var _rf3_x = _rf2_x + _rf_w + 6;
                var _rf3_hov = (_mx >= _rf3_x && _mx <= _rf3_x + _rf_w && _my >= _rf_y && _my <= _rf_y + 24);
                if (_rf3_hov && _click) {
                    var _nxt_p = (_cur_pidx + 1) mod array_length(mech_paint_schemes);
                    _sel_m.paint_id = mech_paint_schemes[_nxt_p].id;
                    _sel_m.custom_paint_color = mech_paint_schemes[_nxt_p].color;
                    show_toast("PAINT APPLIED: " + mech_paint_schemes[_nxt_p].name, c_lime);
                    scr_audio_play_sfx(snd_hydraulic_press, 0.55, 0.12);
                }
                scr_draw_snes_button(_rf3_x, _rf_y, _rf_w, 24, "PAINT: " + mech_paint_schemes[_cur_pidx].name, _rf3_hov, (_cur_pidx > 0), (_cur_pidx > 0) ? mech_paint_schemes[_cur_pidx].color : make_color_rgb(160, 190, 220));

                // 1-Click Submit Selected Fleet Mech to Live Military Adoption Trial (with Combat Pedigree!)
                var _tr_row_y = _rf_y + 28;
                var _tr_bw = floor((_fl_rw - 196) / 3);
                draw_set_color(make_color_rgb(255, 215, 85));
                draw_text_transformed(_fl_rx + 22, _tr_row_y + 3, "SUBMIT TO TRIAL:", 0.70, 0.70, 0);
                var _fl_t_btns = [
                    { fid: "faction_a", lbl: "TERRAN",   col: make_color_rgb(115, 190, 255) },
                    { fid: "faction_b", lbl: "COLONY",   col: make_color_rgb(105, 240, 190) },
                    { fid: "faction_d", lbl: "ZAIBATSU", col: make_color_rgb(205, 160, 255) }
                ];
                for (var _ftb = 0; _ftb < 3; _ftb++) {
                    var _ftbx = _fl_rx + 162 + _ftb * (_tr_bw + 6);
                    var _ftb_hov = point_in_rectangle(_mx, _my, _ftbx, _tr_row_y, _ftbx + _tr_bw, _tr_row_y + 20);
                    if (_ftb_hov && _click) {
                        var _m_kills = variable_struct_get(_sel_m, "kills") ?? 0;
                        var _m_sorties = variable_struct_get(_sel_m, "sorties_survived") ?? 0;
                        var _m_ped = clamp(_m_kills * 2 + _m_sorties, 0, 10);
                        var _m_sm = {
                            mech_name: string(variable_struct_get(_sel_m, "name") ?? "Prototype MS"),
                            grade: string(variable_struct_get(_sel_m, "quality_grade") ?? (variable_struct_get(_sel_m, "locked_grade") ?? "B")),
                            mech_spr: variable_struct_get(_sel_m, "sprite_asset") ?? spr_ms_pmc_aegis_visor,
                            mech_col: variable_struct_get(_sel_m, "custom_paint_color") ?? c_white,
                            alloy_name: string(variable_struct_get(_sel_m, "alloy_name") ?? "Foundry Composite"),
                            final_hull: variable_struct_get(_sel_m, "max_hp") ?? (variable_struct_get(_sel_m, "armor_rating") ?? 750),
                            final_spd: variable_struct_get(_sel_m, "speed_rating") ?? 60,
                            final_dmg: variable_struct_get(_sel_m, "weapon_damage") ?? 120,
                            final_ap: variable_struct_get(_sel_m, "max_ap") ?? 8,
                            final_acc: 88,
                            pedigree_bonus: _m_ped
                        };
                        start_military_trial_showcase(_fl_t_btns[_ftb].fid, _m_sm);
                    }
                    scr_draw_snes_button(_ftbx, _tr_row_y, _tr_bw, 20, _fl_t_btns[_ftb].lbl, _ftb_hov, false, _fl_t_btns[_ftb].col);
                }

                // 4-Slot Active Sortie Squadron Strip + [AUTO-ASSIGN BEST PILOTS] + Pass K 4-Way Formation Selector
                var _sq_hdr_y = _tr_row_y + 28;
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text_transformed(_fl_rx + 16, _sq_hdr_y + 3, "ACTIVE SORTIE SQUAD:", 0.80, 0.80, 0);
                var _aa_w = 196;
                var _aa_x = _fl_rx + _fl_rw - _aa_w - 16;
                var _aa_y = _sq_hdr_y;
                var _aa_hov = (_mx >= _aa_x && _mx <= _aa_x + _aa_w && _my >= _aa_y && _my <= _aa_y + 21);
                if (_aa_hov && _click) {
                    var _cnt_aa = scr_pilot_auto_assign_squad();
                    show_toast("AUTO-ASSIGNED TOP " + string(_cnt_aa) + " PILOTS TO SORTIE SQUAD!", c_lime);
                    scr_audio_play_ui("confirm");
                }
                scr_draw_snes_button(_aa_x, _aa_y, _aa_w, 21, "AUTO-ASSIGN BEST PILOTS", _aa_hov, false, make_color_rgb(80, 235, 150));

                // Pass K: 4-Way Tactical Formation Selector
                var _fm_defs = [
                    { id: "NONE",            lbl: "NONE",      col: make_color_rgb(140, 165, 195), tip: "Standard free-maneuver deployment." },
                    { id: "SPEARHEAD_WEDGE", lbl: "SPEARHEAD", col: make_color_rgb(255, 130, 85),  tip: "Lead +12% DMG/+15% Crit (-10% Eva, +4 Heat); Wings +1 AP T1." },
                    { id: "AEGIS_PHALANX",   lbl: "PHALANX",   col: make_color_rgb(90, 210, 255),  tip: "Adj +12% Arm / -15% Splash (-1 Move, req >=10 PWR)." },
                    { id: "SKIRMISH_ECW",    lbl: "SKIRMISH",  col: make_color_rgb(145, 240, 175), tip: "+10% Eva & +1 Sensor Lock Range (-8% Kinetic DMG)." }
                ];
                var _cur_form = variable_instance_exists(_gm, "active_squad_formation") ? _gm.active_squad_formation : "NONE";
                var _fm_y = _tr_row_y + 52;
                var _fm_bw = floor((_fl_rw - 50) / 4);
                for (var _fmi = 0; _fmi < 4; _fmi++) {
                    var _fmd = _fm_defs[_fmi];
                    var _fmbx = _fl_rx + 16 + _fmi * (_fm_bw + 6);
                    var _fm_act = (_cur_form == _fmd.id);
                    var _fm_bhov = (_mx >= _fmbx && _mx <= _fmbx + _fm_bw && _my >= _fm_y && _my <= _fm_y + 20);
                    if (_fm_bhov && _click) {
                        _gm.active_squad_formation = _fmd.id;
                        scr_audio_play_ui("select");
                        show_toast("FORMATION: " + _fmd.id + " -- " + _fmd.tip, _fmd.col);
                    }
                    scr_draw_snes_button(_fmbx, _fm_y, _fm_bw, 20, _fmd.lbl, _fm_bhov, _fm_act, _fmd.col);
                }

                for (var ss = 0; ss < 4; ss++) {
                    var _ssy = _tr_row_y + 76 + ss * 41;
                    var _has_s = (ss < array_length(_gm.selected_sortie_indices) && _gm.selected_sortie_indices[ss] < _dm_cnt);
                    var _smech = _has_s ? _dmechs[_gm.selected_sortie_indices[ss]] : undefined;
                    var _sname = _has_s ? _smech.name : "[EMPTY -- CLICK + ADD SQUAD]";
                    var _spilot = _has_s ? (variable_struct_get(_smech, "assigned_pilot") ?? "Unassigned") : "";
                    var _srole = squad_slot_roles[ss];
                    draw_set_color(make_color_rgb(14, 22, 34));
                    draw_rectangle(_fl_rx + 16, _ssy, _fl_rx + _fl_rw - 16, _ssy + 36, false);
                    draw_set_color(_has_s ? make_color_rgb(70, 210, 140) : make_color_rgb(45, 65, 90));
                    draw_rectangle(_fl_rx + 16, _ssy, _fl_rx + _fl_rw - 16, _ssy + 36, true);
                    draw_set_color(c_white);
                    var _sl_txt = "SLOT " + string(ss + 1) + ": " + _sname;
                    var _sl_sc = min(0.76, (_fl_rw - 160) / max(1, string_width(_sl_txt)));
                    draw_text_transformed(_fl_rx + 26, _ssy + 3, _sl_txt, _sl_sc, _sl_sc, 0);
                    if (_has_s) {
                        draw_set_color(_spilot == "Unassigned" ? make_color_rgb(255, 160, 80) : make_color_rgb(120, 225, 255));
                        var _sp_txt = "Pilot: " + _spilot;
                        var _sp_sc = min(0.70, (_fl_rw - 160) / max(1, string_width(_sp_txt)));
                        draw_text_transformed(_fl_rx + 26, _ssy + 19, _sp_txt, _sp_sc, _sp_sc, 0);
                    }

                    var _rb_x = _fl_rx + _fl_rw - 126;
                    var _rb_hov = (_mx >= _rb_x && _mx <= _rb_x + 102 && _my >= _ssy + 5 && _my <= _ssy + 31);
                    if (_rb_hov && _click) {
                        var _roles = ["VANGUARD", "ASSAULT", "SUPPORT"];
                        var _ri = (array_get_index(_roles, _srole) + 1) mod 3;
                        squad_slot_roles[ss] = _roles[_ri];
                        scr_audio_play_ui("click");
                    }
                    scr_draw_snes_button(_rb_x, _ssy + 5, 102, 26, _srole, _rb_hov, false, make_color_rgb(120, 200, 255));
                }
            }

            // Bottom Quick Navigation CTAs
            var _qb_y = _fl_y + 482;
            var _qb_hov = (_mx >= _fl_rx + 16 && _mx <= _fl_rx + _fl_rw - 16 && _my >= _qb_y && _my <= _qb_y + 36);
            if (_qb_hov && _click) { factory_subtab = 1; scr_audio_play_ui("tab"); }
            scr_draw_snes_button(_fl_rx + 16, _qb_y, _fl_rw - 32, 36, "+ OPEN UNIFIED MECH BUILDER >>", _qb_hov, false, make_color_rgb(70, 235, 130));

            var _wm_y = _fl_y + 524;
            var _wm_hov = (_mx >= _fl_rx + 16 && _mx <= _fl_rx + _fl_rw - 16 && _my >= _wm_y && _my <= _wm_y + 36);
            if (_wm_hov && _click) { active_tab = 3; scr_audio_play_ui("tab"); }
            scr_draw_snes_button(_fl_rx + 16, _wm_y, _fl_rw - 32, 36, ">> DEPLOY SQUAD ON WAR MAP <<", _wm_hov, false, make_color_rgb(255, 195, 70));
        }
    }

    // =========================================================================
    // SUBTAB 1: QUICK MECH BUILDER, FACILITY OPS & PERSONNEL ROSTER (UI Redesign Pass 3)
    // =========================================================================
    // =========================================================================
    // SUBTAB 1: UNIFIED MECH BUILDER & CERTIFIED BLUEPRINTS (Hangar 3.0)
    // =========================================================================
    else if (factory_subtab == 1) {
        var _ub_x = _pan_x + 20;
        var _ub_y = _pan_y + 44;
        var _ub_h = 576;

        if (instance_exists(obj_GameManager)) {
            _gm = obj_GameManager;
            var _pts = _gm.inventory.parts;

            assembly_head_idx  = clamp(assembly_head_idx,  0, max(0, array_length(_pts.heads) - 1));
            assembly_torso_idx = clamp(assembly_torso_idx, 0, max(0, array_length(_pts.torsos) - 1));
            assembly_arms_idx  = clamp(assembly_arms_idx,  0, max(0, array_length(_pts.arms) - 1));
            assembly_legs_idx  = clamp(assembly_legs_idx,  0, max(0, array_length(_pts.legs) - 1));
            assembly_bp_idx    = clamp(assembly_bp_idx,    0, max(0, array_length(_pts.backpacks) - 1));
            assembly_wp_idx    = clamp(assembly_wp_idx,    0, max(0, array_length(_pts.weapons) - 1));

            var _hd = _pts.heads[assembly_head_idx];
            var _tr = _pts.torsos[assembly_torso_idx];
            var _am = _pts.arms[assembly_arms_idx];
            var _lg = _pts.legs[assembly_legs_idx];
            var _bp = _pts.backpacks[assembly_bp_idx];
            var _wp = _pts.weapons[assembly_wp_idx];

            // Alloy & Melee catalogs (All 13 Canonical Alloys + ALL Custom Procedural Codex Alloys forged in Crucible!)
            var _all_ids  = ["alloy_vanguard_comp", "alloy_hyperion_matrix", "alloy_aerosteel_flux", "alloy_adamantine_carbide", "alloy_chobham_reactive", "alloy_scrapper_slag", "alloy_carbon_nanoweave", "alloy_solar_crimson", "alloy_depleted_actinide", "alloy_tachyon_superalloy", "alloy_reactive_damascus", "alloy_lunar_aerogel", "alloy_sol_ferrite"];
            var _all_lbls = ["Vanguard Comp", "Hyperion Matrix", "AeroSteel Flux", "Adamantine", "Chobham React", "Scrapper Slag", "Carbon Weave", "Solar Crimson", "Depleted Act", "Tachyon Super", "Reactive Damasc", "Lunar Aerogel", "Sol Ferrite"];
            var _cdx_alloys = scr_alloy_codex_get_all();
            for (var _cai = 0; _cai < array_length(_cdx_alloys); _cai++) {
                var _ca = _cdx_alloys[_cai];
                if (is_struct(_ca) && variable_struct_exists(_ca, "code") && array_get_index(_all_ids, _ca.code) == -1) {
                    // Skip the 4 pre-seeded starter codex aliases so they don't duplicate the canonical entries above
                    if (_ca.code == "AL-W74-C6-MK1" || _ca.code == "AL-H1-W74-MK2" || _ca.code == "AL-TT22-H1-MK2" || _ca.code == "AL-W74-C6-OS76-MK3") continue;
                    array_push(_all_ids, _ca.code);
                    array_push(_all_lbls, string_length(_ca.name) > 18 ? string_copy(_ca.name, 1, 18) : _ca.name);
                }
            }
            if (variable_instance_exists(id, "pending_builder_alloy_id") && pending_builder_alloy_id != "") {
                var _pidx = array_get_index(_all_ids, pending_builder_alloy_id);
                if (_pidx >= 0) assembly_alloy_idx = _pidx;
                pending_builder_alloy_id = "";
            }
            var _mel_ids  = ["wp_heat_hawk", "wp_cyber_mace", "wp_thermal_gladius", "wp_beam_saber"];
            var _mel_lbls = ["Heat Axe", "Cyber Mace", "Thermal Gladius", "Beam Saber"];

            var _cur_aid = _all_ids[assembly_alloy_idx mod array_length(_all_ids)];
            var _cur_albl = _all_lbls[assembly_alloy_idx mod array_length(_all_lbls)];
            var _cur_mid = _mel_ids[assembly_melee_idx mod 4];
            var _cur_mlbl = _mel_lbls[assembly_melee_idx mod 4];
            var _have_al = _gm.get_alloy(_cur_aid);
            var _is_custom_al = ((assembly_alloy_idx mod array_length(_all_ids)) >= 13);
            var _alloy_ok = _gm.is_alloy_unlocked(_cur_aid) || (_have_al > 0);
            var _alloy_req = _is_custom_al ? 2 : 3;

            // Compute Live Engineering Calculus + Direct Pay-on-Build Cost
            var _total_armor = _hd.armor + _tr.armor + _am.armor + _lg.armor + _bp.armor + _wp.armor;
            var _power_draw  = _hd.power_draw + _am.power_draw + _lg.power_draw + _bp.power_draw + _wp.power_draw;
            var _net_power   = _tr.power_output - _power_draw;
            var _total_mass  = _hd.mass + _tr.mass + _am.mass + _lg.mass + _bp.mass + _wp.mass;
            var _walk_speed  = max(20, floor(_lg.base_speed * (1.0 - (_total_mass / 220.0))));
            var _boost_speed = _walk_speed + _bp.boost_bonus;
            var _combat_rating = floor((_total_armor / 5) + _wp.damage + (_boost_speed / 2) + (_net_power * 3));
            var _is_power_stable = (_net_power >= 0);

            var _total_cost_cr = (variable_struct_get(_hd, "cost_cr") ?? 6000)
                + (variable_struct_get(_tr, "cost_cr") ?? 14000)
                + (variable_struct_get(_am, "cost_cr") ?? 8000)
                + (variable_struct_get(_lg, "cost_cr") ?? 10000)
                + (variable_struct_get(_bp, "cost_cr") ?? 7000)
                + (variable_struct_get(_wp, "cost_cr") ?? 6000)
                + (assembly_melee_idx * 4000);

            var _wclass = (_total_mass < 55) ? "LIGHT SKIRMISHER" : ((_total_mass < 85) ? "MEDIUM MAINSTAY" : ((_total_mass < 110) ? "HEAVY ASSAULT" : "SUPERHEAVY SIEGE"));

            var _c1_w = 415;
            var _c2_w = 415;
            var _c3_w = _pan_w - _c1_w - _c2_w - 64;
            var _c1_x = _ub_x;
            var _c2_x = _c1_x + _c1_w + 12;

            // Pinned Active Faction Mech Rush Order Ribbon (Positioned cleanly below Hangar subtabs!)
            if (variable_instance_exists(_gm, "ensure_command_feed")) {
                _gm.ensure_command_feed();
                if (array_length(_gm.command_feed) >= 2 && is_struct(_gm.command_feed[1]) && !_gm.command_feed[1].completed) {
                    var _pin_o = _gm.command_feed[1];
                    var _pin_y = _ub_y;
                    _ub_y += 26;
                    _ub_h -= 26;
                    var _pin_w = _pan_w - 40;
                    draw_set_color(make_color_rgb(30, 24, 10));
                    draw_rectangle(_ub_x, _pin_y, _ub_x + _pin_w, _pin_y + 22, false);
                    draw_set_color(make_color_rgb(255, 205, 65));
                    draw_rectangle(_ub_x, _pin_y, _ub_x + _pin_w, _pin_y + 22, true);
                    var _pin_txt = "* ACTIVE RUSH ORDER (" + string(_pin_o.turns_left) + "T LEFT): " + _pin_o.faction_name + " wants [" + _pin_o.req_lbl + "] -> PAYOUT: +" + string(_pin_o.reward_cr div 1000) + "k Cr & +" + string(_pin_o.reward_rep) + " Rep!";
                    draw_set_color(make_color_rgb(255, 225, 110));
                    draw_text_transformed(_ub_x + 10, _pin_y + 4, _pin_txt, min(0.76, (_pin_w - 190) / max(1, string_width(_pin_txt))), 0.76, 0);
                    var _pm_idx = _gm.find_matching_order_mech(_pin_o);
                    if (_pm_idx >= 0) {
                        var _pdl_x = _ub_x + _pin_w - 170;
                        var _pdl_hov = (_mx >= _pdl_x && _mx <= _pdl_x + 164 && _my >= _pin_y + 2 && _my <= _pin_y + 20);
                        if (_pdl_hov && _click && _gm.deliver_command_mech_order(1)) {
                            show_toast("RUSH ORDER DELIVERED! +" + string(_pin_o.reward_cr) + " Cr!", c_lime);
                            scr_audio_play_ui("confirm");
                        }
                        scr_draw_snes_button(_pdl_x, _pin_y + 2, 164, 18, "DELIVER ORDER NOW!", _pdl_hov, false, make_color_rgb(90, 245, 145));
                    }
                }
            }
            var _c3_x = _c2_x + _c2_w + 12;

            // -----------------------------------------------------------------
            // COL 1: 1-CLICK QUICK LOADOUTS + 6 DIRECT-UNLOCK MODULAR PARTS
            // -----------------------------------------------------------------
            scr_draw_snes_panel(_c1_x, _ub_y, _c1_w, _ub_h, "1. PARTS, ALLOY & WEAPONS (PAY ON BUILD)", make_color_rgb(80, 210, 255), false, 0.04);

            // 3 Quick Loadout Preset Buttons
            var _ql_y = _ub_y + 34;
            var _ql_w = floor((_c1_w - 40) / 3);
            var _ql_lbls = ["BALANCED", "HEAVY", "INTERCEPTOR"];
            for (var q = 0; q < 3; q++) {
                var _qx = _c1_x + 14 + q * (_ql_w + 6);
                var _q_hov = (!weld_active && _mx >= _qx && _mx <= _qx + _ql_w && _my >= _ql_y && _my <= _ql_y + 24);
                if (_q_hov && _click) {
                    if (q == 0) {
                        assembly_head_idx = 0; assembly_torso_idx = min(2, array_length(_pts.torsos)-1); assembly_arms_idx = 0; assembly_legs_idx = 0; assembly_bp_idx = 0; assembly_wp_idx = min(1, array_length(_pts.weapons)-1); assembly_frame_idx = 0; assembly_custom_name = "Vanguard Mk-II";
                    } else if (q == 1) {
                        assembly_head_idx = 0; assembly_torso_idx = 0; assembly_arms_idx = min(2, array_length(_pts.arms)-1); assembly_legs_idx = min(2, array_length(_pts.legs)-1); assembly_bp_idx = 0; assembly_wp_idx = min(2, array_length(_pts.weapons)-1); assembly_frame_idx = 1; assembly_custom_name = "Colossus Siege";
                    } else {
                        assembly_head_idx = min(1, array_length(_pts.heads)-1); assembly_torso_idx = min(1, array_length(_pts.torsos)-1); assembly_arms_idx = min(1, array_length(_pts.arms)-1); assembly_legs_idx = min(1, array_length(_pts.legs)-1); assembly_bp_idx = min(1, array_length(_pts.backpacks)-1); assembly_wp_idx = min(3, array_length(_pts.weapons)-1); assembly_frame_idx = 2; assembly_custom_name = "Stratos Ace";
                    }
                    scr_audio_play_ui("select");
                    show_toast("PRESET LOADED: " + _ql_lbls[q] + " LOADOUT", c_aqua);
                }
                scr_draw_snes_button(_qx, _ql_y, _ql_w, 24, _ql_lbls[q], _q_hov, false, make_color_rgb(100, 215, 255));
            }

            // 6 Modular Hardpoint Rows
            var _slot_rows = [
                { lbl: "HEAD",     part: _hd, list: _pts.heads },
                { lbl: "CORE",     part: _tr, list: _pts.torsos },
                { lbl: "ARMS",     part: _am, list: _pts.arms },
                { lbl: "LEGS",     part: _lg, list: _pts.legs },
                { lbl: "BOOSTER",  part: _bp, list: _pts.backpacks },
                { lbl: "PRIMARY",  part: _wp, list: _pts.weapons }
            ];
            for (var si = 0; si < 6; si++) {
                var _sr = _slot_rows[si];
                var _ry = _ub_y + 68 + si * 70;
                draw_set_color(make_color_rgb(12, 18, 28));
                draw_rectangle(_c1_x + 14, _ry, _c1_x + _c1_w - 14, _ry + 64, false);
                draw_set_color(make_color_rgb(40, 72, 108));
                draw_rectangle(_c1_x + 14, _ry, _c1_x + _c1_w - 14, _ry + 64, true);

                var _p = _sr.part;
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text_transformed(_c1_x + 22, _ry + 5, _sr.lbl + ": " + _p.name, min(0.84, (_c1_w - 120) / max(1, string_width(_sr.lbl + ": " + _p.name))), min(0.84, (_c1_w - 120) / max(1, string_width(_sr.lbl + ": " + _p.name))), 0);

                var _pst = "HP:" + string(_p.armor) + " | " + string(_p.mass) + "t | " + (variable_struct_exists(_p, "power_output") ? ("+" + string(_p.power_output) + "MW") : ("-" + string(_p.power_draw) + "MW"));
                if (variable_struct_exists(_p, "damage")) _pst += " | " + string(_p.damage) + " DMG";
                draw_set_color(make_color_rgb(180, 205, 230));
                var _pst_sc = min(0.76, (_c1_w - 120) / max(1, string_width(_pst)));
                draw_text_transformed(_c1_x + 22, _ry + 24, _pst, _pst_sc, _pst_sc, 0);

                draw_set_color(make_color_rgb(245, 215, 95));
                var _pcv = variable_struct_get(_p, "cost_cr") ?? 8000;
                var _pcs = (_pcv >= 1000) ? (string(_pcv div 1000) + "," + string_replace_all(string_format(_pcv mod 1000, 3, 0), " ", "0")) : string(_pcv);
                var _bon_txt = _p.bonus + "  (" + _pcs + " Cr)";
                var _bon_sc = min(0.74, (_c1_w - 120) / max(1, string_width(_bon_txt)));
                draw_text_transformed(_c1_x + 22, _ry + 43, _bon_txt, _bon_sc, _bon_sc, 0);

                var _len = array_length(_sr.list);
                var _bx1 = _c1_x + _c1_w - 86;
                var _bx2 = _c1_x + _c1_w - 48;
                var _h1 = (!weld_active && _mx >= _bx1 && _mx <= _bx1 + 32 && _my >= _ry + 18 && _my <= _ry + 46);
                var _h2 = (!weld_active && _mx >= _bx2 && _mx <= _bx2 + 32 && _my >= _ry + 18 && _my <= _ry + 46);
                if (_h1 && _click && _len > 1) {
                    if (si == 0) assembly_head_idx = (assembly_head_idx - 1 + _len) % _len;
                    else if (si == 1) assembly_torso_idx = (assembly_torso_idx - 1 + _len) % _len;
                    else if (si == 2) assembly_arms_idx = (assembly_arms_idx - 1 + _len) % _len;
                    else if (si == 3) assembly_legs_idx = (assembly_legs_idx - 1 + _len) % _len;
                    else if (si == 4) assembly_bp_idx = (assembly_bp_idx - 1 + _len) % _len;
                    else if (si == 5) assembly_wp_idx = (assembly_wp_idx - 1 + _len) % _len;
                    scr_audio_play_ui("click");
                }
                if (_h2 && _click && _len > 1) {
                    if (si == 0) assembly_head_idx = (assembly_head_idx + 1) % _len;
                    else if (si == 1) assembly_torso_idx = (assembly_torso_idx + 1) % _len;
                    else if (si == 2) assembly_arms_idx = (assembly_arms_idx + 1) % _len;
                    else if (si == 3) assembly_legs_idx = (assembly_legs_idx + 1) % _len;
                    else if (si == 4) assembly_bp_idx = (assembly_bp_idx + 1) % _len;
                    else if (si == 5) assembly_wp_idx = (assembly_wp_idx + 1) % _len;
                    scr_audio_play_ui("click");
                }
                scr_draw_snes_button(_bx1, _ry + 18, 32, 28, "<", _h1, false, make_color_rgb(100, 220, 255));
                scr_draw_snes_button(_bx2, _ry + 18, 32, 28, ">", _h2, false, make_color_rgb(100, 220, 255));
            }

            // Bottom Row of Col 1: Alloy & Melee Selectors
            var _am_y = _ub_y + 494;
            var _am_w = floor((_c1_w - 36) / 2);
            var _al_hov = (!weld_active && _mx >= _c1_x + 14 && _mx <= _c1_x + 14 + _am_w && _my >= _am_y && _my <= _am_y + 32);
            if (_al_hov && _click) { assembly_alloy_idx = (assembly_alloy_idx + 1) mod array_length(_all_ids); scr_audio_play_ui("click"); }
            scr_draw_snes_button(_c1_x + 14, _am_y, _am_w, 32, _alloy_ok ? ("ALLOY: " + _cur_albl) : ("LOCKED: " + _cur_albl), _al_hov, false, _alloy_ok ? make_color_rgb(255, 195, 70) : make_color_rgb(150, 70, 70));

            var _ml_x = _c1_x + 22 + _am_w;
            var _ml_hov = (!weld_active && _mx >= _ml_x && _mx <= _ml_x + _am_w && _my >= _am_y && _my <= _am_y + 32);
            if (_ml_hov && _click) { assembly_melee_idx = (assembly_melee_idx + 1) mod 4; scr_audio_play_ui("click"); }
            scr_draw_snes_button(_ml_x, _am_y, _am_w, 32, "MELEE: " + _cur_mlbl, _ml_hov, false, make_color_rgb(130, 220, 255));

            draw_set_color(make_color_rgb(150, 190, 225));
            var _stk_l = "Stock: " + string(_have_al) + "x " + _cur_albl + " (Need " + string(_alloy_req) + "x) | Smelt in [3] R&D";
            var _stk_sc = min(0.74, (_c1_w - 32) / max(1, string_width(_stk_l)));
            draw_text_transformed(_c1_x + 16, _am_y + 40, _stk_l, _stk_sc, _stk_sc, 0);

            // -----------------------------------------------------------------
            // COL 2: LIVE VISUAL PREVIEW + CERTIFIED BLUEPRINTS (INSTANT BUILD)
            // -----------------------------------------------------------------
            scr_draw_snes_panel(_c2_x, _ub_y, _c2_w, _ub_h, "2. LIVE PREVIEW & CERTIFIED BLUEPRINTS", make_color_rgb(255, 210, 70), false, 0.04);

            var _af_item = assembly_frame_catalog[assembly_frame_idx mod array_length(assembly_frame_catalog)];
            var _ap_item = mech_paint_schemes[assembly_paint_idx mod array_length(mech_paint_schemes)];
            var _al_col_raw = variable_struct_exists(_gm.alloy_catalog, _cur_aid) ? variable_struct_get(_gm.alloy_catalog, _cur_aid).color : c_white;
            var _prev_col = (_ap_item.color != -1) ? _ap_item.color : _al_col_raw;

            var _vp_x = _c2_x + 14;
            var _vp_y = _ub_y + 34;
            var _vp_w = _c2_w - 28;
            var _vp_h = 250;
            draw_set_color(make_color_rgb(8, 12, 18));
            draw_rectangle(_vp_x, _vp_y, _vp_x + _vp_w, _vp_y + _vp_h, false);
            draw_set_color(make_color_rgb(40, 75, 115));
            draw_rectangle(_vp_x, _vp_y, _vp_x + _vp_w, _vp_y + _vp_h, true);

            // Subtle Blueprint Grid
            draw_set_color(make_color_rgb(16, 26, 40));
            for (var gx = _vp_x + 24; gx < _vp_x + _vp_w; gx += 32) draw_line(gx, _vp_y, gx, _vp_y + _vp_h);
            for (var gy = _vp_y + 24; gy < _vp_y + _vp_h; gy += 32) draw_line(_vp_x, gy, _vp_x + _vp_w, gy);

            draw_set_color(make_color_rgb(120, 200, 245));
            var _vp_hdr = _wclass + " | " + _af_item.name + " | " + _ap_item.name;
            var _vph_sc = min(0.74, (_vp_w - 20) / max(1, string_width(_vp_hdr)));
            draw_text_transformed(_vp_x + 10, _vp_y + 6, _vp_hdr, _vph_sc, _vph_sc, 0);
            scr_draw_animated_mobile_suit({ sprite_asset: _af_item.spr, name: assembly_custom_name }, _vp_x + floor(_vp_w * 0.5), _vp_y + 196, 1.05, 1, "idle", -1, _prev_col, "front");

            // Frame Silhouette & Paint Pickers
            var _fp_y = _vp_y + _vp_h - 32;
            var _fp_w = floor((_vp_w - 22) / 2);
            var _fp1_h = (!weld_active && _mx >= _vp_x + 8 && _mx <= _vp_x + 8 + _fp_w && _my >= _fp_y && _my <= _fp_y + 24);
            if (_fp1_h && _click) { assembly_frame_idx = (assembly_frame_idx + 1) mod array_length(assembly_frame_catalog); scr_audio_play_ui("click"); }
            scr_draw_snes_button(_vp_x + 8, _fp_y, _fp_w, 24, "FRAME: " + _af_item.name, _fp1_h, false, make_color_rgb(100, 220, 255));

            var _fp2_x = _vp_x + 14 + _fp_w;
            var _fp2_h = (!weld_active && _mx >= _fp2_x && _mx <= _fp2_x + _fp_w && _my >= _fp_y && _my <= _fp_y + 24);
            if (_fp2_h && _click) { assembly_paint_idx = (assembly_paint_idx + 1) mod array_length(mech_paint_schemes); scr_audio_play_ui("click"); }
            scr_draw_snes_button(_fp2_x, _fp_y, _fp_w, 24, "PAINT: " + _ap_item.name, _fp2_h, (assembly_paint_idx > 0), (assembly_paint_idx > 0) ? _ap_item.color : make_color_rgb(180, 200, 220));

            // Certified Blueprints List (Instant Mass Production + Pass H Outsource Subcontracting!)
            var _bp_y = _vp_y + _vp_h + 10;
            draw_set_color(make_color_rgb(255, 220, 90));
            draw_text_transformed(_vp_x, _bp_y, "CERTIFIED BLUEPRINTS (MASS-PROD / OUTSOURCE):", 0.78, 0.78, 0);

            var _cbps = variable_instance_exists(_gm, "certified_blueprints") ? _gm.certified_blueprints : [];
            if (array_length(_cbps) == 0) {
                draw_set_color(make_color_rgb(130, 170, 210));
                draw_text_ext_transformed(_vp_x + 4, _bp_y + 24, "No Certified Blueprints yet.\nClick [FORGE PROTOTYPE] on the right to calibrate your first design and lock its C/B/A/S Grade for instant mass production!", 18, floor(_vp_w / 0.78), 0.78, 0.78, 0);
            } else {
                for (var bi = 0; bi < min(3, array_length(_cbps)); bi++) {
                    var _cb = _cbps[bi];
                    var _by = _bp_y + 20 + bi * 54;
                    draw_set_color(make_color_rgb(14, 22, 34));
                    draw_rectangle(_vp_x, _by, _vp_x + _vp_w, _by + 48, false);
                    draw_set_color(_cb.is_masterwork ? make_color_rgb(255, 215, 70) : make_color_rgb(55, 95, 135));
                    draw_rectangle(_vp_x, _by, _vp_x + _vp_w, _by + 48, true);

                    draw_set_color(_cb.is_masterwork ? make_color_rgb(255, 225, 90) : c_white);
                    var _bt1 = _cb.name + "  [" + _cb.grade + "]";
                    var _bt1_sc = min(0.80, (_vp_w - 220) / max(1, string_width(_bt1)));
                    draw_text_transformed(_vp_x + 8, _by + 5, _bt1, _bt1_sc, _bt1_sc, 0);
                    draw_set_color(make_color_rgb(150, 215, 240));
                    var _bt2 = "RATING:" + string(_cb.combat_rating) + " | " + string(_cb.cost_cr) + " Cr + " + string(_cb.alloy_req) + " Al";
                    var _bt2_sc = min(0.72, (_vp_w - 220) / max(1, string_width(_bt2)));
                    draw_text_transformed(_vp_x + 8, _by + 25, _bt2, _bt2_sc, _bt2_sc, 0);

                    var _out_x = _vp_x + _vp_w - 208;
                    var _out_h = (!weld_active && _mx >= _out_x && _mx <= _out_x + 86 && _my >= _by + 9 && _my <= _by + 39);
                    if (_out_h && _click) {
                        subcontract_modal_bp_id = bi;
                        scr_audio_play_ui("click");
                    }
                    scr_draw_snes_button(_out_x, _by + 9, 86, 30, "OUTSOURCE", _out_h, false, make_color_rgb(255, 190, 75));

                    var _mp_x = _vp_x + _vp_w - 116;
                    var _mp_can = (_gm.funds >= _cb.cost_cr && _gm.get_alloy(_cb.alloy_id) >= _cb.alloy_req);
                    var _mp_h = (!weld_active && _mx >= _mp_x && _mx <= _mp_x + 108 && _my >= _by + 9 && _my <= _by + 39);
                    if (_mp_h && _click) {
                        if (_gm.mass_produce_certified_blueprint(bi)) scr_audio_play_ui("confirm");
                        else scr_audio_play_ui("cancel");
                    }
                    var _mp_lbl = (_cb.grade == "S") ? "MASS PROD [A]" : ("BUILD [" + _cb.grade + "]");
                    scr_draw_snes_button(_mp_x, _by + 9, 108, 30, _mp_lbl, _mp_h, false, _mp_can ? make_color_rgb(80, 240, 145) : make_color_rgb(150, 75, 75));
                }
            }

            // Active Subcontracts Strip & Leaked Knockoff Badge (Bottom of Col 2)
            var _sc_y = _ub_y + _ub_h - 68;
            var _sub_ords = variable_instance_exists(_gm, "subcontract_orders") ? _gm.subcontract_orders : [];
            var _ko_pool = variable_instance_exists(_gm, "leaked_knockoff_blueprints") ? _gm.leaked_knockoff_blueprints : [];
            draw_set_color(make_color_rgb(10, 18, 28));
            draw_rectangle(_vp_x, _sc_y, _vp_x + _vp_w, _sc_y + 58, false);
            draw_set_color((array_length(_ko_pool) > 0) ? make_color_rgb(255, 110, 80) : make_color_rgb(45, 80, 120));
            draw_rectangle(_vp_x, _sc_y, _vp_x + _vp_w, _sc_y + 58, true);
            draw_set_color(make_color_rgb(255, 205, 85));
            var _sc_hdr_txt = "CARTEL SUBCONTRACTS: " + string(array_length(_sub_ords)) + " ACTIVE  |  +8 ARMS RACE/T  |  12% LEAK RISK";
            var _sc_hdr_sc = min(0.68, (_vp_w - 16) / max(1, string_width(_sc_hdr_txt)));
            draw_text_transformed(_vp_x + 8, _sc_y + 4, _sc_hdr_txt, _sc_hdr_sc, _sc_hdr_sc, 0);
            if (array_length(_sub_ords) > 0) {
                var _so0 = _sub_ords[0];
                draw_set_color(make_color_rgb(175, 225, 250));
                var _so0_txt = "> " + string(_so0.unit_name) + " via " + format_display_label(_so0.faction_id) + " (" + string(_so0.days_remaining) + "T left)";
                var _so0_sc = min(0.68, (_vp_w - 16) / max(1, string_width(_so0_txt)));
                draw_text_transformed(_vp_x + 8, _sc_y + 22, _so0_txt, _so0_sc, _so0_sc, 0);
            } else {
                draw_set_color(make_color_rgb(130, 155, 185));
                var _so_hint_txt = "Click [OUTSOURCE] on a Certified Blueprint (+22% Cr, 50% build time).";
                var _so_hint_sc = min(0.68, (_vp_w - 16) / max(1, string_width(_so_hint_txt)));
                draw_text_transformed(_vp_x + 8, _sc_y + 22, _so_hint_txt, _so_hint_sc, _so_hint_sc, 0);
            }
            if (array_length(_ko_pool) > 0) {
                draw_set_color(make_color_rgb(255, 100, 90));
                draw_text_transformed(_vp_x + 8, _sc_y + 39, "! KNOCKOFF INTEL LEAKED: " + string(array_length(_ko_pool)) + " frame(s) cloned by rivals!", 0.68, 0.68, 0);
            } else if (variable_instance_exists(_gm, "black_market_auction") && is_struct(_gm.black_market_auction)) {
                var _auc_b2_x = _vp_x + _vp_w - 140;
                var _auc_b2_h = (_mx >= _auc_b2_x && _mx <= _auc_b2_x + 132 && _my >= _sc_y + 35 && _my <= _sc_y + 55);
                if (_auc_b2_h && _click) { auction_drawer_open = true; scr_audio_play_ui("click"); }
                scr_draw_snes_button(_auc_b2_x, _sc_y + 35, 132, 20, "[SHADOW AUCTION]", _auc_b2_h, false, make_color_rgb(205, 130, 255));
            }

            // -----------------------------------------------------------------
            // COL 3: NAME, LIVE DIAGNOSTICS, COST & PROTOTYPE LAUNCH
            // -----------------------------------------------------------------
            scr_draw_snes_panel(_c3_x, _ub_y, _c3_w, _ub_h, "3. DIAGNOSTICS & BUILD", make_color_rgb(80, 240, 150), false, 0.04);

            var _asm_edit = (mech_name_edit_active && mech_name_edit_target == "assembly");
            draw_set_color(_asm_edit ? make_color_rgb(120, 255, 160) : c_white);
            var _des_txt = "Name: " + assembly_custom_name + (_asm_edit ? "_" : "");
            var _des_sc = min(0.86, (_c3_w - 110) / max(1, string_width(_des_txt)));
            draw_text_transformed(_c3_x + 14, _ub_y + 38, _des_txt, _des_sc, _des_sc, 0);

            var _ed_bx = _c3_x + _c3_w - 90;
            var _ed_by = _ub_y + 34;
            var _ed_hov = (!weld_active && _mx >= _ed_bx && _mx <= _ed_bx + 76 && _my >= _ed_by && _my <= _ed_by + 24);
            if (_ed_hov && _click) {
                mech_name_edit_target = "assembly";
                mech_name_edit_active = !mech_name_edit_active;
                keyboard_string = "";
                scr_audio_play_ui("click");
            }
            scr_draw_snes_button(_ed_bx, _ed_by, 76, 24, _asm_edit ? "DONE" : "EDIT", _ed_hov, _asm_edit, _asm_edit ? c_lime : make_color_rgb(100, 220, 255));

            var _gw_g = _c3_w - 28;
            var _dy = _ub_y + 72;

            // 1. Armor (+ Delta vs 850 baseline)
            var _d_arm = _total_armor - 850;
            draw_set_color(c_white);
            draw_text_transformed(_c3_x + 14, _dy, "ARMOR: " + string(_total_armor) + " HP (" + (_d_arm >= 0 ? "+" : "") + string(_d_arm) + ")", 0.84, 0.84, 0);
            scr_draw_snes_gauge(_c3_x + 14, _dy + 20, _gw_g, 14, _total_armor, 2000, (_d_arm >= 0) ? make_color_rgb(80, 235, 160) : make_color_rgb(255, 155, 75), -1, 6);

            // 2. Power Balance
            var _py2 = _dy + 44;
            draw_set_color(_is_power_stable ? make_color_rgb(100, 255, 140) : make_color_rgb(255, 90, 90));
            draw_text_transformed(_c3_x + 14, _py2, "POWER: Net " + (_net_power >= 0 ? "+" : "") + string(_net_power) + " MW (+" + string(_tr.power_output) + "/-" + string(_power_draw) + ")", 0.82, 0.82, 0);
            scr_draw_snes_gauge(_c3_x + 14, _py2 + 20, _gw_g, 14, max(0, _net_power), 40, _is_power_stable ? make_color_rgb(80, 220, 120) : c_red, -1, 6);

            // 3. Speed & Weight (+ Delta vs 65 km/h)
            var _sy2 = _py2 + 44;
            var _d_spd = _boost_speed - 65;
            draw_set_color((_d_spd >= 0) ? make_color_rgb(110, 245, 175) : make_color_rgb(255, 175, 95));
            draw_text_transformed(_c3_x + 14, _sy2, "SPEED: " + string(_boost_speed) + " km/h (" + (_d_spd >= 0 ? "+" : "") + string(_d_spd) + ")  |  " + string(_total_mass) + "t", 0.82, 0.82, 0);

            // 4. Firepower (+ Delta vs 110)
            var _wy2 = _sy2 + 26;
            var _d_dmg = _wp.damage - 110;
            draw_set_color(make_color_rgb(255, 210, 95));
            var _wt = "FIREPOWER: " + _wp.name + " (" + string(_wp.damage) + " Dmg, " + (_d_dmg >= 0 ? "+" : "") + string(_d_dmg) + ")";
            draw_text_transformed(_c3_x + 14, _wy2, _wt, min(0.80, _gw_g / max(1, string_width(_wt))), min(0.80, _gw_g / max(1, string_width(_wt))), 0);

            // 5. Combat Rating Box
            var _ry3 = _wy2 + 28;
            draw_set_color(make_color_rgb(16, 26, 38));
            draw_rectangle(_c3_x + 14, _ry3, _c3_x + _c3_w - 14, _ry3 + 38, false);
            draw_set_color(make_color_rgb(255, 215, 80));
            draw_rectangle(_c3_x + 14, _ry3, _c3_x + _c3_w - 14, _ry3 + 38, true);
            draw_set_color(make_color_rgb(255, 225, 100));
            draw_text_transformed(_c3_x + 22, _ry3 + 10, "COMBAT RATING: " + string(_combat_rating) + " PTS", 0.88, 0.88, 0);

            // 6. Pilot-Earned Ace Custom Note
            var _an_y = _ry3 + 46;
            draw_set_color(make_color_rgb(140, 215, 245));
            draw_text_ext_transformed(_c3_x + 14, _an_y, "TIP: Nail S-Grade in the Prototype Minigame for Masterwork (+1 AP). Seat any ACE Pilot in Fleet to unlock [ACE CUSTOM] (+15% HP/DMG)!", 16, floor(_gw_g / 0.74), 0.74, 0.74, 0);

            // 7. Total Direct Pay-on-Build Cost Plaque
            var _cost_y = _an_y + 58;
            var _can_pay_cr = (_gm.funds >= _total_cost_cr);
            var _can_pay_al = (_alloy_ok && _have_al >= _alloy_req);
            var _can_build = (_is_power_stable && _can_pay_cr && _can_pay_al);
            draw_set_color(make_color_rgb(12, 20, 30));
            draw_rectangle(_c3_x + 14, _cost_y, _c3_x + _c3_w - 14, _cost_y + 46, false);
            draw_set_color(_can_build ? make_color_rgb(80, 220, 140) : make_color_rgb(220, 80, 75));
            draw_rectangle(_c3_x + 14, _cost_y, _c3_x + _c3_w - 14, _cost_y + 46, true);
            var _cost_s = "COST: " + string(_total_cost_cr) + " Cr  (Have: " + string(_gm.funds) + ")";
            var _ally_s = "ALLOY: " + string(_alloy_req) + "x " + _cur_albl + "  (Have: " + string(_have_al) + ")";
            draw_set_color(_can_pay_cr ? make_color_rgb(120, 245, 165) : c_red);
            draw_text_transformed(_c3_x + 22, _cost_y + 6, _cost_s, min(0.78, (_gw_g - 16) / max(1, string_width(_cost_s))), 0.78, 0);
            draw_set_color(_can_pay_al ? make_color_rgb(255, 215, 95) : c_red);
            draw_text_transformed(_c3_x + 22, _cost_y + 24, _ally_s, min(0.76, (_gw_g - 16) / max(1, string_width(_ally_s))), 0.76, 0);

            // Build Spec Struct
            var _proto_spec = {
                name: assembly_custom_name,
                cost_cr: _total_cost_cr,
                alloy_id: _cur_aid,
                alloy_req: _alloy_req,
                weight_class: _wclass,
                sprite_asset: _af_item.spr,
                paint_id: _ap_item.id,
                custom_paint_color: _ap_item.color,
                armor_rating: _total_armor,
                net_power: _net_power,
                boost_speed: _boost_speed,
                total_mass: _total_mass,
                combat_rating: _combat_rating,
                primary_wpn_id: _wp.id,
                melee_wpn_id: _cur_mid,
                part_composition: { head: _hd, torso: _tr, arms: _am, legs: _lg, backpack: _bp, weapon: _wp }
            };

            // Primary CTA: First-Time Prototype Calibration Minigame
            var _fp_btn_y = _cost_y + 56;
            var _fp_btn_h = (!weld_active && _mx >= _c3_x + 14 && _mx <= _c3_x + _c3_w - 14 && _my >= _fp_btn_y && _my <= _fp_btn_y + 42);
            if (_fp_btn_h && _click) {
                if (!_is_power_stable) { show_toast("REACTOR OVERLOAD! Pick a stronger Core or lighter parts.", c_red); scr_audio_play_ui("cancel"); }
                else if (!_alloy_ok) { show_toast("ALLOY LOCKED (" + _cur_albl + ") -- Unlock in [3] R&D Forge!", c_red); scr_audio_play_ui("cancel"); }
                else if (!_can_pay_cr) { show_toast("NEED " + string(_total_cost_cr) + " Cr TO FORGE PROTOTYPE!", c_red); scr_audio_play_ui("cancel"); }
                else if (!_can_pay_al) { show_toast("NEED " + string(_alloy_req) + "x " + _cur_albl + "!", c_red); scr_audio_play_ui("cancel"); }
                else {
                    pending_unified_prototype = _proto_spec;
                    weld_start_calibration(0);
                    scr_audio_play_ui("confirm");
                }
            }
            scr_draw_snes_button(_c3_x + 14, _fp_btn_y, _gw_g, 42, ">> FORGE PROTOTYPE (5-STAGE CALIBRATION) <<", _fp_btn_h, false, _can_build ? make_color_rgb(70, 240, 140) : make_color_rgb(130, 80, 80));

            // Secondary CTA: Instant B-Grade Build (skip minigame if desired)
            var _ib_btn_y = _fp_btn_y + 50;
            var _ib_btn_h = (!weld_active && _mx >= _c3_x + 14 && _mx <= _c3_x + _c3_w - 14 && _my >= _ib_btn_y && _my <= _ib_btn_y + 32);
            if (_ib_btn_h && _click) {
                if (_can_build) {
                    _gm.commission_unified_prototype(_proto_spec, "B", false, { hp_pct: 4, move_bonus: 0, acc_bonus: 0, ap_bonus: 0, dmg_pct: 0 });
                    scr_audio_play_ui("confirm");
                } else if (!_is_power_stable) { show_toast("REACTOR OVERLOAD! Fix power balance first.", c_red); scr_audio_play_ui("cancel"); }
                else if (!_alloy_ok) { show_toast("ALLOY LOCKED (" + _cur_albl + ") -- Unlock in [3] R&D Forge!", c_red); scr_audio_play_ui("cancel"); }
                else if (!_can_pay_cr) { show_toast("NEED " + string(_total_cost_cr) + " Cr TO BUILD!", c_red); scr_audio_play_ui("cancel"); }
                else { show_toast("NEED " + string(_alloy_req) + "x " + _cur_albl + "!", c_red); scr_audio_play_ui("cancel"); }
            }
            scr_draw_snes_button(_c3_x + 14, _ib_btn_y, _gw_g, 32, "INSTANT BUILD (B-GRADE & SAVE BLUEPRINT)", _ib_btn_h, false, _can_build ? make_color_rgb(100, 200, 255) : make_color_rgb(130, 80, 80));
        }

        if (weld_active) {
            var _mw_x = 300; var _mw_y = 140; var _mw_w = 680; var _mw_h = 390;
            draw_set_alpha(0.86);
            draw_set_color(c_black);
            draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
            draw_set_alpha(1.0);

            scr_draw_snes_panel(_mw_x, _mw_y, _mw_w, _mw_h, "FANTASY-FORGE // 5-STAGE MECH ASSEMBLY", make_color_rgb(255, 200, 70), false, 0.05);
            if (build_mg_stage < 5) {
                var _ab_bx = _mw_x + _mw_w - 110;
                var _ab_by = _mw_y + 4;
                var _ab_hov = (_mx >= _ab_bx && _mx <= _ab_bx + 98 && _my >= _ab_by && _my <= _ab_by + 24);
                if (_ab_hov && _click) {
                    weld_active = false;
                    pending_unified_prototype = undefined;
                    show_toast("PROTOTYPE CALIBRATION ABORTED (NO RESOURCES SPENT)", c_orange);
                    scr_audio_play_ui("cancel");
                }
                scr_draw_snes_button(_ab_bx, _ab_by, 98, 24, "[ABORT]", _ab_hov, false, make_color_rgb(255, 95, 85));
            }
            var _st_names = [
                "STAGE 1/5: ALLOY ARC WELD (TIMED GOLD RING x4)",
                "STAGE 2/5: LEG GYRO BALANCE (HOLD GREEN BAND 2.5s)",
                "STAGE 3/5: EYE SENSORS (LOCK 4 REAL -- AVOID DECOY)",
                "STAGE 4/5: REACTOR IGNITION (THERMAL SURGE RELEASE)",
                "STAGE 5/5: WEAPON BORE ZEROING (3-SHOT CROSSHAIR)",
                "ASSEMBLY COMPLETE // ROLLOUT PERFORMANCE REPORT"
            ];
            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_mw_x + 20, _mw_y + 36, _st_names[clamp(build_mg_stage, 0, 5)]);
            if (build_mg_stage < 5) {
                draw_set_color(c_yellow);
                draw_text(_mw_x + _mw_w - 105, _mw_y + 36, "TIME: " + string(ceil(weld_timer / 60)) + "s");
            }

            // 5 Stage progress pills
            var _p_short = ["ALLOY", "LEGS", "EYES", "CORE", "ARMS"];
            for (var sp = 0; sp < 5; sp++) {
                var _spx = _mw_x + 20 + sp * 129;
                var _spy = _mw_y + 60;
                var _sp_col = (sp < build_mg_stage) ? make_color_rgb(60, 220, 110) : ((sp == build_mg_stage) ? make_color_rgb(255, 210, 60) : make_color_rgb(55, 70, 90));
                draw_set_color(make_color_rgb(14, 20, 30));
                draw_rectangle(_spx, _spy, _spx + 123, _spy + 22, false);
                draw_set_color(_sp_col);
                draw_rectangle(_spx, _spy, _spx + 123, _spy + 22, true);
                var _r_lbls = ["GOOD", "GREAT", "PERFECT"];
                var _st_lbl = (sp < build_mg_stage) ? (_p_short[sp] + ":" + _r_lbls[build_mg_results[sp]]) : ((sp == build_mg_stage) ? (_p_short[sp] + ":NOW") : _p_short[sp]);
                draw_text_transformed(_spx + 6, _spy + 4, _st_lbl, 0.72, 0.72, 0);
            }

            var _ml_idx = instance_exists(obj_GameManager) ? obj_GameManager.foundry_lineage : 0;
            var _ml_spr = (_ml_idx == 1) ? spr_ms_pmc_colossus_forge : ((_ml_idx == 2) ? spr_ms_pmc_stratos_vector : spr_ms_pmc_aegis_visor);

            if (build_mg_stage == 0) {
                // Stage 1: Contracting Arc-Weld Ring on 4 Chassis Seams!
                if (sprite_exists(_ml_spr)) draw_sprite_ext(_ml_spr, 0, _mw_x + 340, _mw_y + 295, 1.0, 1.0, 0, c_white, 1.0);
                var _wpts = [[_mw_x + 300, _mw_y + 195], [_mw_x + 340, _mw_y + 215], [_mw_x + 380, _mw_y + 195], [_mw_x + 340, _mw_y + 255]];
                for (var wi = 0; wi < 4; wi++) {
                    var _pxw = _wpts[wi][0]; var _pyw = _wpts[wi][1];
                    var _wdone = (wi < build_mg_weld_idx);
                    var _is_cur_w = (wi == build_mg_weld_idx);
                    if (_is_cur_w) {
                        var _in_gold = (build_mg_weld_ring_r >= 12.0 && build_mg_weld_ring_r <= 22.0);
                        // Target white-hot gold ring (12..22px)
                        draw_set_color(make_color_rgb(255, 210, 60));
                        draw_circle(_pxw, _pyw, 22, true);
                        draw_circle(_pxw, _pyw, 12, true);
                        // Contracting arc ring
                        draw_set_color(_in_gold ? c_white : make_color_rgb(0, 235, 255));
                        draw_circle(_pxw, _pyw, build_mg_weld_ring_r, true);
                        draw_circle(_pxw, _pyw, max(1, build_mg_weld_ring_r - 1), true);
                        if (_click && point_in_rectangle(_mx, _my, _mw_x + 120, _mw_y + 95, _mw_x + 560, _mw_y + 340)) {
                            if (_in_gold) {
                                build_mg_weld_score += 2;
                                build_mg_weld_flash = 12;
                                scr_audio_play_sfx(snd_plasma_weld, 0.90, 0.06, 1.15);
                            } else if (build_mg_weld_ring_r >= 8.0 && build_mg_weld_ring_r <= 28.0) {
                                build_mg_weld_score += 1;
                                build_mg_weld_flash = 6;
                                scr_audio_play_sfx(snd_plasma_weld, 0.70, 0.08, 0.92);
                            } else {
                                scr_audio_play_ui("cancel");
                            }
                            weld_points[build_mg_weld_idx] = true;
                            build_mg_weld_idx++;
                            build_mg_weld_ring_r = 44.0;
                            if (build_mg_weld_idx >= 4) {
                                weld_advance_stage((build_mg_weld_score >= 7) ? 2 : ((build_mg_weld_score >= 4) ? 1 : 0));
                            }
                        }
                    }
                    draw_set_color(_wdone ? c_lime : (_is_cur_w ? make_color_rgb(255, 220, 70) : make_color_rgb(70, 95, 120)));
                    draw_circle(_pxw, _pyw, _is_cur_w ? 9 : 7, false);
                    draw_set_color(c_black);
                    draw_circle(_pxw, _pyw, _is_cur_w ? 9 : 7, true);
                }
                draw_set_color(build_mg_weld_flash > 0 ? c_yellow : c_white);
                draw_text(_mw_x + 110, _mw_y + 332, "Press [SPACE] or CLICK when the CYAN ring hits the GOLD band! (Score: " + string(build_mg_weld_score) + "/8)");
            } else if (build_mg_stage == 1) {
                // Stage 2: Leg Actuator Hydraulic Gyro Balance (Hold 62%-84% Green Band for 2.5s; >=92% Blowout!)
                var _gx = _mw_x + 90; var _gy = _mw_y + 128; var _g_w = 500; var _g_h = 36;
                draw_set_color(make_color_rgb(16, 22, 34));
                draw_rectangle(_gx, _gy, _gx + _g_w, _gy + _g_h, false);
                // Green Torque Band (62%..84%) + Red Blowout Zone (92%..100%)
                draw_set_color(make_color_rgb(30, 120, 70));
                draw_rectangle(_gx + floor(_g_w * 0.62), _gy + 2, _gx + floor(_g_w * 0.84), _gy + _g_h - 2, false);
                draw_set_color(make_color_rgb(185, 40, 45));
                draw_rectangle(_gx + floor(_g_w * 0.92), _gy + 2, _gx + _g_w - 2, _gy + _g_h - 2, false);
                // Current Servo Pressure Fill
                var _in_trq = (build_mg_leg_charge >= 62 && build_mg_leg_charge <= 84);
                draw_set_color(_in_trq ? c_lime : ((build_mg_leg_charge >= 85) ? make_color_rgb(255, 90, 80) : make_color_rgb(80, 200, 255)));
                draw_rectangle(_gx + 2, _gy + 9, _gx + floor((_g_w - 4) * (build_mg_leg_charge / 100.0)), _gy + _g_h - 9, false);
                draw_set_color(make_color_rgb(100, 200, 255));
                draw_rectangle(_gx, _gy, _gx + _g_w, _gy + _g_h, true);
                draw_set_color(c_white);
                draw_text(_gx + 10, _gy - 20, "TORQUE: " + string(floor(build_mg_leg_charge)) + "%  |  GREEN BAND: 62-84%  |  BLOWOUT: 92%+");
                // Gyro Lock Hold Bar
                var _hy = _gy + 46;
                draw_set_color(make_color_rgb(14, 20, 30));
                draw_rectangle(_gx, _hy, _gx + _g_w, _hy + 16, false);
                draw_set_color(make_color_rgb(255, 215, 65));
                draw_rectangle(_gx + 2, _hy + 2, _gx + floor((_g_w - 4) * (build_mg_gyro_hold / 150.0)), _hy + 14, false);
                draw_set_color(make_color_rgb(90, 130, 175));
                draw_rectangle(_gx, _hy, _gx + _g_w, _hy + 16, true);
                draw_text_transformed(_gx + 175, _hy + 2, "GYRO SYNC LOCK: " + string(floor((build_mg_gyro_hold / 150.0) * 100)) + "%", 0.72, 0.72, 0);

                var _ll_hov = point_in_rectangle(_mx, _my, _mw_x + 110, _mw_y + 210, _mw_x + 310, _mw_y + 270);
                var _rl_hov = point_in_rectangle(_mx, _my, _mw_x + 370, _mw_y + 210, _mw_x + 570, _mw_y + 270);
                var _l_nxt = (build_mg_last_leg != 0);
                var _r_nxt = (build_mg_last_leg != 1);
                if (_ll_hov && _click) {
                    if (_l_nxt) { build_mg_leg_charge = min(100, build_mg_leg_charge + 14); build_mg_last_leg = 0; scr_audio_play_sfx(snd_mech_servo, 0.55, 0.08); }
                    else { build_mg_leg_charge = max(0, build_mg_leg_charge - 9); scr_audio_play_ui("cancel"); }
                }
                if (_rl_hov && _click) {
                    if (_r_nxt) { build_mg_leg_charge = min(100, build_mg_leg_charge + 14); build_mg_last_leg = 1; scr_audio_play_sfx(snd_mech_servo, 0.55, 0.08); }
                    else { build_mg_leg_charge = max(0, build_mg_leg_charge - 9); scr_audio_play_ui("cancel"); }
                }
                scr_draw_snes_button(_mw_x + 110, _mw_y + 210, 200, 60, "LEFT LEG [A]", _ll_hov, _l_nxt, _l_nxt ? make_color_rgb(80, 230, 140) : make_color_rgb(100, 120, 140));
                scr_draw_snes_button(_mw_x + 370, _mw_y + 210, 200, 60, "RIGHT LEG [D]", _rl_hov, _r_nxt, _r_nxt ? make_color_rgb(80, 230, 140) : make_color_rgb(100, 120, 140));
                draw_set_color(make_color_rgb(200, 220, 240));
                draw_text(_mw_x + 80, _mw_y + 298, "Feather [A]/[D] to hold torque in GREEN (62-84%) without hitting RED blowout!");
            } else if (build_mg_stage == 2) {
                draw_set_color(make_color_rgb(255, 215, 80));
                draw_text_transformed(_mw_x + 20, _mw_y + 96, "LOCKS: " + string(build_mg_locks) + "/4 -- Lock RED target before it jumps! Avoid PURPLE decoy ghost! (WASD/Arrows/Click)", 0.75, 0.75, 0);
                var _gx0 = _mw_x + 175; var _gy0 = _mw_y + 124; var _cw = 62; var _ch = 48;
                for (var gr = 0; gr < 4; gr++) {
                    for (var gc = 0; gc < 5; gc++) {
                        var _cx0 = _gx0 + gc * (_cw + 4);
                        var _cy0 = _gy0 + gr * (_ch + 4);
                        var _is_ret = (gc == build_mg_grid_c && gr == build_mg_grid_r);
                        var _is_tgt = (gc == build_mg_tgt_c && gr == build_mg_tgt_r);
                        var _is_dec = (gc == build_mg_decoy_c && gr == build_mg_decoy_r);
                        var _is_adj = (abs(gc - build_mg_grid_c) + abs(gr - build_mg_grid_r) == 1);
                        var _ghov = point_in_rectangle(_mx, _my, _cx0, _cy0, _cx0 + _cw, _cy0 + _ch);
                        if (_ghov && _click && _is_adj) {
                            build_mg_grid_c = gc; build_mg_grid_r = gr;
                            scr_audio_play_ui("click");
                            if (_is_dec) {
                                weld_timer = max(1, weld_timer - 35);
                                build_mg_decoy_c = (build_mg_decoy_c + 3) mod 5;
                                scr_audio_play_ui("cancel");
                            } else if (_is_tgt) {
                                build_mg_locks++;
                                scr_audio_play_ui("select");
                                if (build_mg_locks >= 4) weld_advance_stage(2);
                                else {
                                    var _nc2 = irandom(4); var _nr2 = irandom(3);
                                    if (_nc2 == build_mg_grid_c && _nr2 == build_mg_grid_r) _nc2 = (_nc2 + 2) mod 5;
                                    build_mg_tgt_c = _nc2; build_mg_tgt_r = _nr2;
                                    build_mg_decoy_c = (_nc2 + 2) mod 5; build_mg_decoy_r = (_nr2 + 1) mod 4;
                                    build_mg_tgt_ttl = 165;
                                }
                            }
                        }
                        draw_set_color(_is_tgt ? make_color_rgb(90, 25, 30) : (_is_dec ? make_color_rgb(65, 25, 85) : (_is_adj ? make_color_rgb(24, 42, 62) : make_color_rgb(14, 20, 30))));
                        draw_rectangle(_cx0, _cy0, _cx0 + _cw, _cy0 + _ch, false);
                        draw_set_color(_is_ret ? c_lime : (_is_tgt ? make_color_rgb(255, 70, 80) : (_is_dec ? make_color_rgb(200, 90, 255) : (_ghov && _is_adj ? c_aqua : make_color_rgb(45, 70, 100)))));
                        draw_rectangle(_cx0, _cy0, _cx0 + _cw, _cy0 + _ch, true);
                        if (_is_tgt) {
                            draw_set_color(make_color_rgb(255, 80, 90));
                            draw_circle(_cx0 + _cw * 0.5, _cy0 + _ch * 0.5, 11, true);
                            draw_circle(_cx0 + _cw * 0.5, _cy0 + _ch * 0.5, 4, false);
                        } else if (_is_dec) {
                            draw_set_color(make_color_rgb(210, 100, 255));
                            draw_text_transformed(_cx0 + 16, _cy0 + 16, "ECM", 0.72, 0.72, 0);
                        }
                        if (_is_ret) {
                            draw_set_color(c_lime);
                            draw_line(_cx0 + 8, _cy0 + _ch * 0.5, _cx0 + _cw - 8, _cy0 + _ch * 0.5);
                            draw_line(_cx0 + _cw * 0.5, _cy0 + 6, _cx0 + _cw * 0.5, _cy0 + _ch - 6);
                        }
                    }
                }
            } else if (build_mg_stage == 3) {
                // Stage 4: Reactor Core Nonlinear Thermal Surge Hold-and-Release
                var _rx_b = _mw_x + 90; var _ry_b = _mw_y + 150; var _rw_b = 500; var _rh_b = 42;
                draw_set_color(make_color_rgb(220, 175, 70));
                draw_text_transformed(_rx_b + _rw_b * 0.48, _ry_b - 18, "GOOD (GOLD)", 0.72, 0.72, 0);
                draw_set_color(make_color_rgb(80, 215, 255));
                draw_text_transformed(_rx_b + _rw_b * 0.66, _ry_b - 18, "BEST: +1 AP", 0.72, 0.72, 0);
                draw_set_color(make_color_rgb(255, 90, 90));
                draw_text_transformed(_rx_b + _rw_b * 0.90, _ry_b - 18, "OVERHEAT!", 0.72, 0.72, 0);

                draw_set_color(make_color_rgb(14, 20, 32));
                draw_rectangle(_rx_b, _ry_b, _rx_b + _rw_b, _ry_b + _rh_b, false);
                draw_set_color(make_color_rgb(140, 100, 25));
                draw_rectangle(_rx_b + _rw_b * 0.48, _ry_b + 3, _rx_b + _rw_b * 0.94, _ry_b + _rh_b - 3, false);
                draw_set_color(make_color_rgb(50, 190, 255));
                draw_rectangle(_rx_b + _rw_b * 0.66, _ry_b + 3, _rx_b + _rw_b * 0.84, _ry_b + _rh_b - 3, false);
                draw_set_color(make_color_rgb(220, 50, 50));
                draw_rectangle(_rx_b + _rw_b * 0.94, _ry_b + 3, _rx_b + _rw_b - 2, _ry_b + _rh_b - 3, false);
                draw_set_color(c_white);
                draw_rectangle(_rx_b + 2, _ry_b + 8, _rx_b + floor((_rw_b - 4) * build_mg_react_val), _ry_b + _rh_b - 8, false);

                var _cb_hov = point_in_rectangle(_mx, _my, _mw_x + 190, _mw_y + 235, _mw_x + 490, _mw_y + 285);
                if (_cb_hov && _click) {
                    build_mg_react_charging = true;
                }
                scr_draw_snes_button(_mw_x + 190, _mw_y + 235, 300, 50, build_mg_react_charging ? "SURGING... RELEASE IN BLUE!" : "HOLD [SPACE] OR HOLD CLICK HERE", _cb_hov || build_mg_react_charging, build_mg_react_charging, make_color_rgb(70, 200, 255));
                draw_set_color(make_color_rgb(200, 220, 240));
                draw_text(_mw_x + 85, _mw_y + 310, "Charge accelerates nonlinearly! Release cleanly inside the BLUE core band.");
            } else if (build_mg_stage == 4) {
                // Stage 5: 3-Shot Moving Crosshair Weapon Bore Zeroing!
                var _rng_x = _mw_x + 110; var _rng_y = _mw_y + 112; var _rng_w = 460; var _rng_h = 185;
                var _bcx = _rng_x + _rng_w * 0.5; var _bcy = _rng_y + _rng_h * 0.5;
                draw_set_color(make_color_rgb(10, 16, 24));
                draw_rectangle(_rng_x, _rng_y, _rng_x + _rng_w, _rng_y + _rng_h, false);
                draw_set_color(make_color_rgb(60, 110, 150));
                draw_rectangle(_rng_x, _rng_y, _rng_x + _rng_w, _rng_y + _rng_h, true);
                // Concentric Bullseye Target
                draw_set_color(make_color_rgb(65, 95, 130));
                draw_circle(_bcx, _bcy, 48, true);
                draw_set_color(make_color_rgb(255, 195, 65));
                draw_circle(_bcx, _bcy, 22, true);
                draw_set_color(make_color_rgb(255, 80, 80));
                draw_circle(_bcx, _bcy, 6, false);
                // Previous Shot Marks
                for (var _bm = 0; _bm < array_length(build_mg_bore_marks); _bm++) {
                    var _mk = build_mg_bore_marks[_bm];
                    draw_set_color((_mk.pts == 2) ? c_lime : ((_mk.pts == 1) ? c_yellow : c_red));
                    draw_circle(_bcx + _mk.dx, _bcy + _mk.dy, 5, false);
                }
                // Live Drifting Reticle
                var _cur_bx = _bcx + sin(build_mg_bore_phase) * 145;
                var _cur_by = _bcy + sin(build_mg_bore_phase * 1.7) * 32;
                draw_set_color(c_aqua);
                draw_circle(_cur_bx, _cur_by, 14, true);
                draw_line(_cur_bx - 20, _cur_by, _cur_bx + 20, _cur_by);
                draw_line(_cur_bx, _cur_by - 20, _cur_bx, _cur_by + 20);
                // Click inside range to fire!
                if (_click && point_in_rectangle(_mx, _my, _rng_x, _rng_y, _rng_x + _rng_w, _rng_y + _rng_h)) {
                    var _bx_off2 = sin(build_mg_bore_phase) * 145;
                    var _by_off2 = sin(build_mg_bore_phase * 1.7) * 32;
                    var _bdist2 = point_distance(0, 0, _bx_off2, _by_off2);
                    var _pts2 = (_bdist2 <= 22) ? 2 : ((_bdist2 <= 48) ? 1 : 0);
                    build_mg_bore_score += _pts2;
                    build_mg_bore_shots++;
                    build_mg_bore_last_txt = (_pts2 == 2) ? "BULLSEYE! (+2)" : ((_pts2 == 1) ? "ON-TARGET (+1)" : "WIDE MISS (0)");
                    array_push(build_mg_bore_marks, { dx: _bx_off2, dy: _by_off2, pts: _pts2 });
                    scr_audio_play_sfx(snd_weapon_cannon_120mm, 0.85, 0.06);
                    if (build_mg_bore_shots >= 3) {
                        weld_advance_stage((build_mg_bore_score >= 5) ? 2 : ((build_mg_bore_score >= 3) ? 1 : 0));
                    }
                }
                draw_set_color(c_yellow);
                draw_text(_mw_x + 110, _mw_y + 306, "SHOTS: " + string(build_mg_bore_shots) + "/3  |  SCORE: " + string(build_mg_bore_score) + "/6  " + build_mg_bore_last_txt);
                draw_set_color(make_color_rgb(200, 220, 240));
                draw_text(_mw_x + 110, _mw_y + 328, "Press [SPACE] or CLICK the range as the CYAN crosshair crosses GOLD bullseye!");
            } else {
                // Stage 6 (build_mg_stage == 5): Full Engineering Spec Sheet + Visual Tier Aura + HOI4 Verdict + Buyer Appraisal!
                var _sm = is_struct(build_mg_summary) ? build_mg_summary : { mech_name: "Prototype MS", grade: "A", hp_pct: 8, move_bonus: 0, acc_bonus: 5, ap_bonus: 0, dmg_pct: 7, final_hull: 820, final_spd: 62, final_dmg: 120, final_ap: 8, final_mv: 4, final_acc: 89, alloy_name: "Vanguard Composite", alloy_trait: "Kinetic Hardened", ter_score: 82, col_score: 76, zai_score: 79 };
                var _fh = variable_struct_get(_sm, "final_hull") ?? 800;
                var _fs = variable_struct_get(_sm, "final_spd") ?? 60;
                var _fd = variable_struct_get(_sm, "final_dmg") ?? 120;
                var _fa = variable_struct_get(_sm, "final_ap") ?? 8;
                var _fmv = variable_struct_get(_sm, "final_mv") ?? 4;
                var _facc = variable_struct_get(_sm, "final_acc") ?? 88;
                var _tank_ratio = string_format(_fh / 240.0, 1, 1);
                var _is_s_tier = (string(_sm.grade) == "S");
                var _is_a_tier = (string(_sm.grade) == "A");

                // Visual Tier Showcase Pedestal & Aura behind the Mech (S-Tier Gold Halo / A-Tier Cyan Halo)
                var _ped_x = _mw_x + 104;
                var _ped_y = _mw_y + 195;
                var _aura_p = 0.65 + 0.35 * sin(current_time * 0.008);
                if (_is_s_tier || _is_a_tier) {
                    var _au_col = _is_s_tier ? make_color_rgb(255, 215, 65) : make_color_rgb(70, 220, 255);
                    draw_set_alpha(0.22 * _aura_p);
                    draw_set_color(_au_col);
                    draw_circle(_ped_x, _ped_y, 74, false);
                    draw_set_alpha(0.75 * _aura_p);
                    draw_circle(_ped_x, _ped_y, 76, true);
                    draw_circle(_ped_x, _ped_y, 64, true);
                    draw_set_alpha(1.0);
                }
                if (sprite_exists(_ml_spr)) draw_sprite_ext(_ml_spr, 0, _ped_x, _mw_y + 260, 1.0, 1.0, 0, c_white, 1.0);

                // Left Tier Badge & Tank Benchmark
                draw_set_color(_is_s_tier ? make_color_rgb(255, 225, 70) : (_is_a_tier ? make_color_rgb(90, 235, 255) : make_color_rgb(190, 210, 230)));
                draw_text_transformed(_mw_x + 20, _mw_y + 272, _is_s_tier ? "* [S-TIER MASTERWORK] *" : ("GRADE: [" + string(_sm.grade) + "-TIER]"), 0.76, 0.76, 0);
                draw_set_color(make_color_rgb(90, 245, 155));
                draw_text_transformed(_mw_x + 20, _mw_y + 292, _tank_ratio + "x TERRAN TANK HULL", 0.72, 0.72, 0);
                draw_set_color(make_color_rgb(160, 210, 240));
                draw_text_transformed(_mw_x + 20, _mw_y + 310, (_fh >= 650) ? "ARMOR: SHELL RICOCHET" : "ARMOR: STANDARD PLATE", 0.66, 0.66, 0);

                // Right Column: Real Combat Specs & HOI4 Capabilities Verdict
                var _sx0 = _mw_x + 205;
                draw_set_color(_is_s_tier ? make_color_rgb(255, 225, 80) : make_color_rgb(130, 235, 255));
                draw_text_transformed(_sx0, _mw_y + 94, "UNIT: " + string(_sm.mech_name), min(0.88, 455 / max(1, string_width("UNIT: " + string(_sm.mech_name)))), 0.88, 0);
                draw_set_color(make_color_rgb(130, 225, 255));
                var _al_line = "ALLOY: " + string(variable_struct_get(_sm, "alloy_name") ?? "Custom") + " [" + string(variable_struct_get(_sm, "alloy_trait") ?? "Sintered") + "]";
                draw_text_transformed(_sx0, _mw_y + 112, _al_line, min(0.74, 455 / max(1, string_width(_al_line))), 0.74, 0);

                draw_set_color(make_color_rgb(14, 22, 34));
                draw_rectangle(_sx0, _mw_y + 130, _mw_x + 662, _mw_y + 216, false);
                draw_set_color(_is_s_tier ? make_color_rgb(255, 205, 65) : make_color_rgb(55, 110, 165));
                draw_rectangle(_sx0, _mw_y + 130, _mw_x + 662, _mw_y + 216, true);

                draw_set_color(c_lime);
                draw_text_transformed(_sx0 + 10, _mw_y + 136, "HULL HP: " + string(_fh) + " (+" + string(_sm.hp_pct) + "%)", 0.76, 0.76, 0);
                draw_text_transformed(_sx0 + 235, _mw_y + 136, "MAX AP: " + string(_fa) + " (+" + string(_sm.ap_bonus) + ")", 0.76, 0.76, 0);
                draw_set_color(make_color_rgb(255, 195, 85));
                draw_text_transformed(_sx0 + 10, _mw_y + 156, "FIREPOWER: " + string(_fd) + " DMG (+" + string(_sm.dmg_pct) + "%)", 0.76, 0.76, 0);
                draw_text_transformed(_sx0 + 235, _mw_y + 156, "MOVE: " + string(_fmv) + " HEX (+" + string(_sm.move_bonus) + ")", 0.76, 0.76, 0);
                draw_set_color(make_color_rgb(120, 220, 255));
                draw_text_transformed(_sx0 + 10, _mw_y + 176, "SPEED: " + string(_fs) + " km/h", 0.76, 0.76, 0);
                draw_text_transformed(_sx0 + 235, _mw_y + 176, "ACCURACY: " + string(_facc) + "% (+" + string(_sm.acc_bonus) + "%)", 0.76, 0.76, 0);
                // HOI4-style plain-English capability verdict
                var _verdict = (_fh >= 650 ? "120mm tank shells RICOCHET off armor" : "Light armor frame") + " | " + (_fs >= 60 ? "Outpaces assault choppers!" : "Heavy ground anchor");
                draw_set_color(make_color_rgb(255, 225, 120));
                draw_text_transformed(_sx0 + 10, _mw_y + 196, "FIELD VERDICT: " + _verdict, min(0.68, 440 / max(1, string_width("FIELD VERDICT: " + _verdict))), 0.68, 0);

                // Gate Superpower Trial Submissions until AFTER the Maiden Pirate Boarding Defense (tutorial_step >= 4)!
                var _pre_pirates = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step <= 3 && !obj_GameManager.has_completed_tutorial);
                if (_pre_pirates) {
                    draw_set_color(make_color_rgb(36, 14, 16));
                    draw_rectangle(_sx0, _mw_y + 222, _mw_x + 662, _mw_y + 306, false);
                    draw_set_color(make_color_rgb(255, 105, 75));
                    draw_rectangle(_sx0, _mw_y + 222, _mw_x + 662, _mw_y + 306, true);
                    draw_set_color(make_color_rgb(255, 195, 85));
                    draw_text_transformed(_sx0 + 10, _mw_y + 228, "PROXIMITY ALERT: 3 SYNDICATE PIRATES BREACHING OUTER APRON!", 0.72, 0.72, 0);
                    draw_set_color(c_white);
                    draw_text_ext_transformed(_sx0 + 10, _mw_y + 248, "HEPHAESTUS FORGE OS: First bipedal Mobile Suit online. Nobody in Sol knows this technology exists yet -- deploy solo and shatter their Era-0 conventional raiders!", 20, 610, 0.70, 0.70, 0);

                    var _dep_hov = point_in_rectangle(_mx, _my, _mw_x + 205, _mw_y + 314, _mw_x + 662, _mw_y + 356);
                    if (_dep_hov && _click) {
                        weld_active = false;
                        if (instance_exists(obj_GameManager)) {
                            obj_GameManager.tutorial_step = 3;
                            obj_GameManager.selected_sortie_indices = [0];
                            obj_GameManager.active_combat_context = {
                                sector_id: "space_kepler_haven",
                                sector_name: "USN-X HEPHAESTUS // OUTER DOCKYARD APRON",
                                region: "SPACE",
                                subregion: "ORBITAL DEBRIS BELT",
                                controlling_faction: "faction_c",
                                defense_rating: 15,
                                garrison_unit: "Syndicate Boarding Wing",
                                is_invasion: false,
                                is_boarding_defense: true,
                                mission_objective: "ELIMINATE"
                            };
                        }
                        scr_audio_play_ui("confirm");
                        if (room_exists(rm_combat)) room_goto(rm_combat);
                    }
                    scr_draw_snes_button(_mw_x + 205, _mw_y + 314, 457, 42, ">> DEPLOY SOLO: REPEL SYNDICATE PIRATES! <<", _dep_hov, false, make_color_rgb(255, 110, 75));
                } else {
                    // Per-Faction Military Trial Submission Panel (Pick ONE superpower to submit to!)
                    var _ts_sc = variable_struct_get(_sm, "ter_score") ?? 80;
                    var _cs_sc = variable_struct_get(_sm, "col_score") ?? 74;
                    var _zs_sc = variable_struct_get(_sm, "zai_score") ?? 78;
                    draw_set_color(make_color_rgb(24, 20, 12));
                    draw_rectangle(_sx0, _mw_y + 222, _mw_x + 662, _mw_y + 314, false);
                    draw_set_color(make_color_rgb(235, 185, 65));
                    draw_rectangle(_sx0, _mw_y + 222, _mw_x + 662, _mw_y + 314, true);
                    draw_set_color(make_color_rgb(255, 220, 95));
                    draw_text_transformed(_sx0 + 10, _mw_y + 226, "SUBMIT PROTOTYPE TO ONE SUPERPOWER FOR LIVE ADOPTION TRIALS:", 0.68, 0.68, 0);

                    var _sub_rows = [
                        { fid: "faction_a", lbl: "TERRAN COALITION (" + string(_ts_sc) + "/100)", col: make_color_rgb(120, 195, 255), btn: "[SUBMIT: TERRAN]" },
                        { fid: "faction_b", lbl: "OUTER COLONY (" + string(_cs_sc) + "/100)",     col: make_color_rgb(110, 240, 190), btn: "[SUBMIT: COLONY]" },
                        { fid: "faction_d", lbl: "APEX ZAIBATSU (" + string(_zs_sc) + "/100)",    col: make_color_rgb(210, 165, 255), btn: "[SUBMIT: ZAIBATSU]" }
                    ];
                    for (var _sr = 0; _sr < 3; _sr++) {
                        var _ry_s = _mw_y + 244 + _sr * 22;
                        var _sinfo = _sub_rows[_sr];
                        draw_set_color(_sinfo.col);
                        draw_text_transformed(_sx0 + 10, _ry_s + 2, _sinfo.lbl, 0.72, 0.72, 0);
                        var _sbx = _mw_x + 492;
                        var _sb_hov = point_in_rectangle(_mx, _my, _sbx, _ry_s, _sbx + 162, _ry_s + 19);
                        var _t_in_rng = (!instance_exists(obj_GameManager) || obj_GameManager.tutorial_step <= 4 || obj_GameManager.is_faction_trial_in_range(_sinfo.fid));
                        if (_sb_hov && _click) {
                            if (_t_in_rng) {
                                weld_active = false;
                                start_military_trial_showcase(_sinfo.fid, _sm);
                            } else {
                                scr_audio_play_ui("cancel");
                                show_toast("OUT OF RANGE: Fly USN-X Hephaestus within 2 hops of " + _sinfo.lbl + " territory on the War Map!", c_orange);
                            }
                        }
                        scr_draw_snes_button(_sbx, _ry_s, 162, 19, _t_in_rng ? _sinfo.btn : "[FLY TO SECTOR]", _sb_hov, false, _t_in_rng ? _sinfo.col : make_color_rgb(140, 145, 155));
                    }

                    var _done_hov = point_in_rectangle(_mx, _my, _mw_x + 205, _mw_y + 320, _mw_x + 662, _mw_y + 356);
                    if (_done_hov && _click) {
                        weld_active = false;
                        scr_audio_play_ui("confirm");
                        show_toast("COMMISSIONED TO HANGAR: " + string(_sm.mech_name) + " (KEPT PRIVATE)!", c_lime);
                    }
                    scr_draw_snes_button(_mw_x + 205, _mw_y + 320, 457, 36, "[COMMISSION TO HANGAR -- KEEP EXCLUSIVE FOR PMC]", _done_hov, false, make_color_rgb(70, 230, 140));
                }
            }
        }
    }

    // =========================================================================
    // SUBTAB 2: MODULAR PART FORGE // ALLOY FABRICATION (docs/13)
    // =========================================================================
    // SUBTAB 2: PILOTS ROSTER & ROTATING MERCENARY HIRING BOARD (Hangar 3.0)
    // =========================================================================
    else if (factory_subtab == 2) {
        var _ph_x = _pan_x + 20;
        var _ph_y = _pan_y + 44;
        var _ph_lw = 620;
        var _ph_rw = _pan_w - _ph_lw - 56;
        var _ph_rx = _ph_x + _ph_lw + 16;

        scr_draw_snes_panel(_ph_x, _ph_y, _ph_lw, 576, "ACTIVE PMC PILOT ROSTER", make_color_rgb(100, 220, 255), false, 0.04);
        scr_draw_snes_panel(_ph_rx, _ph_y, _ph_rw, 576, "MERCENARY HIRING BOARD (ROTATES EVERY 3 DAYS)", make_color_rgb(255, 195, 60), false, 0.04);

        if (instance_exists(obj_GameManager)) {
            _gm = obj_GameManager;
            var _rplist = _gm.facilities.roster_pilots;
            var _tot_rp = array_length(_rplist);

            // Left: Active PMC Pilots (up to 7 full cards with portraits, 3 stats, Rank, Kills & Ace Perks)
            for (var p = 0; p < min(7, _tot_rp); p++) {
                var _plt = _rplist[p];
                if (!is_struct(_plt)) continue;
                scr_pilot_ensure_stats(_plt);
                var _py = _ph_y + 38 + p * 72;
                var _p_stat = variable_struct_get(_plt, "status") ?? "ACTIVE";
                draw_set_color(_plt.is_ace ? make_color_rgb(28, 26, 16) : make_color_rgb(14, 20, 30));
                draw_rectangle(_ph_x + 14, _py, _ph_x + _ph_lw - 14, _py + 64, false);
                draw_set_color(_plt.is_ace ? make_color_rgb(255, 215, 70) : (_p_stat == "HOSPITALIZED" ? make_color_rgb(255, 140, 70) : make_color_rgb(45, 80, 115)));
                draw_rectangle(_ph_x + 14, _py, _ph_x + _ph_lw - 14, _py + 64, true);

                var _plt_ref = variable_struct_get(_plt, "character_id") ?? (variable_struct_get(_plt, "id") ?? _plt);
                var _hr_cid = variable_struct_get(_plt, "character_id") ?? (variable_struct_get(_plt, "id") ?? "");
                var _hr_prof = (_hr_cid != "") ? scr_ace_get_profile(_hr_cid) : undefined;
                var _hr_sk = (_hr_cid != "") ? scr_ace_get_active_skill(_hr_cid) : undefined;
                var _hr_au = (_hr_cid != "") ? scr_ace_get_passive_aura(_hr_cid) : undefined;
                var _hr_has_ace = (is_struct(_hr_sk) || is_struct(_hr_au) || (is_struct(_hr_prof) && variable_struct_exists(_hr_prof, "ace_livery")));

                if (_hr_has_ace) {
                    var _hr_c1 = scr_ace_get_livery_color(_hr_cid);
                    var _hr_c2 = c_silver;
                    var _hr_c3 = c_aqua;
                    if (is_struct(_hr_prof) && variable_struct_exists(_hr_prof, "ace_livery") && is_struct(_hr_prof.ace_livery)) {
                        _hr_c1 = scr_ace_parse_hex_color(string(variable_struct_get(_hr_prof.ace_livery, "primary_hex") ?? "#FFFFFF"));
                        _hr_c2 = scr_ace_parse_hex_color(string(variable_struct_get(_hr_prof.ace_livery, "trim_hex") ?? "#CCCCCC"));
                        _hr_c3 = scr_ace_parse_hex_color(string(variable_struct_get(_hr_prof.ace_livery, "visor_hex") ?? "#00FFFF"));
                    }
                    draw_set_color(_hr_c1);
                    draw_rectangle(_ph_x + 15, _py + 6, _ph_x + 19, _py + 22, false);
                    draw_set_color(_hr_c2);
                    draw_rectangle(_ph_x + 15, _py + 24, _ph_x + 19, _py + 40, false);
                    draw_set_color(_hr_c3);
                    draw_rectangle(_ph_x + 15, _py + 42, _ph_x + 19, _py + 58, false);
                }

                scr_draw_composite_portrait(_plt_ref, _ph_x + 20, _py + 6, 52, true, "");

                var _rec_days = variable_struct_get(_plt, "recovery_days_left") ?? (variable_struct_get(_plt, "recovery_days") ?? 0);
                var _st_tag = (_p_stat == "HOSPITALIZED") ? (" [ICU " + string(_rec_days) + "t]") : "";
                var _hf_tag = " [" + scr_faction_display_label(variable_struct_get(_plt, "home_faction") ?? "independent") + "]";
                var _fr_tag = (variable_struct_get(_plt, "is_former_rival") ?? false) ? " [FORMER RIVAL +12%]" : "";
                draw_set_color(_plt.is_ace ? make_color_rgb(255, 225, 85) : c_white);
                var _lh1 = _plt.name + " [" + string_upper(_plt.rank) + "]" + _hf_tag + _fr_tag + _st_tag + " | " + string(_plt.kills) + " KILLS";
                var _lh1_sc = min(0.84, (_ph_lw - 100) / max(1, string_width(_lh1)));
                draw_text_transformed(_ph_x + 82, _py + 6, _lh1, _lh1_sc, _lh1_sc, 0);

                draw_set_color(make_color_rgb(160, 215, 245));
                var _lh2 = "GUN:" + string(_plt.gunnery) + "  REF:" + string(_plt.reflex) + "  RES:" + string(_plt.resolve) + "  |  XP:" + string(_plt.xp) + "  |  " + string(_plt.salary_daily) + " Cr/d";
                var _lh2_sc = min(0.78, (_ph_lw - 100) / max(1, string_width(_lh2)));
                draw_text_transformed(_ph_x + 82, _py + 26, _lh2, _lh2_sc, _lh2_sc, 0);

                var _best_bond = 0;
                if (variable_struct_exists(_plt, "mech_bonds") && is_struct(_plt.mech_bonds)) {
                    var _bkeys = variable_struct_get_names(_plt.mech_bonds);
                    for (var bki = 0; bki < array_length(_bkeys); bki++) {
                        _best_bond = max(_best_bond, variable_struct_get(_plt.mech_bonds, _bkeys[bki]));
                    }
                }
                var _bond_badge = (_best_bond >= 3) ? (" [ACE CUSTOM BOND: " + string(_best_bond) + "s]") : (" | Bond: " + string(_best_bond) + "/3");
                var _hr_ace_tag = "";
                if (is_struct(_hr_sk) || is_struct(_hr_au)) {
                    _hr_ace_tag = (is_struct(_hr_sk) ? ("SKILL: " + string(_hr_sk.name)) : "") + ((is_struct(_hr_sk) && is_struct(_hr_au)) ? " | " : "") + (is_struct(_hr_au) ? ("AURA: " + string(_hr_au.name)) : "");
                }
                draw_set_color((_hr_ace_tag != "") ? make_color_rgb(110, 240, 225) : (_plt.is_ace ? make_color_rgb(110, 245, 165) : make_color_rgb(140, 175, 205)));
                var _lh3 = (_hr_ace_tag != "")
                    ? (_hr_ace_tag + (_plt.is_ace ? (" | PERK: " + _plt.ace_perk) : "") + _bond_badge)
                    : ((_plt.is_ace ? ("ACE PERK: " + _plt.ace_perk) : ("XP:" + string(_plt.xp) + "/800 | Fat:" + string(floor(variable_struct_get(_plt, "fatigue") ?? 0)) + "%")) + _bond_badge);
                var _lh3_sc = min(0.72, (_ph_lw - 100) / max(1, string_width(_lh3)));
                draw_text_transformed(_ph_x + 82, _py + 45, _lh3, _lh3_sc, _lh3_sc, 0);
            }

            // Right: Rotating Mercenary Board (4 candidates per page)
            var _tot_cands = array_length(_gm.facilities.available_hire_pilots);
            var _max_vis_hire = 5;
            var _tot_hire_pages = max(1, ceil(_tot_cands / _max_vis_hire));
            if (hire_pilot_page >= _tot_hire_pages) hire_pilot_page = max(0, _tot_hire_pages - 1);

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text_transformed(_ph_rx + 16, _ph_y + 36, "AVAILABLE FREE AGENTS (PAGE " + string(hire_pilot_page + 1) + "/" + string(_tot_hire_pages) + "):", 0.82, 0.82, 0);

            var _start_h = hire_pilot_page * _max_vis_hire;
            var _vis_c = min(_max_vis_hire, _tot_cands - _start_h);
            for (var h = 0; h < _vis_c; h++) {
                var _real_h = _start_h + h;
                var _cand = _gm.facilities.available_hire_pilots[_real_h];
                if (!is_struct(_cand)) continue;
                scr_pilot_ensure_stats(_cand);
                var _cy = _ph_y + 62 + h * 86;

                draw_set_color(make_color_rgb(16, 24, 34));
                draw_rectangle(_ph_rx + 14, _cy, _ph_rx + _ph_rw - 14, _cy + 78, false);
                draw_set_color(_cand.is_ace ? make_color_rgb(255, 215, 70) : make_color_rgb(45, 75, 110));
                draw_rectangle(_ph_rx + 14, _cy, _ph_rx + _ph_rw - 14, _cy + 78, true);

                var _cand_ref = variable_struct_get(_cand, "character_id") ?? (variable_struct_get(_cand, "id") ?? _cand);
                scr_draw_composite_portrait(_cand_ref, _ph_rx + 20, _cy + 10, 56, true, "");

                var _c_bonus = variable_struct_get(_cand, "signing_bonus") ?? (variable_struct_get(_cand, "bonus_hire") ?? 35000);
                var _disc = variable_struct_get(_cand, "referral_discount") ?? 0;
                var _disc_tag = (_disc > 0) ? " [-25% FRIEND]" : "";

                draw_set_color(_cand.is_ace ? make_color_rgb(255, 225, 80) : make_color_rgb(240, 210, 100));
                var _ch1 = _cand.name + " [" + string_upper(_cand.rank) + "]";
                var _ch1_sc = min(0.88, (_ph_rw - 235) / max(1, string_width(_ch1)));
                draw_text_transformed(_ph_rx + 86, _cy + 8, _ch1, _ch1_sc, _ch1_sc, 0);

                draw_set_color(c_white);
                var _ch2 = "GUN:" + string(_cand.gunnery) + "  REF:" + string(_cand.reflex) + "  RES:" + string(_cand.resolve) + "  |  " + string(_cand.salary_daily) + " Cr/d";
                var _ch2_sc = min(0.82, (_ph_rw - 235) / max(1, string_width(_ch2)));
                draw_text_transformed(_ph_rx + 86, _cy + 30, _ch2, _ch2_sc, _ch2_sc, 0);

                draw_set_color(make_color_rgb(100, 220, 255));
                var _ch3 = "Hire: " + string(_c_bonus) + " Cr" + _disc_tag + (_cand.is_ace ? (" | " + _cand.ace_perk) : "");
                var _ch3_sc = min(0.78, (_ph_rw - 235) / max(1, string_width(_ch3)));
                draw_text_transformed(_ph_rx + 86, _cy + 50, _ch3, _ch3_sc, _ch3_sc, 0);

                var _hbx = _ph_rx + _ph_rw - 144;
                var _hby = _cy + 20;
                var _hhov = (_mx >= _hbx && _mx <= _hbx + 122 && _my >= _hby && _my <= _hby + 36);
                if (_hhov && _click) {
                    if (_gm.spend_funds(_c_bonus)) {
                        array_push(_gm.facilities.roster_pilots, _cand);
                        array_delete(_gm.facilities.available_hire_pilots, _real_h, 1);
                        show_toast("HIRED: " + _cand.name + " [" + _cand.rank + "] joined your PMC!", c_lime);
                        scr_audio_play_ui("confirm");
                        break;
                    } else {
                        show_toast("NEED " + string(_c_bonus) + " Cr TO HIRE!", c_red);
                        scr_audio_play_ui("cancel");
                    }
                }
                scr_draw_snes_button(_hbx, _hby, 122, 36, "HIRE PILOT", _hhov, false, make_color_rgb(80, 235, 140));
            }

            // Paging Controls
            if (_tot_cands > _max_vis_hire) {
                var _pg_y = _ph_y + 528;
                var _p1_h = (hire_pilot_page > 0 && _mx >= _ph_rx + 14 && _mx <= _ph_rx + 154 && _my >= _pg_y && _my <= _pg_y + 30);
                var _p2_h = (hire_pilot_page < _tot_hire_pages - 1 && _mx >= _ph_rx + 166 && _mx <= _ph_rx + 306 && _my >= _pg_y && _my <= _pg_y + 30);
                if (_p1_h && _click) { hire_pilot_page--; scr_audio_play_ui("click"); }
                if (_p2_h && _click) { hire_pilot_page++; scr_audio_play_ui("click"); }
                scr_draw_snes_button(_ph_rx + 14, _pg_y, 140, 30, "< PREV PAGE", _p1_h, false, hire_pilot_page > 0 ? make_color_rgb(100, 215, 255) : make_color_rgb(70, 85, 100));
                scr_draw_snes_button(_ph_rx + 166, _pg_y, 140, 30, "NEXT PAGE >", _p2_h, false, hire_pilot_page < _tot_hire_pages - 1 ? make_color_rgb(100, 215, 255) : make_color_rgb(70, 85, 100));
            }
        }
    }
}

else if (active_tab == 2) {
    // 3 Subtabs: Contracts & Bounties (Doc 04), Fly-Off Procurement Trials (Doc 15), Commodity Trade Exchange (Doc 15)
    var _csub_w = floor((_pan_w - 48) / 3);
    var _csub_y = _pan_y + 8;
    var _csub_names = [
        "[1. CONTRACTS & BOUNTIES]",
        "[2. PROCUREMENT FLY-OFF TRIALS]",
        "[3. COMMODITY TRADE EXCHANGE]"
    ];
    for (var cst = 0; cst < 3; cst++) {
        var _csx = _pan_x + 30 + cst * (_csub_w + 14);
        var _cst_active = (contracts_subtab == cst);
        var _cst_hov = (_mx >= _csx && _mx <= _csx + _csub_w && _my >= _csub_y && _my <= _csub_y + 30);
        if (_cst_hov && _click) { contracts_subtab = cst; scr_audio_play_ui("click"); }

        draw_set_color(_cst_active ? make_color_rgb(25, 55, 88) : (_cst_hov ? make_color_rgb(18, 38, 60) : make_color_rgb(12, 20, 32)));
        draw_rectangle(_csx, _csub_y, _csx + _csub_w, _csub_y + 30, false);
        draw_set_color(_cst_active ? make_color_rgb(100, 220, 255) : make_color_rgb(45, 75, 110));
        draw_rectangle(_csx, _csub_y, _csx + _csub_w, _csub_y + 30, true);
        draw_set_color(_cst_active ? c_white : make_color_rgb(160, 190, 220));
        draw_text(_csx + 14, _csub_y + 7, _csub_names[cst]);
    }

    // =========================================================================
    // SUBTAB 0: STANDARD PROCUREMENT CONTRACTS & DELIVERIES (docs/04)
    // =========================================================================
    if (contracts_subtab == 0) {
        var _cb_x = _pan_x + 30;
        var _cb_y = _pan_y + 50;

        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text(_cb_x, _cb_y, "== FACTION CONTRACT BOARD & DELIVERIES ==");

        // I2: Contract Board Quick-Filter Buttons
        var _cf_btns = [
            { id: "ALL", lbl: "[ALL]" },
            { id: "HIGH_PAY", lbl: "[HIGH PAY]" },
            { id: "READY", lbl: "[READY]" }
        ];
        for (var cfi = 0; cfi < 3; cfi++) {
            var _cfb = _cf_btns[cfi];
            var _cfx = _cb_x + 430 + cfi * 108;
            var _cf_act = (contract_filter_mode == _cfb.id);
            var _cf_hov = (_mx >= _cfx && _mx <= _cfx + 102 && _my >= _cb_y - 3 && _my <= _cb_y + 19);
            if (_cf_hov && _click) { contract_filter_mode = _cfb.id; scr_audio_play_ui("select"); }
            scr_draw_snes_button(_cfx, _cb_y - 3, 102, 22, _cfb.lbl, _cf_hov, _cf_act, _cf_act ? make_color_rgb(80, 230, 150) : make_color_rgb(110, 180, 230));
        }

        // Pass M: Counter-Hegemony Bloc Status Badge in Contracts Header
        if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "counter_hegemony_bloc") && is_struct(obj_FactionManager.counter_hegemony_bloc) && obj_FactionManager.counter_hegemony_bloc.active) {
            var _chb = obj_FactionManager.counter_hegemony_bloc;
            var _bl_txt = "BLOC: ACTIVE (" + string(_chb.cohesion) + "%)" + (_chb.peace_truce_turns_left > 0 ? (" | TRUCE " + string(_chb.peace_truce_turns_left) + "T") : "");
            draw_set_color(make_color_rgb(255, 130, 95));
            draw_text_transformed(_cb_x + 764, _cb_y, _bl_txt, 0.76, 0.76, 0);
        }

        // Faction Standing Meters (Fitted cleanly into container)
        // BILATERAL RELATIONS MATRIX (12 PAIRS): Tracks inter-faction geopolitical standing across all active powers.
        if (instance_exists(obj_FactionManager)) {
            var _fm = obj_FactionManager;
            var _std_y = _cb_y + 24;
            var _f_list = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
            var _f_box_w = 170;
            var _f_gap = 10;
            for (var f = 0; f < 6; f++) {
                var _fid = _f_list[f];
                if (!variable_struct_exists(_fm.factions, _fid)) continue;
                var _finfo = variable_struct_get(_fm.factions, _fid);
                var _std = _fm.get_standing(_fid);
                var _fx = _cb_x + f * (_f_box_w + _f_gap);

                var _f_ai = variable_struct_get(_finfo, "ai_state") ?? "PEACE";
                var _is_desp = (_f_ai == "DESPERATE");
                var _is_win = (_f_ai == "WINNING");
                var _is_war = (_f_ai == "STANDARD_WAR");

                // Diplomatic Audience VN Trigger: Reactive Dynamic Audience (Doc 52)
                var _f_box_hov = (_mx >= _fx && _mx <= _fx + _f_box_w && _my >= _std_y && _my <= _std_y + 54);
                if (_f_box_hov && _click) {
                    scr_vn_start_dynamic_audience(_fid);
                    scr_audio_play_ui("confirm");
                }

                var _box_bg = _is_desp ? make_color_rgb(38, 14, 18) : (_is_win ? make_color_rgb(34, 30, 12) : make_color_rgb(14, 20, 28));
                var _box_brd = _is_desp ? make_color_rgb(255, 60, 60) : (_is_win ? make_color_rgb(255, 215, 80) : (_is_war ? make_color_rgb(220, 80, 80) : make_color_rgb(40, 65, 95)));

                draw_set_color(_box_bg);
                draw_rectangle(_fx, _std_y, _fx + _f_box_w, _std_y + 54, false);
                draw_set_color(_box_brd);
                draw_rectangle(_fx, _std_y, _fx + _f_box_w, _std_y + 54, true);

                var _is_dorm = (variable_struct_get(_finfo, "is_dormant") ?? false);
                var _f_disp_name = _is_dorm ? "[SECTOR 0]" : _finfo.short_name;

                // AI Brain Status Tag
                var _ai_tag = _is_dorm ? "[DORMANT]" : "[PEACE]";
                var _ai_col = _is_dorm ? make_color_rgb(255, 80, 80) : make_color_rgb(100, 220, 255);
                if (!_is_dorm) {
                    if (_is_desp) { _ai_tag = "[CRIT +100%]"; _ai_col = make_color_rgb(255, 60, 60); }
                    else if (_is_win) { _ai_tag = "[DOMINANT]"; _ai_col = make_color_rgb(255, 215, 80); }
                    else if (_is_war) { _ai_tag = "[WAR]"; _ai_col = make_color_rgb(255, 100, 100); }
                }

                var _tag_sc = 0.68;
                var _tag_w = string_width(_ai_tag) * _tag_sc;
                var _max_fname_w = max(40, _f_box_w - _tag_w - 20);
                var _fname_sc = min(0.82, _max_fname_w / max(1, string_width(_f_disp_name)));

                draw_set_color(_is_dorm ? make_color_rgb(255, 80, 80) : make_color_rgb(240, 210, 100));
                draw_text_transformed(_fx + 8, _std_y + 6, _f_disp_name, _fname_sc, _fname_sc, 0);

                draw_set_color(_ai_col);
                draw_text_transformed(_fx + _f_box_w - _tag_w - 6, _std_y + 7, _ai_tag, _tag_sc, _tag_sc, 0);

                var _std_col = _is_dorm ? make_color_rgb(180, 80, 80) : ((_std > 20) ? c_lime : ((_std < -10) ? c_red : make_color_rgb(240, 200, 80)));
                draw_set_color(_std_col);
                var _std_str = _is_dorm ? "Status: CLASSIFIED" : ("Standing: " + string(_std));
                draw_text_transformed(_fx + 8, _std_y + 22, _std_str, 0.80, 0.80, 0);

                draw_set_color(_is_dorm ? make_color_rgb(200, 70, 70) : (_is_desp ? make_color_rgb(255, 180, 180) : make_color_rgb(160, 190, 220)));
                var _f_rival = variable_struct_exists(_finfo, "primary_enemy_id") ? format_display_label(_finfo.primary_enemy_id) : "None";
                var _posture_txt = _is_dorm ? "Crypt Telemetry" : (_is_desp ? "+100% Bailout" : ("Arch-Rival: " + _f_rival));
                var _pt_sc = min(0.75, (_f_box_w - 16) / max(1, string_width(_posture_txt)));
                draw_text_transformed(_fx + 8, _std_y + 36, _posture_txt, _pt_sc, _pt_sc, 0);
            }

            // Available Contracts & Dynamic Active Contracts Queue
            var _c_disp_y = _std_y + 64;
            var _cw = _pan_w - 60; // 1070 px (strictly within container)

            // 1. Available Contracts & Player Alignment
            var _align_lbl = variable_instance_exists(_fm, "get_player_alignment_summary") ? _fm.get_player_alignment_summary() : "INDEPENDENT MERCENARY";
            var _al_hdr = "ALIGNMENT: [" + _align_lbl + "] // CONTRACTS:";
            var _al_sc = min(0.92, 466 / max(1, string_width(_al_hdr)));
            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text_transformed(_cb_x, _c_disp_y, _al_hdr, _al_sc, _al_sc, 0);

            // E3: Priority Alloy Bounty Strip on Contract Board
            if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_alloy_bounty") && is_struct(obj_GameManager.active_alloy_bounty)) {
                var _ab2 = obj_GameManager.active_alloy_bounty;
                var _abx1 = _cb_x + 480;
                var _aby1 = _c_disp_y - 4;
                var _abx2 = _cb_x + _cw;
                var _aby2 = _aby1 + 24;
                draw_set_color(_ab2.fulfilled ? make_color_rgb(16, 36, 24) : make_color_rgb(38, 28, 14));
                draw_rectangle(_abx1, _aby1, _abx2, _aby2, false);
                draw_set_color(_ab2.fulfilled ? make_color_rgb(80, 220, 140) : make_color_rgb(255, 200, 60));
                draw_rectangle(_abx1, _aby1, _abx2, _aby2, true);
                draw_set_color(_ab2.fulfilled ? make_color_rgb(120, 255, 160) : make_color_rgb(255, 225, 120));
                var _b2_lbl = _ab2.fulfilled
                    ? ("ALLOY BOUNTY DONE (" + _ab2.faction_name + ")")
                    : ("BOUNTY: 2x [" + format_display_label(_ab2.req_trait) + "] -> +48k Cr");
                var _dl2_w = 142;
                var _dl2_x = _abx2 - _dl2_w - 4;
                var _b2_sc = min(0.84, (_dl2_x - _abx1 - 16) / max(1, string_width(_b2_lbl)));
                draw_text_transformed(_abx1 + 8, _aby1 + 4, _b2_lbl, _b2_sc, _b2_sc, 0);
                if (!_ab2.fulfilled) {
                    var _has_m2 = !is_undefined(obj_GameManager.find_matching_bounty_alloy(_ab2.req_trait));
                    var _dl2_hov = (_mx >= _dl2_x && _mx <= _dl2_x + _dl2_w && _my >= _aby1 + 2 && _my <= _aby2 - 2);
                    if (_dl2_hov && _click) {
                        if (_has_m2 && obj_GameManager.fulfill_alloy_bounty()) {
                            scr_audio_play_ui("confirm");
                            show_toast("BOUNTY DELIVERED: +" + string(_ab2.reward_cr) + " Cr & +" + string(_ab2.reward_standing) + " Standing!", c_lime);
                        } else {
                            scr_audio_play_ui("cancel");
                            show_toast("COOK 2x [" + format_display_label(_ab2.req_trait) + "] INGOTS IN R&D FORGE!", c_red);
                        }
                    }
                    scr_draw_snes_button(_dl2_x, _aby1 + 2, _dl2_w, 20, _has_m2 ? ">> DELIVER 2x <<" : "[NEED 2x TRAIT]", _dl2_hov, false, _has_m2 ? make_color_rgb(80, 220, 140) : make_color_rgb(130, 110, 80));
                }
            }
            
            var _filtered_contracts = [];
            for (var fci = 0; fci < array_length(_fm.available_contracts); fci++) {
                var _fc_item = _fm.available_contracts[fci];
                var _fc_pay = variable_struct_exists(_fc_item, "reward_credits") ? _fc_item.reward_credits : 0;
                var _fc_rdy = true;
                if (contract_filter_mode == "HIGH_PAY" && _fc_pay < 150000) _fc_rdy = false;
                if (contract_filter_mode == "READY" && instance_exists(obj_GameManager) && variable_struct_exists(_fc_item, "req_units")) {
                    _fc_rdy = (array_length(obj_GameManager.inventory.deployable_mechs) >= _fc_item.req_units);
                }
                if (_fc_rdy) array_push(_filtered_contracts, _fc_item);
            }
            var _endless_on = (instance_exists(obj_GameManager) && obj_GameManager.campaign_victory_claimed && campaign_endless_mode);
            var _avail_cnt = min((_endless_on ? 3 : 4), array_length(_filtered_contracts));
            var _c_card_h = 66;
            var _c_card_gap = 5;
            for (var ac = 0; ac < _avail_cnt; ac++) {
                var _cnt = _filtered_contracts[ac];
                var _cy = _c_disp_y + 26 + ac * (_c_card_h + _c_card_gap);

                draw_set_color(make_color_rgb(12, 18, 26));
                draw_rectangle(_cb_x, _cy, _cb_x + _cw, _cy + _c_card_h, false);
                draw_set_color(make_color_rgb(35, 60, 90));
                draw_rectangle(_cb_x, _cy, _cb_x + _cw, _cy + _c_card_h, true);

                draw_set_color(make_color_rgb(255, 215, 80));
                draw_text_transformed(_cb_x + 12, _cy + 6, _cnt.title, 0.88, 0.88, 0);
                draw_set_color(make_color_rgb(160, 190, 220));
                draw_text_ext_transformed(_cb_x + 12, _cy + 24, _cnt.briefing, 13, floor((_cw - 140) / 0.78), 0.78, 0.78, 0);

                var _c_theater = variable_struct_exists(_cnt, "theater") ? string_upper(_cnt.theater) : ((string_pos("ORBIT", string_upper(_cnt.title + _cnt.briefing)) > 0 || string_pos("COLONY", string_upper(_cnt.title + _cnt.briefing)) > 0) ? "SPACE" : ((string_pos("CANAL", string_upper(_cnt.title + _cnt.briefing)) > 0 || string_pos("SEA", string_upper(_cnt.title + _cnt.briefing)) > 0) ? "WATER" : "LAND"));
                draw_set_color(make_color_rgb(100, 255, 140));
                draw_text_transformed(_cb_x + 12, _cy + 50, "[" + _c_theater + "] Payout: " + string(_cnt.payout_credits) + " Cr | Standing: +" + string(_cnt.reputation_gain) + " | Deadline: " + string(_cnt.deadline_days) + " Days", 0.82, 0.82, 0);

                // Accept Button
                var _ab_w = 110;
                var _ab_h = 36;
                var _ab_x = _cb_x + _cw - _ab_w - 12;
                var _ab_y = _cy + 16;
                var _ab_hov = (_mx >= _ab_x && _mx <= _ab_x + _ab_w && _my >= _ab_y && _my <= _ab_y + _ab_h);
                scr_draw_snes_button(_ab_x, _ab_y, _ab_w, _ab_h, "[ACCEPT]", _ab_hov, false, make_color_rgb(60, 240, 120));
                if (_ab_hov && _click) {
                    _fm.accept_contract(_cnt.id);
                    break;
                }
            }

            // 2. Active Contracts Queue (Drawn DYNAMICALLY below available contracts with zero overlap)
            var _act_y = _c_disp_y + 26 + _avail_cnt * (_c_card_h + _c_card_gap) + 12;
            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_cb_x, _act_y, "ACTIVE CONTRACT COMMITMENTS (ACCEPTED):");
            if (array_length(_fm.active_contracts) == 0) {
                draw_set_color(make_color_rgb(140, 160, 180));
                draw_text_transformed(_cb_x, _act_y + 20, "No contracts currently accepted. Accept offerings above to deploy resources!", 0.84, 0.84, 0);
            } else {
                for (var act = 0; act < min(2, array_length(_fm.active_contracts)); act++) {
                    if (act >= array_length(_fm.active_contracts)) break;
                    var _acnt = _fm.active_contracts[act];
                    var _acy = _act_y + 20 + act * 66;

                    draw_set_color(make_color_rgb(14, 22, 32));
                    draw_rectangle(_cb_x, _acy, _cb_x + _cw, _acy + 58, false);
                    draw_set_color(make_color_rgb(45, 75, 110));
                    draw_rectangle(_cb_x, _acy, _cb_x + _cw, _acy + 58, true);

                    draw_set_color(make_color_rgb(255, 215, 80));
                    draw_text_transformed(_cb_x + 12, _acy + 6, string(_acnt.title ?? "Contract") + " [FACTION: " + string(_acnt.faction_name ?? "Independent") + "]", 0.88, 0.88, 0);
                    draw_set_color(c_white);
                    draw_text_transformed(_cb_x + 12, _acy + 26, "Remaining: " + string(_acnt.days_remaining) + " Days | Payout: " + string(_acnt.payout_credits) + " Cr", 0.82, 0.82, 0);

                    // Deliver / Launch Sortie Button (Game Master Wiring: Sortie contracts launch rm_combat!)
                    var _ful_w = 148;
                    var _ful_h = 34;
                    var _ful_x = _cb_x + _cw - _ful_w - 12;
                    var _ful_y = _acy + 12;
                    var _ful_hov = (_mx >= _ful_x && _mx <= _ful_x + _ful_w && _my >= _ful_y && _my <= _ful_y + _ful_h);
                    var _ctype = variable_struct_get(_acnt, "type") ?? "";
                    var _is_sortie_cnt = (_ctype == "ESCORT_SORTIE" || _ctype == "INTERCEPTION_SORTIE");
                    scr_draw_snes_button(_ful_x, _ful_y, _ful_w, _ful_h, _is_sortie_cnt ? "[LAUNCH SORTIE]" : "[FULFILL ORDER]", _ful_hov, false, _is_sortie_cnt ? make_color_rgb(255, 195, 70) : make_color_rgb(80, 255, 140));
                    if (_ful_hov && _click) {
                        if (_is_sortie_cnt && room_exists(rm_combat) && instance_exists(obj_GameManager)) {
                            obj_GameManager.active_combat_context = {
                                contract_id: _acnt.id,
                                sector_id: "",
                                sector_name: string(_acnt.title ?? "Contract Sortie"),
                                region: "SPACE",
                                subregion: "Contract Zone",
                                controlling_faction: string(_acnt.faction ?? "faction_a"),
                                defense_rating: 50,
                                garrison_unit: "Raider Patrol",
                                is_invasion: true,
                                is_contract: true,
                                mission_objective: (_ctype == "ESCORT_SORTIE") ? "ESCORT" : "ELIMINATE"
                            };
                            scr_audio_play_ui("confirm");
                            if (_is_sortie_cnt && string(_acnt.faction ?? "") != "pmc" && variable_instance_exists(obj_GameManager, "flag_bond_conflict_of_interest")) {
                                obj_GameManager.flag_bond_conflict_of_interest(string(_acnt.faction ?? "faction_a"));
                            }
                            room_goto(rm_combat);
                            break;
                        } else {
                            _fm.fulfill_contract(_acnt.id);
                            break;
                        }
                    }
                }
            }

            // Pass M: Victory-Path Endless Contract Banner (RECONSTRUCTION / ANTITRUST_DEFENSE / VOID_ANOMALY)
            if (_endless_on && instance_exists(obj_GameManager)) {
                var _gm_en = obj_GameManager;
                if (_gm_en.post_victory_contract_mode == "") {
                    if (_gm_en.campaign_victory_path == "WARLORD") _gm_en.post_victory_contract_mode = "RECONSTRUCTION";
                    else if (_gm_en.campaign_victory_path == "MONOPOLIST") _gm_en.post_victory_contract_mode = "ANTITRUST_DEFENSE";
                    else _gm_en.post_victory_contract_mode = "VOID_ANOMALY";
                }
                var _em = _gm_en.post_victory_contract_mode;
                var _eb_y = _pan_y + _pan_h - 68;
                var _eb_col = (_em == "RECONSTRUCTION") ? make_color_rgb(255, 130, 80) : ((_em == "ANTITRUST_DEFENSE") ? make_color_rgb(255, 215, 75) : make_color_rgb(185, 120, 255));
                draw_set_color(make_color_rgb(16, 24, 36));
                draw_rectangle(_cb_x, _eb_y, _cb_x + _cw, _eb_y + 56, false);
                draw_set_color(_eb_col);
                draw_rectangle(_cb_x, _eb_y, _cb_x + _cw, _eb_y + 56, true);
                var _em_title = (_em == "RECONSTRUCTION") ? "ENDLESS OP [RECONSTRUCTION]: PACIFY MARS INSURGENT CELLS (+220k Cr & +4x Rare Alloy)" : ((_em == "ANTITRUST_DEFENSE") ? "ENDLESS OP [ANTITRUST_DEFENSE]: DEFEND ROYALTY CHARTER (+180k Cr or Lobby 120k Cr)" : "ENDLESS OP [VOID_ANOMALY]: OUROBOROS REMNANT BOSS SORTIE (+250k Cr & Tier-5 Dopant)");
                draw_set_color(_eb_col);
                draw_text_transformed(_cb_x + 12, _eb_y + 8, _em_title, 0.78, 0.78, 0);
                draw_set_color(make_color_rgb(180, 215, 240));
                draw_text_transformed(_cb_x + 12, _eb_y + 30, "Victory Path: " + string(_gm_en.campaign_victory_path) + "  |  Endless Ops Completed: " + string(_gm_en.endless_contracts_completed), 0.74, 0.74, 0);

                var _el_x = _cb_x + _cw - 210;
                var _el_hov = (_mx >= _el_x && _mx <= _el_x + 196 && _my >= _eb_y + 12 && _my <= _eb_y + 44);
                if (_el_hov && _click && room_exists(rm_combat)) {
                    var _e_sec = (_em == "RECONSTRUCTION") ? "mars_marineris_rift" : ((_em == "ANTITRUST_DEFENSE") ? "space_kepler_haven" : "mars_olympus_caldera");
                    var _e_fac = (_em == "RECONSTRUCTION") ? "faction_c" : ((_em == "ANTITRUST_DEFENSE") ? "faction_a" : "faction_f");
                    _gm_en.active_combat_context = {
                        sector_id: _e_sec,
                        sector_name: "ENDLESS // " + _em,
                        region: (_em == "ANTITRUST_DEFENSE") ? "SPACE" : "MARS",
                        subregion: "POST-WAR THEATER",
                        controlling_faction: _e_fac,
                        defense_rating: (_em == "VOID_ANOMALY") ? 85 : 75,
                        garrison_unit: (_em == "VOID_ANOMALY") ? "Ouroboros Remnant" : "Post-War Vanguard",
                        is_invasion: true,
                        endless_mode: _em,
                        mission_objective: "ELIMINATE"
                    };
                    if (_e_fac != "pmc" && variable_instance_exists(_gm_en, "flag_bond_conflict_of_interest")) {
                        _gm_en.flag_bond_conflict_of_interest(_e_fac);
                    }
                    scr_audio_play_ui("confirm");
                    room_goto(rm_combat);
                }
                scr_draw_snes_button(_el_x, _eb_y + 12, 196, 32, ">> LAUNCH ENDLESS OP <<", _el_hov, false, _eb_col);

                if (_em == "ANTITRUST_DEFENSE") {
                    var _al_x = _el_x - 196;
                    var _al_hov = (_mx >= _al_x && _mx <= _al_x + 186 && _my >= _eb_y + 12 && _my <= _eb_y + 44);
                    if (_al_hov && _click) {
                        if (_gm_en.spend_funds(120000)) {
                            _fm.modify_standing("faction_a", 10);
                            _gm_en.endless_contracts_completed += 1;
                            _gm_en.antitrust_threat_pending = false;
                            scr_audio_play_ui("confirm");
                            show_toast("ANTITRUST LOBBYING SETTLED (-120k Cr, Royalty Tier Preserved & +10 Rep)!", c_lime);
                        } else {
                            scr_audio_play_ui("cancel");
                            show_toast("NEED 120,000 Cr FOR ANTITRUST LOBBYING!", c_red);
                        }
                    }
                    scr_draw_snes_button(_al_x, _eb_y + 12, 186, 32, "[LOBBY -120k Cr]", _al_hov, false, make_color_rgb(90, 225, 165));
                }
            } else if (!_endless_on && instance_exists(obj_GameManager) && (obj_GameManager.timeline_era >= 4 || obj_GameManager.current_turn >= 100 || (variable_instance_exists(obj_GameManager, "crisis_triggered") && obj_GameManager.crisis_triggered)) && !(variable_instance_exists(obj_GameManager, "crisis_defeated") && obj_GameManager.crisis_defeated)) {
                var _apx_y = _pan_y + _pan_h - 68;
                var _apx_col = make_color_rgb(255, 95, 120);
                draw_set_color(make_color_rgb(24, 12, 20));
                draw_rectangle(_cb_x, _apx_y, _cb_x + _cw, _apx_y + 56, false);
                draw_set_color(_apx_col);
                draw_rectangle(_cb_x, _apx_y, _cb_x + _cw, _apx_y + 56, true);
                draw_set_color(_apx_col);
                draw_text_transformed(_cb_x + 12, _apx_y + 8, "APEX CRISIS ALERT: DEUS-MACHINA OUROBOROS PRIME DETECTED", 0.80, 0.80, 0);
                draw_set_color(make_color_rgb(220, 190, 205));
                draw_text_transformed(_cb_x + 12, _apx_y + 30, "Intercept the Era 4 Superweapon Boss (+500,000 Cr & Savior of Sol Victory Path).", 0.74, 0.74, 0);

                var _apx_btn_w = 210;
                var _apx_btn_x = _cb_x + _cw - _apx_btn_w - 10;
                var _apx_hov = (_mx >= _apx_btn_x && _mx <= _apx_btn_x + _apx_btn_w && _my >= _apx_y + 12 && _my <= _apx_y + 44);
                if (_apx_hov && _click) {
                    launch_crisis_boss_sortie();
                }
                scr_draw_snes_button(_apx_btn_x, _apx_y + 12, _apx_btn_w, 32, "APEX CRISIS [K]", _apx_hov, false, _apx_col);
            }
        }
    }

    // =========================================================================
    // SUBTAB 1: FLY-OFF PROCUREMENT TRIALS & DOCTRINE REPLACEMENT (docs/15)
    // =========================================================================
    else if (contracts_subtab == 1) {
        var _tr_x = _pan_x + 30;
        var _tr_y = _pan_y + 44;

        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text(_tr_x, _tr_y, "== FACTION PROCUREMENT TRIALS & FLY-OFF ARENA ==");
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text(_tr_x, _tr_y + 18, "Submit custom mobile suits to competitive fly-offs to outperform incumbents, replace doctrines, and earn royalties.");

        if (instance_exists(obj_FactionManager) && instance_exists(obj_GameManager)) {
            var _fm = obj_FactionManager;
            _gm = obj_GameManager;
            var _mpc = _fm.mass_production_contracts;
            var _f_list = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
            var _f_card_w = 170;
            var _f_card_h = 135;
            var _f_gap = 10;

            // 1. The 6 Target Faction Cards (Fitted within container)
            for (var fc = 0; fc < 6; fc++) {
                var _fid = _f_list[fc];
                if (!variable_struct_exists(_mpc, _fid)) continue;
                var _mp = variable_struct_get(_mpc, _fid);
                var _std = _fm.get_standing(_fid);
                var _card_x = _tr_x + fc * (_f_card_w + _f_gap);
                var _card_y = _tr_y + 40;
                var _is_sel = (trial_selected_faction == _fid);
                var _c_hov = (_mx >= _card_x && _mx <= _card_x + _f_card_w && _my >= _card_y && _my <= _card_y + _f_card_h);
                if (_c_hov && _click) {
                    trial_selected_faction = _fid;
                    trial_last_result = undefined;
                    trial_phase_results = undefined;
                    trial_phase = 0;
                }

                draw_set_color(make_color_rgb(14, 20, 28));
                draw_rectangle(_card_x, _card_y, _card_x + _f_card_w, _card_y + _f_card_h, false);
                draw_set_color(_is_sel ? make_color_rgb(255, 215, 80) : (_mp.replaced ? make_color_rgb(60, 220, 120) : make_color_rgb(45, 75, 110)));
                draw_rectangle(_card_x, _card_y, _card_x + _f_card_w, _card_y + _f_card_h, true);

                var _fc_max_w = _f_card_w - 16;
                var _is_dorm = (variable_struct_get(variable_struct_get(_fm.factions, _fid), "is_dormant") ?? false);
                var _card_title = _is_dorm ? "[SECTOR 0 CRYPT]" : (variable_struct_get(_fm.factions, _fid).short_name);
                draw_set_color(_is_dorm ? make_color_rgb(255, 80, 80) : make_color_rgb(240, 215, 100));
                var _ct_sc = min(0.88, _fc_max_w / max(1, string_width(_card_title)));
                draw_text_transformed(_card_x + 8, _card_y + 8, _card_title, _ct_sc, _ct_sc, 0);

                var _std_col = _is_dorm ? make_color_rgb(180, 80, 80) : ((_std >= 20) ? c_lime : ((_std < -10) ? c_red : c_yellow));
                draw_set_color(_std_col);
                var _st_txt = _is_dorm ? "Standing: ???" : ("Standing: " + string(_std));
                var _st_sc_c = min(0.82, _fc_max_w / max(1, string_width(_st_txt)));
                draw_text_transformed(_card_x + 8, _card_y + 26, _st_txt, _st_sc_c, _st_sc_c, 0);

                if (_is_dorm) {
                    draw_set_color(make_color_rgb(255, 60, 60));
                    draw_text_transformed(_card_x + 8, _card_y + 46, "Tender: LOCKED", 0.78, 0.78, 0);
                    draw_set_color(make_color_rgb(180, 180, 180));
                    draw_text_transformed(_card_x + 8, _card_y + 66, "Sub-Basalt Silo", 0.74, 0.74, 0);
                    draw_text_transformed(_card_x + 8, _card_y + 84, "Sister Ark 07", 0.74, 0.74, 0);
                } else if (_mp.replaced) {
                    draw_set_color(make_color_rgb(60, 240, 120));
                    draw_text_transformed(_card_x + 8, _card_y + 46, "[DOCTRINE SET]", 0.78, 0.78, 0);
                    draw_set_color(make_color_rgb(100, 255, 160));
                    var _r1t = "Royalty: +" + string(_mp.royalty_per_turn) + " Cr";
                    var _r2t = "Earned: " + string(_mp.cumulative_royalties_paid) + " Cr";
                    draw_text_transformed(_card_x + 8, _card_y + 66, _r1t, min(0.76, _fc_max_w / max(1, string_width(_r1t))), min(0.76, _fc_max_w / max(1, string_width(_r1t))), 0);
                    draw_text_transformed(_card_x + 8, _card_y + 84, _r2t, min(0.76, _fc_max_w / max(1, string_width(_r2t))), min(0.76, _fc_max_w / max(1, string_width(_r2t))), 0);
                } else {
                    draw_set_color(make_color_rgb(240, 160, 50));
                    var _inc_t = "Inc: " + _mp.baseline_suit_name;
                    var _inc_sc = min(0.78, _fc_max_w / max(1, string_width(_inc_t)));
                    draw_text_transformed(_card_x + 8, _card_y + 46, _inc_t, _inc_sc, _inc_sc, 0);
                    draw_set_color(make_color_rgb(80, 220, 255));
                    var _b_t = "Bounty: +" + string(_mp.licensing_bounty / 1000) + "k";
                    var _r_t = "Royalty: +" + string(_mp.royalty_per_turn / 1000) + "k/t";
                    draw_text_transformed(_card_x + 8, _card_y + 66, _b_t, min(0.78, _fc_max_w / max(1, string_width(_b_t))), min(0.78, _fc_max_w / max(1, string_width(_b_t))), 0);
                    draw_text_transformed(_card_x + 8, _card_y + 84, _r_t, min(0.78, _fc_max_w / max(1, string_width(_r_t))), min(0.78, _fc_max_w / max(1, string_width(_r_t))), 0);
                }

                var _liaison = variable_instance_exists(_fm, "get_active_faction_liaison") ? _fm.get_active_faction_liaison(_fid) : undefined;
                var _l_txt = (!is_undefined(_liaison) && is_struct(_liaison)) ? ("T" + string(_liaison.tier) + ": " + _liaison.name) : "";
                var _role_txt = (variable_struct_exists(_mp, "adopted_role") && _mp.adopted_role != "") ? (" [" + string_copy(_mp.adopted_role, 1, 4) + "]") : "";

                draw_set_color(_is_sel ? make_color_rgb(255, 215, 80) : make_color_rgb(140, 170, 200));
                var _lr_txt = _l_txt + _role_txt;
                var _lr_sc = min(0.70, _fc_max_w / max(1, string_width(_lr_txt)));
                draw_text_transformed(_card_x + 8, _card_y + 100, _lr_txt, _lr_sc, _lr_sc, 0);
                var _sel_btn_txt = _is_sel ? ">> SELECTED <<" : "[CLICK TO SELECT]";
                var _sb_sc = min(0.76, _fc_max_w / max(1, string_width(_sel_btn_txt)));
                draw_text_transformed(_card_x + 8, _card_y + 115, _sel_btn_txt, _sb_sc, _sb_sc, 0);
            }

            // 2. Candidate Selection (Left Column) vs Fly-Off Arena (Right Column) - Total 1070px
            var _arena_y = _tr_y + 185;
            var _col1_w = 340;
            var _col2_x = _tr_x + _col1_w + 20;
            var _col2_w = 710;
            var _arena_h = 425;

            // Left Box: Hangar Mobile Suits
            draw_set_color(make_color_rgb(10, 16, 24));
            draw_rectangle(_tr_x, _arena_y, _tr_x + _col1_w, _arena_y + _arena_h, false);
            draw_set_color(make_color_rgb(35, 60, 90));
            draw_rectangle(_tr_x, _arena_y, _tr_x + _col1_w, _arena_y + _arena_h, true);

            draw_set_color(make_color_rgb(255, 215, 80));
            draw_text(_tr_x + 12, _arena_y + 10, "CERTIFIED BLUEPRINTS & HANGAR MECHS:");

            // Module 1: Combine Hangar 3.0 Certified Blueprints (with locked Grade bonus) + Deployable Mechs
            var _mechs = [];
            if (variable_instance_exists(_gm, "certified_blueprints") && is_array(_gm.certified_blueprints)) {
                for (var cbi = 0; cbi < array_length(_gm.certified_blueprints); cbi++) {
                    var _cb = _gm.certified_blueprints[cbi];
                    if (!is_struct(_cb)) continue;
                    var _cb_g = string_upper(string(variable_struct_get(_cb, "locked_grade") ?? "B"));
                    array_push(_mechs, {
                        name: _cb.name,
                        blueprint_id: variable_struct_get(_cb, "id") ?? ("cert_" + string(cbi)),
                        locked_grade: _cb_g,
                        quality_grade: _cb_g,
                        is_certified_bp: true,
                        sprite_asset: variable_struct_get(_cb, "sprite_asset") ?? -1,
                        armor_rating: variable_struct_get(_cb, "armor_rating") ?? 750,
                        power_output: variable_struct_get(_cb, "power_output") ?? 12,
                        speed: variable_struct_get(_cb, "speed") ?? 65,
                        combat_rating: variable_struct_get(_cb, "combat_rating") ?? 520,
                        cost_cr: variable_struct_get(_cb, "cost_cr") ?? 160000,
                        status: "CERTIFIED [" + _cb_g + "]"
                    });
                }
            }
            for (var dmi = 0; dmi < array_length(_gm.inventory.deployable_mechs); dmi++) {
                array_push(_mechs, _gm.inventory.deployable_mechs[dmi]);
            }

            if (array_length(_mechs) == 0) {
                draw_set_color(make_color_rgb(160, 180, 200));
                draw_text(_tr_x + 12, _arena_y + 36, "No blueprints or suits yet! Build in Hangar.");
            } else {
                for (var m = 0; m < min(5, array_length(_mechs)); m++) {
                    var _mitem = _mechs[m];
                    var _my_box = _arena_y + 34 + m * 76;
                    var _m_sel = (trial_selected_mech_idx == m);
                    var _m_hov = (_mx >= _tr_x + 8 && _mx <= _tr_x + _col1_w - 8 && _my >= _my_box && _my <= _my_box + 70);
                    if (_m_hov && _click) {
                        trial_selected_mech_idx = m;
                        trial_last_result = undefined;
                        trial_phase_results = undefined;
                        trial_phase = 0;
                    }

                    var _is_cert_it = (variable_struct_exists(_mitem, "is_certified_bp") && _mitem.is_certified_bp);
                    draw_set_color(_m_sel ? make_color_rgb(20, 50, 75) : (_m_hov ? make_color_rgb(16, 32, 48) : make_color_rgb(12, 18, 26)));
                    draw_rectangle(_tr_x + 8, _my_box, _tr_x + _col1_w - 8, _my_box + 70, false);
                    draw_set_color(_m_sel ? make_color_rgb(100, 220, 255) : (_is_cert_it ? make_color_rgb(220, 180, 60) : make_color_rgb(40, 65, 95)));
                    draw_rectangle(_tr_x + 8, _my_box, _tr_x + _col1_w - 8, _my_box + 70, true);

                    draw_set_color(_m_sel ? make_color_rgb(255, 220, 100) : (_is_cert_it ? make_color_rgb(255, 225, 120) : c_white));
                    var _m_hdr = (_is_cert_it ? "[CERT] " : "") + _mitem.name;
                    var _m_hsc = min(0.92, (_col1_w - 28) / max(1, string_width(_m_hdr)));
                    draw_text_transformed(_tr_x + 14, _my_box + 6, _m_hdr, _m_hsc, _m_hsc, 0);
                    var _ped_badge = "UNTESTED";
                    var _ped_bonus = 0.0;
                    if (variable_struct_exists(_mitem, "combat_pedigree") && is_struct(_mitem.combat_pedigree)) {
                        _ped_badge = variable_struct_get(_mitem.combat_pedigree, "pedigree_rating") ?? "UNTESTED";
                        _ped_bonus = variable_struct_get(_mitem.combat_pedigree, "telemetry_bonus") ?? 0.0;
                    }
                    draw_set_color((_is_cert_it || _ped_bonus > 0) ? make_color_rgb(255, 215, 80) : make_color_rgb(140, 160, 180));
                    var _m_stat = string(variable_struct_get(_mitem, "status") ?? "READY");
                    var _m_lgrd = string(variable_struct_get(_mitem, "locked_grade") ?? (variable_struct_get(_mitem, "quality_grade") ?? "B"));
                    var _sub_l = _is_cert_it ? ("Locked Grade: " + _m_lgrd + " | Royalty Multiplier Ready") : ("Pedigree: " + _ped_badge + ((_ped_bonus > 0) ? " (+" + string(_ped_bonus) + " pts)" : "") + " | " + _m_stat);
                    var _sub_sc = min(0.84, (_col1_w - 28) / max(1, string_width(_sub_l)));
                    draw_text_transformed(_tr_x + 14, _my_box + 25, _sub_l, _sub_sc, _sub_sc, 0);
                    draw_set_color(make_color_rgb(80, 220, 140));
                    var _m_arm = variable_struct_get(_mitem, "armor_rating") ?? 700;
                    var _m_pwr = variable_struct_get(_mitem, "power_output") ?? (variable_struct_get(_mitem, "net_power") ?? 25);
                    var _m_spd = variable_struct_get(_mitem, "speed") ?? (variable_struct_get(_mitem, "boost_speed") ?? 55);
                    var _m_cr  = variable_struct_get(_mitem, "combat_rating") ?? 50;
                    var _st_l = "Armor: " + string(_m_arm) + " | Out: +" + string(_m_pwr) + " MW | Spd: " + string(_m_spd) + " | RATING: " + string(_m_cr);
                    var _st_sc = min(0.82, (_col1_w - 28) / max(1, string_width(_st_l)));
                    draw_text_transformed(_tr_x + 14, _my_box + 45, _st_l, _st_sc, _st_sc, 0);
                }
            }

            // Right Box: 4-Phase Fly-Off Tournament Arena & Fleet Adoption Lifecycle (docs/26)
            var _cur_mp = variable_struct_get(_mpc, trial_selected_faction);
            var _is_adopted = (!is_undefined(_cur_mp) && _cur_mp.replaced);
            var _inc = _fm.get_incumbent_specs(trial_selected_faction);
            var _cur_cand = (trial_selected_mech_idx >= 0 && trial_selected_mech_idx < array_length(_mechs)) ? _mechs[trial_selected_mech_idx] : undefined;

            draw_set_color(make_color_rgb(10, 16, 24));
            draw_rectangle(_col2_x, _arena_y, _col2_x + _col2_w, _arena_y + _arena_h, false);
            draw_set_color(make_color_rgb(35, 60, 90));
            draw_rectangle(_col2_x, _arena_y, _col2_x + _col2_w, _arena_y + _arena_h, true);

            // Top Header: Title + Adoption & Candidate Pool Toggles
            var _pb_hdr_w = _col2_w - 245;
            var _pb_hdr = "PROCUREMENT BUREAU: " + _inc.faction_name;
            var _pb_hsc = min(0.88, _pb_hdr_w / max(1, string_width(_pb_hdr)));
            draw_set_color(make_color_rgb(255, 215, 80));
            draw_text_transformed(_col2_x + 14, _arena_y + 9, _pb_hdr, _pb_hsc, _pb_hsc, 0);
            var _ev_line = "Evaluator: " + string(_inc.evaluator) + " | Focus: " + string(_inc.doctrine_focus);
            var _ev_sc = min(0.72, _pb_hdr_w / max(1, string_width(_ev_line)));
            draw_set_color(make_color_rgb(160, 190, 220));
            draw_text_transformed(_col2_x + 14, _arena_y + 27, _ev_line, _ev_sc, _ev_sc, 0);

            var _cand_btn_w = 210;
            var _cand_btn_x = _col2_x + _col2_w - _cand_btn_w - 14;
            var _cand_btn_y = _arena_y + 8;
            var _cand_btn_hov = (_mx >= _cand_btn_x && _mx <= _cand_btn_x + _cand_btn_w && _my >= _cand_btn_y && _my <= _cand_btn_y + 28);
            if (_cand_btn_hov && _click) {
                trial_view_candidates_mode = !trial_view_candidates_mode;
            }
            scr_draw_snes_button(_cand_btn_x, _cand_btn_y, _cand_btn_w, 28, trial_view_candidates_mode ? "[<< FLY-OFF ARENA]" : "[INSPECT 4 MP CANDIDATES >>]", _cand_btn_hov, trial_view_candidates_mode, make_color_rgb(255, 215, 80));

            if (_is_adopted && !trial_view_candidates_mode) {
                var _tgl_w = 170;
                var _tgl_x = _cand_btn_x - _tgl_w - 8;
                var _tgl_y = _arena_y + 8;
                var _tgl_hov = (_mx >= _tgl_x && _mx <= _tgl_x + _tgl_w && _my >= _tgl_y && _my <= _tgl_y + 28);
                if (_tgl_hov && _click) {
                    trial_view_adoption_panel = !trial_view_adoption_panel;
                }
                scr_draw_snes_button(_tgl_x, _tgl_y, _tgl_w, 28, trial_view_adoption_panel ? "[FLY-OFF ARENA]" : "[FLEET ADOPTION]", _tgl_hov, trial_view_adoption_panel, make_color_rgb(80, 220, 140));
            }

            // =========================================================================
            // BRANCH A: 100-SUIT MASTER UNIVERSE ENCYCLOPEDIA & LIVE ANIMATOR (DOC-30)
            // VIEW C: 4-CANDIDATE MASS PRODUCTION PROCUREMENT DOSSIERS (docs/29 & docs/30)
            // =========================================================================
            if (trial_view_candidates_mode) {
                var _cp_y = _arena_y + 44;
                var _cp_h = _arena_h - 54;

                // Perspective Toggle Header Button for 4-Candidate Comparison (FRONT 3/4 ISOMETRIC / REAR 3/4 ISOMETRIC)
                var _p_tgl_x = _col2_x + _col2_w - 340;
                var _p_tgl_y = _arena_y + 8;
                var _p_tgl_w = 110;
                var _p_tgl_hov = (_mx >= _p_tgl_x && _mx <= _p_tgl_x + _p_tgl_w && _my >= _p_tgl_y && _my <= _p_tgl_y + 26);
                if (_p_tgl_hov && _click) {
                    catalog_perspective = (catalog_perspective == "front") ? "back" : "front";
                }
                var _p_tgl_lbl = (catalog_perspective == "back") ? "ISO: REAR" : "ISO: FRONT";
                var _p_iso_name = (catalog_perspective == "back") ? "REAR 3/4 ISOMETRIC" : "FRONT 3/4 ISOMETRIC";
                scr_draw_snes_button(_p_tgl_x, _p_tgl_y, _p_tgl_w, 26, _p_tgl_lbl, _p_tgl_hov, catalog_perspective == "back", make_color_rgb(100, 220, 255));
                var _cand_pool = variable_struct_exists(_fm.mass_production_candidates, trial_selected_faction) ? variable_struct_get(_fm.mass_production_candidates, trial_selected_faction) : [];
                var _card_w = floor((_col2_w - 32) / 4);

                for (var ci = 0; ci < min(4, array_length(_cand_pool)); ci++) {
                    var _cdata = _cand_pool[ci];
                    var _cx = _col2_x + 12 + ci * (_card_w + 4);
                    var _is_incumbent = (!is_undefined(_cur_mp) && _cur_mp.baseline_suit_id == _cdata.id);
                    var _is_sel_cand = (trial_candidate_dossier_idx == ci);
                    var _chov = (_mx >= _cx && _mx <= _cx + _card_w && _my >= _cp_y && _my <= _cp_y + _cp_h);
                    if (_chov && _click) trial_candidate_dossier_idx = ci;

                    // Card Enclosure
                    draw_set_color(_is_incumbent ? make_color_rgb(24, 32, 20) : (_is_sel_cand ? make_color_rgb(18, 30, 48) : make_color_rgb(12, 18, 26)));
                    draw_rectangle(_cx, _cp_y, _cx + _card_w, _cp_y + _cp_h, false);
                    draw_set_color(_is_incumbent ? make_color_rgb(255, 215, 80) : (_is_sel_cand ? make_color_rgb(80, 200, 255) : make_color_rgb(40, 60, 85)));
                    draw_rectangle(_cx, _cp_y, _cx + _card_w, _cp_y + _cp_h, true);

                    // Candidate Badge & Title
                    if (_is_incumbent) {
                        draw_set_color(make_color_rgb(255, 215, 80));
                        draw_rectangle(_cx + 4, _cp_y + 4, _cx + _card_w - 4, _cp_y + 20, false);
                        draw_set_color(c_black);
                        draw_text(_cx + 8, _cp_y + 5, "*** RATIFIED LINE ***");
                    } else {
                        draw_set_color(make_color_rgb(45, 65, 90));
                        draw_rectangle(_cx + 4, _cp_y + 4, _cx + _card_w - 4, _cp_y + 20, false);
                        draw_set_color(make_color_rgb(180, 210, 240));
                        draw_text(_cx + 8, _cp_y + 5, "CANDIDATE " + string(ci + 1) + "/4");
                    }

                    draw_set_color(make_color_rgb(240, 240, 240));
                    draw_text(_cx + 6, _cp_y + 26, _cdata.name);
                    draw_set_color(make_color_rgb(160, 190, 220));
                    draw_text(_cx + 6, _cp_y + 42, string_copy(_cdata.doctrine, 1, 18));

                    // Animated Sprite Box (160x160 rendered at 0.52 scale across Front and Back Isometric Perspectives)
                    var _spr_cy = _cp_y + 165;
                    scr_draw_animated_mobile_suit(_cdata.id, _cx + _card_w / 2, _spr_cy, 0.52, 1, catalog_anim_state, -1, c_white, catalog_perspective);

                    // Animation Mode Buttons
                    var _an_btns = ["idle", "walk", "fire", "hit"];
                    var _ab_w = floor((_card_w - 16) / 4);
                    for (var bi = 0; bi < 4; bi++) {
                        var _ab_x = _cx + 6 + bi * (_ab_w + 1);
                        var _ab_y = _cp_y + 175;
                        var _ab_act = (catalog_anim_state == _an_btns[bi]);
                        var _ab_hov = (_mx >= _ab_x && _mx <= _ab_x + _ab_w && _my >= _ab_y && _my <= _ab_y + 18);
                        if (_ab_hov && _click) catalog_anim_state = _an_btns[bi];
                        draw_set_color(_ab_act ? make_color_rgb(100, 220, 255) : (_ab_hov ? make_color_rgb(45, 75, 105) : make_color_rgb(18, 28, 40)));
                        draw_rectangle(_ab_x, _ab_y, _ab_x + _ab_w, _ab_y + 18, false);
                        draw_set_color(_ab_act ? c_black : make_color_rgb(180, 200, 220));
                        draw_text(_ab_x + 2, _ab_y + 3, string_upper(string_copy(_an_btns[bi], 1, 3)));
                    }

                    // Specs Telemetry
                    var _spec_y = _cp_y + 200;
                    draw_set_color(make_color_rgb(120, 160, 200));
                    draw_text(_cx + 6, _spec_y, "Armor: " + string(_cdata.armor) + " HP");
                    draw_text(_cx + 6, _spec_y + 16, "Reactor: +" + string(_cdata.power) + " MW");
                    draw_text(_cx + 6, _spec_y + 32, "Speed: " + string(_cdata.speed) + " kph");
                    draw_text(_cx + 6, _spec_y + 48, "Combat: " + string(_cdata.combat) + " PTS");
                    draw_set_color(make_color_rgb(255, 180, 80));
                    draw_text(_cx + 6, _spec_y + 68, "Wpn: " + string_copy(_cdata.weapon, 1, 16));
                    draw_set_color(make_color_rgb(100, 240, 140));
                    draw_text(_cx + 6, _spec_y + 86, "Royalty: +" + string(_cdata.royalty) + "/t");

                    // Select as Fly-Off Target
                    var _sel_btn_y = _cp_y + _cp_h - 26;
                    var _sb_hov = (_mx >= _cx + 4 && _mx <= _cx + _card_w - 4 && _my >= _sel_btn_y && _my <= _sel_btn_y + 22);
                    if (_sb_hov && _click) {
                        _cur_mp.baseline_suit_id = _cdata.id;
                        _cur_mp.baseline_suit_name = _cdata.name;
                        _cur_mp.doctrine = _cdata.doctrine;
                        _cur_mp.signature_weapon = _cdata.weapon;
                        _cur_mp.sprite_asset = _cdata.sprite;
                        _cur_mp.req_armor = _cdata.req_armor;
                        _cur_mp.req_power = _cdata.req_power;
                        _cur_mp.licensing_bounty = _cdata.bounty;
                        _cur_mp.royalty_per_turn = _cdata.royalty;
                        trial_view_candidates_mode = false;
                    }
                    draw_set_color(_sb_hov ? make_color_rgb(40, 80, 120) : make_color_rgb(20, 35, 55));
                    draw_rectangle(_cx + 4, _sel_btn_y, _cx + _card_w - 4, _sel_btn_y + 22, false);
                    draw_set_color(_is_incumbent ? make_color_rgb(255, 215, 80) : make_color_rgb(80, 200, 255));
                    draw_rectangle(_cx + 4, _sel_btn_y, _cx + _card_w - 4, _sel_btn_y + 22, true);
                    draw_text(_cx + 8, _sel_btn_y + 4, _is_incumbent ? "[RATIFIED LINE]" : "[FLY-OFF TARGET]");
                }
            }
            // =========================================================================
            // VIEW A: FLEET ADOPTION & MODERNIZATION DASHBOARD (docs/26 Pillar II & III)
            // =========================================================================
            if (_is_adopted && trial_view_adoption_panel) {
                var _dash_y = _arena_y + 48;
                draw_set_color(make_color_rgb(14, 22, 32));
                draw_rectangle(_col2_x + 12, _dash_y, _col2_x + _col2_w - 12, _arena_y + _arena_h - 12, false);
                draw_set_color(make_color_rgb(45, 75, 110));
                draw_rectangle(_col2_x + 12, _dash_y, _col2_x + _col2_w - 12, _arena_y + _arena_h - 12, true);

                var _stg = variable_struct_get(_cur_mp, "adoption_stage") ?? "MATURE";
                var _blk = variable_struct_get(_cur_mp, "block_level") ?? 1;
                var _units = variable_struct_get(_cur_mp, "active_frontline_units") ?? 50;

                // Stamp & Header
                var _stamp_idx = (_stg == "TOOLING") ? 5 : ((_blk >= 3) ? 0 : ((_blk == 2) ? 4 : 1));
                scr_draw_snes_trial_stamp(_col2_x + 24, _dash_y + 14, _stamp_idx);

                draw_set_color(make_color_rgb(255, 220, 100));
                draw_text(_col2_x + 120, _dash_y + 12, "ADOPTED DOCTRINE: " + _cur_mp.replacement_name + " (BLOCK " + string(_blk) + ")");
                draw_set_color(make_color_rgb(160, 200, 230));
                draw_text(_col2_x + 120, _dash_y + 30, "Lifecycle Status: " + _stg + " | Base Doctrine Bonus: +" + string(_cur_mp.combat_bonus));

                // Status Cards & Progress
                if (_stg == "TOOLING") {
                    var _tool_rem = variable_struct_get(_cur_mp, "tooling_turns_remaining") ?? 2;
                    draw_set_color(make_color_rgb(255, 200, 60));
                    draw_text(_col2_x + 24, _dash_y + 56, "SHIPYARD TOOLING IN PROGRESS: " + string(_tool_rem) + " Turn(s) until first flight wing deployment.");
                    scr_draw_snes_hazard_bar(_col2_x + 24, _dash_y + 76, _col2_w - 48, 12, true);

                    // Expedite Button
                    var _exp_btn_y = _dash_y + 105;
                    var _exp_btn_w = _col2_w - 48;
                    var _exp_btn_h = 44;
                    var _exp_hov = (_mx >= _col2_x + 24 && _mx <= _col2_x + 24 + _exp_btn_w && _my >= _exp_btn_y && _my <= _exp_btn_y + _exp_btn_h);
                    if (_exp_hov && _click) {
                        _fm.expedite_adoption_tooling(trial_selected_faction);
                    }
                    scr_draw_snes_button(_col2_x + 24, _exp_btn_y, _exp_btn_w, _exp_btn_h, ">> EXPEDITE TOOLING (-40,000 Cr) // ADVANCE TIMELINE BY 1 TURN <<", _exp_hov, false, make_color_rgb(255, 200, 60));
                } else {
                    // Fleet Rollout Metrics
                    draw_set_color(make_color_rgb(100, 220, 255));
                    draw_text(_col2_x + 24, _dash_y + 56, "Active Frontline Fleet: " + string(_units) + " / 250 Units in Combat Service");
                    scr_draw_snes_gauge(_col2_x + 24, _dash_y + 76, _col2_w - 48, 14, _units, 250, c_lime);

                    draw_set_color(make_color_rgb(180, 210, 240));
                    draw_text(_col2_x + 24, _dash_y + 100, "Turn Royalty Revenue: +" + string(_cur_mp.royalty_per_turn) + " Cr/turn   |   Cumulative Paid: +" + string(_cur_mp.cumulative_royalties_paid) + " Cr");
                    var _ad_txt = "Arms Dealer Paradox: Player squad gains +15% Crit / +20% AP against this chassis.";
                    var _ad_sc = min(1.0, (_col2_w - 48) / max(1, string_width(_ad_txt)));
                    draw_text_transformed(_col2_x + 24, _dash_y + 120, _ad_txt, _ad_sc, _ad_sc, 0);

                    // Modernization Upgrade Cards (Block II / Block III)
                    var _upg_btn_y = _dash_y + 155;
                    var _upg_btn_w = _col2_w - 48;
                    var _upg_btn_h = 46;

                    if (_blk == 1) {
                        var _can_b2 = (_units >= 50);
                        var _b2_hov = (_can_b2 && _mx >= _col2_x + 24 && _mx <= _col2_x + 24 + _upg_btn_w && _my >= _upg_btn_y && _my <= _upg_btn_y + _upg_btn_h);
                        if (_b2_hov && _click) {
                            _fm.upgrade_adoption_block_ii(trial_selected_faction);
                        }
                        scr_draw_snes_button(_col2_x + 24, _upg_btn_y, _upg_btn_w, _upg_btn_h, ">> RATIFY BLOCK II MODERNIZATION // CLAIM +450,000 Cr BOUNTY & +25% ROYALTIES <<", _b2_hov, false, _can_b2 ? make_color_rgb(255, 215, 80) : c_dkgray);
                    } else if (_blk == 2) {
                        var _b3_hov = (_mx >= _col2_x + 24 && _mx <= _col2_x + 24 + _upg_btn_w && _my >= _upg_btn_y && _my <= _upg_btn_y + _upg_btn_h);
                        if (_b3_hov && _click) {
                            _fm.upgrade_adoption_block_iii(trial_selected_faction);
                        }
                        scr_draw_snes_button(_col2_x + 24, _upg_btn_y, _upg_btn_w, _upg_btn_h, ">> UPGRADE TO BLOCK III ACE CUSTOM // CLAIM +750,000 Cr & FREE ACE HANGAR MECH <<", _b3_hov, false, make_color_rgb(80, 240, 180));
                    } else {
                        draw_set_color(make_color_rgb(80, 255, 140));
                        var _apx_txt = "*** APEX PROTOCOL: BLOCK III VANGUARD STANDARD ACHIEVED // MAXIMUM REFINEMENT ***";
                        var _apx_sc = min(1.0, (_col2_w - 48) / max(1, string_width(_apx_txt)));
                        draw_text_transformed(_col2_x + 24, _upg_btn_y + 14, _apx_txt, _apx_sc, _apx_sc, 0);
                    }
                }

                // Switch back button
                var _sw_btn_y = _arena_y + _arena_h - 48;
                var _sw_hov = (_mx >= _col2_x + 24 && _mx <= _col2_x + 280 && _my >= _sw_btn_y && _my <= _sw_btn_y + 32);
                if (_sw_hov && _click) {
                    trial_view_adoption_panel = false;
                }
                scr_draw_snes_button(_col2_x + 24, _sw_btn_y, 256, 32, ">> CHALLENGE WITH NEW MECH >>", _sw_hov, false, make_color_rgb(100, 200, 255));
            }
            // =========================================================================
            // VIEW B: 4-PHASE FLY-OFF TOURNAMENT ARENA (docs/26 Pillar I)
            // =========================================================================
            else {
                // 4-Phase Breadcrumb Bar Header
                var _bc_y = _arena_y + 48;
                var _bc_w = floor((_col2_w - 24) / 4);
                var _phase_names = ["1. STATIC AUDIT", "2. STRESS TEST", "3. COMBAT FLY-OFF", "4. RATIFICATION"];
                for (var ph = 0; ph < 4; ph++) {
                    var _ph_bx = _col2_x + 12 + ph * _bc_w;
                    var _is_cur_ph = (trial_phase == (ph + 1) || (trial_phase == 0 && ph == 0));
                    var _is_past_ph = (trial_phase > (ph + 1));
                    draw_set_color(_is_cur_ph ? make_color_rgb(18, 54, 76) : (_is_past_ph ? make_color_rgb(12, 34, 20) : make_color_rgb(12, 16, 22)));
                    draw_rectangle(_ph_bx, _bc_y, _ph_bx + _bc_w - 4, _bc_y + 24, false);
                    draw_set_color(_is_cur_ph ? make_color_rgb(100, 240, 255) : (_is_past_ph ? c_lime : make_color_rgb(60, 80, 100)));
                    draw_rectangle(_ph_bx, _bc_y, _ph_bx + _bc_w - 4, _bc_y + 24, true);
                    var _ph_sc = min(0.76, (_bc_w - 14) / max(1, string_width(_phase_names[ph])));
                    draw_text_transformed(_ph_bx + 6, _bc_y + 6, _phase_names[ph], _ph_sc, _ph_sc, 0);
                }

                // --- PHASE 0 & 1: STATIC VIABILITY AUDIT & MID-TRIAL REFINEMENTS ---
                if (trial_phase <= 1) {
                    var _cmp_y = _bc_y + 32;
                    draw_set_color(make_color_rgb(14, 24, 36));
                    draw_rectangle(_col2_x + 12, _cmp_y, _col2_x + _col2_w - 12, _cmp_y + 115, false);
                    draw_set_color(make_color_rgb(45, 75, 110));
                    draw_rectangle(_col2_x + 12, _cmp_y, _col2_x + _col2_w - 12, _cmp_y + 115, true);

                    draw_set_color(make_color_rgb(100, 220, 255));
                    draw_text_transformed(_col2_x + 24, _cmp_y + 6, "METRIC", 0.84, 0.84, 0);
                    var _cand_hdr_t = "CANDIDATE: " + (is_struct(_cur_cand) ? _cur_cand.name : "None");
                    var _ch_sc = min(0.82, 232 / max(1, string_width(_cand_hdr_t)));
                    draw_text_transformed(_col2_x + 240, _cmp_y + 6, _cand_hdr_t, _ch_sc, _ch_sc, 0);
                    var _cand_tag = (!is_undefined(_cur_mp) && variable_struct_exists(_cur_mp, "candidate_index")) ? (" [" + string(_cur_mp.candidate_index + 1) + "/4]") : "";
                    var _inc_hdr_t = "INCUMBENT: " + string(_inc.name ?? "Incumbent") + string(_cand_tag);
                    var _ih_sc = min(0.82, (_col2_w - 504) / max(1, string_width(_inc_hdr_t)));
                    draw_text_transformed(_col2_x + 486, _cmp_y + 6, _inc_hdr_t, _ih_sc, _ih_sc, 0);

                    // Render Animated Preview of Incumbent Mass Production Chassis (docs/29)
                    scr_draw_animated_mobile_suit(_inc.id, _col2_x + _col2_w - 75, _cmp_y + 98, 0.65, -1, "idle");

                    var _cand_arm = is_struct(_cur_cand) ? (variable_struct_get(_cur_cand, "armor_rating") ?? 700) : 0;
                    var _cand_pwr = is_struct(_cur_cand) ? (variable_struct_get(_cur_cand, "power_output") ?? (variable_struct_get(_cur_cand, "net_power") ?? 25)) : 0;
                    var _cand_spd = is_struct(_cur_cand) ? (variable_struct_get(_cur_cand, "speed") ?? (variable_struct_get(_cur_cand, "boost_speed") ?? 55)) : 0;
                    var _cand_cr  = is_struct(_cur_cand) ? (variable_struct_get(_cur_cand, "combat_rating") ?? 50) : 0;

                    var _rows = [
                        { label: "1. Armor Plating", c_val: string(_cand_arm) + " HP", i_val: string(_inc.armor) + " HP", pass: (_cand_arm >= _inc.armor) },
                        { label: "2. Reactor Surplus", c_val: "+" + string(_cand_pwr) + " MW", i_val: "+" + string(_inc.power) + " MW", pass: (_cand_pwr >= _inc.power) },
                        { label: "3. Maximum Speed", c_val: string(_cand_spd) + " kph", i_val: string(_inc.speed) + " kph", pass: (_cand_spd >= _inc.speed) },
                        { label: "4. Combat Rating", c_val: string(_cand_cr) + " PTS", i_val: string(_inc.combat_rating) + " PTS", pass: (_cand_cr >= _inc.combat_rating) }
                    ];

                    for (var r = 0; r < 4; r++) {
                        var _ry = _cmp_y + 24 + r * 22;
                        var _rw = _rows[r];
                        draw_set_color(make_color_rgb(180, 200, 220));
                        draw_text(_col2_x + 24, _ry, _rw.label);
                        draw_set_color(_rw.pass ? c_lime : make_color_rgb(240, 160, 60));
                        draw_text(_col2_x + 240, _ry, _rw.c_val);
                        draw_set_color(make_color_rgb(200, 200, 200));
                        draw_text(_col2_x + 500, _ry, _rw.i_val);
                    }

                    // Emergency Field Refinements Section (docs/26)
                    var _ref_y = _cmp_y + 125;
                    draw_set_color(make_color_rgb(255, 215, 80));
                    draw_text(_col2_x + 14, _ref_y, "EMERGENCY FIELD REFINEMENTS (APPLY BEFORE STRESS GAUNTLET):");

                    var _ref_opts = [
                        { id: "OVERCLOCK_REACTOR", label: "+15% Core (25k)", cost: 25000 },
                        { id: "WELD_ARMOR", label: "+12% Armor (20k)", cost: 20000 },
                        { id: "TUNE_VERNIERS", label: "+15% Vernier (25k)", cost: 25000 },
                        { id: "RECALIBRATE_SENSORS", label: "+10% Sensors (30k)", cost: 30000 }
                    ];
                    var _rw_btn = floor((_col2_w - 28) / 4);
                    for (var ro = 0; ro < 4; ro++) {
                        var _opt = _ref_opts[ro];
                        var _rx = _col2_x + 14 + ro * _rw_btn;
                        var _is_on = (array_get_index(trial_refinements, _opt.id) != -1);
                        var _rhov = (_mx >= _rx && _mx <= _rx + _rw_btn - 6 && _my >= _ref_y + 20 && _my <= _ref_y + 52);
                        if (_rhov && _click) {
                            if (_is_on) {
                                var _idx_rem = array_get_index(trial_refinements, _opt.id);
                                array_delete(trial_refinements, _idx_rem, 1);
                                _gm.funds += _opt.cost;
                            } else {
                                if (_gm.funds >= _opt.cost) {
                                    _gm.funds -= _opt.cost;
                                    array_push(trial_refinements, _opt.id);
                                    show_toast("APPLIED REFINEMENT: " + _opt.id + "!", c_lime);
                                } else {
                                    show_toast("INSUFFICIENT FUNDS FOR REFINEMENT!", c_red);
                                }
                            }
                        }
                        scr_draw_snes_button(_rx, _ref_y + 20, _rw_btn - 6, 32, _opt.label, _rhov, _is_on, _is_on ? make_color_rgb(80, 240, 140) : make_color_rgb(100, 150, 190));
                    }

                    // Advance to Phase 2 Button
                    var _p2_btn_y = _ref_y + 62;
                    var _can_run = (!is_undefined(_cur_cand));
                    var _p2_hov = (_can_run && _mx >= _col2_x + 14 && _mx <= _col2_x + _col2_w - 14 && _my >= _p2_btn_y && _my <= _p2_btn_y + 40);
                    if (_p2_hov && _click) {
                        trial_phase_results = _fm.run_procurement_trial_phase(trial_selected_faction, _cur_cand, 2, trial_refinements);
                        trial_phase = 2;
                        show_toast("PHASE 2 INITIATED: PROVING GROUNDS STRESS RIGS ACTIVATED!", c_aqua);
                    }
                    scr_draw_snes_button(_col2_x + 14, _p2_btn_y, _col2_w - 28, 40, ">> ADVANCE TO PHASE 2: PROVING GROUNDS STRESS GAUNTLET >>", _p2_hov, false, make_color_rgb(100, 220, 255));

                    // Quick Evaluate Button (Runs all 4 phases immediately)
                    var _qk_btn_y = _p2_btn_y + 46;
                    var _qk_hov = (_can_run && _mx >= _col2_x + 14 && _mx <= _col2_x + _col2_w - 14 && _my >= _qk_btn_y && _my <= _qk_btn_y + 30);
                    if (_qk_hov && _click) {
                        trial_last_result = _fm.run_procurement_trial_phase(trial_selected_faction, _cur_cand, 4, trial_refinements);
                        trial_phase_results = trial_last_result;
                        trial_phase = 4;
                    }
                    scr_draw_snes_button(_col2_x + 14, _qk_btn_y, _col2_w - 28, 30, "[QUICK SIMULATE: RESOLVE ALL 4 PHASES INSTANTLY]", _qk_hov, false, c_gray);
                }
                // --- PHASE 2: DYNAMIC STRESS GAUNTLET ---
                else if (trial_phase == 2) {
                    // Safe guard: Ensure trial_phase_results exists and has p2_benchmarks
                    if (!is_struct(trial_phase_results) || !variable_struct_exists(trial_phase_results, "p2_benchmarks")) {
                        if (!is_undefined(_cur_cand)) {
                            trial_phase_results = _fm.run_procurement_trial_phase(trial_selected_faction, _cur_cand, 2, trial_refinements);
                        }
                    }
                    if (!is_struct(trial_phase_results) || !variable_struct_exists(trial_phase_results, "p2_benchmarks")) {
                        trial_phase = 0;
                    } else {
                        var _p2_box_y = _bc_y + 36;
                        draw_set_color(make_color_rgb(14, 24, 36));
                        draw_rectangle(_col2_x + 12, _p2_box_y, _col2_x + _col2_w - 12, _p2_box_y + 240, false);
                        draw_set_color(make_color_rgb(45, 75, 110));
                        draw_rectangle(_col2_x + 12, _p2_box_y, _col2_x + _col2_w - 12, _p2_box_y + 240, true);

                        draw_set_color(make_color_rgb(255, 215, 80));
                        draw_text(_col2_x + 24, _p2_box_y + 12, "PHASE 2: DYNAMIC PROVING GROUNDS TELEMETRY");

                        var _bm = trial_phase_results.p2_benchmarks;
                        var _k_val = is_struct(_bm) ? (variable_struct_get(_bm, "kinetic") ?? 50) : 50;
                        var _t_val = is_struct(_bm) ? (variable_struct_get(_bm, "thermal") ?? 50) : 50;
                        var _v_val = is_struct(_bm) ? (variable_struct_get(_bm, "vernier") ?? 50) : 50;
                        var _e_val = is_struct(_bm) ? (variable_struct_get(_bm, "ecm") ?? 50) : 50;

                        var _stress_items = [
                            { label: "1. Kinetic Ballistics Impact Rig", val: _k_val },
                            { label: "2. Thermal Dissipation Plasma Burn", val: _t_val },
                            { label: "3. High-G Vacuum Vernier Stress", val: _v_val },
                            { label: "4. ECM & Avionics Pulse Chamber", val: _e_val }
                        ];

                        for (var si = 0; si < 4; si++) {
                            var _stress_y = _p2_box_y + 40 + si * 46;
                            var _it = _stress_items[si];
                            draw_set_color(make_color_rgb(180, 210, 240));
                            draw_text(_col2_x + 24, _stress_y, _it.label + " : " + string(_it.val) + " / 100 PTS");
                            scr_draw_snes_gauge(_col2_x + 24, _stress_y + 20, _col2_w - 48, 14, _it.val, 140, (_it.val >= 100) ? c_lime : make_color_rgb(240, 160, 40));
                        }

                        // Advance to Phase 3 Button
                        var _p3_btn_y = _p2_box_y + 252;
                        var _p3_hov = (_mx >= _col2_x + 14 && _mx <= _col2_x + _col2_w - 14 && _my >= _p3_btn_y && _my <= _p3_btn_y + 44);
                        if (_p3_hov && _click) {
                            if (!is_undefined(_cur_cand)) {
                                trial_phase_results = _fm.run_procurement_trial_phase(trial_selected_faction, _cur_cand, 3, trial_refinements);
                                trial_phase = 3;
                                show_toast("PHASE 3 INITIATED: OPERATIONAL FLY-OFF DUEL COMMENCED!", c_aqua);
                            } else {
                                trial_phase = 0;
                            }
                        }
                        scr_draw_snes_button(_col2_x + 14, _p3_btn_y, _col2_w - 28, 44, ">> PROCEED TO PHASE 3: OPERATIONAL FLY-OFF COMBAT DUEL >>", _p3_hov, false, make_color_rgb(100, 220, 255));
                    }
                }
                // --- PHASE 3: OPERATIONAL FLY-OFF COMBAT DUEL ---
                else if (trial_phase == 3) {
                    if (!is_struct(trial_phase_results) || !variable_struct_exists(trial_phase_results, "p3_rival_corp")) {
                        if (!is_undefined(_cur_cand)) {
                            trial_phase_results = _fm.run_procurement_trial_phase(trial_selected_faction, _cur_cand, 3, trial_refinements);
                        }
                    }
                    if (!is_struct(trial_phase_results) || !variable_struct_exists(trial_phase_results, "p3_rival_corp")) {
                        trial_phase = 0;
                    } else {
                        var _p3_box_y = _bc_y + 36;
                        draw_set_color(make_color_rgb(14, 24, 36));
                        draw_rectangle(_col2_x + 12, _p3_box_y, _col2_x + _col2_w - 12, _p3_box_y + 240, false);
                        draw_set_color(make_color_rgb(45, 75, 110));
                        draw_rectangle(_col2_x + 12, _p3_box_y, _col2_x + _col2_w - 12, _p3_box_y + 240, true);

                        draw_set_color(make_color_rgb(255, 215, 80));
                        draw_text(_col2_x + 24, _p3_box_y + 12, "PHASE 3: OPERATIONAL COMBAT FLY-OFF DUEL");

                        // Duel Rival Matchup Banner
                        var _rc = variable_struct_get(trial_phase_results, "p3_rival_corp") ?? "Valkyrie Heavy";
                        var _rs = variable_struct_get(trial_phase_results, "p3_rival_score") ?? 100;
                        var _cs = variable_struct_get(trial_phase_results, "composite_score") ?? 100;
                        var _cand_title = !is_undefined(_cur_cand) ? (variable_struct_get(_cur_cand, "name") ?? "Candidate") : "Candidate";
                        draw_set_color(make_color_rgb(100, 220, 255));
                        draw_text(_col2_x + 24, _p3_box_y + 40, "MATCHUP: " + string(_cand_title) + " (Vanguard PMC)  vs  " + string(_rc) + " Champion");

                        draw_set_color(make_color_rgb(180, 210, 240));
                        draw_text(_col2_x + 24, _p3_box_y + 68, "Rival Contractor Standard: " + string(_rs) + " PTS   |   Candidate Score: " + string(_cs) + " PTS");

                        // Combat Pedigree Showcase
                        var _ped_pts = variable_struct_get(trial_phase_results, "pedigree_bonus") ?? 0;
                        var _ped_tag = variable_struct_get(trial_phase_results, "pedigree_rating") ?? "UNTESTED";
                        draw_set_color((_ped_pts > 0) ? make_color_rgb(255, 215, 80) : make_color_rgb(140, 160, 180));
                        draw_text(_col2_x + 24, _p3_box_y + 96, "PMC Combat Telemetry: " + _ped_tag + " (+" + string(_ped_pts) + " pts from live combat sorties)");

                        // Telemetry Duel Outcome
                        var _duel_win = variable_struct_get(trial_phase_results, "p3_duel_win") ?? (_cs >= _rs);
                        draw_set_color(_duel_win ? make_color_rgb(80, 255, 140) : make_color_rgb(255, 100, 100));
                        draw_text(_col2_x + 24, _p3_box_y + 130, _duel_win ? "*** TACTICAL SUPERIORITY ACHIEVED: Candidate out-flew " + _rc + " in live trial! ***" : "!!! TACTICAL DEFICIT: Candidate was out-maneuvered by " + _rc + " entry !!!");

                        // Advance to Phase 4 Button
                        var _p4_btn_y = _p3_box_y + 252;
                        var _p4_hov = (_mx >= _col2_x + 14 && _mx <= _col2_x + _col2_w - 14 && _my >= _p4_btn_y && _my <= _p4_btn_y + 44);
                        if (_p4_hov && _click) {
                            if (!is_undefined(_cur_cand)) {
                                trial_last_result = _fm.run_procurement_trial_phase(trial_selected_faction, _cur_cand, 4, trial_refinements);
                                trial_phase_results = trial_last_result;
                                trial_phase = 4;
                                show_toast("PHASE 4 CONCLUDED: BOARD VERDICT DELIVERED!", c_lime);
                            } else {
                                trial_phase = 0;
                            }
                        }
                        scr_draw_snes_button(_col2_x + 14, _p4_btn_y, _col2_w - 28, 44, ">> ADVANCE TO PHASE 4: PROCUREMENT BOARD FINAL VERDICT >>", _p4_hov, false, make_color_rgb(80, 255, 140));
                    }
                }
                // --- PHASE 4: FINAL BOARD VERDICT & RATIFICATION ---
                else if (trial_phase == 4) {
                    if (!is_struct(trial_last_result) || !variable_struct_exists(trial_last_result, "grade")) {
                        if (!is_undefined(_cur_cand)) {
                            trial_last_result = _fm.run_procurement_trial_phase(trial_selected_faction, _cur_cand, 4, trial_refinements);
                            trial_phase_results = trial_last_result;
                        }
                    }
                    if (!is_struct(trial_last_result) || !variable_struct_exists(trial_last_result, "grade")) {
                        trial_phase = 0;
                    } else {
                        var _res_y = _bc_y + 36;
                        var _res_w = _col2_w - 24;
                        var _res_h = 245;
                        var _t_pass = variable_struct_get(trial_last_result, "passed") ?? false;
                        var _t_grade = variable_struct_get(trial_last_result, "grade") ?? "GRADE B";
                        var _t_arm = variable_struct_get(trial_last_result, "score_armor") ?? 100;
                        var _t_pwr = variable_struct_get(trial_last_result, "score_power") ?? 100;
                        var _t_spd = variable_struct_get(trial_last_result, "score_speed") ?? 100;
                        var _t_cbt = variable_struct_get(trial_last_result, "score_combat") ?? 100;
                        var _t_st = variable_struct_get(trial_last_result, "standing_bonus") ?? 0;
                        var _t_ped = variable_struct_get(trial_last_result, "pedigree_bonus") ?? 0;
                        var _t_comp = variable_struct_get(trial_last_result, "composite_score") ?? 100;
                        var _t_rep = variable_struct_get(trial_last_result, "report") ?? "Evaluation Complete.";

                        draw_set_color(_t_pass ? make_color_rgb(12, 36, 20) : make_color_rgb(36, 16, 16));
                        draw_rectangle(_col2_x + 12, _res_y, _col2_x + 12 + _res_w, _res_y + _res_h, false);
                        draw_set_color(_t_pass ? make_color_rgb(60, 240, 120) : make_color_rgb(240, 60, 60));
                        draw_rectangle(_col2_x + 12, _res_y, _col2_x + 12 + _res_w, _res_y + _res_h, true);

                        // Official Stamp
                        var _st_idx = (_t_grade == "GRADE S") ? 0 : ((_t_grade == "GRADE A") ? 1 : ((_t_grade == "GRADE B") ? 2 : 3));
                        scr_draw_snes_trial_stamp(_col2_x + 24, _res_y + 10, _st_idx);

                        draw_set_color(_t_pass ? make_color_rgb(255, 220, 100) : make_color_rgb(255, 100, 100));
                        draw_text(_col2_x + 120, _res_y + 14, _t_pass ? "*** BOARD VERDICT: TENDER APPROVED (" + _t_grade + ") ***" : "!!! BOARD VERDICT: CANDIDACY REJECTED (" + _t_grade + ") !!!");

                        draw_set_color(c_white);
                        draw_text(_col2_x + 24, _res_y + 44, "Stress Armor: " + string(_t_arm) + "/100  |  Reactor: " + string(_t_pwr) + "/100  |  Mobility: " + string(_t_spd) + "/100  |  Combat: " + string(_t_cbt) + "/100");
                        draw_set_color(make_color_rgb(100, 220, 255));
                        draw_text(_col2_x + 24, _res_y + 66, "Standing Bonus: +" + string(_t_st) + " pts  |  Combat Pedigree: +" + string(_t_ped) + " pts  ==>  COMPOSITE: " + string(_t_comp) + " / 100 PTS");

                        draw_set_color(_t_pass ? make_color_rgb(140, 255, 180) : make_color_rgb(255, 180, 180));
                        draw_text(_col2_x + 24, _res_y + 92, _t_rep);

                        // Ratification Action Button OR Live Combat Trial Override (Module 1)
                        if (_t_pass) {
                            var _rat_btn_y = _res_y + 130;
                            var _rat_btn_w = _res_w - 24;
                            var _rat_btn_h = 46;
                            var _rat_hov = (_mx >= _col2_x + 24 && _mx <= _col2_x + 24 + _rat_btn_w && _my >= _rat_btn_y && _my <= _rat_btn_y + _rat_btn_h);
                            if (_rat_hov && _click) {
                                _fm.award_procurement_contract(trial_selected_faction, _cur_cand, trial_last_result);
                                trial_phase = 0;
                                trial_view_adoption_panel = true;
                            }
                            var _bounty_val = _cur_mp.replaced ? floor(_cur_mp.licensing_bounty * 0.6) : _cur_mp.licensing_bounty;
                            scr_draw_snes_button(_col2_x + 24, _rat_btn_y, _rat_btn_w, _rat_btn_h, ">> RATIFY TENDER TREATY // CLAIM +" + string(_bounty_val) + " Cr & ENTER SHIPYARD TOOLING <<", _rat_hov, false, make_color_rgb(80, 255, 140));
                        } else if (!is_undefined(_cur_cand) && room_exists(rm_combat)) {
                            var _lt_btn_y = _res_y + 130;
                            var _lt_btn_w = _res_w - 24;
                            var _lt_btn_h = 46;
                            var _lt_hov = (_mx >= _col2_x + 24 && _mx <= _col2_x + 24 + _lt_btn_w && _my >= _lt_btn_y && _my <= _lt_btn_y + _lt_btn_h);
                            if (_lt_hov && _click) {
                                _gm.active_combat_context = {
                                    sector_id: "",
                                    sector_name: _inc.faction_name + " PROVING GROUNDS (LIVE FLY-OFF)",
                                    region: "EARTH",
                                    subregion: "Proving Grounds",
                                    faction: trial_selected_faction,
                                    controlling_faction: trial_selected_faction,
                                    defense_rating: 60,
                                    garrison_unit: _inc.name,
                                    is_invasion: false,
                                    is_flyoff_trial: true,
                                    trial_faction_id: trial_selected_faction,
                                    trial_mech: _cur_cand,
                                    trial_result: trial_last_result,
                                    mission_objective: "ELIMINATE"
                                };
                                scr_audio_play_ui("confirm");
                                room_goto(rm_combat);
                            }
                            scr_draw_snes_button(_col2_x + 24, _lt_btn_y, _lt_btn_w, _lt_btn_h, ">> PROVE IN LIVE TRIAL (DEFEAT INCUMBENT IN COMBAT TO OVERRIDE!) <<", _lt_hov, false, make_color_rgb(255, 185, 50));
                        }

                        // Reset / Return to Phase 0 Button
                        var _rst_btn_y = _res_y + 184;
                        var _rst_hov = (_mx >= _col2_x + 24 && _mx <= _col2_x + 220 && _my >= _rst_btn_y && _my <= _rst_btn_y + 32);
                        if (_rst_hov && _click) {
                            trial_phase = 0;
                            trial_last_result = undefined;
                            trial_phase_results = undefined;
                            trial_refinements = [];
                        }
                        scr_draw_snes_button(_col2_x + 24, _rst_btn_y, 196, 32, "<< RESET TO PHASE 1 <<", _rst_hov, false, c_dkgray);
                    }
                }
            }
        }
    }

    // =========================================================================
    // SUBTAB 2: INTERSTELLAR COMMODITY TRADE EXCHANGE (docs/15)
    // =========================================================================
    else if (contracts_subtab == 2) {
        var _td_x = _pan_x + 30;
        var _td_y = _pan_y + 44;

        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text(_td_x, _td_y, "== INTERSTELLAR COMMODITY TRADE EXCHANGE ==");
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text(_td_x, _td_y + 18, "Exchange raw minerals, synthesized alloys, and components across faction trade hubs. Prices track standings.");

        // Milestone 54: High-Stakes Trade Envoy Cutscene Buttons
        var _envoy_btn_w = 230;
        var _envoy_btn_h = 26;
        var _eb1_x = _td_x + 580;
        var _eb1_y = _td_y;
        var _eb1_hov = (_mx >= _eb1_x && _mx <= _eb1_x + _envoy_btn_w && _my >= _eb1_y && _my <= _eb1_y + _envoy_btn_h);
        if (_eb1_hov && _click) {
            scr_vn_start_episode("ep_trade_terran_delegation");
            scr_audio_play_ui("confirm");
        }
        draw_set_color(_eb1_hov ? make_color_rgb(25, 75, 120) : make_color_rgb(14, 38, 60));
        draw_rectangle(_eb1_x, _eb1_y, _eb1_x + _envoy_btn_w, _eb1_y + _envoy_btn_h, false);
        draw_set_color(_eb1_hov ? make_color_rgb(100, 240, 255) : make_color_rgb(60, 160, 220));
        draw_rectangle(_eb1_x, _eb1_y, _eb1_x + _envoy_btn_w, _eb1_y + _envoy_btn_h, true);
        draw_set_color(_eb1_hov ? c_white : make_color_rgb(200, 235, 255));
        draw_text_transformed(_eb1_x + 8, _eb1_y + 5, "[HAIL COALITION TRADE ENVOY]", 0.72, 0.72, 0);

        var _eb2_x = _eb1_x + _envoy_btn_w + 12;
        var _eb2_hov = (_mx >= _eb2_x && _mx <= _eb2_x + _envoy_btn_w && _my >= _eb1_y && _my <= _eb1_y + _envoy_btn_h);
        if (_eb2_hov && _click) {
            scr_vn_start_episode("ep_trade_syndicate_black_market");
            scr_audio_play_ui("confirm");
        }
        draw_set_color(_eb2_hov ? make_color_rgb(90, 50, 15) : make_color_rgb(45, 25, 10));
        draw_rectangle(_eb2_x, _eb1_y, _eb2_x + _envoy_btn_w, _eb1_y + _envoy_btn_h, false);
        draw_set_color(_eb2_hov ? make_color_rgb(255, 180, 60) : make_color_rgb(180, 100, 30));
        draw_rectangle(_eb2_x, _eb1_y, _eb2_x + _envoy_btn_w, _eb1_y + _envoy_btn_h, true);
        draw_set_color(_eb2_hov ? c_white : make_color_rgb(255, 220, 160));
        draw_text_transformed(_eb2_x + 8, _eb1_y + 5, "[HAIL BLACK-MARKET VAULT]", 0.72, 0.72, 0);

        if (instance_exists(obj_FactionManager) && instance_exists(obj_GameManager)) {
            var _fm = obj_FactionManager;
            _gm = obj_GameManager;
            var _f_list = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
            var _f_tab_w = 170;
            var _f_tab_gap = 10;

            // 1. Faction Partner Tabs (6 Factions) - Fitted within container
            for (var ft = 0; ft < 6; ft++) {
                var _fid = _f_list[ft];
                if (!variable_struct_exists(_fm.factions, _fid)) continue;
                var _finfo = variable_struct_get(_fm.factions, _fid);
                var _std = _fm.get_standing(_fid);
                var _ft_x = _td_x + ft * (_f_tab_w + _f_tab_gap);
                var _ft_y = _td_y + 40;
                var _ft_sel = (trade_selected_faction == _fid);
                var _ft_hov = (_mx >= _ft_x && _mx <= _ft_x + _f_tab_w && _my >= _ft_y && _my <= _ft_y + 52);
                if (_ft_hov && _click) trade_selected_faction = _fid;

                draw_set_color(_ft_sel ? make_color_rgb(25, 55, 88) : (_ft_hov ? make_color_rgb(18, 35, 55) : make_color_rgb(12, 20, 30)));
                draw_rectangle(_ft_x, _ft_y, _ft_x + _f_tab_w, _ft_y + 52, false);
                draw_set_color(_ft_sel ? make_color_rgb(100, 220, 255) : make_color_rgb(45, 75, 110));
                draw_rectangle(_ft_x, _ft_y, _ft_x + _f_tab_w, _ft_y + 52, true);

                var _is_dorm = (variable_struct_get(_finfo, "is_dormant") ?? false);
                draw_set_color(_is_dorm ? make_color_rgb(255, 80, 80) : make_color_rgb(240, 215, 100));
                draw_text(_ft_x + 8, _ft_y + 6, _is_dorm ? "[SECTOR 0]" : _finfo.short_name);

                var _trade_status = _is_dorm ? "DORMANT CRYPT" : ((_std >= 30) ? "ALLY (-15%)" : ((_std < 0) ? "TARIFF (+25%)" : "PARITY"));
                var _ts_col = _is_dorm ? make_color_rgb(180, 80, 80) : ((_std >= 30) ? c_lime : ((_std < 0) ? c_red : c_yellow));
                draw_set_color(_ts_col);
                draw_text(_ft_x + 8, _ft_y + 26, _is_dorm ? "Classified Hub" : ("Std " + string(_std) + ": " + _trade_status));
            }

            // 2. Category Selector Buttons - Total 1070px
            var _cat_y = _td_y + 100;
            var _cat_names = [
                "[1. RAW STRATEGIC MINERALS]",
                "[2. SYNTHESIZED ADVANCED ALLOYS]",
                "[3. MODULAR SUIT COMPONENTS]"
            ];
            var _cat_w = 348;
            for (var ct = 0; ct < 3; ct++) {
                var _cx = _td_x + ct * (_cat_w + 13);
                var _c_sel = (trade_selected_cat == ct);
                var _c_hov = (_mx >= _cx && _mx <= _cx + _cat_w && _my >= _cat_y && _my <= _cat_y + 30);
                if (_c_hov && _click) trade_selected_cat = ct;

                draw_set_color(_c_sel ? make_color_rgb(20, 50, 75) : (_c_hov ? make_color_rgb(16, 32, 48) : make_color_rgb(12, 18, 26)));
                draw_rectangle(_cx, _cat_y, _cx + _cat_w, _cat_y + 30, false);
                draw_set_color(_c_sel ? make_color_rgb(100, 220, 255) : make_color_rgb(40, 65, 95));
                draw_rectangle(_cx, _cat_y, _cx + _cat_w, _cat_y + 30, true);

                draw_set_color(_c_sel ? c_white : make_color_rgb(160, 190, 220));
                draw_text(_cx + 14, _cat_y + 7, _cat_names[ct]);
            }

            // 3. Commodity Cards Grid
            var _grid_y = _cat_y + 38;
            var _all_items = _fm.get_faction_trade_inventory(trade_selected_faction);
            var _cat_filter = (trade_selected_cat == 0 ? "minerals" : (trade_selected_cat == 1 ? "alloys" : "parts"));
            var _filtered_items = [];
            for (var it = 0; it < array_length(_all_items); it++) {
                if (_all_items[it].cat == _cat_filter) {
                    array_push(_filtered_items, _all_items[it]);
                }
            }

            for (var i = 0; i < array_length(_filtered_items); i++) {
                var _item = _filtered_items[i];
                var _iy = _grid_y + (i - trade_scroll_offset) * 86;
                var _iw = _pan_w - 60; // 1070 px
                var _ih = 78;
                if (_iy < _grid_y - 10 || _iy > _pan_y + _pan_h - 90) continue;

                draw_set_color(make_color_rgb(12, 18, 26));
                draw_rectangle(_td_x, _iy, _td_x + _iw, _iy + _ih, false);
                draw_set_color(make_color_rgb(35, 60, 90));
                draw_rectangle(_td_x, _iy, _td_x + _iw, _iy + _ih, true);

                // Player Stock Count
                var _owned = 0;
                if (_item.cat == "minerals") {
                    _owned = _gm.get_raw_material(_item.id);
                } else if (_item.cat == "alloys") {
                    _owned = _gm.get_alloy(_item.id);
                } else if (_item.cat == "parts") {
                    var _slot_arr = variable_struct_get(_gm.inventory.parts, _item.slot) ?? [];
                    for (var p = 0; p < array_length(_slot_arr); p++) {
                        if (_slot_arr[p].id == _item.id) _owned++;
                    }
                }

                // Item Name, Description, Demand
                draw_set_color(make_color_rgb(255, 215, 80));
                draw_text(_td_x + 14, _iy + 8, _item.name);
                draw_set_color(make_color_rgb(160, 190, 220));
                draw_text_ext(_td_x + 14, _iy + 28, _item.desc, 13, 540);
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_text(_td_x + 14, _iy + 48, "In Inventory: " + string(_owned) + " Units  |  Demand: " + string(round(_item.demand_mult * 100)) + "% Parity");

                // Price Tags
                draw_set_color(make_color_rgb(80, 220, 255));
                draw_text(_td_x + 580, _iy + 16, "Buy Price: " + string(_item.buy_price) + " Cr");
                draw_set_color(make_color_rgb(255, 200, 80));
                draw_text(_td_x + 580, _iy + 42, "Sell Price: " + string(_item.sell_price) + " Cr");

                // Buy 1 Button
                var _b1_x = _td_x + 780;
                var _b1_y = _iy + 16;
                var _b1_w = 85;
                var _b1_h = 44;
                var _b1_hov = (_mx >= _b1_x && _mx <= _b1_x + _b1_w && _my >= _b1_y && _my <= _b1_y + _b1_h);
                if (_b1_hov && _click) _fm.execute_trade_buy(trade_selected_faction, _item, 1);

                draw_set_color(_b1_hov ? make_color_rgb(25, 75, 45) : make_color_rgb(16, 48, 30));
                draw_rectangle(_b1_x, _b1_y, _b1_x + _b1_w, _b1_y + _b1_h, false);
                draw_set_color(make_color_rgb(60, 220, 120));
                draw_rectangle(_b1_x, _b1_y, _b1_x + _b1_w, _b1_y + _b1_h, true);
                draw_set_color(c_white);
                draw_text(_b1_x + 14, _b1_y + 14, "BUY 1");

                // Buy 5 Button
                var _b5_x = _b1_x + _b1_w + 8;
                var _b5_w = 85;
                var _b5_h = 44;
                var _b5_hov = (_mx >= _b5_x && _mx <= _b5_x + _b5_w && _my >= _b1_y && _my <= _b1_y + _b5_h);
                if (_b5_hov && _click) _fm.execute_trade_buy(trade_selected_faction, _item, 5);

                draw_set_color(_b5_hov ? make_color_rgb(25, 75, 45) : make_color_rgb(16, 48, 30));
                draw_rectangle(_b5_x, _b1_y, _b5_x + _b5_w, _b1_y + _b5_h, false);
                draw_set_color(make_color_rgb(60, 220, 120));
                draw_rectangle(_b5_x, _b1_y, _b5_x + _b5_w, _b1_y + _b5_h, true);
                draw_set_color(c_white);
                draw_text(_b5_x + 14, _b1_y + 14, "BUY 5");

                // Sell 1 Button
                var _s1_x = _b5_x + _b5_w + 14;
                var _s1_w = 85;
                var _s1_h = 44;
                var _s1_hov = (_mx >= _s1_x && _mx <= _s1_x + _s1_w && _my >= _b1_y && _my <= _b1_y + _s1_h);
                if (_s1_hov && _click) _fm.execute_trade_sell(trade_selected_faction, _item, 1);

                draw_set_color(_s1_hov ? make_color_rgb(75, 55, 20) : make_color_rgb(48, 35, 14));
                draw_rectangle(_s1_x, _b1_y, _s1_x + _s1_w, _b1_y + _s1_h, false);
                draw_set_color(make_color_rgb(240, 180, 60));
                draw_rectangle(_s1_x, _b1_y, _s1_x + _s1_w, _b1_y + _s1_h, true);
                draw_set_color(c_white);
                draw_text(_s1_x + 14, _b1_y + 14, "SELL 1");

                // Sell All Button
                var _sa_x = _s1_x + _s1_w + 8;
                var _sa_w = 88;
                var _sa_h = _s1_h;
                var _sa_hov = (_mx >= _sa_x && _mx <= _sa_x + _sa_w && _my >= _b1_y && _my <= _b1_y + _sa_h);
                if (_sa_hov && _click) _fm.execute_trade_sell(trade_selected_faction, _item, 999);
                draw_set_color(_sa_hov ? make_color_rgb(75, 55, 20) : make_color_rgb(48, 35, 14));
                draw_rectangle(_sa_x, _b1_y, _sa_x + _sa_w, _b1_y + _sa_h, false);
                draw_set_color(make_color_rgb(240, 180, 60));
                draw_rectangle(_sa_x, _b1_y, _sa_x + _sa_w, _b1_y + _sa_h, true);
                draw_set_color(c_white);
                draw_text(_sa_x + 10, _b1_y + 14, "SELL ALL");
            }
        }
    }
}


else if (active_tab == 4) {
    var _sub_tabs_fs = [
        "[1. WARSHIP SCHEMATIC & FORGE]",
        "[2. CELESTIAL NAVIGATION & TRANSIT]",
        "[3. RIVAL ARMS CONGLOMERATES]"
    ];
    var _fsub_w = floor((_pan_w - 48) / 3);
    var _fsub_y = _pan_y + 8;
    for (var fst = 0; fst < 3; fst++) {
        var _fstbx = _pan_x + 16 + fst * (_fsub_w + 12);
        var _fstb_act = (flagship_subtab == fst);
        var _fstb_hov = (_mx >= _fstbx && _mx <= _fstbx + _fsub_w && _my >= _fsub_y && _my <= _fsub_y + 28);
        if (_fstb_hov && _click) flagship_subtab = fst;

        draw_set_color(_fstb_act ? make_color_rgb(30, 70, 110) : (_fstb_hov ? make_color_rgb(20, 40, 60) : make_color_rgb(14, 22, 32)));
        draw_rectangle(_fstbx + _sx, _fsub_y + _sy, _fstbx + _fsub_w + _sx, _fsub_y + 28 + _sy, false);
        draw_set_color(_fstb_act ? make_color_rgb(100, 200, 255) : make_color_rgb(45, 75, 110));
        draw_rectangle(_fstbx + _sx, _fsub_y + _sy, _fstbx + _fsub_w + _sx, _fsub_y + 28 + _sy, true);
        draw_set_color(_fstb_act ? c_white : make_color_rgb(160, 190, 220));
        draw_text(_fstbx + 14 + _sx, _fsub_y + 6 + _sy, _sub_tabs_fs[fst]);
    }

    if (instance_exists(obj_GameManager)) {
        _gm = obj_GameManager;
        var _fs = _gm.flagship;

        // =====================================================================
        // SUBTAB 0: WARSHIP SCHEMATIC, 8-DIVISION REFITS & MASTER PROTOCOLS (Docs 23 & 24)
        // =====================================================================
        if (flagship_subtab == 0) {
            var _fx = _pan_x + 24;
            var _fy = _pan_y + 40;
            var _fw = _pan_w - 48;

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_fx, _fy, "== PRE-WAR EXPERIMENTAL DREADNOUGHT: " + string_upper(_fs.name) + " (" + _fs.class + ") ==");

            // Origin Lore Banner
            var _lor_y = _fy + 20;
            var _lor_h = 42;
            draw_set_color(make_color_rgb(14, 20, 30));
            draw_rectangle(_fx, _lor_y, _fx + _fw, _lor_y + _lor_h, false);
            draw_set_color(make_color_rgb(40, 70, 105));
            draw_rectangle(_fx, _lor_y, _fx + _fw, _lor_y + _lor_h, true);

            draw_set_color(make_color_rgb(255, 220, 120));
            draw_text(_fx + 12, _lor_y + 4, "SCAVENGER ORIGIN: " + _fs.origin_lore);
            draw_set_color(make_color_rgb(170, 195, 220));
            var _proto_label = (_fs.specialization_protocol == "forge_titan") ? "INDUSTRIAL FORGE TITAN" :
                               ((_fs.specialization_protocol == "siege_fortress") ? "ORBITAL SIEGE FORTRESS" :
                               ((_fs.specialization_protocol == "shadow_panopticon") ? "SHADOW PANOPTICON" : "STANDARD FLEET"));
            draw_text(_fx + 12, _lor_y + 22, "Stationed Orbit: " + _fs.current_sphere + "  |  Hull: " + string(_fs.hull_hp) + " / " + string(_fs.hull_max_hp) + " HP  |  Transit: " + (_fs.transit_turns_left > 0 ? ("En route to " + _fs.destination_sphere + " (" + string(_fs.transit_turns_left) + "T)") : "Stationary") + "  |  Doctrine: " + _proto_label);

            // 4-Category Division Switcher (concise button labels to prevent overflow)
            var _cat_names = [
                "[1. PRODUCTION & HARVEST]",
                "[2. DEFENSE & WEAPONS]",
                "[3. DRIVES & PILOT SUITE]",
                "[4. SIGINT & FLEET COMMAND]"
            ];
            var _cat_w = (_fw - 36) / 4;
            var _cat_y = _lor_y + _lor_h + 8;
            var _cat_h = 28;

            for (var c = 0; c < 4; c++) {
                var _cx = _fx + c * (_cat_w + 12);
                var _is_cat_act = (flagship_division_category == c);
                var _c_hov = (_mx >= _cx && _mx <= _cx + _cat_w && _my >= _cat_y && _my <= _cat_y + _cat_h);
                if (_c_hov && _click) flagship_division_category = c;

                draw_set_color(_is_cat_act ? make_color_rgb(30, 80, 120) : (_c_hov ? make_color_rgb(22, 45, 68) : make_color_rgb(14, 22, 32)));
                draw_rectangle(_cx, _cat_y, _cx + _cat_w, _cat_y + _cat_h, false);
                draw_set_color(_is_cat_act ? make_color_rgb(100, 220, 255) : make_color_rgb(45, 75, 110));
                draw_rectangle(_cx, _cat_y, _cx + _cat_w, _cat_y + _cat_h, true);
                draw_set_color(_is_cat_act ? c_white : make_color_rgb(170, 200, 230));
                draw_text(_cx + 12, _cat_y + 6, _cat_names[c]);
            }

            // All 8 Divisions Data Structure (Docs 23 & 24)
            var _divisions = [
                // Category 0: Production & Harvest
                {
                    id: "fabrication_tier", cat: 0,
                    title: "DIV 1: MOLECULAR FABRICATION CORE", icon: "FOUNDRY",
                    desc: "Nanite sintering crucibles printing mobile suit chassis at atomic scale.",
                    tiers: [
                        "T1: Scrapline Assembler (1 Bay, Standard Print Speed)",
                        "T2: Dual Sintering Bays (2 Bays, -25% Print Time)",
                        "T3: Tri-Core Nanite Crucible (3 Bays, -50% Time, +5% Masterwork)",
                        "T4: Pre-War Archeotech Replicator (4 Bays, -70% Time, +15% Masterwork)",
                        "T5: Omega Sovereign Synthesizer (5 Bays, +25% S-Grade, +15% Armor/Power!)"
                    ],
                    alloys: ["alloy_vanguard_comp", "alloy_aerosteel_flux", "alloy_adamantine_carbide", "alloy_reactive_damascus"],
                    costs: [250000, 600000, 1500000, 3500000]
                },
                {
                    id: "mining_tier", cat: 0,
                    title: "DIV 2: MINING SILLS & DRONE REFINERY", icon: "HARVEST",
                    desc: "Automated extraction shuttles boosting planetary ore yields and refining slag.",
                    tiers: [
                        "T1: Manual Tender Shuttles (+25% Local Planetary Yield)",
                        "T2: Magnetic Harvester Drones (+50% Local Yield, +50% Depot Storage)",
                        "T3: Deep-Core Plasma Tractor (+100% Local Yield, +10% Rare Isotopes)",
                        "T4: Nanite Centrifuge Sieve (+150% Local Yield, Auto-Purify Slag)",
                        "T5: Planetary Siphon Harvester Array (+250% Yield, Passively +15kg Ore/T!)"
                    ],
                    alloys: ["alloy_vanguard_comp", "alloy_hyperion_matrix", "alloy_adamantine_carbide", "alloy_chobham_reactive"],
                    costs: [200000, 500000, 1200000, 3000000]
                },

                // Category 1: Defense & Weapons
                {
                    id: "defense_tier", cat: 1,
                    title: "DIV 3: HULL ARMOR, DEFLECTION & CIWS", icon: "DEFENSE",
                    desc: "Point-defense turret batteries and kinetic barriers shielding the flagship and outposts.",
                    tiers: [
                        "T1: Standard Reactive Plate (8,000 HP, Baseline Raid Defense)",
                        "T2: Twin Flak CIWS (12,000 HP, +25% Pirate Raid Defense Rate)",
                        "T3: Hard-Light Kinetic Deflection (18,000 HP, +50% Pirate Raid Defense)",
                        "T4: Phase Displacement Matrix (26,000 HP, Outpost Mining Raids Nullified)",
                        "T5: Aegis Sovereign Fortress Barrier (40,000 HP, Sol-Wide Raid Immunity!)"
                    ],
                    alloys: ["alloy_vanguard_comp", "alloy_hyperion_matrix", "alloy_adamantine_carbide", "alloy_chobham_reactive"],
                    costs: [180000, 450000, 1100000, 2800000]
                },
                {
                    id: "weapons_tier", cat: 1,
                    title: "DIV 4: SPINAL ARTILLERY & FIRE SUPPORT", icon: "WEAPONS",
                    desc: "Spinal kinetic cannons and particle beams delivering tactical strikes in combat.",
                    tiers: [
                        "T1: Point-Defense Autocannons (No Tactical Bombardment)",
                        "T2: Twin 600mm Mass Drivers (Orbital Strike: 600-1100 Dmg, 3T CD)",
                        "T3: Spinal Particle Lance (High Beam Strike: 1200-1800 Dmg, 2T CD)",
                        "T4: Tungsten Kinetic Rod Array (Catastrophic Rods: 2000-3000 Dmg, 2T CD)",
                        "T5: Doomsday Tachyon Cleaver (Apocalyptic Strike: 3500-5000 Dmg, 1T CD!)"
                    ],
                    alloys: ["alloy_vanguard_comp", "alloy_aerosteel_flux", "alloy_adamantine_carbide", "alloy_reactive_damascus"],
                    costs: [350000, 800000, 2000000, 4500000]
                },

                // Category 2: Drives & Pilots
                {
                    id: "propulsion_tier", cat: 2,
                    title: "DIV 5: PROPULSION & TACHYON FTL DRIVE", icon: "DRIVE",
                    desc: "High-thrust graviton manifolds enabling high-speed planetary transit across Sol.",
                    tiers: [
                        "T1: Ion Thruster Verniers (Standard Sol Transit: 2-3 Turns)",
                        "T2: Fusion-Plasma Drive Manifolds (Reduced Transit: 1-2 Turns)",
                        "T3: Graviton Compression Drive (Rapid Transit: Exactly 1 Turn Across Sol)",
                        "T4: Sub-Space Micro-Warp Drive (1 Turn Transit + Tactical Emergency Warp)",
                        "T5: Tachyon Fold Warp Core (Instantaneous 0-Turn Planetary Transit!)"
                    ],
                    alloys: ["alloy_vanguard_comp", "alloy_aerosteel_flux", "alloy_adamantine_carbide", "alloy_reactive_damascus"],
                    costs: [220000, 550000, 1300000, 3200000]
                },
                {
                    id: "pilot_suite_tier", cat: 2,
                    title: "DIV 6: NEURAL HOLODECKS & MED-BAY", icon: "PILOT",
                    desc: "Cryo-regen pods and neural simulators for pilot training and psychological therapy.",
                    tiers: [
                        "T1: Standard Crew Bunks (Baseline Fatigue Recovery)",
                        "T2: Cryo-Regen Medical Pods (Hospitalized Pilots Recover 2x Faster)",
                        "T3: Neural Link Sync Holodeck (All Roster Pilots Passively +1 Combat Stat/T)",
                        "T4: Cybernetic Neural Calibrator (Genkai Pilot Reflex Limit +20% Evasion)",
                        "T5: Tachyon Mind-Link Nexus (Trauma Therapy: Stabilizes Berserkers to Masters!)"
                    ],
                    alloys: ["alloy_vanguard_comp", "alloy_hyperion_matrix", "alloy_adamantine_carbide", "alloy_chobham_reactive"],
                    costs: [190000, 480000, 1250000, 2900000]
                },

                // Category 3: SIGINT & Fleet Command
                {
                    id: "sigint_tier", cat: 3,
                    title: "DIV 7: SIGINT & EW PANOPTICON ARRAY", icon: "INTEL",
                    desc: "Tachyon sensory globes intercepting transmissions, black-market deals, and rival corps.",
                    tiers: [
                        "T1: Standard System Radar (Basic In-Sphere Tracking)",
                        "T2: Deep-Space Tachyon Dome (Forecasts Pirate Raids 2 Turns Ahead)",
                        "T3: Black-Market Intercept Matrix (15% Market Trade Price Discount)",
                        "T4: Corporate Network Infiltration (Immune to Corporate Counter-Sabotage)",
                        "T5: Prometheus Panopticon Array (Siphons +1% Market Share Every 5 Turns!)"
                    ],
                    alloys: ["alloy_vanguard_comp", "alloy_hyperion_matrix", "alloy_adamantine_carbide", "alloy_reactive_damascus"],
                    costs: [210000, 520000, 1400000, 3400000]
                },
                {
                    id: "command_tier", cat: 3,
                    title: "DIV 8: STRATEGIC COMMAND BRIDGE & CIC", icon: "COMMAND",
                    desc: "Tactical battle coordinator issuing real-time firing coordinates and sovereign edicts.",
                    tiers: [
                        "T1: Makeshift Salvage Bridge (Standard PMC Command Operations)",
                        "T2: Fleet Tactical CIC (+15% Revenue from All PMC Contracts)",
                        "T3: Multi-Wing Sortie Command (Deploy +1 Allied Mobile Suit in Combat)",
                        "T4: Sovereign Warlord War Room (+25% Expedition Success, +50% Daily Tribute)",
                        "T5: Apex Hegemon Command Nexus (Tactical Supremacy: +2 AP & +20% Acc to Units!)"
                    ],
                    alloys: ["alloy_vanguard_comp", "alloy_aerosteel_flux", "alloy_adamantine_carbide", "alloy_reactive_damascus"],
                    costs: [260000, 650000, 1600000, 4000000]
                }
            ];

            // Filter the 2 divisions for current category
            var _cat_divs = [];
            for (var d = 0; d < array_length(_divisions); d++) {
                if (_divisions[d].cat == flagship_division_category) array_push(_cat_divs, _divisions[d]);
            }

            // Render 2 Division Cards Side-by-Side
            var _card_y_start = _cat_y + _cat_h + 8;
            var _card_w = (_fw - 16) / 2;
            var _card_h = 250;

            for (var cd = 0; cd < array_length(_cat_divs); cd++) {
                var _div = _cat_divs[cd];
                var _card_x = _fx + cd * (_card_w + 16);
                var _cur_t = variable_struct_get(_fs.upgrades, _div.id) ?? 1;

                draw_set_color(make_color_rgb(10, 16, 24));
                draw_rectangle(_card_x, _card_y_start, _card_x + _card_w, _card_y_start + _card_h, false);
                draw_set_color(make_color_rgb(30, 50, 75));
                draw_rectangle(_card_x, _card_y_start, _card_x + _card_w, _card_y_start + _card_h, true);

                // Division Header & Tier Badge
                draw_set_color(make_color_rgb(255, 215, 80));
                var _div_t_sc = min(1.0, (_card_w - 134) / max(1, string_width(_div.title)));
                draw_text_transformed(_card_x + 14, _card_y_start + 8, _div.title, _div_t_sc, _div_t_sc, 0);
                draw_set_color(make_color_rgb(0, 220, 255));
                draw_text(_card_x + _card_w - 110, _card_y_start + 8, "[TIER " + string(_cur_t) + " / 5]");

                // 5 Visual Progression Pips
                var _pip_x_start = _card_x + 14;
                var _pip_y = _card_y_start + 30;

                for (var p = 1; p <= 5; p++) {
                    var _px = _pip_x_start + (p - 1) * 24;
                    var _p_unlocked = (p <= _cur_t);
                    draw_set_color(_p_unlocked ? make_color_rgb(0, 220, 120) : make_color_rgb(25, 35, 45));
                    draw_rectangle(_px, _pip_y, _px + 18, _pip_y + 8, false);
                    draw_set_color(_p_unlocked ? make_color_rgb(140, 255, 180) : make_color_rgb(45, 60, 75));
                    draw_rectangle(_px, _pip_y, _px + 18, _pip_y + 8, true);
                }

                draw_set_color(make_color_rgb(180, 205, 230));
                draw_text_ext(_card_x + 140, _card_y_start + 26, _div.desc, 14, _card_w - 154);

                // 5 Tier Breakdown List with clean vertical spacing
                var _tier_list_y = _card_y_start + 58;
                for (var t = 0; t < 5; t++) {
                    var _t_num = t + 1;
                    var _is_cur = (_t_num == _cur_t);
                    var _is_past = (_t_num < _cur_t);
                    var _prefix = _is_cur ? "> " : (_is_past ? "+ " : "- ");

                    if (_is_cur) {
                        draw_set_color(make_color_rgb(255, 225, 100));
                    } else if (_is_past) {
                        draw_set_color(make_color_rgb(130, 200, 150));
                    } else {
                        draw_set_color(make_color_rgb(120, 140, 160));
                    }
                    var _tier_line = _prefix + _div.tiers[t];
                    var _tl_sc = min(0.86, (_card_w - 28) / max(1, string_width(_tier_line)));
                    draw_text_transformed(_card_x + 14, _tier_list_y + t * 21, _tier_line, _tl_sc, _tl_sc, 0);
                }

                // Upgrade Button & Resource Checks
                var _ub_y = _card_y_start + 192;
                var _can_upg = (_cur_t < 5);

                if (_can_upg) {
                    var _req_c = _div.costs[_cur_t - 1];
                    var _req_a = _div.alloys[_cur_t - 1];
                    var _has_f = (_gm.funds >= _req_c);
                    var _has_a = (_gm.get_alloy(_req_a) >= 5);
                    var _ub_hov = (_mx >= _card_x + 14 && _mx <= _card_x + _card_w - 14 && _my >= _ub_y && _my <= _ub_y + 44);

                    if (_ub_hov && _click && _has_f && _has_a) {
                        _gm.flagship_upgrade(_div.id);
                    }

                    draw_set_color((_has_f && _has_a) ? (_ub_hov ? make_color_rgb(30, 70, 50) : make_color_rgb(18, 40, 28)) : make_color_rgb(18, 22, 28));
                    draw_rectangle(_card_x + 14, _ub_y, _card_x + _card_w - 14, _ub_y + 44, false);
                    draw_set_color((_has_f && _has_a) ? make_color_rgb(80, 220, 120) : make_color_rgb(45, 60, 75));
                    draw_rectangle(_card_x + 14, _ub_y, _card_x + _card_w - 14, _ub_y + 44, true);

                    draw_set_color((_has_f && _has_a) ? c_white : c_gray);
                    draw_text(_card_x + 24, _ub_y + 5, "[* UPGRADE TO TIER " + string(_cur_t + 1) + "]");
                    draw_set_color((_has_f && _has_a) ? make_color_rgb(200, 255, 200) : c_gray);
                    var _req_a_lbl = format_display_label(_req_a);
                    var _upg_cost_txt = "Cost: " + string(_req_c) + " Cr  +  5x " + _req_a_lbl + " (Have: " + string(_gm.get_alloy(_req_a)) + ")";
                    draw_text_transformed(_card_x + 24, _ub_y + 23, _upg_cost_txt, min(0.95, (_card_w - 48) / max(1, string_width(_upg_cost_txt))), 0.95, 0);
                } else {
                    draw_set_color(make_color_rgb(20, 32, 45));
                    draw_rectangle(_card_x + 14, _ub_y, _card_x + _card_w - 14, _ub_y + 44, false);
                    draw_set_color(make_color_rgb(60, 140, 220));
                    draw_rectangle(_card_x + 14, _ub_y, _card_x + _card_w - 14, _ub_y + 44, true);
                    draw_set_color(make_color_rgb(100, 220, 255));
                    draw_text(_card_x + 24, _ub_y + 13, "* APEX ARCHEOTECH TIER 5 RATIFIED (MAX PROGRESSION)");
                }
            }

            // =================================================================
            // FLAGSHIP SPECIALIZATION PROTOCOLS (MASTER DOCTRINES - Doc 24)
            // =================================================================
            var _t3_count = 0;
            var _chk_tracks = ["fabrication_tier", "mining_tier", "defense_tier", "weapons_tier", "propulsion_tier", "pilot_suite_tier", "sigint_tier", "command_tier"];
            for (var tk = 0; tk < array_length(_chk_tracks); tk++) {
                if ((variable_struct_get(_fs.upgrades, _chk_tracks[tk]) ?? 1) >= 3) _t3_count++;
            }

            var _proto_y = _card_y_start + _card_h + 8;
            var _proto_w = (_fw - 20) / 3;
            var _proto_h = 145;

            draw_set_color(make_color_rgb(255, 220, 100));
            draw_text(_fx, _proto_y, "== FLAGSHIP SPECIALIZATION PROTOCOLS // MASTER ENDGAME DOCTRINES (Requires 4 Divisions at Tier 3+ | Current: " + string(_t3_count) + "/4) ==");

            var _protocols = [
                {
                    id: "forge_titan",
                    name: "PROTOCOL A: INDUSTRIAL FORGE TITAN",
                    desc: "-40% Chassis Fabrication Costs\n+1 Active Manufacturing Bay\n3.0x Planetary Mining Yield Multiplier"
                },
                {
                    id: "siege_fortress",
                    name: "PROTOCOL B: ORBITAL SIEGE FORTRESS",
                    desc: "+50% Orbital Strike Bombardment Dmg\n+25,000 Warship Hull Integrity\n+35% Allied Grid Armor Defense"
                },
                {
                    id: "shadow_panopticon",
                    name: "PROTOCOL C: SHADOW PANOPTICON",
                    desc: "Instant 0-Turn Planetary Tachyon Fold\nNullifies Corporate Sabotage\nSiphons +2% Market Share Every 4T"
                }
            ];

            for (var pr = 0; pr < 3; pr++) {
                var _pdata = _protocols[pr];
                var _px = _fx + pr * (_proto_w + 10);
                var _py = _proto_y + 20;
                var _is_active = (_fs.specialization_protocol == _pdata.id);
                var _unlocked = (_t3_count >= 4);

                var _pb_hov = (_mx >= _px && _mx <= _px + _proto_w && _my >= _py && _my <= _py + _proto_h);
                if (_pb_hov && _click && _unlocked) {
                    _gm.flagship_set_specialization(_pdata.id);
                }

                draw_set_color(_is_active ? make_color_rgb(32, 60, 40) : (_unlocked ? (_pb_hov ? make_color_rgb(24, 40, 56) : make_color_rgb(14, 20, 28)) : make_color_rgb(10, 12, 16)));
                draw_rectangle(_px, _py, _px + _proto_w, _py + _proto_h, false);
                draw_set_color(_is_active ? make_color_rgb(100, 255, 140) : (_unlocked ? make_color_rgb(60, 110, 160) : make_color_rgb(40, 45, 55)));
                draw_rectangle(_px, _py, _px + _proto_w, _py + _proto_h, true);

                draw_set_color(_is_active ? make_color_rgb(255, 220, 100) : (_unlocked ? c_white : c_gray));
                draw_text(_px + 12, _py + 8, _pdata.name);

                draw_set_color(_unlocked ? make_color_rgb(170, 200, 220) : make_color_rgb(100, 110, 120));
                draw_text_ext(_px + 12, _py + 28, _pdata.desc, 17, _proto_w - 24);

                var _btn_y = _py + _proto_h - 32;
                var _badge = _is_active ? "* [RATIFIED ACTIVE DOCTRINE]" : (_unlocked ? "[CLICK TO RATIFY DOCTRINE]" : "[LOCKED: Requires 4 T3+ Divisions]");
                draw_set_color(_is_active ? make_color_rgb(40, 100, 60) : (_unlocked ? make_color_rgb(18, 50, 75) : make_color_rgb(16, 20, 26)));
                draw_rectangle(_px + 10, _btn_y, _px + _proto_w - 10, _btn_y + 24, false);
                draw_set_color(_is_active ? make_color_rgb(80, 240, 120) : (_unlocked ? make_color_rgb(0, 220, 255) : make_color_rgb(45, 55, 65)));
                draw_rectangle(_px + 10, _btn_y, _px + _proto_w - 10, _btn_y + 24, true);

                draw_set_color(_is_active ? c_white : (_unlocked ? make_color_rgb(180, 240, 255) : c_gray));
                draw_text(_px + 16, _btn_y + 4, _badge);
            }
        }

        // =====================================================================
        // SUBTAB 1: CELESTIAL NAVIGATION & ORBITAL TRANSIT (Doc 23)
        // =====================================================================
        else if (flagship_subtab == 1) {
            var _nx = _pan_x + 24;
            var _ny = _pan_y + 40;
            var _nw = _pan_w - 48;

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_nx, _ny, "== SOL SYSTEM CELESTIAL NAVIGATION & ORBITAL TRANSIT ==");
            draw_set_color(make_color_rgb(160, 190, 220));
            draw_text(_nx, _ny + 18, "Stationing the USN-X Hephaestus in a planetary sphere boosts local mining yields by +25% to +100% and links fleet fire support.");

            var _spheres_data = [
                { id: "Earth Sphere", name: "Earth Sphere & L-5 Lagrange", desc: "Low Earth orbit industrial habitats and lunar staging bases. Controlled by Terran Coalition." },
                { id: "Martian Sphere", name: "Martian Orbital Sphere", desc: "Phobos garrison yards and Olympus basalt research platforms. High corporate presence." },
                { id: "Asteroid Belt", name: "The Asteroid Belt Fringe", desc: "Ceres hub and Psyche metal spires. Vast mineral veins and Scrapline debris." },
                { id: "Jovian Outer Sphere", name: "Jovian Outer Moon System", desc: "Europa hydrothermal vents and Io volcanic calderas. Stronghold of the Outer Colonies." },
                { id: "Saturnian Outer Sphere", name: "Saturnian Ring Platforms", desc: "Titan methane basins and Enceladus cryo-refineries. Contested industrial outpost." },
                { id: "Deep Solar Frontier", name: "Deep Solar Void & Kuiper Belt", desc: "Derelict shipyards and unpoliced pirate redoubts. Extreme resource hazards." }
            ];

            var _sp_y_start = _ny + 44;
            var _sp_card_h = 76;

            for (var si = 0; si < array_length(_spheres_data); si++) {
                var _spd = _spheres_data[si];
                var _spy = _sp_y_start + si * (_sp_card_h + 8);
                var _is_here = (_fs.current_sphere == _spd.id);
                var _is_target = (_fs.destination_sphere == _spd.id);

                draw_set_color(_is_here ? make_color_rgb(18, 42, 60) : (_is_target ? make_color_rgb(45, 36, 16) : make_color_rgb(10, 16, 24)));
                draw_rectangle(_nx, _spy, _nx + _nw, _spy + _sp_card_h, false);
                draw_set_color(_is_here ? make_color_rgb(0, 220, 255) : (_is_target ? make_color_rgb(255, 180, 40) : make_color_rgb(30, 50, 75)));
                draw_rectangle(_nx, _spy, _nx + _nw, _spy + _sp_card_h, true);

                draw_set_color(c_white);
                draw_text(_nx + 16, _spy + 10, _spd.name);

                var _m_pcts = [25, 50, 100, 150, 250];
                var _m_pct = _m_pcts[clamp(_fs.upgrades.mining_tier - 1, 0, 4)];
                if (_fs.specialization_protocol == "forge_titan") _m_pct = floor(_m_pct * 1.5);
                var _stat_badge = _is_here ? ("[FLAGSHIP STATIONED HERE - +" + string(_m_pct) + "% ORE BOOST ACTIVE]") :
                                  (_is_target ? ("[TRANSIT IN PROGRESS: " + string(_fs.transit_turns_left) + " TURNS REMAINING]") : "[ORBITAL CONCESSION]");
                draw_set_color(_is_here ? make_color_rgb(0, 240, 255) : (_is_target ? make_color_rgb(255, 200, 50) : make_color_rgb(140, 170, 200)));
                draw_text(_nx + 380, _spy + 10, _stat_badge);

                // Constrain description width so it never touches the transit button
                draw_set_color(make_color_rgb(170, 195, 220));
                draw_text_ext(_nx + 16, _spy + 34, _spd.desc, 16, _nw - 260);

                // Transit Button
                if (!_is_here && !_is_target) {
                    var _tb_x = _nx + _nw - 225;
                    var _tb_y = _spy + 20;
                    var _tb_w = 210;
                    var _tb_h = 36;
                    var _tb_hov = (_mx >= _tb_x && _mx <= _tb_x + _tb_w && _my >= _tb_y && _my <= _tb_y + _tb_h);

                    if (_tb_hov && _click) {
                        _gm.flagship_travel_to(_spd.id);
                    }

                    draw_set_color(_tb_hov ? make_color_rgb(30, 70, 100) : make_color_rgb(18, 38, 55));
                    draw_rectangle(_tb_x, _tb_y, _tb_x + _tb_w, _tb_y + _tb_h, false);
                    var _is_instant = (_fs.upgrades.propulsion_tier >= 5 || _fs.specialization_protocol == "shadow_panopticon");
                    draw_set_color(_is_instant ? make_color_rgb(255, 120, 240) : make_color_rgb(80, 180, 255));
                    draw_rectangle(_tb_x, _tb_y, _tb_x + _tb_w, _tb_y + _tb_h, true);
                    draw_set_color(c_white);
                    draw_text(_tb_x + 14, _tb_y + 10, _is_instant ? "[0-TURN TACHYON FOLD]" : "[ENGAGE TRANSIT DRIVE]");
                }
            }
        }

        // =====================================================================
        // SUBTAB 2: RIVAL CORPORATE ARMS MANUFACTURERS (Doc 23)
        // =====================================================================
        else if (flagship_subtab == 2) {
            var _rx = _pan_x + 24;
            var _ry = _pan_y + 40;
            var _rw = _pan_w - 48;

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_rx, _ry + 4, "== RIVAL CORPORATE ARMS CONGLOMERATES & SOL MARKET MONOPOLIES ==");

            // View Mode Toggle (Stock Exchange vs Base Brig & Nemesis Radar) (Goal E)
            var _tgl_btn_w = 400;
            var _tgl_btn_x = _rx + _rw - _tgl_btn_w;
            var _tgl_btn_y = _ry;
            var _tgl_hov = (_mx >= _tgl_btn_x && _mx <= _tgl_btn_x + _tgl_btn_w && _my >= _tgl_btn_y && _my <= _tgl_btn_y + 24);
            if (_tgl_hov && _click) {
                espionage_brig_view_mode = !espionage_brig_view_mode;
                scr_audio_play_ui("toggle");
            }
            scr_draw_snes_button(_tgl_btn_x, _tgl_btn_y, _tgl_btn_w, 24, espionage_brig_view_mode ? "[<< CORPORATE STOCK EXCHANGE]" : "[BASE DETENTION BRIG & NEMESIS RADAR >>]", _tgl_hov, espionage_brig_view_mode, espionage_brig_view_mode ? make_color_rgb(80, 220, 140) : make_color_rgb(255, 140, 60));

            var _rc = _gm.rival_corporations;

            if (espionage_brig_view_mode) {
                var _nem_mgr = instance_exists(obj_NemesisManager) ? obj_NemesisManager : undefined;
                var _nem_list = (!is_undefined(_nem_mgr)) ? _nem_mgr.active_nemeses : [];
                var _pris_list = (!is_undefined(_nem_mgr)) ? _nem_mgr.prisoner_list : [];

                var _b_col_w = floor((_rw - 16) / 2);
                var _b_col_h = 542;
                var _b_y = _ry + 30;

                // --- LEFT BOX: ACTIVE NEMESIS HIT CONTRACTS / NAMED RIVAL DOSSIER ---
                if (!variable_instance_exists(id, "rival_dossier_mode")) rival_dossier_mode = false;
                var _nl_x = _rx;
                draw_set_color(make_color_rgb(12, 16, 24));
                draw_rectangle(_nl_x, _b_y, _nl_x + _b_col_w, _b_y + _b_col_h, false);
                draw_set_color(rival_dossier_mode ? make_color_rgb(255, 195, 60) : make_color_rgb(255, 90, 90));
                draw_rectangle(_nl_x, _b_y, _nl_x + _b_col_w, _b_y + _b_col_h, true);

                var _rd_btn_w = 156;
                var _rd_btn_x = _nl_x + _b_col_w - _rd_btn_w - 10;
                var _rd_btn_y = _b_y + 8;
                var _rd_hov = point_in_rectangle(_mx, _my, _rd_btn_x, _rd_btn_y, _rd_btn_x + _rd_btn_w, _rd_btn_y + 22);
                if (_rd_hov && _click) {
                    rival_dossier_mode = !rival_dossier_mode;
                    scr_audio_play_ui("click");
                }
                scr_draw_snes_button(_rd_btn_x, _rd_btn_y, _rd_btn_w, 22, rival_dossier_mode ? "[HIT CONTRACTS]" : "[RIVAL DOSSIER]", _rd_hov, false, make_color_rgb(255, 200, 70));

                if (rival_dossier_mode) {
                    var _rd_total = array_length(iconic_ace_ids);
                    var _rd_pages = max(1, ceil(_rd_total / 8));
                    rival_dossier_page = clamp(rival_dossier_page, 0, _rd_pages - 1);
                    rival_dossier_ace_idx = clamp(rival_dossier_ace_idx, 0, max(0, _rd_total - 1));
                    rival_dossier_stage_idx = clamp(rival_dossier_stage_idx, 0, 6);

                    var _rd_hdr_title = "FACTION RIVAL DOSSIER (" + string(_rd_total) + " ACES)";
                    var _rd_hdr_sc = min(0.86, (_b_col_w - _rd_btn_w - 30) / max(1, string_width(_rd_hdr_title)));
                    draw_set_color(make_color_rgb(255, 210, 80));
                    draw_text_transformed(_nl_x + 12, _b_y + 11, _rd_hdr_title, _rd_hdr_sc, _rd_hdr_sc, 0);

                    // --- 16 ICONIC ACE SELECTOR STRIP (8 PER PAGE: 2 ROWS X 4 PILLS + PAGE ARROWS) ---
                    var _rd_pw = 136;
                    var _rd_ph = 25;
                    for (var _rd_pi = 0; _rd_pi < 8; _rd_pi++) {
                        var _rd_p_idx = rival_dossier_page * 8 + _rd_pi;
                        if (_rd_p_idx >= _rd_total) break;

                        var _rd_px = _nl_x + 10 + (_rd_pi mod 4) * (_rd_pw + 4);
                        var _rd_py = _b_y + 36 + floor(_rd_pi / 4) * (_rd_ph + 3);
                        var _rd_p_id = iconic_ace_ids[_rd_p_idx];
                        var _rd_p_prof = scr_ace_get_profile(_rd_p_id);
                        var _rd_p_sel = (_rd_p_idx == rival_dossier_ace_idx);
                        var _rd_p_hov = point_in_rectangle(_mx, _my, _rd_px, _rd_py, _rd_px + _rd_pw, _rd_py + _rd_ph);

                        if (_rd_p_hov && _click) {
                            rival_dossier_ace_idx = _rd_p_idx;
                            rival_dossier_wire_idx = 0;
                            scr_audio_play_ui("click");
                        }

                        draw_set_color(_rd_p_sel ? make_color_rgb(38, 52, 76) : (_rd_p_hov ? make_color_rgb(26, 36, 52) : make_color_rgb(18, 24, 34)));
                        draw_rectangle(_rd_px, _rd_py, _rd_px + _rd_pw, _rd_py + _rd_ph, false);
                        draw_set_color(_rd_p_sel ? make_color_rgb(255, 210, 80) : (_rd_p_hov ? make_color_rgb(100, 210, 255) : make_color_rgb(50, 65, 88)));
                        draw_rectangle(_rd_px, _rd_py, _rd_px + _rd_pw, _rd_py + _rd_ph, true);

                        // Miniature 3-block livery color pip
                        var _rd_p_c1 = scr_ace_get_livery_color(_rd_p_id);
                        var _rd_p_c2 = c_silver;
                        var _rd_p_c3 = c_aqua;
                        if (is_struct(_rd_p_prof) && variable_struct_exists(_rd_p_prof, "ace_livery") && is_struct(_rd_p_prof.ace_livery)) {
                            _rd_p_c1 = scr_ace_parse_hex_color(string(variable_struct_get(_rd_p_prof.ace_livery, "primary_hex") ?? "#FFFFFF"));
                            _rd_p_c2 = scr_ace_parse_hex_color(string(variable_struct_get(_rd_p_prof.ace_livery, "trim_hex") ?? "#CCCCCC"));
                            _rd_p_c3 = scr_ace_parse_hex_color(string(variable_struct_get(_rd_p_prof.ace_livery, "visor_hex") ?? "#00FFFF"));
                        }
                        draw_set_color(_rd_p_c1);
                        draw_rectangle(_rd_px + 4, _rd_py + 4, _rd_px + 8, _rd_py + 9, false);
                        draw_set_color(_rd_p_c2);
                        draw_rectangle(_rd_px + 4, _rd_py + 10, _rd_px + 8, _rd_py + 15, false);
                        draw_set_color(_rd_p_c3);
                        draw_rectangle(_rd_px + 4, _rd_py + 16, _rd_px + 8, _rd_py + 21, false);

                        var _rd_p_lbl = "#" + string(_rd_p_idx + 1) + " " + (is_struct(_rd_p_prof) ? string(variable_struct_get(_rd_p_prof, "callsign") ?? (variable_struct_get(_rd_p_prof, "name") ?? _rd_p_id)) : _rd_p_id);
                        var _rd_p_lsc = min(0.70, (_rd_pw - 16) / max(1, string_width(_rd_p_lbl)));
                        draw_set_color(_rd_p_sel ? make_color_rgb(255, 235, 130) : (_rd_p_hov ? c_white : make_color_rgb(190, 210, 235)));
                        draw_text_transformed(_rd_px + 12, _rd_py + floor((_rd_ph - string_height("A") * _rd_p_lsc) * 0.5), _rd_p_lbl, _rd_p_lsc, _rd_p_lsc, 0);
                    }

                    // Page controls (< P1/2 >)
                    var _rd_pg_x = _nl_x + 570;
                    var _rd_pg_prev_hov = point_in_rectangle(_mx, _my, _rd_pg_x, _b_y + 36, _rd_pg_x + 26, _b_y + 61);
                    var _rd_pg_next_hov = point_in_rectangle(_mx, _my, _rd_pg_x + 29, _b_y + 36, _rd_pg_x + 55, _b_y + 61);
                    if (_rd_pg_prev_hov && _click) {
                        rival_dossier_page = (rival_dossier_page <= 0) ? (_rd_pages - 1) : (rival_dossier_page - 1);
                        scr_audio_play_ui("click");
                    }
                    if (_rd_pg_next_hov && _click) {
                        rival_dossier_page = (rival_dossier_page + 1 >= _rd_pages) ? 0 : (rival_dossier_page + 1);
                        scr_audio_play_ui("click");
                    }
                    draw_set_color(_rd_pg_prev_hov ? make_color_rgb(42, 60, 84) : make_color_rgb(22, 30, 44));
                    draw_rectangle(_rd_pg_x, _b_y + 36, _rd_pg_x + 26, _b_y + 61, false);
                    draw_set_color(_rd_pg_prev_hov ? make_color_rgb(110, 220, 255) : make_color_rgb(70, 90, 120));
                    draw_rectangle(_rd_pg_x, _b_y + 36, _rd_pg_x + 26, _b_y + 61, true);
                    draw_set_color(c_white);
                    draw_set_halign(fa_center);
                    draw_text_transformed(_rd_pg_x + 13, _b_y + 42, "<", 0.85, 0.85, 0);

                    draw_set_color(_rd_pg_next_hov ? make_color_rgb(42, 60, 84) : make_color_rgb(22, 30, 44));
                    draw_rectangle(_rd_pg_x + 29, _b_y + 36, _rd_pg_x + 55, _b_y + 61, false);
                    draw_set_color(_rd_pg_next_hov ? make_color_rgb(110, 220, 255) : make_color_rgb(70, 90, 120));
                    draw_rectangle(_rd_pg_x + 29, _b_y + 36, _rd_pg_x + 55, _b_y + 61, true);
                    draw_set_color(c_white);
                    draw_text_transformed(_rd_pg_x + 42, _b_y + 42, ">", 0.85, 0.85, 0);

                    draw_set_color(make_color_rgb(16, 22, 32));
                    draw_rectangle(_rd_pg_x, _b_y + 64, _rd_pg_x + 55, _b_y + 89, false);
                    draw_set_color(make_color_rgb(55, 75, 100));
                    draw_rectangle(_rd_pg_x, _b_y + 64, _rd_pg_x + 55, _b_y + 89, true);
                    var _rd_pg_lbl = "P" + string(rival_dossier_page + 1) + "/" + string(_rd_pages);
                    draw_set_color(make_color_rgb(255, 210, 80));
                    draw_text_transformed(_rd_pg_x + 27, _b_y + 70, _rd_pg_lbl, 0.76, 0.76, 0);
                    draw_set_halign(fa_left);

                    // --- RICH ACE INTEL CARD ---
                    var _rd_ace_id = (_rd_total > 0) ? iconic_ace_ids[rival_dossier_ace_idx] : "";
                    var _rd_prof = scr_ace_get_profile(_rd_ace_id);
                    var _rd_name = is_struct(_rd_prof) ? string(variable_struct_get(_rd_prof, "name") ?? _rd_ace_id) : _rd_ace_id;
                    var _rd_callsign = is_struct(_rd_prof) ? string(variable_struct_get(_rd_prof, "callsign") ?? "ACE") : "ACE";
                    var _rd_fac = is_struct(_rd_prof) ? string(variable_struct_get(_rd_prof, "faction_id") ?? (variable_struct_get(_rd_prof, "faction") ?? "independent")) : "independent";
                    var _rd_tier = is_struct(_rd_prof) ? (variable_struct_get(_rd_prof, "tier") ?? 3) : 3;
                    var _rd_chassis = is_struct(_rd_prof) ? string(variable_struct_get(_rd_prof, "preferred_chassis") ?? "None") : "None";
                    var _rd_chassis_lbl = (_rd_chassis == "" || _rd_chassis == "None") ? "COMMAND PROXY" : _rd_chassis;
                    var _rd_role = is_struct(_rd_prof) ? string(variable_struct_get(_rd_prof, "role") ?? "ICONIC FACTION ACE") : "ICONIC FACTION ACE";

                    var _rd_card_x = _nl_x + 10;
                    var _rd_card_y = _b_y + 94;
                    var _rd_card_w = _b_col_w - 20;
                    var _rd_card_h = 446;
                    draw_set_color(make_color_rgb(15, 20, 30));
                    draw_rectangle(_rd_card_x, _rd_card_y, _rd_card_x + _rd_card_w, _rd_card_y + _rd_card_h, false);
                    draw_set_color(make_color_rgb(65, 88, 120));
                    draw_rectangle(_rd_card_x, _rd_card_y, _rd_card_x + _rd_card_w, _rd_card_y + _rd_card_h, true);

                    // ROW A: Portrait (68x68) + Identity & 3-Block Livery Swatch + Tinted Mini Silhouette (72x68)
                    var _rd_cx = _rd_card_x + 8;
                    var _rd_cw = _rd_card_w - 16;
                    scr_draw_composite_portrait(_rd_prof, _rd_cx, _rd_card_y + 8, 68, true, "");
                    ace_draw_mini_silhouette(_rd_card_x + _rd_card_w - 80, _rd_card_y + 8, 72, 68, _rd_ace_id, _rd_chassis);

                    var _rd_mid_x = _rd_cx + 76;
                    var _rd_mid_w = _rd_card_w - 172;
                    var _rd_title = _rd_name + " [" + _rd_callsign + "]";
                    var _rd_tsc = min(0.86, _rd_mid_w / max(1, string_width(_rd_title)));
                    draw_set_color(make_color_rgb(255, 220, 90));
                    draw_text_transformed(_rd_mid_x, _rd_card_y + 8, _rd_title, _rd_tsc, _rd_tsc, 0);

                    var _rd_meta = scr_faction_display_label(_rd_fac) + " // TIER " + string(_rd_tier) + " // RIG: " + _rd_chassis_lbl;
                    var _rd_msc = min(0.76, _rd_mid_w / max(1, string_width(_rd_meta)));
                    draw_set_color(make_color_rgb(155, 220, 255));
                    draw_text_transformed(_rd_mid_x, _rd_card_y + 26, _rd_meta, _rd_msc, _rd_msc, 0);

                    // Optional live campaign telemetry if matched in obj_NemesisManager.named_rivals
                    var _rd_live_rv = undefined;
                    if (!is_undefined(_nem_mgr) && variable_instance_exists(_nem_mgr, "named_rivals") && is_array(_nem_mgr.named_rivals)) {
                        for (var _rd_nri = 0; _rd_nri < array_length(_nem_mgr.named_rivals); _rd_nri++) {
                            var _rd_nrv = _nem_mgr.named_rivals[_rd_nri];
                            if (is_struct(_rd_nrv) && scr_ace_resolve_char_id(string(variable_struct_get(_rd_nrv, "pilot_id") ?? "")) == scr_ace_resolve_char_id(_rd_ace_id)) {
                                _rd_live_rv = _rd_nrv;
                                break;
                            }
                        }
                    }
                    var _rd_telem = _rd_role;
                    var _rd_tel_col = make_color_rgb(165, 188, 215);
                    if (is_struct(_rd_live_rv)) {
                        var _rd_vend = string(variable_struct_get(_rd_live_rv, "vendetta_pilot_name") ?? "");
                        _rd_telem = "LIVE: Era " + string(variable_struct_get(_rd_live_rv, "era_tier") ?? 0) + " | Scars: " + string(variable_struct_get(_rd_live_rv, "scarred_count") ?? 0) + " | " + string(variable_struct_get(_rd_live_rv, "status") ?? "ACTIVE") + ((_rd_vend != "") ? (" | VENDETTA: " + _rd_vend) : "");
                        _rd_tel_col = (_rd_vend != "") ? make_color_rgb(255, 115, 115) : make_color_rgb(110, 235, 165);
                    }
                    var _rd_telsc = min(0.72, _rd_mid_w / max(1, string_width(_rd_telem)));
                    draw_set_color(_rd_tel_col);
                    draw_text_transformed(_rd_mid_x, _rd_card_y + 42, _rd_telem, _rd_telsc, _rd_telsc, 0);

                    ace_draw_livery_swatch(_rd_mid_x, _rd_card_y + 58, _rd_mid_w, 22, _rd_prof);

                    // ROW B1: Active Ace Skill
                    var _rd_sk = scr_ace_get_active_skill(_rd_ace_id);
                    var _rd_sk_name = is_struct(_rd_sk) ? string(variable_struct_get(_rd_sk, "name") ?? "NONE") : "UNREGISTERED";
                    var _rd_sk_trig = is_struct(_rd_sk) ? string(variable_struct_get(_rd_sk, "trigger") ?? "N/A") : "N/A";
                    var _rd_sk_eff = is_struct(_rd_sk) ? string(variable_struct_get(_rd_sk, "effect_type") ?? "SPECIAL") : "SPECIAL";
                    var _rd_sk_quote = is_struct(_rd_sk) ? string(variable_struct_get(_rd_sk, "cutin_quote") ?? "No tactical cut-in logged.") : "No tactical cut-in logged.";

                    draw_set_color(make_color_rgb(18, 22, 34));
                    draw_rectangle(_rd_cx, _rd_card_y + 88, _rd_cx + _rd_cw, _rd_card_y + 162, false);
                    draw_set_color(make_color_rgb(215, 145, 55));
                    draw_rectangle(_rd_cx, _rd_card_y + 88, _rd_cx + _rd_cw, _rd_card_y + 162, true);

                    var _rd_sk_badge = "[ONCE/BATTLE] [" + _rd_sk_trig + "] [" + _rd_sk_eff + "]";
                    var _rd_sk_bsc = min(0.68, 300 / max(1, string_width(_rd_sk_badge)));
                    var _rd_sk_bw = string_width(_rd_sk_badge) * _rd_sk_bsc;
                    draw_set_color(make_color_rgb(255, 195, 85));
                    draw_text_transformed(_rd_cx + _rd_cw - _rd_sk_bw - 8, _rd_card_y + 94, _rd_sk_badge, _rd_sk_bsc, _rd_sk_bsc, 0);

                    var _rd_sk_hdr = "ACTIVE SKILL: " + _rd_sk_name;
                    var _rd_sk_nsc = min(0.78, (_rd_cw - _rd_sk_bw - 24) / max(1, string_width(_rd_sk_hdr)));
                    draw_set_color(make_color_rgb(255, 225, 110));
                    draw_text_transformed(_rd_cx + 8, _rd_card_y + 93, _rd_sk_hdr, _rd_sk_nsc, _rd_sk_nsc, 0);

                    draw_set_color(make_color_rgb(220, 230, 245));
                    draw_text_ext_transformed(_rd_cx + 8, _rd_card_y + 113, "\"" + _rd_sk_quote + "\"", 16, floor((_rd_cw - 16) / 0.72), 0.72, 0.72, 0);

                    // ROW B2: 2-Hex Passive Aura
                    var _rd_au = scr_ace_get_passive_aura(_rd_ace_id);
                    var _rd_au_name = is_struct(_rd_au) ? string(variable_struct_get(_rd_au, "name") ?? "NONE") : "UNREGISTERED";
                    var _rd_au_desc = is_struct(_rd_au) ? string(variable_struct_get(_rd_au, "effect_desc") ?? "No tactical aura telemetry logged.") : "No tactical aura telemetry logged.";

                    draw_set_color(make_color_rgb(14, 24, 30));
                    draw_rectangle(_rd_cx, _rd_card_y + 166, _rd_cx + _rd_cw, _rd_card_y + 228, false);
                    draw_set_color(make_color_rgb(70, 195, 185));
                    draw_rectangle(_rd_cx, _rd_card_y + 166, _rd_cx + _rd_cw, _rd_card_y + 228, true);

                    draw_set_color(make_color_rgb(110, 240, 220));
                    draw_text_transformed(_rd_cx + _rd_cw - 92, _rd_card_y + 172, "[2-HEX AURA]", 0.68, 0.68, 0);
                    var _rd_au_hdr = "PASSIVE AURA: " + _rd_au_name;
                    var _rd_au_nsc = min(0.78, (_rd_cw - 110) / max(1, string_width(_rd_au_hdr)));
                    draw_set_color(make_color_rgb(145, 245, 230));
                    draw_text_transformed(_rd_cx + 8, _rd_card_y + 171, _rd_au_hdr, _rd_au_nsc, _rd_au_nsc, 0);

                    draw_set_color(make_color_rgb(200, 230, 235));
                    draw_text_ext_transformed(_rd_cx + 8, _rd_card_y + 190, _rd_au_desc, 16, floor((_rd_cw - 16) / 0.72), 0.72, 0.72, 0);

                    // ROW C/D: Rivalry Stage Tracker & Interactive [RIVALRY WIRE]
                    var _rd_banters = ace_get_banter_entries(_rd_ace_id);
                    var _rd_banter_cnt = array_length(_rd_banters);
                    var _rd_hdr_y = _rd_card_y + 234;
                    var _rd_wire_btn_w = 148;
                    var _rd_wire_btn_x = _rd_cx + _rd_cw - _rd_wire_btn_w;
                    var _rd_wire_hov = point_in_rectangle(_mx, _my, _rd_wire_btn_x, _rd_hdr_y, _rd_wire_btn_x + _rd_wire_btn_w, _rd_hdr_y + 22);
                    if (_rd_wire_hov && _click) {
                        rival_dossier_wire_active = !rival_dossier_wire_active;
                        scr_audio_play_ui("click");
                    }
                    scr_draw_snes_button(_rd_wire_btn_x, _rd_hdr_y, _rd_wire_btn_w, 22, rival_dossier_wire_active ? "[STAGE TRACKER]" : "[RIVALRY WIRE]", _rd_wire_hov, rival_dossier_wire_active, make_color_rgb(100, 220, 255));

                    var _rd_nxt_btn_w = 108;
                    var _rd_nxt_btn_x = _rd_wire_btn_x - _rd_nxt_btn_w - 6;
                    if (rival_dossier_wire_active && _rd_banter_cnt > 1) {
                        var _rd_nxt_hov = point_in_rectangle(_mx, _my, _rd_nxt_btn_x, _rd_hdr_y, _rd_nxt_btn_x + _rd_nxt_btn_w, _rd_hdr_y + 22);
                        if (_rd_nxt_hov && _click) {
                            rival_dossier_wire_idx = (rival_dossier_wire_idx + 1 >= _rd_banter_cnt) ? 0 : (rival_dossier_wire_idx + 1);
                            scr_audio_play_ui("click");
                        }
                        scr_draw_snes_button(_rd_nxt_btn_x, _rd_hdr_y, _rd_nxt_btn_w, 22, "[NEXT WIRE >]", _rd_nxt_hov, false, make_color_rgb(255, 200, 70));
                    }

                    var _rd_wire_hdr = rival_dossier_wire_active
                        ? ("RIVALRY WIRE INTERCEPT (" + string(_rd_banter_cnt > 0 ? (clamp(rival_dossier_wire_idx, 0, _rd_banter_cnt - 1) + 1) : 0) + "/" + string(_rd_banter_cnt) + ")")
                        : "RIVALRY STAGE TRACKER (7 STAGES)";
                    var _rd_wire_max_w = (rival_dossier_wire_active && _rd_banter_cnt > 1) ? (_rd_nxt_btn_x - _rd_cx - 8) : (_rd_wire_btn_x - _rd_cx - 8);
                    var _rd_wire_hsc = min(0.78, _rd_wire_max_w / max(1, string_width(_rd_wire_hdr)));
                    draw_set_color(rival_dossier_wire_active ? make_color_rgb(100, 230, 255) : make_color_rgb(255, 205, 90));
                    draw_text_transformed(_rd_cx, _rd_hdr_y + 4, _rd_wire_hdr, _rd_wire_hsc, _rd_wire_hsc, 0);

                    var _rd_body_x = _rd_cx;
                    var _rd_body_y = _rd_card_y + 262;
                    var _rd_body_w = _rd_cw;
                    var _rd_body_h = 176;
                    draw_set_color(make_color_rgb(12, 16, 25));
                    draw_rectangle(_rd_body_x, _rd_body_y, _rd_body_x + _rd_body_w, _rd_body_y + _rd_body_h, false);
                    draw_set_color(rival_dossier_wire_active ? make_color_rgb(75, 165, 215) : make_color_rgb(95, 85, 60));
                    draw_rectangle(_rd_body_x, _rd_body_y, _rd_body_x + _rd_body_w, _rd_body_y + _rd_body_h, true);

                    if (rival_dossier_wire_active) {
                        if (_rd_banter_cnt > 0) {
                            rival_dossier_wire_idx = clamp(rival_dossier_wire_idx, 0, _rd_banter_cnt - 1);
                            var _rd_bw = _rd_banters[rival_dossier_wire_idx];
                            var _rd_bw_hdr = "VS " + _rd_bw.rival_name + "  [" + string_upper(_rd_bw.tag) + " // " + string_upper(_rd_bw.context) + "]";
                            var _rd_bw_hsc = min(0.76, (_rd_body_w - 16) / max(1, string_width(_rd_bw_hdr)));
                            draw_set_color(make_color_rgb(120, 235, 255));
                            draw_text_transformed(_rd_body_x + 8, _rd_body_y + 6, _rd_bw_hdr, _rd_bw_hsc, _rd_bw_hsc, 0);

                            // Self transmission box
                            draw_set_color(make_color_rgb(18, 24, 38));
                            draw_rectangle(_rd_body_x + 8, _rd_body_y + 26, _rd_body_x + _rd_body_w - 8, _rd_body_y + 96, false);
                            draw_set_color(make_color_rgb(75, 100, 135));
                            draw_rectangle(_rd_body_x + 8, _rd_body_y + 26, _rd_body_x + _rd_body_w - 8, _rd_body_y + 96, true);
                            draw_set_color(make_color_rgb(255, 215, 90));
                            draw_text_transformed(_rd_body_x + 14, _rd_body_y + 30, _rd_name + ":", 0.72, 0.72, 0);
                            draw_set_color(make_color_rgb(230, 238, 248));
                            draw_text_ext_transformed(_rd_body_x + 14, _rd_body_y + 46, "\"" + _rd_bw.quote_self + "\"", 17, floor((_rd_body_w - 28) / 0.74), 0.74, 0.74, 0);

                            // Rival transmission box
                            draw_set_color(make_color_rgb(26, 18, 28));
                            draw_rectangle(_rd_body_x + 8, _rd_body_y + 101, _rd_body_x + _rd_body_w - 8, _rd_body_y + 171, false);
                            draw_set_color(make_color_rgb(155, 80, 95));
                            draw_rectangle(_rd_body_x + 8, _rd_body_y + 101, _rd_body_x + _rd_body_w - 8, _rd_body_y + 171, true);
                            draw_set_color(make_color_rgb(255, 130, 130));
                            draw_text_transformed(_rd_body_x + 14, _rd_body_y + 105, _rd_bw.rival_name + ":", 0.72, 0.72, 0);
                            draw_set_color(make_color_rgb(235, 225, 230));
                            draw_text_ext_transformed(_rd_body_x + 14, _rd_body_y + 121, "\"" + _rd_bw.quote_rival + "\"", 17, floor((_rd_body_w - 28) / 0.74), 0.74, 0.74, 0);
                        } else {
                            draw_set_color(make_color_rgb(150, 175, 205));
                            draw_text_ext_transformed(_rd_body_x + 12, _rd_body_y + 18, "No encrypted rivalry wire intercepts logged for this pilot.", 18, floor((_rd_body_w - 24) / 0.78), 0.78, 0.78, 0);
                        }
                    } else {
                        var _rd_stages = ["1ST", "GRUDGE", "DUEL", "KIA", "BRIG", "ALLY", "CUTIN"];
                        var _rd_stage_keys = ["first_encounter", "grudge_return", "final_duel", "defeated_killed", "captured_brig", "recruited_former_rival", "ace_skill_cutin"];
                        var _rd_stage_names = ["FIRST ENCOUNTER", "GRUDGE RETURN", "FINAL DUEL", "DEFEATED / KIA", "CAPTURED IN BRIG", "RECRUITED FORMER RIVAL", "ACE SKILL CUT-IN"];
                        var _rd_st_w = floor((_rd_body_w - 16 - 24) / 7);
                        for (var _rd_si = 0; _rd_si < 7; _rd_si++) {
                            var _rd_st_x = _rd_body_x + 8 + _rd_si * (_rd_st_w + 4);
                            var _rd_st_sel = (_rd_si == rival_dossier_stage_idx);
                            var _rd_st_hov = point_in_rectangle(_mx, _my, _rd_st_x, _rd_body_y + 6, _rd_st_x + _rd_st_w, _rd_body_y + 30);
                            if (_rd_st_hov && _click) {
                                rival_dossier_stage_idx = _rd_si;
                                scr_audio_play_ui("click");
                            }
                            draw_set_color(_rd_st_sel ? make_color_rgb(55, 45, 22) : (_rd_st_hov ? make_color_rgb(30, 40, 56) : make_color_rgb(18, 24, 34)));
                            draw_rectangle(_rd_st_x, _rd_body_y + 6, _rd_st_x + _rd_st_w, _rd_body_y + 30, false);
                            draw_set_color(_rd_st_sel ? make_color_rgb(255, 210, 80) : (_rd_st_hov ? make_color_rgb(110, 210, 255) : make_color_rgb(55, 70, 95)));
                            draw_rectangle(_rd_st_x, _rd_body_y + 6, _rd_st_x + _rd_st_w, _rd_body_y + 30, true);
                            draw_set_halign(fa_center);
                            draw_set_color(_rd_st_sel ? make_color_rgb(255, 230, 120) : make_color_rgb(185, 205, 230));
                            draw_text_transformed(_rd_st_x + floor(_rd_st_w * 0.5), _rd_body_y + 11, _rd_stages[_rd_si], 0.70, 0.70, 0);
                            draw_set_halign(fa_left);
                        }

                        var _rd_st_key = _rd_stage_keys[rival_dossier_stage_idx];
                        var _rd_st_title = "STAGE: " + _rd_stage_names[rival_dossier_stage_idx];
                        draw_set_color(make_color_rgb(255, 205, 95));
                        draw_text_transformed(_rd_body_x + 10, _rd_body_y + 38, _rd_st_title, 0.78, 0.78, 0);

                        var _rd_st_line = scr_ace_get_rivalry_line(_rd_ace_id, _rd_st_key);
                        if (_rd_st_line == "") _rd_st_line = "No transmission logged for this rivalry stage.";
                        draw_set_color(make_color_rgb(228, 238, 248));
                        draw_text_ext_transformed(_rd_body_x + 10, _rd_body_y + 60, "\"" + _rd_st_line + "\"", 19, floor((_rd_body_w - 20) / 0.80), 0.80, 0.80, 0);

                        draw_set_color(make_color_rgb(115, 145, 180));
                        draw_text_transformed(_rd_body_x + 10, _rd_body_y + 154, "Tip: Click [RIVALRY WIRE] above to intercept cross-faction pilot banter.", 0.68, 0.68, 0);
                    }

                    draw_set_color(c_white);
                    draw_set_halign(fa_left);
                    draw_set_valign(fa_top);
                    draw_set_alpha(1.0);
                } else {
                draw_set_color(make_color_rgb(255, 100, 100));
                var _nem_hdr = "ACTIVE NEMESIS CONTRACTS (" + string(array_length(_nem_list)) + " ACES)";
                var _nh_sc = min(0.88, (_b_col_w - _rd_btn_w - 36) / max(1, string_width(_nem_hdr)));
                draw_text_transformed(_nl_x + 14, _b_y + 12, _nem_hdr, _nh_sc, _nh_sc, 0);
                draw_set_color(make_color_rgb(160, 190, 220));
                var _nem_sub = "Rival megacorporation bounties dispatched to neutralize your prototypes.";
                var _ns_sc = min(0.84, (_b_col_w - 28) / max(1, string_width(_nem_sub)));
                draw_text_transformed(_nl_x + 14, _b_y + 38, _nem_sub, _ns_sc, _ns_sc, 0);

                if (array_length(_nem_list) == 0) {
                    draw_set_color(make_color_rgb(100, 140, 180));
                    draw_text_ext(_nl_x + 14, _b_y + 80, "No active corporate bounties tracking PMC forces at this time.\nExpand market share or replace mass-production lines to provoke rival syndicates.", 18, _b_col_w - 28);
                } else {
                    for (var ni = 0; ni < min(4, array_length(_nem_list)); ni++) {
                        var _nem = _nem_list[ni];
                        var _ny = _b_y + 70 + (ni * 88);
                        draw_set_color(make_color_rgb(20, 24, 36));
                        draw_rectangle(_nl_x + 12, _ny, _nl_x + _b_col_w - 12, _ny + 80, false);
                        draw_set_color(make_color_rgb(200, 60, 60));
                        draw_rectangle(_nl_x + 12, _ny, _nl_x + _b_col_w - 12, _ny + 80, true);

                        draw_set_color(make_color_rgb(255, 215, 80));
                        draw_text(_nl_x + 22, _ny + 8, "NEMESIS: " + _nem.name + " [" + _nem.callsign + "]");
                        draw_set_color(make_color_rgb(255, 120, 120));
                        draw_text(_nl_x + 22, _ny + 26, "Sponsor: " + _nem.sponsor_name + "  |  Bounty: " + string(_nem.bounty_cr) + " Cr");
                        draw_set_color(make_color_rgb(180, 210, 240));
                        draw_text(_nl_x + 22, _ny + 44, "Chassis: " + _nem.mech_chassis + " (Turn " + string(_nem.declared_turn) + ")");
                        draw_set_color(make_color_rgb(255, 80, 80));
                        draw_text(_nl_x + 22, _ny + 62, ">> STATUS: HUNTING PMC FORCES IN ACTIVE THEATERS <<");
                    }
                }
                }

                // --- RIGHT BOX: PMC BASE DETENTION BRIG ---
                var _nr_x = _rx + _b_col_w + 16;
                draw_set_color(make_color_rgb(12, 16, 24));
                draw_rectangle(_nr_x, _b_y, _nr_x + _b_col_w, _b_y + _b_col_h, false);
                draw_set_color(make_color_rgb(80, 220, 140));
                draw_rectangle(_nr_x, _b_y, _nr_x + _b_col_w, _b_y + _b_col_h, true);

                draw_set_color(make_color_rgb(80, 240, 140));
                draw_text(_nr_x + 14, _b_y + 12, "PMC MAXIMUM SECURITY DETENTION BRIG (" + string(array_length(_pris_list)) + " CAPTIVES)");
                draw_set_color(make_color_rgb(160, 190, 220));
                draw_text(_nr_x + 14, _b_y + 30, "Captured Nemesis aces & corporate handlers held in custody.");

                if (array_length(_pris_list) == 0) {
                    draw_set_color(make_color_rgb(100, 140, 180));
                    draw_text(_nr_x + 14, _b_y + 80, "Base detention brig empty.\nDefeat Nemesis aces in combat or intercept corporate headhunters with SIGINT sweeps to capture prisoners.");
                } else {
                    for (var _pri_idx = 0; _pri_idx < min(4, array_length(_pris_list)); _pri_idx++) {
                        var _pr = _pris_list[_pri_idx];
                        scr_pilot_ensure_stats(_pr);
                        var _rec_info = scr_brig_calc_recruit_chance(_pr);
                        var _esc_risk = clamp(4 + floor((_pr.reflex - 60) * 0.25) + (_pr.is_ace ? 6 : 0) + ((variable_struct_get(_pr, "brig_turns_held") ?? 0) >= 5 ? 5 : 0), 3, 26);
                        var _py2 = _b_y + 54 + (_pri_idx * 112);
                        draw_set_color(make_color_rgb(18, 26, 36));
                        draw_rectangle(_nr_x + 12, _py2, _nr_x + _b_col_w - 12, _py2 + 102, false);
                        draw_set_color(make_color_rgb(45, 95, 75));
                        draw_rectangle(_nr_x + 12, _py2, _nr_x + _b_col_w - 12, _py2 + 102, true);

                        var _bg_cid = variable_struct_get(_pr, "character_id") ?? (variable_struct_get(_pr, "id") ?? "");
                        var _bg_prof = (_bg_cid != "") ? scr_ace_get_profile(_bg_cid) : undefined;
                        var _bg_sk = (_bg_cid != "") ? scr_ace_get_active_skill(_bg_cid) : undefined;
                        var _bg_au = (_bg_cid != "") ? scr_ace_get_passive_aura(_bg_cid) : undefined;
                        var _bg_has_ace = (is_struct(_bg_sk) || is_struct(_bg_au) || (is_struct(_bg_prof) && variable_struct_exists(_bg_prof, "ace_livery")));

                        if (_bg_has_ace) {
                            var _bg_c1 = scr_ace_get_livery_color(_bg_cid);
                            var _bg_c2 = c_silver;
                            var _bg_c3 = c_aqua;
                            if (is_struct(_bg_prof) && variable_struct_exists(_bg_prof, "ace_livery") && is_struct(_bg_prof.ace_livery)) {
                                _bg_c1 = scr_ace_parse_hex_color(string(variable_struct_get(_bg_prof.ace_livery, "primary_hex") ?? "#FFFFFF"));
                                _bg_c2 = scr_ace_parse_hex_color(string(variable_struct_get(_bg_prof.ace_livery, "trim_hex") ?? "#CCCCCC"));
                                _bg_c3 = scr_ace_parse_hex_color(string(variable_struct_get(_bg_prof.ace_livery, "visor_hex") ?? "#00FFFF"));
                            }
                            draw_set_color(_bg_c1);
                            draw_rectangle(_nr_x + 14, _py2 + 6, _nr_x + 18, _py2 + 20, false);
                            draw_set_color(_bg_c2);
                            draw_rectangle(_nr_x + 14, _py2 + 22, _nr_x + 18, _py2 + 36, false);
                            draw_set_color(_bg_c3);
                            draw_rectangle(_nr_x + 14, _py2 + 38, _nr_x + 18, _py2 + 52, false);
                        }

                        var _bg_tx = _bg_has_ace ? (_nr_x + 24) : (_nr_x + 22);
                        draw_set_color(_pr.is_ace ? make_color_rgb(255, 225, 80) : make_color_rgb(255, 215, 80));
                        var _pr_hdr = _pr.name + " [" + string_upper(_pr.rank) + "]  GUN:" + string(_pr.gunnery) + " REF:" + string(_pr.reflex) + " RES:" + string(_pr.resolve);
                        var _pr_hsc = min(0.84, (_b_col_w - 44) / max(1, string_width(_pr_hdr)));
                        draw_text_transformed(_bg_tx, _py2 + 5, _pr_hdr, _pr_hsc, _pr_hsc, 0);

                        draw_set_color(make_color_rgb(180, 210, 240));
                        var _pr_sub = "Loyalty: " + string(variable_struct_get(_pr, "brig_loyalty") ?? 60) + "%  |  Held: " + string(variable_struct_get(_pr, "brig_turns_held") ?? 0) + " turns  |  Escape: " + string(_esc_risk) + "%/turn";
                        var _pr_ssc = min(0.76, (_b_col_w - 44) / max(1, string_width(_pr_sub)));
                        draw_text_transformed(_bg_tx, _py2 + 22, _pr_sub, _pr_ssc, _pr_ssc, 0);

                        var _bg_ace_txt = "";
                        if (_bg_has_ace) {
                            var _bg_liv_n = (is_struct(_bg_prof) && variable_struct_exists(_bg_prof, "ace_livery") && is_struct(_bg_prof.ace_livery)) ? string(variable_struct_get(_bg_prof.ace_livery, "livery_name") ?? "ACE") : "ACE";
                            _bg_ace_txt = "LIVERY: " + _bg_liv_n + (is_struct(_bg_sk) ? (" | SKILL: " + string(_bg_sk.name)) : "") + (is_struct(_bg_au) ? (" | AURA: " + string(_bg_au.name)) : "");
                        } else {
                            _bg_ace_txt = "ROLE: " + string(variable_struct_get(_pr, "role") ?? "Captured Combat Operative");
                        }
                        draw_set_color(_bg_has_ace ? make_color_rgb(120, 235, 220) : make_color_rgb(140, 170, 200));
                        var _bg_ace_sc = min(0.70, (_b_col_w - 44) / max(1, string_width(_bg_ace_txt)));
                        draw_text_transformed(_bg_tx, _py2 + 40, _bg_ace_txt, _bg_ace_sc, _bg_ace_sc, 0);

                        // 3 Dragon Force Brig Actions: [RECRUIT %] | [FREE (+REP)] | [EXECUTE (2-Click Confirm)]
                        var _act_w = floor((_b_col_w - 48) / 3);
                        var _act_y = _py2 + 62;

                        // Action 1: Recruit (Dragon Force Persuasion)
                        var _a1_x = _nr_x + 18;
                        var _a1_hov = (_mx >= _a1_x && _mx <= _a1_x + _act_w && _my >= _act_y && _my <= _act_y + 32);
                        if (_a1_hov && _click && !is_undefined(_nem_mgr)) {
                            brig_exec_confirm_id = "";
                            _nem_mgr.recruit_prisoner(_pr.id);
                            scr_audio_play_ui("confirm");
                            break;
                        }
                        scr_draw_snes_button(_a1_x, _act_y, _act_w, 32, "RECRUIT (" + string(_rec_info.chance) + "%)", _a1_hov, false, make_color_rgb(90, 240, 140));

                        // Action 2: Honorable Release
                        var _a2_x = _a1_x + _act_w + 6;
                        var _a2_hov = (_mx >= _a2_x && _mx <= _a2_x + _act_w && _my >= _act_y && _my <= _act_y + 32);
                        if (_a2_hov && _click && !is_undefined(_nem_mgr)) {
                            brig_exec_confirm_id = "";
                            _nem_mgr.release_prisoner(_pr.id);
                            scr_audio_play_ui("confirm");
                            break;
                        }
                        scr_draw_snes_button(_a2_x, _act_y, _act_w, 32, "FREE (+FACTION REP)", _a2_hov, false, make_color_rgb(100, 210, 255));

                        // Action 3: Execute (2-Click Safety Confirm -- Permanent KIA)
                        var _a3_x = _a2_x + _act_w + 6;
                        var _a3_hov = (_mx >= _a3_x && _mx <= _a3_x + _act_w && _my >= _act_y && _my <= _act_y + 32);
                        var _is_ex_arm = (brig_exec_confirm_id == _pr.id);
                        if (_a3_hov && _click && !is_undefined(_nem_mgr)) {
                            if (_is_ex_arm) {
                                brig_exec_confirm_id = "";
                                _nem_mgr.execute_prisoner(_pr.id);
                                scr_audio_play_ui("cancel");
                                break;
                            } else {
                                brig_exec_confirm_id = _pr.id;
                                show_toast("CLICK AGAIN TO PERMANENTLY EXECUTE " + _pr.name + " (KIA)!", c_red);
                                scr_audio_play_ui("click");
                            }
                        }
                        scr_draw_snes_button(_a3_x, _act_y, _act_w, 32, _is_ex_arm ? "CONFIRM KIA?" : "EXECUTE (KIA)", _a3_hov, _is_ex_arm, make_color_rgb(255, 95, 85));
                    }
                }
            } else {

            // Timeline Tech Era Progression Banner (docs/27)
            var _era_y = _ry + 20;
            draw_set_color(make_color_rgb(14, 22, 32));
            draw_rectangle(_rx, _era_y, _rx + _rw, _era_y + 26, false);
            draw_set_color(make_color_rgb(45, 75, 110));
            draw_rectangle(_rx, _era_y, _rx + _rw, _era_y + 26, true);

            var _era_txt = (_gm.timeline_era == 0)
                ? ("ACTIVE ERA: " + _gm.timeline_era_name + " (NO OTHER MOBILE SUITS YET)")
                : ("ACTIVE ERA: " + _gm.timeline_era_name + " (Y" + string(_gm.current_cycle_year) + " D" + string(_gm.current_cycle_day) + ")");
            draw_set_color(_gm.timeline_era == 0 ? make_color_rgb(255, 200, 50) : make_color_rgb(255, 220, 100));
            var _et_sc = min(0.86, (_rw - 495) / max(1, string_width(_era_txt)));
            draw_text_transformed(_rx + 12, _era_y + 6, _era_txt, _et_sc, _et_sc, 0);

            // 4 Segmented Era Status Indicators (auto-scaled so zero clipping)
            var _era_w = 112;
            var _era_labels = ["1. EARLY WAR", "2. ESCALATION", "3. TOTAL WAR", "4. APEX CRISIS"];
            for (var er = 0; er < 4; er++) {
                var _er_x = _rx + _rw - 476 + er * (_era_w + 6);
                var _is_cur = (_gm.timeline_era == (er + 1));
                var _is_past = (_gm.timeline_era > (er + 1));
                draw_set_color(_is_cur ? make_color_rgb(20, 60, 85) : (_is_past ? make_color_rgb(12, 36, 20) : make_color_rgb(12, 16, 22)));
                draw_rectangle(_er_x, _era_y + 3, _er_x + _era_w, _era_y + 23, false);
                draw_set_color(_is_cur ? make_color_rgb(100, 240, 255) : (_is_past ? c_lime : make_color_rgb(60, 80, 100)));
                draw_rectangle(_er_x, _era_y + 3, _er_x + _era_w, _era_y + 23, true);
                draw_set_color(_is_cur ? c_white : (_is_past ? make_color_rgb(150, 245, 170) : make_color_rgb(130, 155, 180)));
                var _el_sc = min(0.76, (_era_w - 10) / max(1, string_width(_era_labels[er])));
                draw_text_transformed(_er_x + 5, _era_y + 7, _era_labels[er], _el_sc, _el_sc, 0);
            }

            // Sol Market Share & Industrial Monopoly Banner (docs/28)
            var _acquired_count = 0;
            var _r_keys_all = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
            for (var ak = 0; ak < 4; ak++) {
                if (variable_struct_get(_rc, _r_keys_all[ak]).is_acquired) _acquired_count++;
            }
            draw_set_color((_acquired_count == 4) ? make_color_rgb(255, 220, 50) : make_color_rgb(255, 215, 80));
            var _mono_tag = (_acquired_count == 4) ? "  [* SOL INDUSTRIAL MONOPOLY ACHIEVED *]" : ("  [MONOPOLY PROGRESS: " + string(_acquired_count) + "/4 ACQUIRED]");
            draw_text(_rx, _era_y + 32, "SOL SYSTEM MARKET SHARE: VHI " + string(_rc.corp_vhi.market_share_pct) + "% | AOD " + string(_rc.corp_aod.market_share_pct) + "% | RUST " + string(_rc.corp_rust.market_share_pct) + "% | HATS " + string(_rc.corp_hats.market_share_pct) + "% | YOUR PMC: " + string(_gm.pmc_market_share_pct) + "%" + _mono_tag);

            // Sol Market Share Bar
            var _mbar_y = _era_y + 50;
            var _mbar_h = 16;
            draw_set_color(make_color_rgb(10, 16, 24));
            draw_rectangle(_rx, _mbar_y, _rx + _rw, _mbar_y + _mbar_h, false);

            var _vhi_w = (_rw * (_rc.corp_vhi.market_share_pct / 100.0));
            var _aod_w = (_rw * (_rc.corp_aod.market_share_pct / 100.0));
            var _rst_w = (_rw * (_rc.corp_rust.market_share_pct / 100.0));
            var _hat_w = (_rw * (_rc.corp_hats.market_share_pct / 100.0));
            var _pmc_w = (_rw * (_gm.pmc_market_share_pct / 100.0));

            var _cur_bx = _rx;
            draw_set_color(make_color_rgb(60, 130, 240)); draw_rectangle(_cur_bx, _mbar_y, _cur_bx + _vhi_w, _mbar_y + _mbar_h, false); _cur_bx += _vhi_w;
            draw_set_color(make_color_rgb(40, 210, 180)); draw_rectangle(_cur_bx, _mbar_y, _cur_bx + _aod_w, _mbar_y + _mbar_h, false); _cur_bx += _aod_w;
            draw_set_color(make_color_rgb(240, 140, 40)); draw_rectangle(_cur_bx, _mbar_y, _cur_bx + _rst_w, _mbar_y + _mbar_h, false); _cur_bx += _rst_w;
            draw_set_color(make_color_rgb(180, 90, 240)); draw_rectangle(_cur_bx, _mbar_y, _cur_bx + _hat_w, _mbar_y + _mbar_h, false); _cur_bx += _hat_w;
            draw_set_color(make_color_rgb(255, 215, 60)); draw_rectangle(_cur_bx, _mbar_y, min(_rx + _rw, _cur_bx + _pmc_w), _mbar_y + _mbar_h, false);

            draw_set_color(make_color_rgb(45, 75, 110));
            draw_rectangle(_rx, _mbar_y, _rx + _rw, _mbar_y + _mbar_h, true);

            // 4 Corporate Dossiers & Stock Exchange Trading Desks (docs/23, docs/28)
            var _corp_keys = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
            var _cd_y_start = _mbar_y + _mbar_h + 10;
            var _cd_w = (_rw - 16) / 2;
            var _cd_h = 248;

            for (var ci = 0; ci < 4; ci++) {
                var _cid = _corp_keys[ci];
                var _cp = variable_struct_get(_rc, _cid);
                var _col = ci % 2;
                var _row = floor(ci / 2);
                var _cdx = _rx + _col * (_cd_w + 16);
                var _cdy = _cd_y_start + _row * (_cd_h + 10);

                draw_set_color(make_color_rgb(10, 16, 24));
                draw_rectangle(_cdx, _cdy, _cdx + _cd_w, _cdy + _cd_h, false);
                draw_set_color(_cp.is_acquired ? make_color_rgb(180, 140, 40) : make_color_rgb(30, 50, 75));
                draw_rectangle(_cdx, _cdy, _cdx + _cd_w, _cdy + _cd_h, true);

                // Line 1: Header & Stock Price (non-overlapping)
                draw_set_color(make_color_rgb(255, 215, 80));
                var _c_hdr = _cp.name + " [" + _cp.ticker + "]";
                var _ch_sc = min(0.88, (_cd_w - 270) / max(1, string_width(_c_hdr)));
                draw_text_transformed(_cdx + 14, _cdy + 7, _c_hdr, _ch_sc, _ch_sc, 0);

                if (_cp.is_acquired) {
                    draw_set_color(c_lime);
                    draw_text_transformed(_cdx + _cd_w - 220, _cdy + 7, "[100% OWNED SUBSIDIARY]", 0.82, 0.82, 0);
                } else {
                    draw_set_color(make_color_rgb(100, 220, 255));
                    var _stk_str = "Stock: " + string(_cp.share_price_cr) + " Cr | Share: " + string(_cp.market_share_pct) + "%";
                    var _ss_sc = min(0.82, 240 / max(1, string_width(_stk_str)));
                    draw_text_transformed(_cdx + _cd_w - 246, _cdy + 7, _stk_str, _ss_sc, _ss_sc, 0);
                }

                var _cp_cat = variable_struct_exists(_gm.competitor_catalog, _cid) ? variable_struct_get(_gm.competitor_catalog, _cid) : undefined;
                var _b_name = (!is_undefined(_cp_cat)) ? _cp_cat.branch_name : _cp.specialty;
                var _line_suit = (!is_undefined(_cp_cat) && !is_undefined(_cp_cat.active_line_chassis)) ? _cp_cat.active_line_chassis.name : _cp.flagship_chassis;
                var _has_real_suit = (is_string(_line_suit) && _line_suit != "" && string_pos("None", _line_suit) == 0 && string_pos("Reverse", _line_suit) == 0);

                // Line 2: CEO & HQ (auto-scaled left of preview)
                draw_set_color(make_color_rgb(170, 195, 220));
                var _ceo_str = "CEO: " + _cp.ceo + " | HQ: " + _cp.hq_location;
                var _ceo_sc = min(0.80, (_cd_w - 125) / max(1, string_width(_ceo_str)));
                draw_text_transformed(_cdx + 14, _cdy + 24, _ceo_str, _ceo_sc, _ceo_sc, 0);

                // Line 3: R&D Doctrine & Active Line Chassis
                draw_set_color(make_color_rgb(100, 220, 255));
                var _doc_str = "Doctrine: " + string_copy(_b_name, 1, 16) + " | Chassis: " + (_has_real_suit ? string_copy(_line_suit, 1, 16) : "Developing (Era 0)");
                var _doc_sc = min(0.78, (_cd_w - 125) / max(1, string_width(_doc_str)));
                draw_text_transformed(_cdx + 14, _cdy + 40, _doc_str, _doc_sc, _doc_sc, 0);

                // Render Animated Mobile Suit Preview ONLY when real chassis exists (zero pink [MISSING SPRITE] box!)
                if (_has_real_suit) {
                    scr_draw_animated_mobile_suit(_line_suit, _cdx + _cd_w - 52, _cdy + 74, 0.42, -1, "idle");
                } else {
                    draw_set_color(make_color_rgb(16, 24, 34));
                    draw_rectangle(_cdx + _cd_w - 102, _cdy + 26, _cdx + _cd_w - 14, _cdy + 78, false);
                    draw_set_color(make_color_rgb(45, 75, 105));
                    draw_rectangle(_cdx + _cd_w - 102, _cdy + 26, _cdx + _cd_w - 14, _cdy + 78, true);
                    draw_set_color(make_color_rgb(130, 165, 200));
                    draw_text_transformed(_cdx + _cd_w - 94, _cdy + 40, "ERA 0:\nNO RIVAL MS", 0.68, 0.68, 0);
                }

                // Line 4: Prototype Spec & Player Equity Stake
                var _x_spec_tag = (!is_undefined(_cp_cat) && _cp_cat.has_rare_x_spec && !is_undefined(_cp_cat.rare_x_chassis)) ? ("[X-SPEC: " + _cp_cat.rare_x_chassis.name + "] ") : "";
                var _stake_badge = (_cp.player_equity_pct >= 100.0) ? "[ACQUIRED]" :
                                  ((_cp.player_equity_pct >= 51.0) ? "[MAJORITY 51%+]" :
                                  ((_cp.player_equity_pct >= 25.0) ? "[BOARD SEAT]" :
                                  ((_cp.player_equity_pct >= 10.0) ? "[STAKEHOLDER]" : "")));
                var _stk_col = (_cp.player_equity_pct >= 51.0) ? c_lime : ((_cp.player_equity_pct >= 25.0) ? make_color_rgb(100, 220, 255) : make_color_rgb(255, 215, 100));
                draw_set_color(_stk_col);
                var _st_line = _x_spec_tag + "Stake: " + string(_cp.player_shares) + " sh (" + string(_cp.player_equity_pct) + "%) " + _stake_badge + " | +" + string(_cp.dividend_per_turn) + " Cr/T";
                var _st_sc = min(0.76, (_cd_w - 125) / max(1, string_width(_st_line)));
                draw_text_transformed(_cdx + 14, _cdy + 56, _st_line, _st_sc, _st_sc, 0);

                // Prometheus Reverse-Engineering Progress (doc 38)
                var _re_prog = (variable_instance_exists(_gm, "reverse_engineering_progress") && variable_struct_exists(_gm.reverse_engineering_progress, _cid)) ? variable_struct_get(_gm.reverse_engineering_progress, _cid) : 0.0;
                var _re_status = (_re_prog >= 100.0) ? "DEPLOYED" : (_re_prog >= 75.0 ? "Retooling" : (_re_prog >= 50.0 ? "Hybrid" : (_re_prog >= 25.0 ? "Salvage" : "Telemetry")));
                var _re_col = (_re_prog >= 100.0) ? c_red : ((_re_prog >= 50.0) ? make_color_rgb(255, 170, 40) : make_color_rgb(100, 220, 255));
                draw_set_color(_re_col);
                draw_text_transformed(_cdx + 14, _cdy + 70, "Reverse-Eng: " + string_format(_re_prog, 1, 1) + "% [" + _re_status + "]", 0.76, 0.76, 0);

                // Line 5: Corporate Hostility Gauge
                var _hbar_x = _cdx + 14;
                var _hbar_y = _cdy + 86;
                var _hbar_w = _cd_w - 28;
                var _hbar_h = 8;
                draw_set_color(make_color_rgb(20, 28, 38));
                draw_rectangle(_hbar_x, _hbar_y, _hbar_x + _hbar_w, _hbar_y + _hbar_h, false);

                var _hw = (_hbar_w * (_cp.hostility_pct / 100.0));
                var _hcol = (_cp.hostility_pct >= 75) ? make_color_rgb(255, 60, 60) :
                            ((_cp.hostility_pct >= 40) ? make_color_rgb(255, 170, 40) : make_color_rgb(80, 220, 120));
                draw_set_color(_hcol);
                draw_rectangle(_hbar_x, _hbar_y, _hbar_x + _hw, _hbar_y + _hbar_h, false);

                // Line 6+: Actions Area (Trading Desk or Acquired Subsidiary Seal)
                if (_cp.is_acquired) {
                    var _seal_y = _cdy + 102;
                    var _seal_h = _cd_h - 114;
                    draw_set_color(make_color_rgb(45, 34, 12));
                    draw_rectangle(_cdx + 14, _seal_y, _cdx + _cd_w - 14, _seal_y + _seal_h, false);
                    draw_set_color(make_color_rgb(255, 200, 50));
                    draw_rectangle(_cdx + 14, _seal_y, _cdx + _cd_w - 14, _seal_y + _seal_h, true);

                    draw_set_color(make_color_rgb(255, 225, 80));
                    draw_text(_cdx + 28, _seal_y + 16, "* SUBSIDIARY OF " + string_upper(_gm.company_name) + " // 100% PMC EQUITY *");
                    draw_set_color(make_color_rgb(180, 240, 190));
                    draw_text_ext(_cdx + 28, _seal_y + 36, "All Proprietary Blueprints Absorbed  |  +1 Manufacturing Line Bay Unlocked", 14, _cd_w - 56);
                    draw_text_ext(_cdx + 28, _seal_y + 54, "Rival Eliminated from Procurement Trials  |  Full Sol Monopoly Rights Consolidated", 14, _cd_w - 56);
                } else {
                    // Stock Trading Desk Buttons
                    var _btn_y1 = _cdy + 100;
                    var _trade_btn_h = 28;
                    var _btn_w = (_cd_w - 38) / 3;

                    // Button 1: Buy 5% (5,000 sh)
                    var _b1_cost = floor(5000 * _cp.share_price_cr);
                    var _b1_hov = (_mx >= _cdx + 14 && _mx <= _cdx + 14 + _btn_w && _my >= _btn_y1 && _my <= _btn_y1 + _trade_btn_h);
                    if (_b1_hov && _click) _gm.buy_rival_shares(_cid, 5000);
                    draw_set_color(_b1_hov ? make_color_rgb(20, 65, 40) : make_color_rgb(12, 38, 24));
                    draw_rectangle(_cdx + 14, _btn_y1, _cdx + 14 + _btn_w, _btn_y1 + _trade_btn_h, false);
                    draw_set_color(make_color_rgb(60, 220, 120));
                    draw_rectangle(_cdx + 14, _btn_y1, _cdx + 14 + _btn_w, _btn_y1 + _trade_btn_h, true);
                    draw_set_color(c_white);
                    draw_text(_cdx + 18, _btn_y1 + 6, "[BUY 5%] " + string(_b1_cost) + " Cr");

                    // Button 2: Buy 25% (25,000 sh)
                    var _b2_x = _cdx + 14 + _btn_w + 5;
                    var _b2_cost = floor(25000 * _cp.share_price_cr);
                    var _b2_hov = (_mx >= _b2_x && _mx <= _b2_x + _btn_w && _my >= _btn_y1 && _my <= _btn_y1 + _trade_btn_h);
                    if (_b2_hov && _click) _gm.buy_rival_shares(_cid, 25000);
                    draw_set_color(_b2_hov ? make_color_rgb(20, 55, 80) : make_color_rgb(14, 32, 50));
                    draw_rectangle(_b2_x, _btn_y1, _b2_x + _btn_w, _btn_y1 + _trade_btn_h, false);
                    draw_set_color(make_color_rgb(80, 200, 255));
                    draw_rectangle(_b2_x, _btn_y1, _b2_x + _btn_w, _btn_y1 + _trade_btn_h, true);
                    draw_set_color(c_white);
                    draw_text(_b2_x + 8, _btn_y1 + 6, "[BUY 25%] " + string(_b2_cost) + " Cr");

                    // Button 3: Sell 5% (5,000 sh)
                    var _b3_x = _b2_x + _btn_w + 5;
                    var _can_sell = (_cp.player_shares >= 5000);
                    var _b3_hov = (_mx >= _b3_x && _mx <= _b3_x + _btn_w && _my >= _btn_y1 && _my <= _btn_y1 + _trade_btn_h && _can_sell);
                    if (_b3_hov && _click) _gm.sell_rival_shares(_cid, 5000);
                    draw_set_color(_b3_hov ? make_color_rgb(60, 25, 25) : (_can_sell ? make_color_rgb(35, 16, 16) : make_color_rgb(18, 14, 14)));
                    draw_rectangle(_b3_x, _btn_y1, _b3_x + _btn_w, _btn_y1 + _trade_btn_h, false);
                    draw_set_color(_can_sell ? make_color_rgb(255, 100, 80) : make_color_rgb(70, 50, 50));
                    draw_rectangle(_b3_x, _btn_y1, _b3_x + _btn_w, _btn_y1 + _trade_btn_h, true);
                    draw_set_color(_can_sell ? c_white : c_gray);
                    draw_text(_b3_x + 10, _btn_y1 + 6, "[SELL 5%] Cash-Out");

                    // Row 2 Actions: Hostile Takeover / Buyout Bid & Corporate Sabotage
                    var _btn_y2 = _btn_y1 + 33;
                    var _half_act_w = (_cd_w - 33) / 2;

                    // Button 4: Full Hostile Takeover / Buyout Bid
                    var _rem_sh = 100000 - _cp.player_shares;
                    var _tender_val = floor(_rem_sh * _cp.share_price_cr * 1.15);
                    var _can_takeover = (_cp.player_equity_pct >= 51.0 || _gm.funds >= _tender_val);
                    var _to_hov = (_mx >= _cdx + 14 && _mx <= _cdx + 14 + _half_act_w && _my >= _btn_y2 && _my <= _btn_y2 + 34 && _can_takeover);
                    if (_to_hov && _click) _gm.execute_hostile_takeover(_cid);

                    draw_set_color(_to_hov ? make_color_rgb(85, 65, 15) : (_can_takeover ? make_color_rgb(45, 35, 10) : make_color_rgb(20, 18, 14)));
                    draw_rectangle(_cdx + 14, _btn_y2, _cdx + 14 + _half_act_w, _btn_y2 + 34, false);
                    draw_set_color(_can_takeover ? make_color_rgb(255, 205, 50) : make_color_rgb(75, 65, 30));
                    draw_rectangle(_cdx + 14, _btn_y2, _cdx + 14 + _half_act_w, _btn_y2 + 34, true);
                    draw_set_color(_can_takeover ? c_white : c_gray);
                    draw_text(_cdx + 20, _btn_y2 + 9, ">> HOSTILE TAKEOVER BID <<");

                    // Button 5: Launch Corporate Sabotage
                    var _sab_x = _cdx + 14 + _half_act_w + 5;
                    var _sb_hov = (_mx >= _sab_x && _mx <= _sab_x + _half_act_w && _my >= _btn_y2 && _my <= _btn_y2 + 34);
                    if (_sb_hov && _click) _gm.launch_corporate_sabotage(_cid);

                    draw_set_color(_sb_hov ? make_color_rgb(70, 35, 15) : make_color_rgb(38, 20, 10));
                    draw_rectangle(_sab_x, _btn_y2, _sab_x + _half_act_w, _btn_y2 + 34, false);
                    draw_set_color(make_color_rgb(255, 130, 40));
                    draw_rectangle(_sab_x, _btn_y2, _sab_x + _half_act_w, _btn_y2 + 34, true);
                    draw_set_color(c_white);
                    draw_text(_sab_x + 14, _btn_y2 + 9, "[SABOTAGE R&D: -50k Cr]");

                    // Button 6: Intercept Rival Contract / Supply Deal (Milestone 54)
                    var _btn_y3 = _btn_y2 + 37;
                    var _ic_w = _cd_w - 28;
                    var _ic_hov = (_mx >= _cdx + 14 && _mx <= _cdx + 14 + _ic_w && _my >= _btn_y3 && _my <= _btn_y3 + 22);
                    if (_ic_hov && _click) {
                        if (_cid == "corp_vhi") {
                            scr_vn_start_episode("ep_trade_rival_valkyrie_deal");
                            scr_audio_play_ui("confirm");
                        } else if (_cid == "corp_hats") {
                            scr_vn_start_episode("ep_trade_rival_hyperion_arms");
                            scr_audio_play_ui("confirm");
                        } else {
                            scr_vn_start_episode("ep_trade_rival_valkyrie_deal");
                            scr_audio_play_ui("confirm");
                        }
                    }
                    scr_draw_snes_button(_cdx + 14, _btn_y3, _ic_w, 22, ">> INTERCEPT RIVAL MEGA-CONTRACT // ESPIONAGE <<", _ic_hov, false, make_color_rgb(100, 225, 255));

                    // Single-line auto-scaled Strategic Perks Notice cleanly BELOW Button 6 (zero overlap!)
                    draw_set_color(make_color_rgb(150, 185, 220));
                    var _perk_note = (_cp.player_equity_pct >= 51.0) ? "Majority Stake: 10% royalty/turn + trial veto active!" :
                                     ((_cp.player_equity_pct >= 25.0) ? "Board Seat: +8 Fly-Off insight & R&D unlocked!" :
                                     ((_cp.player_equity_pct >= 10.0) ? "Stakeholder: +3 Fly-Off insight & per-turn dividend!" :
                                     "Reach 51%+ equity or 100% tender offer to launch hostile buyout."));
                    var _pn_sc = min(0.72, (_cd_w - 28) / max(1, string_width(_perk_note)));
                    draw_text_transformed(_cdx + 14, _btn_y3 + 25, _perk_note, _pn_sc, _pn_sc, 0);
                }
            }
            }
        }
    }
}

else if (active_tab == 5) {
    // 4 Subtabs: Active Squadron, Cantina Registry, Medical Bay & Brig, Galactic Aces & Memorial Wall
    var _csub_w = floor((_pan_w - 96) / 4);
    var _csub_y = _pan_y + 8;
    var _csub_names = [
        "[1. ACTIVE SQUADRON]",
        "[2. CANTINA REGISTRY]",
        "[3. MEDBAY & BRIG]",
        "[4. GALACTIC ACES & MEMORIAL]"
    ];
    for (var pst = 0; pst < 4; pst++) {
        var _psx = _pan_x + 30 + pst * (_csub_w + 12);
        var _pst_active = (pilot_deck_subtab == pst);
        var _pst_hov = (_mx >= _psx && _mx <= _psx + _csub_w && _my >= _csub_y && _my <= _csub_y + 30);
        if (_pst_hov && _click) { pilot_deck_subtab = pst; scr_audio_play_ui("click"); }

        draw_set_color(_pst_active ? make_color_rgb(25, 55, 88) : (_pst_hov ? make_color_rgb(18, 38, 60) : make_color_rgb(12, 20, 32)));
        draw_rectangle(_psx, _csub_y, _psx + _csub_w, _csub_y + 30, false);
        draw_set_color(_pst_active ? make_color_rgb(100, 220, 255) : make_color_rgb(45, 75, 110));
        draw_rectangle(_psx, _csub_y, _psx + _csub_w, _csub_y + 30, true);
        draw_set_color(_pst_active ? c_white : make_color_rgb(160, 190, 220));
        var _ps_sc = min(0.88, (_csub_w - 16) / max(1, string_width(_csub_names[pst])));
        draw_text_transformed(_psx + 8, _csub_y + 7, _csub_names[pst], _ps_sc, _ps_sc, 0);
    }

    var _p_bx = _pan_x + 30;
    var _p_by = _pan_y + 46;
    var _p_bw = _pan_w - 60;
    var _p_bh = _pan_h - 58;

    // -------------------------------------------------------------------------
    // SUBTAB 0: ACTIVE SQUADRON ROSTER & XP PERK TREES
    // -------------------------------------------------------------------------
    if (pilot_deck_subtab == 0) {
        var _r_list_w = 420;
        var _tree_w = _p_bw - _r_list_w - 18;
        var _tree_x = _p_bx + _r_list_w + 18;

        // LEFT COLUMN: PILOT ROSTER
        draw_set_color(make_color_rgb(14, 20, 30));
        draw_rectangle(_p_bx, _p_by, _p_bx + _r_list_w, _p_by + _p_bh, false);
        draw_set_color(make_color_rgb(45, 80, 120));
        draw_rectangle(_p_bx, _p_by, _p_bx + _r_list_w, _p_by + _p_bh, true);

        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text(_p_bx + 14, _p_by + 10, "== ACTIVE PILOT ROSTER ==");

        var _pilots = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) ? obj_GameManager.facilities.roster_pilots : [];
        var _p_card_h = 76;
        var _sq_vis_cnt = min(array_length(_pilots), max(1, floor((_p_bh - 42) / (_p_card_h + 8))));

        for (var _p_i = 0; _p_i < _sq_vis_cnt; _p_i++) {
            var _plt = _pilots[_p_i];
            var _p_card_y = _p_by + 36 + _p_i * (_p_card_h + 8);
            var _is_cur = (selected_roster_pilot_idx == _p_i);
            var _c_hov = (_mx >= _p_bx + 10 && _mx <= _p_bx + _r_list_w - 10 && _my >= _p_card_y && _my <= _p_card_y + _p_card_h);

            if (_c_hov && _click) {
                selected_roster_pilot_idx = _p_i;
                scr_audio_play_ui("click");
            }

            draw_set_color(_is_cur ? make_color_rgb(28, 64, 100) : (_c_hov ? make_color_rgb(20, 36, 56) : make_color_rgb(12, 16, 24)));
            draw_rectangle(_p_bx + 10, _p_card_y, _p_bx + _r_list_w - 10, _p_card_y + _p_card_h, false);
            draw_set_color(_is_cur ? make_color_rgb(0, 240, 255) : make_color_rgb(38, 65, 95));
            draw_rectangle(_p_bx + 10, _p_card_y, _p_bx + _r_list_w - 10, _p_card_y + _p_card_h, true);

            var _sq_cid = variable_struct_get(_plt, "character_id") ?? (variable_struct_get(_plt, "id") ?? "");
            var _sq_prof = (_sq_cid != "") ? scr_ace_get_profile(_sq_cid) : undefined;
            var _sq_sk = (_sq_cid != "") ? scr_ace_get_active_skill(_sq_cid) : undefined;
            var _sq_au = (_sq_cid != "") ? scr_ace_get_passive_aura(_sq_cid) : undefined;
            var _sq_has_ace = (is_struct(_sq_sk) || is_struct(_sq_au) || (is_struct(_sq_prof) && variable_struct_exists(_sq_prof, "ace_livery")));

            if (_sq_has_ace) {
                var _sq_c1 = scr_ace_get_livery_color(_sq_cid);
                var _sq_c2 = c_silver;
                var _sq_c3 = c_aqua;
                if (is_struct(_sq_prof) && variable_struct_exists(_sq_prof, "ace_livery") && is_struct(_sq_prof.ace_livery)) {
                    _sq_c1 = scr_ace_parse_hex_color(string(variable_struct_get(_sq_prof.ace_livery, "primary_hex") ?? "#FFFFFF"));
                    _sq_c2 = scr_ace_parse_hex_color(string(variable_struct_get(_sq_prof.ace_livery, "trim_hex") ?? "#CCCCCC"));
                    _sq_c3 = scr_ace_parse_hex_color(string(variable_struct_get(_sq_prof.ace_livery, "visor_hex") ?? "#00FFFF"));
                }
                draw_set_color(_sq_c1);
                draw_rectangle(_p_bx + 12, _p_card_y + 8, _p_bx + 16, _p_card_y + 26, false);
                draw_set_color(_sq_c2);
                draw_rectangle(_p_bx + 12, _p_card_y + 28, _p_bx + 16, _p_card_y + 46, false);
                draw_set_color(_sq_c3);
                draw_rectangle(_p_bx + 12, _p_card_y + 48, _p_bx + 16, _p_card_y + 66, false);
            }

            var _sq_tx = _sq_has_ace ? (_p_bx + 22) : (_p_bx + 20);
            var _is_hosp = (variable_struct_exists(_plt, "status") && _plt.status == "HOSPITALIZED");

            draw_set_color(_is_hosp ? make_color_rgb(255, 80, 80) : make_color_rgb(80, 240, 140));
            var _st_tag = _is_hosp ? ("[ICU // " + string(variable_struct_exists(_plt, "recovery_days_left") ? _plt.recovery_days_left : 2) + " CYCLES]") : "[ACTIVE READY]";
            var _sq_st_w = string_width(_st_tag) * 0.72;
            var _st_x = _p_bx + _r_list_w - _sq_st_w - 18;
            draw_text_transformed(_st_x, _p_card_y + 8, _st_tag, 0.72, 0.72, 0);

            var _sq_fr = (variable_struct_get(_plt, "is_former_rival") ?? false) ? " [FORMER RIVAL]" : "";
            var _sq_l1 = _plt.name + " [" + _plt.callsign + "]" + _sq_fr;
            var _sq_l1_sc = min(0.88, max(24, _st_x - _sq_tx - 14) / max(1, string_width(_sq_l1)));
            draw_set_color(_is_cur ? make_color_rgb(255, 220, 90) : c_white);
            draw_text_transformed(_sq_tx, _p_card_y + 8, _sq_l1, _sq_l1_sc, _sq_l1_sc, 0);

            draw_set_color(make_color_rgb(160, 195, 230));
            var _stat_line = "ACC: " + string(_plt.accuracy) + "% | REF: " + string(_plt.reflexes) + "% | MORALE: " + string(_plt.morale) + "% | SALARY: " + string(_plt.salary_daily) + " Cr/d";
            var _sq_l2_sc = min(0.72, (_r_list_w - 38) / max(1, string_width(_stat_line)));
            draw_text_transformed(_sq_tx, _p_card_y + 28, _stat_line, _sq_l2_sc, _sq_l2_sc, 0);

            var _xp_val = variable_struct_exists(_plt, "xp") ? _plt.xp : 0;
            var _lvl_val = variable_struct_exists(_plt, "level") ? _plt.level : (1 + floor(_xp_val / 150));
            var _unspent_val = variable_struct_exists(_plt, "unspent_stat_points") ? _plt.unspent_stat_points : 0;
            var _fatigue_val = variable_struct_exists(_plt, "fatigue") ? _plt.fatigue : 0;
            var _perk_cnt = (variable_struct_exists(_plt, "rank_perks") && is_array(_plt.rank_perks)) ? array_length(_plt.rank_perks) : 0;

            var _is_rested_bon = (_fatigue_val == 0 && (variable_struct_get(_plt, "rested_bonus") ?? false));
            var _f_tag = (_fatigue_val >= 75) ? "EXHAUSTED" : ((_fatigue_val >= 50) ? "FATIGUED" : ((_fatigue_val >= 25) ? "WINDED" : (_is_rested_bon ? "RESTED +5%" : "RESTED")));
            var _p_trm = variable_struct_get(_plt, "combat_trauma_mode") ?? "";
            var _p_spl = variable_struct_get(_plt, "has_cyber_splice") ?? false;
            var _trm_tag = (_p_trm != "") ? (" | [" + _p_trm + "]") : (_p_spl ? " | [CYBER_REFLEX_SPLICE]" : "");
            var _sq_ace_tag = "";
            if (is_struct(_sq_sk) || is_struct(_sq_au)) {
                _sq_ace_tag = " | " + (is_struct(_sq_sk) ? ("SK:" + string(_sq_sk.name)) : "") + ((is_struct(_sq_sk) && is_struct(_sq_au)) ? " / " : "") + (is_struct(_sq_au) ? ("AU:" + string(_sq_au.name)) : "");
            }
            var _sq_l3 = "LVL " + string(_lvl_val) + " | FAT: " + string(_fatigue_val) + "% [" + _f_tag + "] | K:" + string(variable_struct_exists(_plt, "kills") ? _plt.kills : 0) + _trm_tag + _sq_ace_tag;
            var _sq_l3_sc = min(0.68, (_r_list_w - 38) / max(1, string_width(_sq_l3)));
            draw_set_color((_p_trm != "") ? make_color_rgb(255, 130, 80) : (_p_spl ? make_color_rgb(215, 135, 255) : ((_sq_ace_tag != "") ? make_color_rgb(110, 240, 225) : ((_unspent_val > 0) ? make_color_rgb(0, 240, 255) : make_color_rgb(255, 200, 90)))));
            draw_text_transformed(_sq_tx, _p_card_y + 46, _sq_l3, _sq_l3_sc, _sq_l3_sc, 0);
        }

        // RIGHT COLUMN: PILOT DOSSIER & 3-BRANCH XP PERK TREE
        draw_set_color(make_color_rgb(14, 20, 30));
        draw_rectangle(_tree_x, _p_by, _tree_x + _tree_w, _p_by + _p_bh, false);
        draw_set_color(make_color_rgb(45, 80, 120));
        draw_rectangle(_tree_x, _p_by, _tree_x + _tree_w, _p_by + _p_bh, true);

        if (selected_roster_pilot_idx >= 0 && selected_roster_pilot_idx < array_length(_pilots)) {
            var _cur_p = _pilots[selected_roster_pilot_idx];
            var _cur_xp = variable_struct_exists(_cur_p, "xp") ? _cur_p.xp : 0;
            var _cur_perks = (variable_struct_exists(_cur_p, "rank_perks") && is_array(_cur_p.rank_perks)) ? _cur_p.rank_perks : [];

            // Top Profile Header
            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_tree_x + 20, _p_by + 12, "== PILOT SPECIFICATION & COMBAT PERK MATRIX ==");

            var _cur_title = _cur_p.name + " // CALLSIGN: [" + _cur_p.callsign + "]";
            var _cur_t_sc = min(1.1, (_tree_w - 36) / max(1, string_width(_cur_title)));
            draw_set_color(make_color_rgb(255, 220, 90));
            draw_text_transformed(_tree_x + 20, _p_by + 36, _cur_title, _cur_t_sc, _cur_t_sc, 0);

            var _cur_lvl = variable_struct_exists(_cur_p, "level") ? _cur_p.level : (1 + floor(_cur_xp / 150));
            var _cur_unspent = variable_struct_exists(_cur_p, "unspent_stat_points") ? _cur_p.unspent_stat_points : 0;
            var _cur_fatigue = variable_struct_exists(_cur_p, "fatigue") ? _cur_p.fatigue : 0;
            var _cur_traits = (variable_struct_exists(_cur_p, "mutated_traits") && is_array(_cur_p.mutated_traits)) ? _cur_p.mutated_traits : [];

            var _cur_xp_line = "LEVEL " + string(_cur_lvl) + "  |  COMBAT XP: " + string(_cur_xp) + " PTS  |  UNSPENT STAT POINTS: " + string(_cur_unspent);
            var _cur_xp_sc = min(0.82, (_tree_w - 36) / max(1, string_width(_cur_xp_line)));
            draw_set_color(make_color_rgb(80, 240, 150));
            draw_text_transformed(_tree_x + 20, _p_by + 58, _cur_xp_line, _cur_xp_sc, _cur_xp_sc, 0);

            var _cur_rested_bon = (_cur_fatigue == 0 && (variable_struct_get(_cur_p, "rested_bonus") ?? false));
            var _f_col = (_cur_fatigue >= 75) ? make_color_rgb(255, 70, 70) : ((_cur_fatigue >= 50) ? make_color_rgb(255, 160, 50) : ((_cur_fatigue >= 25) ? make_color_rgb(255, 220, 60) : make_color_rgb(80, 240, 140)));
            var _f_status = (_cur_fatigue >= 75) ? "EXHAUSTED (-20% ACC/REF)" : ((_cur_fatigue >= 50) ? "FATIGUED (-10% ACC/REF, -1 AP)" : ((_cur_fatigue >= 25) ? "WINDED (-5% ACC)" : (_cur_rested_bon ? "RESTED READINESS (+5% ACC/EVA)" : "RESTED (100% OPERATIONAL)")));
            draw_set_color(_f_col);
            var _traits_str = (array_length(_cur_traits) > 0) ? string(_cur_traits) : "None (Veteran Baseline)";
            var _cur_trm = variable_struct_get(_cur_p, "combat_trauma_mode") ?? "";
            var _cur_spl = variable_struct_get(_cur_p, "has_cyber_splice") ?? false;
            var _trm_lbl = (_cur_trm != "") ? (" | TRAUMA: " + _cur_trm) : (_cur_spl ? " | CYBER_REFLEX_SPLICE" : "");
            var _cur_ft_line = "FATIGUE: " + string(_cur_fatigue) + "% [" + _f_status + "] | TRAITS: " + _traits_str + _trm_lbl;
            var _cur_ft_sc = min(0.70, (_tree_w - 36) / max(1, string_width(_cur_ft_line)));
            draw_text_transformed(_tree_x + 20, _p_by + 74, _cur_ft_line, _cur_ft_sc, _cur_ft_sc, 0);

            // Milestone 56: Interactive Manual Stat Point Allocation Buttons
            var _btn_w = floor((_tree_w - 56) / 4);
            var _alloc_btn_h = 24;
            var _alloc_y = _p_by + 92;

            // 1. [+2 ACC]
            var _b1_x = _tree_x + 16;
            var _b1_hov = (_mx >= _b1_x && _mx <= _b1_x + _btn_w && _my >= _alloc_y && _my <= _alloc_y + _alloc_btn_h);
            if (_b1_hov && _click && _cur_unspent > 0) {
                if (instance_exists(obj_GameManager)) {
                    obj_GameManager.allocate_pilot_stat(selected_roster_pilot_idx, "accuracy");
                    scr_audio_play_ui("confirm");
                }
            }
            scr_draw_snes_button(_b1_x, _alloc_y, _btn_w, _alloc_btn_h, "[+2 ACC (" + string(_cur_p.accuracy) + "%)]", _b1_hov && (_cur_unspent > 0), (_cur_unspent > 0), (_cur_unspent > 0) ? make_color_rgb(0, 240, 255) : make_color_rgb(100, 120, 140));

            // 2. [+2 REF]
            var _b2_x = _b1_x + _btn_w + 8;
            var _b2_hov = (_mx >= _b2_x && _mx <= _b2_x + _btn_w && _my >= _alloc_y && _my <= _alloc_y + _alloc_btn_h);
            if (_b2_hov && _click && _cur_unspent > 0) {
                if (instance_exists(obj_GameManager)) {
                    obj_GameManager.allocate_pilot_stat(selected_roster_pilot_idx, "reflexes");
                    scr_audio_play_ui("confirm");
                }
            }
            scr_draw_snes_button(_b2_x, _alloc_y, _btn_w, _alloc_btn_h, "[+2 REF (" + string(_cur_p.reflexes) + "%)]", _b2_hov && (_cur_unspent > 0), (_cur_unspent > 0), (_cur_unspent > 0) ? make_color_rgb(0, 240, 255) : make_color_rgb(100, 120, 140));

            // 3. [+1 CMB]
            var _b3_x = _b2_x + _btn_w + 8;
            var _b3_hov = (_mx >= _b3_x && _mx <= _b3_x + _btn_w && _my >= _alloc_y && _my <= _alloc_y + _alloc_btn_h);
            if (_b3_hov && _click && _cur_unspent > 0) {
                if (instance_exists(obj_GameManager)) {
                    obj_GameManager.allocate_pilot_stat(selected_roster_pilot_idx, "combat_stat");
                    scr_audio_play_ui("confirm");
                }
            }
            scr_draw_snes_button(_b3_x, _alloc_y, _btn_w, _alloc_btn_h, "[+1 CMB (" + string(_cur_p.combat_stat) + "/10)]", _b3_hov && (_cur_unspent > 0), (_cur_unspent > 0), (_cur_unspent > 0) ? make_color_rgb(0, 240, 255) : make_color_rgb(100, 120, 140));

            // 4. [+1 TAC]
            var _b4_x = _b3_x + _btn_w + 8;
            var _b4_hov = (_mx >= _b4_x && _mx <= _b4_x + _btn_w && _my >= _alloc_y && _my <= _alloc_y + _alloc_btn_h);
            if (_b4_hov && _click && _cur_unspent > 0) {
                if (instance_exists(obj_GameManager)) {
                    obj_GameManager.allocate_pilot_stat(selected_roster_pilot_idx, "tactics_stat");
                    scr_audio_play_ui("confirm");
                }
            }
            scr_draw_snes_button(_b4_x, _alloc_y, _btn_w, _alloc_btn_h, "[+1 TAC (" + string(_cur_p.tactics_stat) + "/10)]", _b4_hov && (_cur_unspent > 0), (_cur_unspent > 0), (_cur_unspent > 0) ? make_color_rgb(0, 240, 255) : make_color_rgb(100, 120, 140));

            var _cur_cid = variable_struct_get(_cur_p, "character_id") ?? (variable_struct_get(_cur_p, "id") ?? "");
            var _cur_prof = (_cur_cid != "") ? scr_ace_get_profile(_cur_cid) : undefined;
            var _cur_sk = (_cur_cid != "") ? scr_ace_get_active_skill(_cur_cid) : undefined;
            var _cur_au = (_cur_cid != "") ? scr_ace_get_passive_aura(_cur_cid) : undefined;
            var _cur_has_ace = (is_struct(_cur_sk) || is_struct(_cur_au));

            if (_cur_has_ace) {
                var _cur_ace_y = _p_by + 122;
                var _cur_ace_h = 38;
                draw_set_color(make_color_rgb(18, 24, 36));
                draw_rectangle(_tree_x + 16, _cur_ace_y, _tree_x + _tree_w - 16, _cur_ace_y + _cur_ace_h, false);
                draw_set_color(make_color_rgb(235, 185, 70));
                draw_rectangle(_tree_x + 16, _cur_ace_y, _tree_x + _tree_w - 16, _cur_ace_y + _cur_ace_h, true);

                ace_draw_livery_swatch(_tree_x + 20, _cur_ace_y + 5, 196, 28, _cur_prof);

                var _cur_sk_txt = "ACTIVE SKILL: " + (is_struct(_cur_sk) ? (string(_cur_sk.name) + " [" + string(_cur_sk.trigger) + "]") : "NONE");
                var _cur_sk_sc = min(0.72, (_tree_w - 246) / max(1, string_width(_cur_sk_txt)));
                draw_set_color(make_color_rgb(255, 215, 90));
                draw_text_transformed(_tree_x + 224, _cur_ace_y + 4, _cur_sk_txt, _cur_sk_sc, _cur_sk_sc, 0);

                var _cur_au_txt = "2-HEX AURA: " + (is_struct(_cur_au) ? (string(_cur_au.name) + " - " + string(_cur_au.effect_desc)) : "NONE");
                var _cur_au_sc = min(0.68, (_tree_w - 246) / max(1, string_width(_cur_au_txt)));
                draw_set_color(make_color_rgb(120, 240, 225));
                draw_text_transformed(_tree_x + 224, _cur_ace_y + 20, _cur_au_txt, _cur_au_sc, _cur_au_sc, 0);
            }

            // 3 Perk Branches
            var _branches = [
                {
                    title: "BRANCH I: GUNNERY",
                    color: make_color_rgb(255, 120, 80),
                    perks: [
                        { name: "Deadly Aim", cost: 50, desc: "+10% Weapon Accuracy on all range brackets." },
                        { name: "Heavy Breech", cost: 100, desc: "+15% Kinetic and Missile component damage." },
                        { name: "Called Cockpit Shot", cost: 150, desc: "+20% Critical strike chance against cockpits." }
                    ]
                },
                {
                    title: "BRANCH II: PILOTING",
                    color: make_color_rgb(80, 220, 255),
                    perks: [
                        { name: "Vernier Drift", cost: 50, desc: "+12% Thruster evasion and reactive dodge roll." },
                        { name: "Reactive Armor Roll", cost: 100, desc: "-15% Damage received from direct impact hits." },
                        { name: "Counter-Strike", cost: 150, desc: "Immediate free counter-fire salvo upon dodging." }
                    ]
                },
                {
                    title: "BRANCH III: TACTICS",
                    color: make_color_rgb(255, 215, 80),
                    perks: [
                        { name: "Squad Inspiration", cost: 50, desc: "+10 Squadron Morale, -1 AP cost on first sortie turn." },
                        { name: "Spotter Array", cost: 100, desc: "+1 Maximum Range on all mounted weapon systems." },
                        { name: "Iron Will", cost: 150, desc: "Survive catastrophic core breach with 1 Torso HP." }
                    ]
                }
            ];

            var _br_w = floor((_tree_w - 48) / 3);
            var _br_y = _cur_has_ace ? (_p_by + 166) : (_p_by + 124);
            var _bh = _cur_has_ace ? (_p_bh - 180) : (_p_bh - 138);

            for (var b = 0; b < 3; b++) {
                var _br = _branches[b];
                var _branch_x = _tree_x + 16 + b * (_br_w + 8);

                draw_set_color(make_color_rgb(12, 16, 24));
                draw_rectangle(_branch_x, _br_y, _branch_x + _br_w, _br_y + _bh, false);
                draw_set_color(_br.color);
                draw_rectangle(_branch_x, _br_y, _branch_x + _br_w, _br_y + _bh, true);

                draw_set_color(_br.color);
                draw_text_transformed(_branch_x + 10, _br_y + 10, _br.title, 0.85, 0.85, 0);

                var _card_h = 100;
                for (var pk = 0; pk < 3; pk++) {
                    var _p_data = _br.perks[pk];
                    var _py = _br_y + 36 + pk * (_card_h + 10);

                    var _has_perk = false;
                    for (var k = 0; k < array_length(_cur_perks); k++) {
                        if (_cur_perks[k] == _p_data.name) { _has_perk = true; break; }
                    }

                    var _can_buy = (!_has_perk && _cur_xp >= _p_data.cost);
                    var _buy_hov = (_mx >= _branch_x + 8 && _mx <= _branch_x + _br_w - 8 && _my >= _py + _card_h - 26 && _my <= _py + _card_h);

                    if (_buy_hov && _click && _can_buy) {
                        if (instance_exists(obj_GameManager)) {
                            obj_GameManager.unlock_pilot_perk(selected_roster_pilot_idx, _p_data.name, _p_data.cost);
                            scr_audio_play_ui("confirm");
                        }
                    }

                    draw_set_color(_has_perk ? make_color_rgb(18, 42, 28) : make_color_rgb(16, 22, 32));
                    draw_rectangle(_branch_x + 8, _py, _branch_x + _br_w - 8, _py + _card_h, false);
                    draw_set_color(_has_perk ? make_color_rgb(60, 240, 140) : (_can_buy ? make_color_rgb(100, 200, 255) : make_color_rgb(40, 60, 85)));
                    draw_rectangle(_branch_x + 8, _py, _branch_x + _br_w - 8, _py + _card_h, true);

                    draw_set_color(_has_perk ? make_color_rgb(80, 255, 140) : c_white);
                    draw_text_transformed(_branch_x + 14, _py + 8, _p_data.name, 0.82, 0.82, 0);

                    draw_set_color(make_color_rgb(160, 190, 215));
                    draw_text_ext_transformed(_branch_x + 14, _py + 26, _p_data.desc, 13, floor((_br_w - 28) / 0.70), 0.70, 0.70, 0);

                    var _btn_txt = _has_perk ? "[UNLOCKED]" : (_can_buy ? (">> UNLOCK (" + string(_p_data.cost) + " XP) >>") : ("LOCKED (" + string(_p_data.cost) + " XP)"));
                    scr_draw_snes_button(_branch_x + 10, _py + _card_h - 26, _br_w - 20, 22, _btn_txt, _buy_hov && _can_buy, _has_perk, _has_perk ? make_color_rgb(60, 240, 140) : (_can_buy ? make_color_rgb(0, 240, 255) : make_color_rgb(120, 140, 160)));
                }
            }
        }
    }

    // -------------------------------------------------------------------------
    // SUBTAB 1: MERCENARY CANTINA REGISTRY
    // -------------------------------------------------------------------------
    else if (pilot_deck_subtab == 1) {
        draw_set_color(make_color_rgb(14, 20, 30));
        draw_rectangle(_p_bx, _p_by, _p_bx + _p_bw, _p_by + _p_bh, false);
        draw_set_color(make_color_rgb(45, 80, 120));
        draw_rectangle(_p_bx, _p_by, _p_bx + _p_bw, _p_by + _p_bh, true);

        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text(_p_bx + 20, _p_by + 14, "== MERCENARY CANTINA REGISTRY // INDEPENDENT ACE CONTRACTORS ==");

        // Milestone 55: Crew Bond Vignette Buttons
        var _cb_w = 130;
        var _cb_h = 24;
        var _cb1_x = _p_bx + 610;
        var _cb1_y = _p_by + 10;
        var _cb1_x = _p_bx + 610;
        var _cb1_y = _p_by + 10;
        var _cb1_hov = (_mx >= _cb1_x && _mx <= _cb1_x + _cb_w && _my >= _cb1_y && _my <= _cb1_y + _cb_h);
        if (_cb1_hov && _click) { scr_vn_start_episode("ep_cantina_bond_vance"); scr_audio_play_ui("confirm"); }
        draw_set_color(_cb1_hov ? make_color_rgb(30, 80, 120) : make_color_rgb(16, 40, 65));
        draw_rectangle(_cb1_x, _cb1_y, _cb1_x + _cb_w, _cb1_y + _cb_h, false);
        draw_set_color(_cb1_hov ? make_color_rgb(100, 240, 255) : make_color_rgb(45, 110, 160));
        draw_rectangle(_cb1_x, _cb1_y, _cb1_x + _cb_w, _cb1_y + _cb_h, true);
        draw_set_color(_cb1_hov ? c_white : make_color_rgb(200, 235, 255));
        draw_text_transformed(_cb1_x + 8, _cb1_y + 4, "[BOND: VANCE]", 0.72, 0.72, 0);

        var _cb2_x = _cb1_x + _cb_w + 8;
        var _cb2_hov = (_mx >= _cb2_x && _mx <= _cb2_x + _cb_w && _my >= _cb1_y && _my <= _cb1_y + _cb_h);
        if (_cb2_hov && _click) { scr_vn_start_episode("ep_cantina_bond_soren"); scr_audio_play_ui("confirm"); }
        draw_set_color(_cb2_hov ? make_color_rgb(20, 80, 60) : make_color_rgb(12, 45, 35));
        draw_rectangle(_cb2_x, _cb1_y, _cb2_x + _cb_w, _cb1_y + _cb_h, false);
        draw_set_color(_cb2_hov ? make_color_rgb(80, 240, 160) : make_color_rgb(40, 130, 90));
        draw_rectangle(_cb2_x, _cb1_y, _cb2_x + _cb_w, _cb1_y + _cb_h, true);
        draw_set_color(_cb2_hov ? c_white : make_color_rgb(200, 245, 220));
        draw_text_transformed(_cb2_x + 8, _cb1_y + 4, "[BOND: SOREN]", 0.72, 0.72, 0);

        var _cb3_x = _cb2_x + _cb_w + 8;
        var _cb3_hov = (_mx >= _cb3_x && _mx <= _cb3_x + _cb_w && _my >= _cb1_y && _my <= _cb1_y + _cb_h);
        if (_cb3_hov && _click) { scr_vn_start_episode("ep_cantina_bond_kovacs"); scr_audio_play_ui("confirm"); }
        draw_set_color(_cb3_hov ? make_color_rgb(80, 50, 20) : make_color_rgb(45, 28, 12));
        draw_rectangle(_cb3_x, _cb1_y, _cb3_x + _cb_w, _cb1_y + _cb_h, false);
        draw_set_color(_cb3_hov ? make_color_rgb(255, 170, 50) : make_color_rgb(160, 90, 30));
        draw_rectangle(_cb3_x, _cb1_y, _cb3_x + _cb_w, _cb1_y + _cb_h, true);
        draw_set_color(_cb3_hov ? c_white : make_color_rgb(255, 215, 160));
        draw_text_transformed(_cb3_x + 8, _cb1_y + 4, "[BOND: KOVACS]", 0.72, 0.72, 0);

        // Milestone 56: Cantina Shore Leave R&R Button
        var _rr_x = _cb3_x + _cb_w + 8;
        var _rr_w = 175;
        var _rr_hov = (_mx >= _rr_x && _mx <= _rr_x + _rr_w && _my >= _cb1_y && _my <= _cb1_y + _cb_h);
        if (_rr_hov && _click) {
            if (instance_exists(obj_GameManager)) {
                if (obj_GameManager.funds >= 5000) {
                    obj_GameManager.send_pilot_on_rr(selected_roster_pilot_idx);
                    scr_audio_play_ui("confirm");
                } else {
                    show_toast("INSUFFICIENT FUNDS: 5,000 Cr required for R&R Shore Leave!", c_red);
                    scr_audio_play_ui("cancel");
                }
            }
        }
        draw_set_color(_rr_hov ? make_color_rgb(30, 90, 110) : make_color_rgb(16, 45, 60));
        draw_rectangle(_rr_x, _cb1_y, _rr_x + _rr_w, _cb1_y + _cb_h, false);
        draw_set_color(_rr_hov ? make_color_rgb(0, 240, 255) : make_color_rgb(50, 140, 170));
        draw_rectangle(_rr_x, _cb1_y, _rr_x + _rr_w, _cb1_y + _cb_h, true);
        draw_set_color(_rr_hov ? c_white : make_color_rgb(190, 240, 255));
        draw_text_transformed(_rr_x + 8, _cb1_y + 4, "[GRANT R&R LEAVE (-5k Cr)]", 0.72, 0.72, 0);

        var _recruits = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "cantina_recruits")) ? obj_GameManager.cantina_recruits : [];

        var _rc_w = floor((_p_bw - 48) / 2);
        var _rc_h = 190;

        for (var r = 0; r < array_length(_recruits); r++) {
            var _rc = _recruits[r];
            var _col = r % 2;
            var _row = floor(r / 2);
            var _rx = _p_bx + 16 + _col * (_rc_w + 16);
            var _ry = _p_by + 48 + _row * (_rc_h + 16);

            draw_set_color(make_color_rgb(12, 16, 24));
            draw_rectangle(_rx, _ry, _rx + _rc_w, _ry + _rc_h, false);
            draw_set_color(make_color_rgb(45, 85, 130));
            draw_rectangle(_rx, _ry, _rx + _rc_w, _ry + _rc_h, true);

            draw_set_color(make_color_rgb(255, 220, 90));
            draw_text_transformed(_rx + 16, _ry + 12, _rc.name + " [" + _rc.callsign + "] - " + _rc.rank, 0.95, 0.95, 0);

            draw_set_color(make_color_rgb(80, 240, 160));
            draw_text_transformed(_rx + 16, _ry + 32, "SIGNING BONUS: " + string(_rc.signing_bonus) + " Cr | DAILY SALARY: " + string(_rc.salary_daily) + " Cr/day", 0.78, 0.78, 0);

            draw_set_color(make_color_rgb(160, 200, 235));
            var _rc_stats = "ACCURACY: " + string(_rc.accuracy) + "% | REFLEXES: " + string(_rc.reflexes) + "% | COMBAT STAT: " + string(_rc.combat_stat) + "/10 | AFFINITY: " + string_upper(_rc.affinity);
            draw_text_transformed(_rx + 16, _ry + 52, _rc_stats, 0.75, 0.75, 0);

            draw_set_color(make_color_rgb(180, 205, 230));
            draw_text_ext_transformed(_rx + 16, _ry + 74, _rc.bio, 16, floor((_rc_w - 32) / 0.78), 0.78, 0.78, 0);

            var _can_afford = (instance_exists(obj_GameManager) && obj_GameManager.funds >= _rc.signing_bonus);
            var _hire_w = 280;
            var _hire_h = 32;
            var _hire_x = _rx + _rc_w - _hire_w - 16;
            var _hire_y = _ry + _rc_h - _hire_h - 12;
            var _hire_hov = (_mx >= _hire_x && _mx <= _hire_x + _hire_w && _my >= _hire_y && _my <= _hire_y + _hire_h);

            if (_hire_hov && _click && _can_afford) {
                if (instance_exists(obj_GameManager)) {
                    obj_GameManager.hire_cantina_pilot(r);
                    scr_audio_play_ui("confirm");
                }
                break;
            }

            scr_draw_snes_button(_hire_x, _hire_y, _hire_w, _hire_h, _can_afford ? (">> SIGN CONTRACT (" + string(_rc.signing_bonus) + " Cr) >>") : "INSUFFICIENT FUNDS", _hire_hov && _can_afford, false, _can_afford ? make_color_rgb(60, 240, 140) : make_color_rgb(120, 140, 160));
        }
    }

    // -------------------------------------------------------------------------
    // SUBTAB 2: MEDICAL BAY & EJECTION RECOVERY
    // -------------------------------------------------------------------------
    else if (pilot_deck_subtab == 2) {
        draw_set_color(make_color_rgb(14, 20, 30));
        draw_rectangle(_p_bx, _p_by, _p_bx + _p_bw, _p_by + _p_bh, false);
        draw_set_color(make_color_rgb(45, 80, 120));
        draw_rectangle(_p_bx, _p_by, _p_bx + _p_bw, _p_by + _p_bh, true);

        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text(_p_bx + 20, _p_by + 14, "== MEDICAL BAY & EMERGENCY EJECTION CONVALESCENCE ==");

        var _all_pilots = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) ? obj_GameManager.facilities.roster_pilots : [];
        var _hosp_count = 0;

        for (var p = 0; p < array_length(_all_pilots); p++) {
            var _hp = _all_pilots[p];
            if (variable_struct_exists(_hp, "status") && _hp.status == "HOSPITALIZED") {
                var _hy = _p_by + 52 + _hosp_count * 100;
                var _hw = _p_bw - 40;
                var _hx = _p_bx + 20;

                draw_set_color(make_color_rgb(28, 14, 18));
                draw_rectangle(_hx, _hy, _hx + _hw, _hy + 88, false);
                draw_set_color(make_color_rgb(255, 70, 70));
                draw_rectangle(_hx, _hy, _hx + _hw, _hy + 88, true);

                draw_set_color(make_color_rgb(255, 120, 120));
                draw_text_transformed(_hx + 16, _hy + 12, "PATIENT: " + _hp.name + " [" + _hp.callsign + "] // ADMITTED UNDER ICU TRAUMA", 0.95, 0.95, 0);

                var _days_left = variable_struct_exists(_hp, "recovery_days_left") ? _hp.recovery_days_left : 2;
                draw_set_color(make_color_rgb(255, 200, 90));
                draw_text_transformed(_hx + 16, _hy + 34, "DIAGNOSIS: High-G Cockpit Ejection Trauma // CONVALESCENCE REMAINING: " + string(_days_left) + " STRATEGIC CYCLES", 0.78, 0.78, 0);

                var _med_btn_w = 340;
                var _med_btn_h = 32;
                var _med_btn_x = _hx + _hw - _med_btn_w - 16;
                var _med_btn_y = _hy + 28;
                var _can_treat = (instance_exists(obj_GameManager) && obj_GameManager.funds >= 20000);
                var _med_hov = (_mx >= _med_btn_x && _mx <= _med_btn_x + _med_btn_w && _my >= _med_btn_y && _my <= _med_btn_y + _med_btn_h);

                if (_med_hov && _click && _can_treat) {
                    if (instance_exists(obj_GameManager)) {
                        obj_GameManager.expedite_pilot_medical(p);
                        scr_audio_play_ui("confirm");
                    }
                    break;
                }

                scr_draw_snes_button(_med_btn_x, _med_btn_y, _med_btn_w, _med_btn_h, _can_treat ? ">> EXPEDITE TREATMENT (-20,000 Cr) >>" : "INSUFFICIENT FUNDS (20k Cr)", _med_hov && _can_treat, false, _can_treat ? make_color_rgb(80, 240, 150) : make_color_rgb(140, 150, 170));

                _hosp_count++;
            }
        }

        if (_hosp_count == 0) {
            draw_set_color(make_color_rgb(40, 90, 60));
            draw_rectangle(_p_bx + 20, _p_by + 52, _p_bx + _p_bw - 20, _p_by + 140, false);
            draw_set_color(make_color_rgb(80, 255, 140));
            draw_rectangle(_p_bx + 20, _p_by + 52, _p_bx + _p_bw - 20, _p_by + 140, true);

            draw_set_color(c_white);
            draw_text_transformed(_p_bx + 36, _p_by + 72, "* ALL SQUADRON PILOTS MEDICALLY FIT // ZERO ICU OCCUPANCY *", 1.05, 1.05, 0);
            draw_set_color(make_color_rgb(180, 255, 210));
            draw_text_transformed(_p_bx + 36, _p_by + 98, "Emergency ejection escape pods are fully charged. Med-bays stand by for upcoming combat operations.", 0.85, 0.85, 0);
        }

        // =====================================================================
        // BASE BRIG & POW DETENTION WING (Milestone 55)
        // =====================================================================
        var _brig_y = _p_by + 155;
        var _brig_w = _p_bw - 40;
        var _brig_h = 148;
        var _brig_x = _p_bx + 20;
        var _lb_cnt = (instance_exists(obj_NemesisManager) && variable_instance_exists(obj_NemesisManager, "prisoner_list")) ? array_length(obj_NemesisManager.prisoner_list) : 0;

        draw_set_color(make_color_rgb(18, 22, 32));
        draw_rectangle(_brig_x, _brig_y, _brig_x + _brig_w, _brig_y + _brig_h, false);
        draw_set_color(_lb_cnt > 0 ? make_color_rgb(255, 140, 40) : make_color_rgb(70, 95, 125));
        draw_rectangle(_brig_x, _brig_y, _brig_x + _brig_w, _brig_y + _brig_h, true);

        draw_set_color(make_color_rgb(255, 160, 60));
        draw_text_transformed(_brig_x + 16, _brig_y + 12, "== BASE BRIG & POW DETENTION WING // INTERCEPTED EJECTION PODS ==", 0.95, 0.95, 0);

        var _mb_badge = "";
        if (_lb_cnt > 0 && instance_exists(obj_NemesisManager) && array_length(obj_NemesisManager.prisoner_list) > 0) {
            var _mb_pr = obj_NemesisManager.prisoner_list[0];
            var _mb_cid = is_struct(_mb_pr) ? (variable_struct_get(_mb_pr, "character_id") ?? (variable_struct_get(_mb_pr, "id") ?? "")) : "";
            var _mb_prof = (_mb_cid != "") ? scr_ace_get_profile(_mb_cid) : undefined;
            var _mb_sk = (_mb_cid != "") ? scr_ace_get_active_skill(_mb_cid) : undefined;
            var _mb_au = (_mb_cid != "") ? scr_ace_get_passive_aura(_mb_cid) : undefined;
            if (is_struct(_mb_sk) || is_struct(_mb_au) || (is_struct(_mb_prof) && variable_struct_exists(_mb_prof, "ace_livery"))) {
                var _mb_liv_n = (is_struct(_mb_prof) && variable_struct_exists(_mb_prof, "ace_livery") && is_struct(_mb_prof.ace_livery)) ? string(variable_struct_get(_mb_prof.ace_livery, "livery_name") ?? "ACE") : "ACE";
                _mb_badge = "[ACE: " + _mb_liv_n + (is_struct(_mb_sk) ? (" | SKILL: " + string(_mb_sk.name)) : "") + (is_struct(_mb_au) ? (" | AURA: " + string(_mb_au.name)) : "") + "]";
            }
        }
        var _mb_bw = (_mb_badge != "") ? (string_width(_mb_badge) * 0.72) : 0;
        var _brig_status_txt = (_lb_cnt > 0)
            ? ("Cell 03: " + string(_lb_cnt) + " Captured Faction Pilot(s) // Intercepted battlefield flight pod. Awaiting commander triage.")
            : "BRIG EMPTY // NO CAPTURED PILOTS IN CUSTODY";
        var _mb_st_sc = min(0.78, (_brig_w - _mb_bw - 44) / max(1, string_width(_brig_status_txt)));
        draw_set_color(_lb_cnt > 0 ? make_color_rgb(180, 210, 240) : make_color_rgb(145, 165, 190));
        draw_text_transformed(_brig_x + 16, _brig_y + 36, _brig_status_txt, _mb_st_sc, _mb_st_sc, 0);
        if (_mb_badge != "") {
            var _mb_bsc = min(0.72, 460 / max(1, string_width(_mb_badge)));
            var _mb_rbw = string_width(_mb_badge) * _mb_bsc;
            draw_set_color(make_color_rgb(110, 240, 225));
            draw_text_transformed(_brig_x + _brig_w - 16 - _mb_rbw, _brig_y + 36, _mb_badge, _mb_bsc, _mb_bsc, 0);
        }

        // Interrogate & Conversion Cutscene Button (Enabled only when POWs are in custody!)
        var _int_btn_w = 420;
        var _int_btn_h = 34;
        var _int_btn_x = _brig_x + 16;
        var _int_btn_y = _brig_y + 62;
        var _int_hov = (_lb_cnt > 0 && _mx >= _int_btn_x && _mx <= _int_btn_x + _int_btn_w && _my >= _int_btn_y && _my <= _int_btn_y + _int_btn_h);

        if (_int_hov && _click && _lb_cnt > 0) {
            scr_vn_start_episode("ep_brig_interrogation_ace");
            scr_audio_play_ui("confirm");
        }

        scr_draw_snes_button(_int_btn_x, _int_btn_y, _int_btn_w, _int_btn_h, (_lb_cnt > 0) ? ">> [INTERROGATE // CONVERSION CUTSCENE] <<" : "[INTERROGATE UNAVAILABLE -- 0 POW]", _int_hov, false, (_lb_cnt > 0) ? make_color_rgb(255, 170, 50) : make_color_rgb(80, 90, 105));

        // Direct Shortcut to Live Dragon Force Prisoner Brig (eliminates split-brain hunting!)
        var _lb_x = _int_btn_x + _int_btn_w + 16;
        var _lb_w = 340;
        var _lb_hov = (_mx >= _lb_x && _mx <= _lb_x + _lb_w && _my >= _int_btn_y && _my <= _int_btn_y + _int_btn_h);
        if (_lb_hov && _click) {
            active_tab = 4;
            flagship_subtab = 2;
            espionage_brig_view_mode = true;
            scr_audio_play_ui("tab");
        }
        scr_draw_snes_button(_lb_x, _int_btn_y, _lb_w, _int_btn_h, ">> OPEN LIVE PRISONER BRIG (" + string(_lb_cnt) + " POW) >>", _lb_hov, false, make_color_rgb(80, 235, 145));

        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text_transformed(_brig_x + 16, _brig_y + 108, "Tri-Pillar Outcomes: Mercenary Commission (+Ace Pilot) | Coerce Telemetry (+Tungsten) | Ransom (+45k Cr)", 0.72, 0.72, 0);

        // =====================================================================
        // PASS L: PSYCHOLOGICAL TRAUMA & ZAIBATSU CYBER-REHAB WARD
        // =====================================================================
        var _tr_cases = 0;
        for (var _tci = 0; _tci < array_length(_all_pilots); _tci++) {
            var _tcp = _all_pilots[_tci];
            if (!is_struct(_tcp)) continue;
            var _tc_m = variable_struct_get(_tcp, "combat_trauma_mode") ?? "";
            var _tc_r = variable_struct_get(_tcp, "trauma_rehab_turns") ?? 0;
            var _tc_s = variable_struct_get(_tcp, "has_cyber_splice") ?? false;
            if (_tc_m != "" || _tc_r > 0 || _tc_s) _tr_cases++;
        }
        var _trw_y = _brig_y + _brig_h + 12;
        var _trw_max_h = (_p_by + _p_bh - 12) - _trw_y;
        var _trw_h = (_tr_cases == 0) ? min(_trw_max_h, 96) : min(_trw_max_h, 40 + min(3, _tr_cases) * 58);
        var _trw_x = _p_bx + 20;
        var _trw_w = _p_bw - 40;
        draw_set_color(make_color_rgb(16, 18, 30));
        draw_rectangle(_trw_x, _trw_y, _trw_x + _trw_w, _trw_y + _trw_h, false);
        draw_set_color(make_color_rgb(190, 120, 255));
        draw_rectangle(_trw_x, _trw_y, _trw_x + _trw_w, _trw_y + _trw_h, true);
        draw_set_color(make_color_rgb(205, 145, 255));
        draw_text_transformed(_trw_x + 16, _trw_y + 8, "== PSYCHOLOGICAL TRAUMA & ZAIBATSU CYBER-REHAB WARD ==", 0.90, 0.90, 0);

        var _tr_shown = 0;
        var _psuite_t = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.flagship, "upgrades")) ? (obj_GameManager.flagship.upgrades.pilot_suite_tier ?? 1) : 1;
        var _z_std_m = instance_exists(obj_FactionManager) ? obj_FactionManager.get_standing("faction_d") : 0;
        var _can_splice_req = (_psuite_t >= 3 || _z_std_m >= 20);

        for (var _ti = 0; _ti < array_length(_all_pilots) && _tr_shown < ((_trw_h >= 214) ? 3 : 2); _ti++) {
            var _tp = _all_pilots[_ti];
            if (!is_struct(_tp)) continue;
            var _t_mode = variable_struct_get(_tp, "combat_trauma_mode") ?? "";
            var _t_rehab = variable_struct_get(_tp, "trauma_rehab_turns") ?? 0;
            var _t_splice = variable_struct_get(_tp, "has_cyber_splice") ?? false;
            if (_t_mode == "" && _t_rehab <= 0 && !_t_splice) continue;

            var _row_y = _trw_y + 32 + _tr_shown * 58;
            draw_set_color(make_color_rgb(22, 24, 38));
            draw_rectangle(_trw_x + 14, _row_y, _trw_x + _trw_w - 14, _row_y + 54, false);
            draw_set_color((_t_mode != "") ? make_color_rgb(255, 130, 80) : make_color_rgb(170, 130, 255));
            draw_rectangle(_trw_x + 14, _row_y, _trw_x + _trw_w - 14, _row_y + 54, true);

            var _t_badge = (_t_mode != "") ? format_display_label(_t_mode) : (_t_splice ? format_display_label("CYBER_REFLEX_SPLICE") : "Cleared");
            var _t_desc = "Nominal cockpit profile.";
            if (_t_mode == "SHELL_SHOCK") _t_desc = "Shell Shock (-10 Gunnery, -10 Resolve until treated)";
            else if (_t_mode == "HYPER_VIGILANCE") _t_desc = "Hyper-Vigilance (+10 Reflex, +15 Fatigue/sortie until treated)";
            else if (_t_mode == "PHANTOM_PAIN") _t_desc = "Phantom Pain (-1 AP Turn 1 until treated)";
            else if (_t_splice) _t_desc = "Cyber Reflex Splice (+8 Gunnery, -15 Max Will, -10% KIA survival)";
            if (_t_rehab > 0) _t_desc += " [IN COUNSELING: " + string(_t_rehab) + "T LEFT]";

            draw_set_color(c_white);
            draw_text_transformed(_trw_x + 26, _row_y + 6, string(_tp.name) + " [" + _t_badge + "]", 0.84, 0.84, 0);
            draw_set_color(make_color_rgb(215, 200, 245));
            draw_text_transformed(_trw_x + 26, _row_y + 27, _t_desc, 0.72, 0.72, 0);

            if (_t_mode != "" && instance_exists(obj_GameManager)) {
                var _cn_x = _trw_x + _trw_w - 404;
                var _cn_can = (obj_GameManager.funds >= 8000 && _t_rehab <= 0);
                var _cn_hov = (_mx >= _cn_x && _mx <= _cn_x + 186 && _my >= _row_y + 10 && _my <= _row_y + 44);
                if (_cn_hov && _click && _cn_can) {
                    obj_GameManager.treat_pilot_trauma(_ti, "COUNSEL");
                    scr_audio_play_ui("confirm");
                }
                scr_draw_snes_button(_cn_x, _row_y + 10, 186, 34, (_t_rehab > 0) ? ("REHAB (" + string(_t_rehab) + "T)") : "[COUNSEL 8k Cr (2T)]", _cn_hov && _cn_can, false, _cn_can ? make_color_rgb(90, 225, 255) : make_color_rgb(110, 120, 135));

                var _sp_x = _trw_x + _trw_w - 208;
                var _sp_can = (obj_GameManager.funds >= 28000 && _can_splice_req);
                var _sp_hov = (_mx >= _sp_x && _mx <= _sp_x + 186 && _my >= _row_y + 10 && _my <= _row_y + 44);
                if (_sp_hov && _click) {
                    if (_sp_can) {
                        obj_GameManager.treat_pilot_trauma(_ti, "CYBER_SPLICE");
                        scr_audio_play_ui("confirm");
                    } else {
                        show_toast(_can_splice_req ? "NEED 28,000 Cr FOR CYBER-SPLICE!" : "REQUIRES PILOT SUITE TIER 3+ OR ZAIBATSU >= 20!", c_red);
                        scr_audio_play_ui("cancel");
                    }
                }
                scr_draw_snes_button(_sp_x, _row_y + 10, 186, 34, _can_splice_req ? "[CYBER SPLICE 28k Cr]" : "[SPLICE: REQ T3/ZAIB]", _sp_hov, false, _sp_can ? make_color_rgb(205, 130, 255) : make_color_rgb(140, 85, 110));
            }
            _tr_shown++;
        }

        if (_tr_shown == 0) {
            draw_set_color(make_color_rgb(140, 225, 175));
            draw_text_transformed(_trw_x + 20, _trw_y + 42, "ZERO COMBAT TRAUMA CASES -- ALL PILOTS PSYCHOLOGICALLY CLEARED FOR DEPLOYMENT.", 0.80, 0.80, 0);
            draw_set_color(make_color_rgb(160, 185, 215));
            draw_text_transformed(_trw_x + 20, _trw_y + 66, "ICU ejections (>=15% overkill) or wingman KIA can trigger Shell Shock, Hyper-Vigilance, or Phantom Pain.", 0.72, 0.72, 0);
        }
    }

    // -------------------------------------------------------------------------
    // SUBTAB 3: GALACTIC ACE LEADERBOARD & MEMORIAL WALL (Living Galaxy)
    // -------------------------------------------------------------------------
    else if (pilot_deck_subtab == 3) {
        var _gl_w = floor((_p_bw - 18) * 0.56);
        var _gr_w = _p_bw - _gl_w - 18;
        var _gr_x = _p_bx + _gl_w + 18;

        scr_draw_snes_panel(_p_bx, _p_by, _gl_w, _p_bh, "GALACTIC ACE LEADERBOARD (ALL FACTIONS)", make_color_rgb(255, 215, 70), false, 0.04);
        scr_draw_snes_panel(_gr_x, _p_by, _gr_w, _p_bh, "MEMORIAL WALL & FALLEN PILOTS (KIA)", make_color_rgb(255, 95, 85), false, 0.04);

        // Gather & sort top surviving pilots ONCE per turn (Module 4A Perf Cache)
        var _cur_t_key = instance_exists(obj_GameManager) ? (obj_GameManager.current_turn * 1000 + obj_GameManager.total_sorties_won) : 0;
        if (ace_board_cache_turn != _cur_t_key) {
            ace_board_cache_turn = _cur_t_key;
            var _new_b = [];
            var _seen_ids = [];
            if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                var _rp_b = obj_GameManager.facilities.roster_pilots;
                for (var rbi = 0; rbi < array_length(_rp_b); rbi++) {
                    var _rpl = _rp_b[rbi];
                    if (!is_struct(_rpl)) continue;
                    scr_pilot_ensure_stats(_rpl);
                    if (_rpl.is_alive) {
                        var _rid = variable_struct_get(_rpl, "character_id") ?? (variable_struct_get(_rpl, "id") ?? _rpl.name);
                        array_push(_seen_ids, _rid);
                        array_push(_new_b, {
                            name: _rpl.name, callsign: variable_struct_get(_rpl, "callsign") ?? "PMC",
                            faction: "PMC", rank: _rpl.rank, rank_idx: _rpl.rank_idx, is_ace: _rpl.is_ace,
                            kills: _rpl.kills, xp: _rpl.xp, gunnery: _rpl.gunnery, reflex: _rpl.reflex, resolve: _rpl.resolve,
                            ace_perk: _rpl.ace_perk, score: _rpl.rank_idx * 2000 + _rpl.kills * 150 + _rpl.xp
                        });
                    }
                }
            }
            var _new_f = [];
            if (instance_exists(obj_NemesisManager) && variable_instance_exists(obj_NemesisManager, "character_id_list")) {
                var _nm_b = obj_NemesisManager;
                for (var ci = 0; ci < array_length(_nm_b.character_id_list); ci++) {
                    var _cid = _nm_b.character_id_list[ci];
                    if (array_get_index(_seen_ids, _cid) != -1) continue;
                    var _ch = _nm_b.get_character(_cid);
                    if (!is_struct(_ch)) continue;
                    scr_pilot_ensure_stats(_ch);
                    var _cf_raw = variable_struct_get(_ch, "current_faction_id") ?? (variable_struct_get(_ch, "faction_id") ?? "independent");
                    var _cf_lbl = (_cf_raw == "faction_terran") ? "TERRAN" : ((_cf_raw == "faction_colony") ? "COLONY" : ((_cf_raw == "faction_syndicate") ? "SYNDICATE" : ((_cf_raw == "faction_zaibatsu") ? "ZAIBATSU" : "INDEP")));
                    if (_ch.is_alive) {
                        if (_ch.rank_idx >= 2 || _ch.kills >= 2) {
                            array_push(_new_b, {
                                name: _ch.name, callsign: variable_struct_get(_ch, "callsign") ?? "ACE",
                                faction: _cf_lbl, rank: _ch.rank, rank_idx: _ch.rank_idx, is_ace: _ch.is_ace,
                                kills: _ch.kills, xp: _ch.xp, gunnery: _ch.gunnery, reflex: _ch.reflex, resolve: _ch.resolve,
                                ace_perk: _ch.ace_perk, score: _ch.rank_idx * 2000 + _ch.kills * 150 + _ch.xp
                            });
                        }
                    } else {
                        array_push(_new_f, { name: _ch.name, callsign: variable_struct_get(_ch, "callsign") ?? "OPFOR", faction: _cf_lbl, rank: _ch.rank, kills: _ch.kills });
                    }
                }
            }
            var _top_n_c = min(10, array_length(_new_b));
            for (var sa = 0; sa < _top_n_c; sa++) {
                var _best_j = sa;
                for (var sb = sa + 1; sb < array_length(_new_b); sb++) {
                    if (_new_b[sb].score > _new_b[_best_j].score) _best_j = sb;
                }
                if (_best_j != sa) {
                    var _tmp_b = _new_b[sa];
                    _new_b[sa] = _new_b[_best_j];
                    _new_b[_best_j] = _tmp_b;
                }
            }
            ace_board_cache = _new_b;
            ace_fallen_cache = _new_f;
        }
        var _board = ace_board_cache;
        var _fallen_ai = ace_fallen_cache;
        var _top_n = min(10, array_length(_board));

        // Draw Left Column: Top 10 Galactic Aces
        for (var bi = 0; bi < _top_n; bi++) {
            var _be = _board[bi];
            var _by = _p_by + 38 + bi * 46;
            draw_set_color((_be.faction == "PMC") ? make_color_rgb(16, 36, 52) : make_color_rgb(14, 20, 30));
            draw_rectangle(_p_bx + 14, _by, _p_bx + _gl_w - 14, _by + 40, false);
            draw_set_color(_be.is_ace ? make_color_rgb(255, 215, 70) : ((_be.faction == "PMC") ? make_color_rgb(80, 220, 150) : make_color_rgb(45, 75, 110)));
            draw_rectangle(_p_bx + 14, _by, _p_bx + _gl_w - 14, _by + 40, true);

            draw_set_color(_be.is_ace ? make_color_rgb(255, 225, 90) : c_white);
            var _l1 = "#" + string(bi + 1) + " [" + _be.faction + "] " + _be.name + " [" + string_upper(_be.rank) + "] - " + string(_be.kills) + " KILLS";
            var _l1_sc = min(0.84, (_gl_w - 42) / max(1, string_width(_l1)));
            draw_text_transformed(_p_bx + 22, _by + 4, _l1, _l1_sc, _l1_sc, 0);

            draw_set_color(make_color_rgb(150, 210, 240));
            var _l2 = "GUN:" + string(_be.gunnery) + "  REF:" + string(_be.reflex) + "  RES:" + string(_be.resolve) + "  XP:" + string(_be.xp) + (_be.ace_perk != "" ? ("  |  " + _be.ace_perk) : "");
            var _l2_sc = min(0.74, (_gl_w - 42) / max(1, string_width(_l2)));
            draw_text_transformed(_p_bx + 22, _by + 22, _l2, _l2_sc, _l2_sc, 0);
        }

        // Draw Right Column: PMC Memorial Wall + Fallen AI Faction Pilots
        var _mem_list = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "pmc_memorial_wall")) ? obj_GameManager.facilities.pmc_memorial_wall : [];
        draw_set_color(make_color_rgb(255, 170, 90));
        draw_text_transformed(_gr_x + 16, _p_by + 38, "PMC FALLEN HEROES (" + string(array_length(_mem_list)) + " KIA):", 0.84, 0.84, 0);

        if (array_length(_mem_list) == 0) {
            draw_set_color(make_color_rgb(130, 180, 150));
            draw_text_transformed(_gr_x + 16, _p_by + 60, "Zero PMC pilots lost in action. Keep your squad rested & repaired!", 0.78, 0.78, 0);
        } else {
            for (var mi = 0; mi < min(5, array_length(_mem_list)); mi++) {
                var _me = _mem_list[mi];
                var _my2 = _p_by + 60 + mi * 42;
                draw_set_color(make_color_rgb(28, 16, 20));
                draw_rectangle(_gr_x + 14, _my2, _gr_x + _gr_w - 14, _my2 + 38, false);
                draw_set_color(make_color_rgb(180, 65, 65));
                draw_rectangle(_gr_x + 14, _my2, _gr_x + _gr_w - 14, _my2 + 38, true);
                draw_set_color(make_color_rgb(255, 180, 170));
                var _m_txt = "- " + _me.name + " [" + string_upper(_me.rank) + "] " + string(_me.kills) + "K -- Turn " + string(_me.turn_lost) + " (" + _me.cause + ")";
                var _m_sc = min(0.74, (_gr_w - 40) / max(1, string_width(_m_txt)));
                draw_text_transformed(_gr_x + 22, _my2 + 4, _m_txt, _m_sc, _m_sc, 0);
                var _m_lw = variable_struct_get(_me, "last_words") ?? "";
                if (_m_lw != "") {
                    draw_set_color(make_color_rgb(205, 165, 165));
                    var _mlw_sc = min(0.64, (_gr_w - 40) / max(1, string_width("\"" + _m_lw + "\"")));
                    draw_text_transformed(_gr_x + 22, _my2 + 20, "\"" + _m_lw + "\"", _mlw_sc, _mlw_sc, 0);
                }
            }
        }

        var _fk_y = _p_by + 275;
        draw_set_color(make_color_rgb(255, 120, 110));
        draw_text_transformed(_gr_x + 16, _fk_y, "GALACTIC WAR CASUALTIES -- ALL FACTIONS (" + string(array_length(_fallen_ai)) + " KIA):", 0.82, 0.82, 0);
        if (array_length(_fallen_ai) == 0) {
            draw_set_color(make_color_rgb(140, 175, 210));
            draw_text_transformed(_gr_x + 16, _fk_y + 24, "No named enemy faction pilots confirmed KIA yet.\nAdvance turns or defeat Aces in combat to track galactic losses.", 0.76, 0.76, 0);
        } else {
            for (var fi = 0; fi < min(6, array_length(_fallen_ai)); fi++) {
                var _fe = _fallen_ai[fi];
                var _fy2 = _fk_y + 24 + fi * 32;
                draw_set_color(make_color_rgb(22, 18, 26));
                draw_rectangle(_gr_x + 14, _fy2, _gr_x + _gr_w - 14, _fy2 + 26, false);
                draw_set_color(make_color_rgb(120, 60, 70));
                draw_rectangle(_gr_x + 14, _fy2, _gr_x + _gr_w - 14, _fy2 + 26, true);
                draw_set_color(make_color_rgb(210, 170, 175));
                var _f_txt = "- [" + _fe.faction + "] " + _fe.name + " [" + string_upper(_fe.rank) + "] -- " + string(_fe.kills) + " Kills";
                var _f_sc = min(0.76, (_gr_w - 40) / max(1, string_width(_f_txt)));
                draw_text_transformed(_gr_x + 22, _fy2 + 6, _f_txt, _f_sc, _f_sc, 0);
            }
        }
    }
}

// 5. TOAST NOTIFICATION OVERLAY
// =========================================================================
if (toast_timer > 0) {
    var _t_alpha = clamp(toast_timer / 30.0, 0, 1);
    var _tw = 620;
    var _th = 34;
    var _tx = (_gw - _tw) / 2;
    var _ty = _gh - 82; // Positioned cleanly above bottom tutorial/intel strip (y: 732..760)

    draw_set_alpha(_t_alpha * 0.94);
    draw_set_color(make_color_rgb(10, 16, 24));
    draw_rectangle(_tx, _ty, _tx + _tw, _ty + _th, false);
    draw_set_color(toast_color);
    draw_rectangle(_tx, _ty, _tx + _tw, _ty + _th, true);
    var _tm_sc = min(0.92, (_tw - 32) / max(1, string_width(toast_message)));
    draw_text_transformed(_tx + 16, _ty + 9, toast_message, _tm_sc, _tm_sc, 0);
    draw_set_alpha(1.0);
}

// =========================================================================

}

// 6. DYNAMIC NARRATIVE EVENT POPUP MODAL (docs/08_narrative_events.md)
// =========================================================================
if (instance_exists(obj_GameManager) && !is_undefined(obj_GameManager.active_event_popup)) {
    var _ev = obj_GameManager.active_event_popup;
    var _ew = 740;
    var _eh = 460;
    var _ex = (_gw - _ew) / 2;
    var _ey = (_gh - _eh) / 2;

    draw_set_alpha(0.88);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    draw_set_color(make_color_rgb(12, 18, 26));
    draw_rectangle(_ex, _ey, _ex + _ew, _ey + _eh, false);
    draw_set_color(make_color_rgb(255, 180, 40));
    draw_rectangle(_ex, _ey, _ex + _ew, _ey + _eh, true);

    draw_set_color(make_color_rgb(255, 200, 60));
    draw_text(_ex + 24, _ey + 20, _ev.title);
    draw_set_color(make_color_rgb(140, 180, 220));
    draw_text(_ex + 24, _ey + 44, "Sender: " + _ev.sender + " // Category: " + _ev.category);

    // Event Description Body Text
    draw_set_color(c_white);
    draw_text_ext(_ex + 24, _ey + 80, _ev.body, 22, _ew - 48);

    // Clickable Choice Options
    var _cy_start = _ey + 210;
    for (var ch = 0; ch < array_length(_ev.choices); ch++) {
        var _choice = _ev.choices[ch];
        var _c_btn_y = _cy_start + ch * 70;
        var _chov = (_mx >= _ex + 24 && _mx <= _ex + _ew - 24 && _my >= _c_btn_y && _my <= _c_btn_y + 56);

        if (_chov && _click) {
            // Apply Mechanical Consequences
            if (variable_struct_exists(_choice, "credits_delta")) obj_GameManager.funds += _choice.credits_delta;
            if (variable_struct_exists(_choice, "standing_terran") && instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_a", _choice.standing_terran);
            if (variable_struct_exists(_choice, "standing_colony") && instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_b", _choice.standing_colony);
            if (variable_struct_exists(_choice, "pilot")) array_push(obj_GameManager.facilities.roster_pilots, _choice.pilot);
            if (variable_struct_exists(_choice, "market_share_delta")) {
                obj_GameManager.pmc_market_share_pct = min(100, obj_GameManager.pmc_market_share_pct + _choice.market_share_delta);
            }

            var _succ_lbl = variable_struct_exists(_choice, "label") ? _choice.label : "Directive Executed";
            show_toast("COMMAND DIRECTIVE LOGGED: " + _succ_lbl, c_lime);
            obj_GameManager.active_event_popup = undefined;
            break;
        }

        var _clbl = variable_struct_exists(_choice, "label") ? _choice.label : (variable_struct_exists(_choice, "text") ? _choice.text : "SELECT OPTION");
        var _cdesc = variable_struct_exists(_choice, "consequence_desc") ? _choice.consequence_desc : (variable_struct_exists(_choice, "desc") ? _choice.desc : (variable_struct_exists(_choice, "description") ? _choice.description : ""));

        draw_set_color(_chov ? make_color_rgb(30, 60, 90) : make_color_rgb(16, 26, 38));
        draw_rectangle(_ex + 24, _c_btn_y, _ex + _ew - 24, _c_btn_y + 56, false);
        draw_set_color(make_color_rgb(80, 160, 240));
        draw_rectangle(_ex + 24, _c_btn_y, _ex + _ew - 24, _c_btn_y + 56, true);

        draw_set_color(make_color_rgb(240, 210, 100));
        draw_text(_ex + 36, _c_btn_y + 8, _clbl);
        draw_set_color(make_color_rgb(180, 205, 230));
        draw_text_ext(_ex + 36, _c_btn_y + 26, _cdesc, 14, _ew - 72);
    }
}

// =========================================================================
// 7. NODE PIRATE RAID EMERGENCY MODAL (docs/06_resource_operations.md)
// =========================================================================
if (instance_exists(obj_GameManager) && !is_undefined(obj_GameManager.pending_raid) && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _rd = obj_GameManager.pending_raid;
    var _rw = 740;
    var _rh = 340;
    var _rx = (_gw - _rw) / 2;
    var _ry = (_gh - _rh) / 2;

    draw_set_alpha(0.88);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    draw_set_color(make_color_rgb(24, 12, 16));
    draw_rectangle(_rx, _ry, _rx + _rw, _ry + _rh, false);
    draw_set_color(c_red);
    draw_rectangle(_rx, _ry, _rx + _rw, _ry + _rh, true);

    var _is_shadow_raid = (variable_struct_exists(_rd, "raid_type") && _rd.raid_type == "CORPORATE_SHADOW_RAID");
    var _sp_name = variable_struct_exists(_rd, "sponsor_name") ? _rd.sponsor_name : "Pirate Outlaws";

    draw_set_color(make_color_rgb(255, 80, 80));
    draw_text(_rx + 24, _ry + 20, _is_shadow_raid ? ("== CRITICAL ALERT: " + string_upper(_sp_name) + " BLACK-OPS RAID! ==") : "== CRITICAL ALERT: RESOURCE CLAIM UNDER ATTACK! ==");
    draw_set_color(c_white);
    draw_text(_rx + 24, _ry + 54, "Target Sector: " + _rd.node_name + (_is_shadow_raid ? (" // Sponsoring Megacorp: " + _sp_name) : ""));
    draw_text(_rx + 24, _ry + 78, "Deployed Escort: " + _rd.assigned_mech + " (Pilot: " + _rd.assigned_pilot + ")");
    draw_text(_rx + 24, _ry + 110, _is_shadow_raid ? "Covert black-ops strike craft attempting to sabotage node and plunder mineral payloads!" : "Hostile pirate skirmishers attempting to loot stored mineral payloads!");

    // Option 1: Sortie Manual Defense (rm_combat)
    var _s1_y = _ry + 160;
    var _s1_hov = (_mx >= _rx + 24 && _mx <= _rx + _rw - 24 && _my >= _s1_y && _my <= _s1_y + 50);
    if (_s1_hov && _raw_click && room_exists(rm_combat)) {
        obj_GameManager.pending_raid = undefined;
        room_goto(rm_combat);
    }
    draw_set_color(_s1_hov ? make_color_rgb(100, 30, 20) : make_color_rgb(50, 16, 12));
    draw_rectangle(_rx + 24, _s1_y, _rx + _rw - 24, _s1_y + 50, false);
    draw_set_color(make_color_rgb(255, 100, 60));
    draw_rectangle(_rx + 24, _s1_y, _rx + _rw - 24, _s1_y + 50, true);
    draw_set_color(c_white);
    draw_text(_rx + 40, _s1_y + 16, ">> 1. SORTIE COMMANDER DEFENSE // TACTICAL GRID (rm_combat) <<");

    // Option 2: Auto-Resolve Defense Gamble
    var _s2_y = _s1_y + 65;
    var _s2_hov = (_mx >= _rx + 24 && _mx <= _rx + _rw - 24 && _my >= _s2_y && _my <= _s2_y + 50);
    if (_s2_hov && _raw_click) {
        // Roll defense roll
        var _def_roll = random(100);
        if (_def_roll > 35) {
            if (_is_shadow_raid) {
                if (instance_exists(obj_NemesisManager) && variable_struct_exists(_rd, "nemesis_pilot_id") && _rd.nemesis_pilot_id != "") {
                    obj_NemesisManager.add_prisoner(_rd.nemesis_pilot_id, "Black-Ops Commander", variable_struct_get(_rd, "sponsor_corp") ?? "corp_vhi");
                    for (var nem_i = array_length(obj_NemesisManager.active_nemeses) - 1; nem_i >= 0; nem_i--) {
                        if (obj_NemesisManager.active_nemeses[nem_i].pilot_id == _rd.nemesis_pilot_id) {
                            array_delete(obj_NemesisManager.active_nemeses, nem_i, 1);
                        }
                    }
                }
                scr_research_award_salvage_intel(choose("WEAPONS", "REACTORS", "SHIELDS", "UPGRADES"), 0.50);
                obj_GameManager.funds += 50000;
                show_toast("BLACK-OPS RAID REPULSED! +1 Eureka Intel & +50,000 Cr Counter-Bounty!", c_lime);
            } else {
                show_toast("ESCORT DEFENDED NODE! RAID REPULSED SUCCESSFULLY!", c_lime);
            }
        } else {
            show_toast("RAIDERS OVERRAN PERIMETER! STORED MATERIALS LOOTED!", c_red);
            var _nidx = _rd.node_index;
            obj_GameManager.nodes[_nidx].current_storage = {};
        }
        obj_GameManager.pending_raid = undefined;
    }
    draw_set_color(_s2_hov ? make_color_rgb(40, 50, 70) : make_color_rgb(20, 26, 38));
    draw_rectangle(_rx + 24, _s2_y, _rx + _rw - 24, _s2_y + 50, false);
    draw_set_color(make_color_rgb(100, 160, 220));
    draw_rectangle(_rx + 24, _s2_y, _rx + _rw - 24, _s2_y + 50, true);
    draw_set_color(c_white);
    draw_text(_rx + 40, _s2_y + 16, ">> 2. ORDER AUTO-RESOLVE DEFENSE (COMBAT SIMULATION GAMBLE) <<");
}


// =========================================================================
// 7c. CORPORATE ESPIONAGE & PILOT POACHING DISPATCH MODAL (Goal E)
// =========================================================================
if (instance_exists(obj_GameManager) && !is_undefined(obj_GameManager.pending_poaching_offer)) {
    var _po = obj_GameManager.pending_poaching_offer;
    var _pw = 820;
    var _ph = 390;
    var _px = (_gw - _pw) / 2;
    var _py = (_gh - _ph) / 2;

    draw_set_alpha(0.90);
    draw_set_color(make_color_rgb(6, 10, 16));
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    // Modal Background & Border
    draw_set_color(make_color_rgb(20, 16, 26));
    draw_rectangle(_px, _py, _px + _pw, _py + _ph, false);
    draw_set_color(make_color_rgb(255, 90, 90));
    draw_rectangle(_px, _py, _px + _pw, _py + _ph, true);
    draw_rectangle(_px + 4, _py + 4, _px + _pw - 4, _py + _ph - 4, true);

    // Header
    draw_set_color(make_color_rgb(255, 90, 90));
    draw_text(_px + 24, _py + 18, "== CORPORATE ESPIONAGE INTERCEPT: HEADHUNTER BREACH ==");
    draw_set_color(make_color_rgb(180, 205, 235));
    draw_text(_px + 24, _py + 42, "SIGINT Surveillance Net // Covert Recruitment Approach Detected");

    // Dossier Box
    draw_set_color(make_color_rgb(12, 16, 24));
    draw_rectangle(_px + 24, _py + 68, _px + _pw - 24, _py + 180, false);
    draw_set_color(make_color_rgb(50, 75, 110));
    draw_rectangle(_px + 24, _py + 68, _px + _pw - 24, _py + 180, true);

    draw_set_color(make_color_rgb(255, 215, 80));
    draw_text(_px + 38, _py + 78, "TARGETED PILOT: " + _po.pilot_name + " [" + _po.callsign + "]");
    draw_set_color(make_color_rgb(255, 120, 120));
    draw_text(_px + 38, _py + 100, "RECRUITING ENTITY: " + _po.corp_name + " (Headhunter Signing Bonus: " + string(_po.bonus_offered) + " Cr)");
    draw_set_color(make_color_rgb(180, 210, 240));
    draw_text_ext(_px + 38, _py + 126, "Our board recognizes your combat telemetry, ace. Sever ties with your mercenary outfit and we offer full prototype airframe command plus an immediate transfer bounty.", 18, _pw - 76);

    // Option 1: Counter-Offer Retention Bonus
    var _o1_y = _py + 196;
    var _can_afford = (obj_GameManager.funds >= _po.counter_cost);
    var _o1_hov = (_mx >= _px + 24 && _mx <= _px + _pw - 24 && _my >= _o1_y && _my <= _o1_y + 44 && _can_afford);
    if (_o1_hov && _click) {
        obj_GameManager.resolve_poaching_offer("counter");
        scr_audio_play_ui("confirm");
    }
    draw_set_color(_o1_hov ? make_color_rgb(20, 80, 45) : (_can_afford ? make_color_rgb(14, 50, 30) : make_color_rgb(18, 24, 20)));
    draw_rectangle(_px + 24, _o1_y, _px + _pw - 24, _o1_y + 44, false);
    draw_set_color(_can_afford ? make_color_rgb(80, 240, 140) : make_color_rgb(60, 80, 70));
    draw_rectangle(_px + 24, _o1_y, _px + _pw - 24, _o1_y + 44, true);
    draw_set_color(_can_afford ? c_white : c_gray);
    draw_text(_px + 38, _o1_y + 13, ">> 1. MATCH WITH LOYALTY RETENTION BONUS (-" + string(_po.counter_cost) + " Cr) [Secures Loyalty & Zeroes Fatigue] <<");

    // Option 2: Flagship SIGINT Security Sweep
    var _o2_y = _o1_y + 54;
    var _o2_hov = (_mx >= _px + 24 && _mx <= _px + _pw - 24 && _my >= _o2_y && _my <= _o2_y + 44);
    if (_o2_hov && _click) {
        obj_GameManager.resolve_poaching_offer("sigint_sweep");
        scr_audio_play_ui("confirm");
    }
    draw_set_color(_o2_hov ? make_color_rgb(30, 60, 95) : make_color_rgb(18, 36, 60));
    draw_rectangle(_px + 24, _o2_y, _px + _pw - 24, _o2_y + 44, false);
    draw_set_color(make_color_rgb(100, 220, 255));
    draw_rectangle(_px + 24, _o2_y, _px + _pw - 24, _o2_y + 44, true);
    draw_set_color(c_white);
    draw_text(_px + 38, _o2_y + 13, ">> 2. EXECUTE FLAGSHIP SIGINT SECURITY SWEEP [Arrest Handler / Capture 1,500 Shares] <<");

    // Option 3: Refuse Counter-Offer (Risk Defection)
    var _o3_y = _o2_y + 54;
    var _o3_hov = (_mx >= _px + 24 && _mx <= _px + _pw - 24 && _my >= _o3_y && _my <= _o3_y + 44);
    if (_o3_hov && _click) {
        obj_GameManager.resolve_poaching_offer("refuse");
        scr_audio_play_ui("cancel");
    }
    draw_set_color(_o3_hov ? make_color_rgb(80, 25, 25) : make_color_rgb(45, 16, 16));
    draw_rectangle(_px + 24, _o3_y, _px + _pw - 24, _o3_y + 44, false);
    draw_set_color(make_color_rgb(255, 100, 80));
    draw_rectangle(_px + 24, _o3_y, _px + _pw - 24, _o3_y + 44, true);
    draw_set_color(make_color_rgb(255, 180, 180));
    draw_text(_px + 38, _o3_y + 13, ">> 3. REFUSE MATCH // RISK PILOT DEFECTION (50% Chance Pilot Joins Rival Megacorp) <<");
}

// =========================================================================
// 8. STRATEGIC TURN BRIEFING MODAL (Turn Summary Ledger)
// =========================================================================
if (show_turn_briefing_modal) {
    draw_set_alpha(0.85);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _mw = 800;
    var _mh = 540;
    var _mx0 = (_gw - _mw) / 2;
    var _my0 = (_gh - _mh) / 2;

    draw_set_color(make_color_rgb(12, 18, 26));
    draw_rectangle(_mx0, _my0, _mx0 + _mw, _my0 + _mh, false);
    draw_set_color(make_color_rgb(80, 180, 255));
    draw_rectangle(_mx0, _my0, _mx0 + _mw, _my0 + _mh, true);

    // Header
    draw_set_color(make_color_rgb(100, 220, 255));
    draw_text(_mx0 + 24, _my0 + 20, "== PMC COMMAND DECK // STRATEGIC TURN BRIEFING LEDGER ==");
    
    // Close Button
    var _cl_w = 140;
    var _cl_hov = (_mx >= _mx0 + _mw - _cl_w - 20 && _mx <= _mx0 + _mw - 20 && _my >= _my0 + 16 && _my <= _my0 + 44);
    if ((_cl_hov && _click) || keyboard_check_pressed(vk_escape)) show_turn_briefing_modal = false;
    draw_set_color(_cl_hov ? make_color_rgb(120, 40, 40) : make_color_rgb(60, 20, 20));
    draw_rectangle(_mx0 + _mw - _cl_w - 20, _my0 + 16, _mx0 + _mw - 20, _my0 + 44, false);
    draw_set_color(c_red);
    draw_rectangle(_mx0 + _mw - _cl_w - 20, _my0 + 16, _mx0 + _mw - 20, _my0 + 44, true);
    draw_set_color(c_white);
    draw_text(_mx0 + _mw - _cl_w - 8, _my0 + 22, "[X CLOSE (ESC)]");

    if (instance_exists(obj_GameManager)) {
        _gm = obj_GameManager;
        var _t_num = variable_instance_exists(_gm, "current_turn") ? _gm.current_turn : 1;
        draw_set_color(make_color_rgb(255, 210, 100));
        draw_text(_mx0 + 24, _my0 + 52, "STRATEGIC TURN " + string(_t_num) + " // FINANCIAL CYCLE Y" + string(_gm.current_cycle_year) + " D" + string(_gm.current_cycle_day));
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text(_mx0 + 24, _my0 + 74, "TREASURY RESERVES: " + string(_gm.funds) + " CREDITS");

        // Event Ledger Scroll
        draw_set_color(make_color_rgb(8, 12, 18));
        draw_rectangle(_mx0 + 24, _my0 + 104, _mx0 + _mw - 24, _my0 + _mh - 70, false);
        draw_set_color(make_color_rgb(30, 50, 75));
        draw_rectangle(_mx0 + 24, _my0 + 104, _mx0 + _mw - 24, _my0 + _mh - 70, true);

        draw_set_color(make_color_rgb(80, 180, 240));
        draw_text(_mx0 + 36, _my0 + 114, "--- STRATEGIC ACTIVITY LOG (END-OF-TURN TRANSACTIONS) ---");

        var _ev_y = _my0 + 140;
        var _events = variable_instance_exists(_gm, "last_turn_events") ? _gm.last_turn_events : [];
        if (array_length(_events) == 0) {
            draw_set_color(c_gray);
            draw_text(_mx0 + 36, _ev_y, "No events recorded on turn start. Press [SPACE] to advance turns.");
        } else {
            for (var ei = 0; ei < min(11, array_length(_events)); ei++) {
                draw_set_color(make_color_rgb(210, 230, 255));
                draw_text(_mx0 + 36, _ev_y + ei * 24, string_copy(">> " + _events[ei], 1, 88));
            }
        }

        // Advance turn shortcut prompt
        draw_set_color(make_color_rgb(100, 220, 140));
        draw_text(_mx0 + 24, _my0 + _mh - 46, "Press [SPACE] or click top HUD button to simulate next strategic turn.");
    }
}

// =========================================================================
// 9. IN-ENGINE TUTORIAL & FIELD MANUAL MODAL
// =========================================================================
if (active_tutorial_modal != "") {
    var _tw = 980;
    var _th = 600;
    var _tx0 = (_gw - _tw) / 2;
    var _ty0 = (_gh - _th) / 2;

    scr_draw_snes_window_modal(_tx0, _ty0, _tw, _th, "PMC OPERATIONAL MANUAL // TACTICAL ARCHIVE", "SYSTEM TUTORIALS & DOCTRINE SCHEMATICS");

    // Modal Close Button (Top right header)
    var _cl_w = 140;
    var _cl_hov = (_mx >= _tx0 + _tw - _cl_w - 18 && _mx <= _tx0 + _tw - 18 && _my >= _ty0 + 8 && _my <= _ty0 + 34);
    if ((_cl_hov && _click) || keyboard_check_pressed(vk_escape)) active_tutorial_modal = "";
    scr_draw_snes_button(_tx0 + _tw - _cl_w - 18, _ty0 + 8, _cl_w, 26, "[X CLOSE (ESC)]", _cl_hov, false, c_red);

    // Modal Navigation Sub-Tabs (Cleanly positioned on subtab ribbon)
    var _mod_tabs = [
        { id: "PMC_MANUAL", label: "[1. PMC MANUAL]" },
        { id: "CRUCIBLE", label: "[2. CRUCIBLE R&D]" },
        { id: "REACTOR", label: "[3. REACTOR TUNING]" },
        { id: "HYDRAULIC", label: "[4. HYDRAULIC BENCH]" },
        { id: "THRUSTER", label: "[5. PLASMA THRUST]" }
    ];
    var _mtw = floor((_tw - 60) / 5);
    for (var mti = 0; mti < 5; mti++) {
        var _mt_dat = _mod_tabs[mti];
        var _mt_x = _tx0 + 20 + mti * (_mtw + 5);
        var _mt_y = _ty0 + 58;
        var _is_mact = (active_tutorial_modal == _mt_dat.id);
        var _mthov = (_mx >= _mt_x && _mx <= _mt_x + _mtw && _my >= _mt_y && _my <= _mt_y + 26);
        if (_mthov && _click) active_tutorial_modal = _mt_dat.id;

        scr_draw_snes_button(_mt_x, _mt_y, _mtw, 26, _mt_dat.label, _mthov, _is_mact, make_color_rgb(255, 190, 60));
    }

    // Modal Content Body (Cleanly beneath subtabs)
    var _body_x = _tx0 + 20;
    var _body_y = _ty0 + 92;
    var _body_w = _tw - 40;
    var _body_h = _th - 108;

    draw_set_color(make_color_rgb(6, 10, 16));
    draw_rectangle(_body_x, _body_y, _body_x + _body_w, _body_y + _body_h, false);
    draw_set_color(make_color_rgb(30, 50, 75));
    draw_rectangle(_body_x, _body_y, _body_x + _body_w, _body_y + _body_h, true);

    // TUTORIAL CONTENT ROUTING
    if (active_tutorial_modal == "PMC_MANUAL") {
        draw_set_color(make_color_rgb(255, 200, 80));
        draw_text(_body_x + 20, _body_y + 16, "== PMC EXECUTIVE FIELD MANUAL // TURN-BASED STRATEGIC OPERATIONS ==");

        draw_set_color(c_white);
        var _lh = 20;
        var _ty = _body_y + 46;

        draw_text(_body_x + 20, _ty, "1. STRATEGIC PACING & TURN ADVANCEMENT:");
        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh, "- MechMaker is strictly TURN-BASED. Time does not tick down automatically.");
        draw_text(_body_x + 40, _ty + _lh * 2, "- Press [SPACE] or click [>> ADVANCE TURN <<] on the top HUD whenever you are ready.");
        draw_text(_body_x + 40, _ty + _lh * 3, "- Each turn processes mining node extraction, contractor wages, production queues, and pirate raids.");

        draw_set_color(c_white);
        draw_text(_body_x + 20, _ty + _lh * 4.5, "2. THE FOUR PILLARS OF PMC MANAGEMENT:");
        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 5.5, "- [TAB 0] R&D LAB: Synthesize custom alloy compounds and calibrate prototype components.");
        draw_text(_body_x + 40, _ty + _lh * 6.5, "- [TAB 1] ASSEMBLY: Deploy mass-production manufacturing runs using refined alloys and blueprints.");
        draw_text(_body_x + 40, _ty + _lh * 7.5, "- [TAB 2] MINING & LOGISTICS: Stake asteroid claims and extract Tungsten, Silica, Tritium, and Flux.");
        draw_text(_body_x + 40, _ty + _lh * 8.5, "- [TAB 3] WAR THEATER: Accept faction contracts from Terran Combine or Colony Alliance.");

        draw_set_color(c_white);
        draw_text(_body_x + 20, _ty + _lh * 10, "3. KEYBOARD SHORTCUTS:");
        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 11, "[SPACE] Advance Turn  |  [L] Turn Log  |  [F1/H] PMC Manual  |  [F5] Quick Save  |  [F9] Load");
        draw_text(_body_x + 40, _ty + _lh * 12, "[1 - 5] Direct Tab Switch  |  [ESC] Close Active Modal / Return to Deck");
    }
    else if (active_tutorial_modal == "CRUCIBLE") {
        draw_set_color(make_color_rgb(255, 200, 80));
        draw_text(_body_x + 20, _body_y + 16, "== OPERATING MANUAL: ALLOY SYNTHESIS CRUCIBLE ==");

        draw_set_color(c_white);
        var _lh = 20;
        var _ty = _body_y + 46;

        draw_text(_body_x + 20, _ty, "OBJECTIVE: Synthesize high-grade alloy ingots for mobile suit chassis production.");
        
        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 1.5, "1. LOAD RAW ORE INTO HOPPER:");
        draw_text(_body_x + 60, _ty + _lh * 2.5, "- Symbols match recipe cards: Tungsten (W), Silica (C), Tritium (Tr), Flux (Fx).");
        draw_text(_body_x + 60, _ty + _lh * 3.5, "- Low on ore? Click [DRILL ORE -250Cr] and hit [SPACE] in the GREEN zone.");
        draw_text(_body_x + 60, _ty + _lh * 4.5, "- Click [PURGE HOPPER] anytime to return loaded ore back to stock.");

        draw_text(_body_x + 40, _ty + _lh * 6.0, "2. MATCH HEAT & PRESSURE (PSI), THEN COOK:");
        draw_text(_body_x + 60, _ty + _lh * 7.0, "- Use HEAT / COOL and PRESSURIZE / VENT to match a recipe's Temp & PSI.");
        draw_text(_body_x + 60, _ty + _lh * 8.0, "- Keep Volatility below 90% (use VENT VALVES if it climbs too high!).");
        draw_text(_body_x + 60, _ty + _lh * 9.0, "- Click [COOK & QUENCH ALLOY] and strike [SPACE / CLICK] in GREEN for S-Grade!");

        draw_text(_body_x + 40, _ty + _lh * 10.5, "3. GRADES & BUILDING MECHS:");
        draw_text(_body_x + 60, _ty + _lh * 11.5, "- Stopping in GREEN gives S-Grade (+1 bonus ingot); YELLOW gives A-Grade.");
        draw_text(_body_x + 60, _ty + _lh * 12.5, "- Click [NEXT: BUILD MECH IN HANGAR >>] to forge a custom mech with your new alloy!");
    }
    else if (active_tutorial_modal == "REACTOR") {
        draw_set_color(make_color_rgb(255, 200, 80));
        draw_text(_body_x + 20, _body_y + 16, "== OPERATING MANUAL: TOKAMAK HARMONIC CONDUIT TUNER ==");

        draw_set_color(c_white);
        var _lh = 20;
        var _ty = _body_y + 46;

        draw_text(_body_x + 20, _ty, "OBJECTIVE: Align magnetic containment oscillations to achieve Tokamak harmonic synchronization.");

        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 1.5, "1. OSCILLOSCOPE INTERPRETATION:");
        draw_text(_body_x + 60, _ty + _lh * 2.5, "- The WHITE wave represents target plasma flux produced by the tokamak core.");
        draw_text(_body_x + 60, _ty + _lh * 3.5, "- The CYAN wave represents your active magnetic containment field.");

        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 5.0, "2. THREE CONDUIT CONTROLS:");
        draw_text(_body_x + 60, _ty + _lh * 6.0, "- FREQUENCY (Hz): Adjusts wave compression/periodicity. Match wave peaks across grid.");
        draw_text(_body_x + 60, _ty + _lh * 7.0, "- AMPLITUDE (px): Adjusts wave height/confinement strength. Match target wave peak heights.");
        draw_text(_body_x + 60, _ty + _lh * 8.0, "- PHASE ANGLE (deg): Shifts waveform horizontally to align phase crests and troughs.");

        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 9.5, "3. PERFORMANCE TIERS & STAT IMPACT:");
        draw_text(_body_x + 60, _ty + _lh * 10.5, "- S-RANK (>=95%): Flawless Lock! +25% Power Output, +35% Cooling, +20% Energy DMG.");
        draw_text(_body_x + 60, _ty + _lh * 11.5, "- A-RANK (85-94%): Masterwork! +15% Power Output, +20% Cooling, +10% Energy DMG.");
        draw_text(_body_x + 60, _ty + _lh * 12.5, "- B-RANK (70-84%): Fine Precision (+5% Output). C-RANK: Standard Line. D-RANK: -15% Output penalty!");
        draw_text(_body_x + 60, _ty + _lh * 13.5, "- Active tuning automatically binds into custom mobile suits commissioned in Assembly Bay!");
    }
    else if (active_tutorial_modal == "HYDRAULIC") {
        draw_set_color(make_color_rgb(255, 200, 80));
        draw_text(_body_x + 20, _body_y + 16, "== OPERATING MANUAL: HYDRAULIC STRESS BENCH ==");

        draw_set_color(c_white);
        var _lh = 20;
        var _ty = _body_y + 46;

        draw_text(_body_x + 20, _ty, "OBJECTIVE: Balance hydraulic backpressure across all 4 leg joints and weld them into safe tolerance.");

        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 1.5, "1. ACTION BUDGET:");
        draw_text(_body_x + 60, _ty + _lh * 2.5, "- You have 8 calibration pulses. Every pressure adjustment or weld consumes 1 pulse.");
        draw_text(_body_x + 60, _ty + _lh * 3.5, "- Click on joint nodes (Hip, Knee, Ankle, Foot) to select them for adjustment.");

        draw_text(_body_x + 40, _ty + _lh * 5.0, "2. PRESSURE DYNAMICS & BACKPRESSURE:");
        draw_text(_body_x + 60, _ty + _lh * 6.0, "- [-16%] RELIEVE PRESSURE: Drops target joint stress by 16%, but adds +4% backpressure to neighbors.");
        draw_text(_body_x + 60, _ty + _lh * 7.0, "- [+14%] TIGHTEN CYLINDER: Increases target joint stress by 14%, relieving -3% from neighbors.");
        draw_text(_body_x + 60, _ty + _lh * 8.0, "- SAFE TOLERANCE BAND: 25.0% to 45.0% (indicated by green zone on the stress gauge).");

        draw_text(_body_x + 40, _ty + _lh * 9.5, "3. GIHREN'S GREED LIMIT (GENKAI) SCALING:");
        draw_text(_body_x + 60, _ty + _lh * 10.5, "- S-RANK (All 4 Locked in budget): Pilot Limit 200%, +30% Recoil, +1 AP.");
        draw_text(_body_x + 60, _ty + _lh * 11.5, "- A-RANK (All 4 Locked): Pilot Limit 175%, +20% Recoil dampening, +15% Armor.");
        draw_text(_body_x + 60, _ty + _lh * 12.5, "- B-RANK: Limit 145%. C-RANK: Limit 115%. D-RANK (<50%): Limit 90% (Bottleneck!).");
        draw_text(_body_x + 60, _ty + _lh * 13.5, "- High Limit lets Ace pilots utilize full Accuracy & Evasion in combat!");
    }
    else if (active_tutorial_modal == "THRUSTER") {
        draw_set_color(make_color_rgb(255, 200, 80));
        draw_text(_body_x + 20, _body_y + 16, "== OPERATING MANUAL: DUAL-VECTOR PLASMA CALIBRATION ==");

        draw_set_color(c_white);
        var _lh = 20;
        var _ty = _body_y + 46;

        draw_text(_body_x + 20, _ty, "OBJECTIVE: Calibrate plasma injection across 4 discrete burn stages for maximum vacuum thrust.");

        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 1.5, "1. THE FOUR IGNITION STAGES:");
        draw_text(_body_x + 60, _ty + _lh * 2.5, "- STAGE 1: Ignition Pre-Chamber (Light fuel, gentle magnetic confinement).");
        draw_text(_body_x + 60, _ty + _lh * 3.5, "- STAGE 2: Magnetic Choke Constriction (Moderate fuel, strong magnetic pinch).");
        draw_text(_body_x + 60, _ty + _lh * 4.5, "- STAGE 3: Vernier Acceleration Ring (High fuel, optimized velocity envelope).");
        draw_text(_body_x + 60, _ty + _lh * 5.5, "- STAGE 4: Full Vector Plasma Discharge (Maximum fuel burn, peak magnetic confinement).");

        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 7.0, "2. INJECTION & CONFINEMENT TUNING:");
        draw_text(_body_x + 60, _ty + _lh * 8.0, "- Adjust FUEL INJECTION FLOW and MAGNETIC COIL CONFINEMENT to achieve harmonic resonance.");
        draw_text(_body_x + 60, _ty + _lh * 9.0, "- Watch the Stage Resonance bar; you need at least 80% resonance to successfully pulse.");

        draw_set_color(make_color_rgb(180, 210, 240));
        draw_text(_body_x + 40, _ty + _lh * 10.5, "3. STAGE RESONANCE & TERRAIN ADAPTABILITY:");
        draw_text(_body_x + 60, _ty + _lh * 11.5, "- S-RANK (Avg >=95%): +35% Booster Thrust, +25% Evasion, Space S-Rank, +35% Fuel.");
        draw_text(_body_x + 60, _ty + _lh * 12.5, "- A-RANK (85-94%): +20% Thrust, +15% Evasion, Space A-Rank, +20% Fuel Efficiency.");
        draw_text(_body_x + 60, _ty + _lh * 13.5, "- B-RANK: +10% Thrust. C-RANK: Baseline. D-RANK: -15% Thrust & flameout penalty.");
    }
}


// =========================================================================
// 7b. GRAND CAMPAIGN VICTORY CLIMAX MODAL (Goal D)
// =========================================================================
if (showing_victory_modal && instance_exists(obj_GameManager) && obj_GameManager.campaign_won && !is_undefined(obj_GameManager.campaign_victory_data)) {
    var _vdata = obj_GameManager.campaign_victory_data;

    // Dim screen backdrop
    draw_set_alpha(0.92);
    draw_set_color(make_color_rgb(4, 8, 14));
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _vmw = 1200;
    var _vmh = 700;
    var _vmx = (_gw - _vmw) / 2;
    var _vmy = (_gh - _vmh) / 2;

    // Modal Background & Ornate Double Border
    draw_set_color(make_color_rgb(10, 16, 26));
    draw_rectangle(_vmx, _vmy, _vmx + _vmw, _vmy + _vmh, false);

    // Accent Colors according to Victory Path
    var _vpath_val = variable_struct_get(_vdata, "victory_path") ?? (variable_struct_get(_vdata, "path") ?? "WARLORD");
    var _border_col = make_color_rgb(255, 215, 80); // Gold
    var _badge_col = make_color_rgb(255, 225, 100);
    var _bg_glow = make_color_rgb(24, 38, 56);
    if (_vpath_val == "MONOPOLIST") {
        _border_col = make_color_rgb(255, 215, 80);
        _badge_col = make_color_rgb(80, 240, 140);
        _bg_glow = make_color_rgb(16, 44, 32);
    } else if (_vpath_val == "WARLORD") {
        _border_col = make_color_rgb(255, 110, 90);
        _badge_col = make_color_rgb(255, 180, 100);
        _bg_glow = make_color_rgb(48, 20, 20);
    } else if (_vpath_val == "ARCHEOTECH") {
        _border_col = make_color_rgb(100, 220, 255);
        _badge_col = make_color_rgb(200, 140, 255);
        _bg_glow = make_color_rgb(28, 24, 56);
    } else if (_vpath_val == "CRISIS_SAVIOR") {
        _border_col = make_color_rgb(120, 240, 255);
        _badge_col = make_color_rgb(255, 230, 120);
        _bg_glow = make_color_rgb(20, 40, 60);
    }

    draw_set_color(_border_col);
    draw_rectangle(_vmx, _vmy, _vmx + _vmw, _vmy + _vmh, true);
    draw_rectangle(_vmx + 4, _vmy + 4, _vmx + _vmw - 4, _vmy + _vmh - 4, true);

    // Ornate Header Banner
    draw_set_color(_bg_glow);
    draw_rectangle(_vmx + 20, _vmy + 16, _vmx + _vmw - 20, _vmy + 88, false);
    draw_set_color(_border_col);
    draw_rectangle(_vmx + 20, _vmy + 16, _vmx + _vmw - 20, _vmy + 88, true);

    draw_set_color(_border_col);
    draw_text(_vmx + 36, _vmy + 24, "* * * GRAND CAMPAIGN VICTORY: " + string_upper(_vdata.title) + " * * *");
    draw_set_color(_badge_col);
    draw_text(_vmx + 36, _vmy + 44, _vdata.subtitle + "  //  " + _vdata.badge);
    draw_set_color(make_color_rgb(180, 210, 240));
    draw_text(_vmx + 36, _vmy + 64, "Chronological Marker: Year " + string(_vdata.year) + ", Day " + string(_vdata.day) + " (Turn " + string(_vdata.turn) + ") | Solar System Resolution Ratified");

    // Left Column: Historical Narrative Dispatch & Quote (Width: 660px)
    var _nl_x = _vmx + 20;
    var _nl_y = _vmy + 102;
    var _nl_w = 660;
    var _nl_h = 490;

    draw_set_color(make_color_rgb(14, 20, 32));
    draw_rectangle(_nl_x, _nl_y, _nl_x + _nl_w, _nl_y + _nl_h, false);
    draw_set_color(make_color_rgb(45, 75, 110));
    draw_rectangle(_nl_x, _nl_y, _nl_x + _nl_w, _nl_y + _nl_h, true);

    // Quote Box
    draw_set_color(make_color_rgb(20, 30, 48));
    draw_rectangle(_nl_x + 16, _nl_y + 16, _nl_x + _nl_w - 16, _nl_y + 70, false);
    draw_set_color(_border_col);
    draw_rectangle(_nl_x + 16, _nl_y + 16, _nl_x + _nl_w - 16, _nl_y + 70, true);
    draw_set_color(make_color_rgb(255, 235, 160));
    draw_text_ext(_nl_x + 28, _nl_y + 24, _vdata.quote, 18, _nl_w - 56);

    // Chronicle Dispatch
    draw_set_color(_border_col);
    draw_text(_nl_x + 20, _nl_y + 88, "HISTORICAL STRATEGIC DISPATCH & EPILOGUE:");
    draw_set_color(c_white);
    draw_text_ext(_nl_x + 20, _nl_y + 116, _vdata.chronicle, 24, _nl_w - 40);

    // Right Column: Strategic Metric Highlights & Hegemony Assessment (Width: 480px)
    var _nr_x = _nl_x + _nl_w + 20;
    var _nr_y = _nl_y;
    var _nr_w = _vmw - _nl_w - 60;
    var _nr_h = 490;

    draw_set_color(make_color_rgb(14, 20, 32));
    draw_rectangle(_nr_x, _nr_y, _nr_x + _nr_w, _nr_y + _nr_h, false);
    draw_set_color(make_color_rgb(45, 75, 110));
    draw_rectangle(_nr_x, _nr_y, _nr_x + _nr_w, _nr_y + _nr_h, true);

    draw_set_color(_badge_col);
    draw_text(_nr_x + 18, _nr_y + 16, "CAMPAIGN VICTORY PATH ACHIEVEMENTS:");

    var _hi = _vdata.stat_highlights;
    for (var h = 0; h < array_length(_hi); h++) {
        var _hy = _nr_y + 48 + (h * 54);
        draw_set_color(make_color_rgb(20, 32, 50));
        draw_rectangle(_nr_x + 16, _hy, _nr_x + _nr_w - 16, _hy + 44, false);
        draw_set_color(make_color_rgb(60, 95, 140));
        draw_rectangle(_nr_x + 16, _hy, _nr_x + _nr_w - 16, _hy + 44, true);

        draw_set_color(_border_col);
        draw_text(_nr_x + 26, _hy + 6, "* MILESTONE " + string(h + 1));
        draw_set_color(c_white);
        draw_text(_nr_x + 26, _hy + 22, _hi[h]);
    }

    // Sol System Status Banner
    var _sol_y = _nr_y + 285;
    draw_set_color(make_color_rgb(18, 28, 44));
    draw_rectangle(_nr_x + 16, _sol_y, _nr_x + _nr_w - 16, _sol_y + 185, false);
    draw_set_color(_border_col);
    draw_rectangle(_nr_x + 16, _sol_y, _nr_x + _nr_w - 16, _sol_y + 185, true);

    draw_set_color(_badge_col);
    draw_text(_nr_x + 26, _sol_y + 12, "HEGEMONY DOSSIER SUMMARY:");
    draw_set_color(make_color_rgb(200, 220, 240));
    draw_text(_nr_x + 26, _sol_y + 36, "* Total Combat Sorties Won: " + string(obj_GameManager.total_sorties_won));
    draw_text(_nr_x + 26, _sol_y + 58, "* Active Roster Pilots: " + string(array_length(obj_GameManager.facilities.roster_pilots)) + " Aces");
    draw_text(_nr_x + 26, _sol_y + 80, "* Deployable Mechs in Hangar: " + string(array_length(obj_GameManager.inventory.deployable_mechs)));
    draw_text(_nr_x + 26, _sol_y + 102, "* Pre-War Flagship: USN-X Hephaestus");
    draw_text(_nr_x + 26, _sol_y + 124, "* Current Sphere: " + string_upper(obj_GameManager.flagship.current_sphere));
    draw_set_color(_border_col);
    draw_text(_nr_x + 26, _sol_y + 152, ">> STATUS: UNRIVALED SUPREMACY <<");

    // Bottom Action Controls: Endless Sandbox vs Retirement Dossier
    var _vm_click = (title_screen_active || show_settings_modal || save_modal_mode != "") ? false : _raw_click;
    var _btn_sb_x = _vmx + 80;
    var _btn_sb_y = _vmy + _vmh - 82;
    var _btn_sb_w = 480;
    var _btn_sb_h = 52;
    var _sb_hov = (_mx >= _btn_sb_x && _mx <= _btn_sb_x + _btn_sb_w && _my >= _btn_sb_y && _my <= _btn_sb_y + _btn_sb_h);
    if (_sb_hov && _vm_click) {
        showing_victory_modal = false;
        campaign_victory_shown = true;
        campaign_endless_mode = true;
        obj_GameManager.pending_victory_modal = false;
        obj_GameManager.campaign_victory_shown = true;
        obj_GameManager.campaign_endless_mode = true;
        if (!variable_instance_exists(obj_GameManager, "post_victory_contract_mode") || obj_GameManager.post_victory_contract_mode == "") {
            var _vp_mode = _vpath_val;
            if (_vp_mode == "WARLORD") obj_GameManager.post_victory_contract_mode = "RECONSTRUCTION";
            else if (_vp_mode == "MONOPOLIST") obj_GameManager.post_victory_contract_mode = "ANTITRUST_DEFENSE";
            else obj_GameManager.post_victory_contract_mode = "VOID_ANOMALY";
        }
        obj_GameManager.show_campaign_victory_modal = false;
        if (variable_instance_exists(obj_GameManager, "save_hall_of_fame_entry")) {
            obj_GameManager.save_hall_of_fame_entry(_vdata);
        }
        if (variable_instance_exists(obj_GameManager, "save_legacy_vault")) {
            obj_GameManager.save_legacy_vault();
            legacy_vault_cache = obj_GameManager.load_legacy_vault();
        }
        scr_audio_play_ui("confirm");
        show_toast("ENDLESS SANDBOX RESUMED: Campaign victory archived! Commander in full command.", c_lime);
    }
    draw_set_color(_sb_hov ? make_color_rgb(28, 110, 60) : make_color_rgb(18, 70, 40));
    draw_rectangle(_btn_sb_x, _btn_sb_y, _btn_sb_x + _btn_sb_w, _btn_sb_y + _btn_sb_h, false);
    draw_set_color(make_color_rgb(80, 240, 140));
    draw_rectangle(_btn_sb_x, _btn_sb_y, _btn_sb_x + _btn_sb_w, _btn_sb_y + _btn_sb_h, true);
    draw_set_color(c_white);
    draw_text(_btn_sb_x + 34, _btn_sb_y + 17, ">> CONTINUE ENDLESS SANDBOX (STAY IN COMMAND) <<");

    var _btn_rt_x = _vmx + _vmw - 560;
    var _btn_rt_w = 480;
    var _btn_rt_h = 52;
    var _rt_hov = (_mx >= _btn_rt_x && _mx <= _btn_rt_x + _btn_rt_w && _my >= _btn_sb_y && _my <= _btn_sb_y + _btn_rt_h);
    if (_rt_hov && _vm_click) {
        showing_victory_modal = false;
        obj_GameManager.retire_career();
        if (variable_instance_exists(obj_GameManager, "save_hall_of_fame_entry")) {
            obj_GameManager.save_hall_of_fame_entry(_vdata);
        }
        if (variable_instance_exists(obj_GameManager, "save_legacy_vault")) {
            obj_GameManager.save_legacy_vault();
            legacy_vault_cache = obj_GameManager.load_legacy_vault();
        }
        campaign_victory_shown = true;
        showing_retire_modal = true;
        obj_GameManager.pending_victory_modal = false;
        obj_GameManager.campaign_victory_shown = true;
        obj_GameManager.show_campaign_victory_modal = false;
        scr_audio_play_ui("confirm");
    }
    draw_set_color(_rt_hov ? make_color_rgb(110, 85, 20) : make_color_rgb(70, 52, 14));
    draw_rectangle(_btn_rt_x, _btn_sb_y, _btn_rt_x + _btn_rt_w, _btn_sb_y + _btn_rt_h, false);
    draw_set_color(make_color_rgb(255, 215, 80));
    draw_rectangle(_btn_rt_x, _btn_sb_y, _btn_rt_x + _btn_rt_w, _btn_sb_y + _btn_rt_h, true);
    draw_set_color(make_color_rgb(255, 235, 150));
    draw_text(_btn_rt_x + 36, _btn_sb_y + 17, ">> RETIRE & VIEW CAREER DOSSIER & EPILOGUE >>");
}

// =========================================================================
// 8. SID MEIER'S PIRATES-STYLE RETIREMENT & CAREER LEGACY MODAL (docs/12)
// =========================================================================
if (showing_retire_modal && instance_exists(obj_GameManager) && !is_undefined(obj_GameManager.career_summary)) {
    var _csum = (instance_exists(obj_GameManager)) ? obj_GameManager.career_summary : undefined;
    if (!is_undefined(_csum)) {
        // Dim screen backdrop
        draw_set_alpha(0.88);
        draw_set_color(make_color_rgb(6, 10, 16));
        draw_rectangle(0, 0, _gw, _gh, false);
        draw_set_alpha(1.0);

        var _mw = 1200;
        var _mh = 700;
        var _mx_pos = (_gw - _mw) / 2;
        var _my_pos = (_gh - _mh) / 2;

        // Modal Frame
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_mx_pos, _my_pos, _mx_pos + _mw, _my_pos + _mh, false);
        draw_set_color(make_color_rgb(255, 205, 70));
        draw_rectangle(_mx_pos, _my_pos, _mx_pos + _mw, _my_pos + _mh, true);
        draw_rectangle(_mx_pos + 4, _my_pos + 4, _mx_pos + _mw - 4, _my_pos + _mh - 4, true);

        // Header
        draw_set_color(make_color_rgb(255, 215, 80));
        draw_text(_mx_pos + 30, _my_pos + 20, "== MERCENARY GUILD HISTORICAL ARCHIVE // RETIREMENT DOSSIER ==");
        draw_set_color(make_color_rgb(160, 190, 220));
        draw_text(_mx_pos + 30, _my_pos + 42, "Standard Galactic Chronology // Operational Tour Complete // Campaign Duration: " + string(_csum.campaign_days) + " Days");

        // Bestowed Title Banner
        draw_set_color(make_color_rgb(20, 32, 48));
        draw_rectangle(_mx_pos + 30, _my_pos + 66, _mx_pos + _mw - 30, _my_pos + 125, false);
        draw_set_color(make_color_rgb(255, 215, 80));
        draw_rectangle(_mx_pos + 30, _my_pos + 66, _mx_pos + _mw - 30, _my_pos + 125, true);

        draw_set_color(make_color_rgb(255, 225, 100));
        draw_text(_mx_pos + 50, _my_pos + 74, "CAREER ENDING TITLE: * " + string_upper(_csum.title) + " *");
        draw_set_color(make_color_rgb(100, 240, 160));
        var _cs_diff = variable_struct_get(_csum, "difficulty") ?? "STANDARD";
        var _cs_muts = (variable_struct_exists(_csum, "mutators") && is_array(_csum.mutators) && array_length(_csum.mutators) > 0) ? string(_csum.mutators) : "NONE";
        var _cs_base = variable_struct_get(_csum, "base_score") ?? _csum.total_score;
        var _cs_vault_sealed = (_csum.total_score >= 4000 || (instance_exists(obj_GameManager) && obj_GameManager.campaign_won));
        draw_text(_mx_pos + 50, _my_pos + 94, "FINAL RATING: " + _csum.rank_grade + "  |  BASE: " + string(_cs_base) + " -> FINAL SCORE: " + string(_csum.total_score) + " PTS (Diff*Mut*Turn)");
        draw_set_color(_cs_vault_sealed ? make_color_rgb(255, 215, 75) : make_color_rgb(160, 190, 220));
        draw_text_transformed(_mx_pos + 50, _my_pos + 111, "DIFF: " + _cs_diff + "  |  MUTATORS: " + _cs_muts + (_cs_vault_sealed ? "  |  * LEGACY VAULT SEALED *" : ""), 0.72, 0.72, 0);

        // 6-Category Score Breakdown Grid (2 rows x 3 cols)
        var _sc_names = [
            "1. FINANCIAL EMPIRE",
            "2. TERRITORIAL HEGEMONY",
            "3. INDUSTRIAL MONOPOLY",
            "4. ACE MERCENARY GUILD",
            "5. TECHNOLOGICAL SUPREMACY",
            "6. SUPERPOWERS OVERTHROWN"
        ];
        var _sc_sub = [
            "Net Worth: " + string(_csum.net_worth) + " Cr",
            "Sovereign Territory: " + string(_csum.pmc_territory_pct) + "%",
            "MP Lines Replaced: " + string(_csum.factions_replaced_count) + "/4 (" + string(_csum.total_royalties_collected) + " Cr)",
            "Active Aces: " + string(_csum.pilots_commanded) + " Pilots (" + string(instance_exists(obj_GameManager) ? obj_GameManager.total_sorties_won : 0) + " Wins)",
            "Masterworks Forged: " + string(_csum.masterworks_tuned) + " Prototypes",
            "Regimes Annexed: " + string(_csum.factions_overthrown_count) + " Factions Overthrown"
        ];
        var _sc_pts = [
            _csum.score_wealth,
            _csum.score_territory,
            _csum.score_monopoly,
            _csum.score_guild,
            _csum.score_tech,
            _csum.score_conquest
        ];
        var _sc_max = [2500, 2500, 2000, 1000, 1000, 1000];

        var _col_w = 360;
        var _row_h = 90;
        for (var sc = 0; sc < 6; sc++) {
            var _c_col = sc % 3;
            var _c_row = floor(sc / 3);
            var _scx = _mx_pos + 30 + _c_col * (_col_w + 25);
            var _scy = _my_pos + 138 + _c_row * (_row_h + 10);

            draw_set_color(make_color_rgb(16, 24, 36));
            draw_rectangle(_scx, _scy, _scx + _col_w, _scy + _row_h, false);
            draw_set_color(make_color_rgb(45, 75, 110));
            draw_rectangle(_scx, _scy, _scx + _col_w, _scy + _row_h, true);

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_scx + 12, _scy + 8, _sc_names[sc]);
            draw_set_color(make_color_rgb(200, 220, 240));
            draw_text(_scx + 12, _scy + 26, _sc_sub[sc]);

            var _pct = clamp(_sc_pts[sc] / _sc_max[sc], 0, 1);
            draw_set_color(make_color_rgb(18, 30, 48));
            draw_rectangle(_scx + 12, _scy + 46, _scx + _col_w - 12, _scy + 56, false);
            draw_set_color(make_color_rgb(80, 210, 140));
            draw_rectangle(_scx + 12, _scy + 46, _scx + 12 + ((_col_w - 24) * _pct), _scy + 56, false);

            draw_set_color(make_color_rgb(255, 215, 80));
            draw_text(_scx + 12, _scy + 64, "Subtotal: " + string(_sc_pts[sc]) + " / " + string(_sc_max[sc]) + " pts");
        }

        // Historical Chronicle Epilogue Box
        var _epi_y = _my_pos + 355;
        var _epi_w = _mw - 60;
        var _epi_h = 160;
        draw_set_color(make_color_rgb(14, 20, 30));
        draw_rectangle(_mx_pos + 30, _epi_y, _mx_pos + 30 + _epi_w, _epi_y + _epi_h, false);
        draw_set_color(make_color_rgb(60, 95, 140));
        draw_rectangle(_mx_pos + 30, _epi_y, _mx_pos + 30 + _epi_w, _epi_y + _epi_h, true);

        draw_set_color(make_color_rgb(255, 215, 80));
        draw_text(_mx_pos + 46, _epi_y + 12, "HISTORICAL CHRONICLE & STRATEGIC LEGACY:");
        draw_set_color(c_white);
        draw_text_ext(_mx_pos + 46, _epi_y + 36, _csum.epilogue_chronicle, 24, _epi_w - 32);

        // Action Buttons
        var _ret_click = (title_screen_active || show_settings_modal || save_modal_mode != "") ? false : _raw_click;
        var _btn_resume_x = _mx_pos + 120;
        var _btn_resume_y = _my_pos + _mh - 80;
        var _btn_resume_w = 440;
        var _btn_resume_h = 48;
        var _res_hov = (_mx >= _btn_resume_x && _mx <= _btn_resume_x + _btn_resume_w && _my >= _btn_resume_y && _my <= _btn_resume_y + _btn_resume_h);
        if (_res_hov && _ret_click && instance_exists(obj_GameManager)) {
            obj_GameManager.resume_sandbox();
        }
        draw_set_color(_res_hov ? make_color_rgb(25, 95, 55) : make_color_rgb(16, 60, 34));
        draw_rectangle(_btn_resume_x, _btn_resume_y, _btn_resume_x + _btn_resume_w, _btn_resume_y + _btn_resume_h, false);
        draw_set_color(make_color_rgb(60, 240, 120));
        draw_rectangle(_btn_resume_x, _btn_resume_y, _btn_resume_x + _btn_resume_w, _btn_resume_y + _btn_resume_h, true);
        draw_set_color(c_white);
        draw_text(_btn_resume_x + 24, _btn_resume_y + 14, ">> RESUME SANDBOX CAMPAIGN (CONTINUE PLAYING) <<");

        var _btn_close_x = _mx_pos + 640;
        var _btn_close_w = 440;
        var _btn_close_h = 48;
        var _cls_hov = (_mx >= _btn_close_x && _mx <= _btn_close_x + _btn_close_w && _my >= _btn_resume_y && _my <= _btn_resume_y + _btn_close_h);
        if (_cls_hov && _ret_click) {
            showing_retire_modal = false;
            if (instance_exists(obj_GameManager)) obj_GameManager.career_summary = undefined;
            scr_audio_play_ui("cancel");
        }
        draw_set_color(_cls_hov ? make_color_rgb(45, 60, 85) : make_color_rgb(22, 32, 48));
        draw_rectangle(_btn_close_x, _btn_resume_y, _btn_close_x + _btn_close_w, _btn_resume_y + _btn_close_h, false);
        draw_set_color(make_color_rgb(100, 180, 255));
        draw_rectangle(_btn_close_x, _btn_resume_y, _btn_close_x + _btn_close_w, _btn_resume_y + _btn_close_h, true);
        draw_set_color(c_white);
        draw_text(_btn_close_x + 90, _btn_resume_y + 14, "[DISMISS RETIREMENT OVERLAY (ESC)]");
    }
}


// =============================================================================
// INTERACTIVE SITUATION BRIEFING & COMMANDER PROFILE SETUP MODAL
// =============================================================================
if (intro_active || show_commander_modal) {
    _click = (title_screen_active || show_settings_modal || scr_vn_is_active()) ? false : _raw_click;
    _down = (title_screen_active || show_settings_modal || scr_vn_is_active()) ? false : _raw_down;
    // 1. Dark Translucent Overlay
    draw_set_color(c_black);
    draw_set_alpha(0.88);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    // Modal Canvas Dimensions
    var _mw = min(1140, _gw - 64);
    var _mh = min(680, _gh - 50);
    var _mx0 = (_gw - _mw) / 2;
    var _my0 = (_gh - _mh) / 2;

    // Outer Frame & Recessed Panel
    scr_draw_snes_panel(_mx0, _my0, _mw, _mh, "", -1, false, 0.08);

    // Top Header Banner
    draw_set_color(make_color_rgb(18, 30, 45));
    draw_rectangle(_mx0 + 2, _my0 + 2, _mx0 + _mw - 2, _my0 + 44, false);
    draw_set_color(make_color_rgb(60, 120, 180));
    draw_line(_mx0 + 2, _my0 + 44, _mx0 + _mw - 2, _my0 + 44);

    var _banner_title = (intro_page == 0) ? "TRANSMISSION INTERCEPT // THE SOLAR SCHISM (YEAR 215)" : "PMC EXECUTIVE COMMAND DECK // APPOINT COMMANDER DOSSIER";
    draw_set_color(make_color_rgb(100, 220, 255));
    draw_text(_mx0 + 20, _my0 + 12, _banner_title);

    // Header Subtitle / Page Indicator
    draw_set_color(make_color_rgb(255, 200, 80));
    draw_text(_mx0 + _mw - 260, _my0 + 12, (intro_page == 0) ? "[PHASE 1: SITUATION BRIEFING]" : "[PHASE 2: COMMANDER PROFILE]");

    // -------------------------------------------------------------------------
    // PAGE 0: SITUATION BRIEFING & GAME INTRO
    // -------------------------------------------------------------------------
    if (intro_page == 0) {
        var _bx = _mx0 + 32;
        var _by = _my0 + 64;
        var _bw = _mw - 64;

        // Visual Backdrop Vignette (War Room / Tactical Bridge)
        if (sprite_exists(spr_loc_war_room)) {
            draw_sprite_ext(spr_loc_war_room, 0, _bx, _by, _bw / 1024.0, 160.0 / 576.0, 0, c_white, 0.65);
            draw_set_color(make_color_rgb(80, 180, 255));
            draw_rectangle(_bx, _by, _bx + _bw, _by + 160, true);
        }

        // Overlay Text on Top of Vignette
        draw_set_color(c_black);
        draw_set_alpha(0.65);
        draw_rectangle(_bx, _by + 110, _bx + _bw, _by + 160, false);
        draw_set_alpha(1.0);
        draw_set_color(make_color_rgb(255, 220, 100));
        draw_text(_bx + 16, _by + 118, "CLASSIFIED SOLAR WAR DIRECTIVE // IRON RIDGE DYNAMICS FOUNDING CHARTER");
        draw_set_color(c_white);
        draw_text(_bx + 16, _by + 136, "LOCATION: Experimental Pre-War Dreadnought 'Hephaestus' // Lagrange Point 5");

        // Narrative Sections Grid (4 Monolithic War Factions & Core Directives)
        var _sec_y = _by + 175;
        var _col_w = (_bw - 24) / 2;

        // Left Column: The 4 Solar Factions Locked in Total War
        scr_draw_snes_panel(_bx, _sec_y, _col_w, 320, "== THE FOUR BELLIGERENT FACTIONS ==", 0, false, 0.05);
        
        draw_set_color(make_color_rgb(180, 220, 255));
        var _fy = _sec_y + 40;
        
        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text(_bx + 16, _fy, "1. TERRAN COALITION (Earth & Lunar Foundries)");
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_bx + 16, _fy + 18, "Doctrine: Heavy artillery, 120mm ordnance, dense composite armor plates (Ironclad series).", 14, _col_w - 32);

        _fy += 58;
        draw_set_color(make_color_rgb(100, 255, 180));
        draw_text(_bx + 16, _fy, "2. OUTER COLONY LEAGUE (Jovian High Fleet)");
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_bx + 16, _fy + 18, "Doctrine: Vernier thrusters, beam rifles, particle beam sabers (Aether interceptors).", 14, _col_w - 32);

        _fy += 58;
        draw_set_color(make_color_rgb(255, 180, 80));
        draw_text(_bx + 16, _fy, "3. RIM-SYNDICATE CARTEL (Asteroid Belt Reavers)");
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_bx + 16, _fy + 18, "Doctrine: Slag salvagers, heavy rotary flak, grappling claws, harpoon tethers (Hyena raiders).", 14, _col_w - 32);

        _fy += 58;
        draw_set_color(make_color_rgb(220, 140, 255));
        draw_text(_bx + 16, _fy, "4. APEX ZAIBATSU (Corrupted Corporate Monopoly)");
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_bx + 16, _fy + 18, "Doctrine: Cybernetic neural pilots, plasma blasters, tachyon optics, hostile takeovers.", 14, _col_w - 32);

        // Right Column: Player PMC Operations & Strategic Directives
        scr_draw_snes_panel(_bx + _col_w + 24, _sec_y, _col_w, 320, "== YOUR STRATEGIC PMC CAPABILITIES ==", 1, false, 0.05);

        var _ry = _sec_y + 40;
        draw_set_color(make_color_rgb(255, 220, 100));
        draw_text(_bx + _col_w + 32, _ry, "* METALLURGICAL SINTERING (Crucible)");
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_bx + _col_w + 32, _ry + 18, "Combine raw ores, flux, and tritium under extreme pressure to forge Vanguard Plating.", 14, _col_w - 48);

        _ry += 58;
        draw_set_color(make_color_rgb(255, 220, 100));
        draw_text(_bx + _col_w + 32, _ry, "* MODULAR CAD MECHA ASSEMBLY (Factory)");
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_bx + _col_w + 32, _ry + 18, "Fit Heads, Torsos, Arms, Legs, and Weapons across Biped, Hover, Tread, & Aero frames.", 14, _col_w - 48);

        _ry += 58;
        draw_set_color(make_color_rgb(255, 220, 100));
        draw_text(_bx + _col_w + 32, _ry, "* CORPORATE DEFENSE CONTRACTS & FLYOFFS");
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_bx + _col_w + 32, _ry + 18, "Enter 4-phase corporate design flyoffs to secure lucrative multi-million credit production lines.", 14, _col_w - 48);

        _ry += 58;
        draw_set_color(make_color_rgb(255, 220, 100));
        draw_text(_bx + _col_w + 32, _ry, "* ISOMETRIC TACTICAL COMBAT (24 Theaters)");
        draw_set_color(make_color_rgb(170, 195, 220));
        draw_text_ext(_bx + _col_w + 32, _ry + 18, "Deploy dual platoons with aimed shot precision; repel rival ace drop-pod incursions.", 14, _col_w - 48);

        // Bottom Navigation Buttons
        var _nav_y = _my0 + _mh - 56;
        var _btn_w = 340;
        var _btn_x = _mx0 + _mw - _btn_w - 32;
        var _btn_hov = (_mx >= _btn_x && _mx <= _btn_x + _btn_w && _my >= _nav_y && _my <= _nav_y + 40);

        if (_btn_hov && _click) {
            intro_page = 1;
            scr_audio_play_ui("click");
        }

        scr_draw_snes_button(_btn_x, _nav_y, _btn_w, 40, ">> APPOINT COMMANDER PROFILE >>", _btn_hov, false, make_color_rgb(100, 220, 255));

        if (show_commander_modal && !intro_active) {
            var _cl_w = 200;
            var _cl_x = _mx0 + 32;
            var _cl_hov = (_mx >= _cl_x && _mx <= _cl_x + _cl_w && _my >= _nav_y && _my <= _nav_y + 40);
            if (_cl_hov && _click) {
                show_commander_modal = false;
                scr_audio_play_ui("cancel");
            }
            scr_draw_snes_button(_cl_x, _nav_y, _cl_w, 40, "[CLOSE DOSSIER]", _cl_hov, false, make_color_rgb(150, 170, 190));
        } else if (intro_active) {
            var _skip_w = 240;
            var _skip_x = _mx0 + 32;
            var _skip_hov = (_mx >= _skip_x && _mx <= _skip_x + _skip_w && _my >= _nav_y && _my <= _nav_y + 40);
            if (_skip_hov && _click) {
                intro_active = false;
                show_commander_modal = false;
                if (instance_exists(obj_GameManager)) obj_GameManager.has_completed_intro = true;
                scr_audio_play_ui("confirm");
                scr_audio_play_location_bgm((active_tab == 0) ? "prototyping" : "hq");
            }
            scr_draw_snes_button(_skip_x, _nav_y, _skip_w, 40, "[SKIP TO COMMAND DECK]", _skip_hov, false, make_color_rgb(140, 170, 200));
        }
    }

    // -------------------------------------------------------------------------
    // PAGE 1: SPACE SALVAGER ORIGIN QUESTIONNAIRE (DOC 51)
    // -------------------------------------------------------------------------
    else if (intro_page == 1) {
        var _cx = _mx0 + 32;
        var _cy = _my0 + 56;
        var _cw = _mw - 64;

        var _q_titles = [
            "QUESTION 1 // WHAT DROVE YOU TO THE ORBITAL SCRAP BELTS?",
            "QUESTION 2 // WHAT KIND OF JUNK RIG DID YOU ASSEMBLE?",
            "QUESTION 3 // WHEN CORSAIR RAIDERS JUMPED YOUR SALVAGE TUG...",
            "QUESTION 4 // WHAT DREW YOUR RIG TO THE DERELICT HEPHAESTUS?",
            "DOSSIER SUMMARY // STAKE SALVAGE CLAIM ON THE USN-X HEPHAESTUS"
        ];
        var _q_subtitles = [
            "Before discovering the derelict warship, you were a bottom-of-the-barrel void scrapper. What is the truth behind your exile?",
            "A scavenger is nothing without their machine. From what stripped battlefield wrecks did you assemble your starter mobile suit?",
            "No authorities answer distress calls in the asteroid belt. When armed scavengers moved in on your claim, how did you survive?",
            "A single emergency transmission changed your destiny forever. What flared across your cockpit sensors in the Cascadia graveyard?",
            "Review your salvage origin, select your portrait and callsign, and stake your claim before the raiders tear the Hephaestus apart."
        ];

        // Header Indicator
        draw_set_color(make_color_rgb(100, 220, 255));
        draw_text_transformed(_cx, _cy, _q_titles[q_step], 1.05, 1.05, 0);

        draw_set_color(make_color_rgb(160, 195, 225));
        draw_text_transformed(_cx, _cy + 22, _q_subtitles[q_step], 0.78, 0.78, 0);

        var _nav_y2 = _my0 + _mh - 52;

        // =====================================================================
        // STEP 0: THE SCRAPPER'S PAST (4 OPTIONS)
        // =====================================================================
        if (q_step == 0) {
            var _opts_0 = [
                {
                    title: "EX-TERRAN MUTINEER",
                    badge: "THE TERRAN COALITION",
                    col: make_color_rgb(0, 190, 255),
                    lore: "Refused an orbital saturation strike order against civilian bio-domes. Cashiered and blacklisted from Earth, surviving on military gunnery reflexes and an old service knife.",
                    bonus: "+10% Kinetic DMG, +10% Accuracy | Trait: Veteran Spotter",
                    diplo: "+10 Colonies Standing | -10 Terran Standing"
                },
                {
                    title: "ESCAPED JOVIAN MINER",
                    badge: "THE OUTER COLONIES",
                    col: make_color_rgb(80, 240, 160),
                    lore: "Born in corporate debt servitude in the Jovian core. Siphoned fuel into a beat-up cargo hauler and slipped through the patrol blockade into the deep black.",
                    bonus: "+15% Thruster Evasion, +10% Heat Venting | Trait: Vernier Drift",
                    diplo: "+15 Colonies Standing | -10 Terran Standing"
                },
                {
                    title: "CYBERNETICS FUGITIVE",
                    badge: "APEX BIO-CYBERNETICS",
                    col: make_color_rgb(220, 130, 255),
                    lore: "Fled a corporate black-budget laboratory purge at Sato Heavy Industries. Carried classified neural telemetry and illicit slush funds behind military scramblers.",
                    bonus: "+15% Crit Chance, ECM Scrambler | Trait: Neural Glitch",
                    diplo: "+10 Syndicate Standing | -15 Zaibatsu Standing"
                },
                {
                    title: "BORN TO THE RUST",
                    badge: "MERCENARY SYNDICATES",
                    col: make_color_rgb(255, 170, 50),
                    lore: "Second-generation void scrapper with zero planetary citizenship and oil under your fingernails. You know how to salvage every scrap of titanium and patch punctured hulls.",
                    bonus: "+25% Battlefield Salvage, +15% Durability | Trait: Scrap Harvester",
                    diplo: "+15 Syndicate Standing | Independent Scrapper"
                }
            ];

            var _card_w = floor((_cw - 36) / 4);
            var _card_h = 360;
            var _card_y = _cy + 52;

            for (var c0 = 0; c0 < 4; c0++) {
                var _cdata = _opts_0[c0];
                var _cdx = _cx + c0 * (_card_w + 12);
                var _is_sel = (q_choice_past == c0);
                var _chov = (_mx >= _cdx && _mx <= _cdx + _card_w && _my >= _card_y && _my <= _card_y + _card_h);

                if (_chov && _click) {
                    q_choice_past = c0;
                    scr_audio_play_ui("click");
                }

                draw_set_color(_is_sel ? make_color_rgb(24, 45, 75) : (_chov ? make_color_rgb(18, 28, 44) : make_color_rgb(12, 16, 24)));
                draw_rectangle(_cdx, _card_y, _cdx + _card_w, _card_y + _card_h, false);
                draw_set_color(_is_sel ? _cdata.col : (_chov ? make_color_rgb(100, 200, 255) : make_color_rgb(45, 75, 110)));
                draw_rectangle(_cdx, _card_y, _cdx + _card_w, _card_y + _card_h, true);

                draw_rectangle(_cdx + 8, _card_y + 12, _cdx + _card_w - 8, _card_y + 30, false);
                draw_set_color(c_black);
                draw_text_transformed(_cdx + 14, _card_y + 14, _cdata.badge, 0.72, 0.72, 0);

                draw_set_color(_is_sel ? make_color_rgb(255, 230, 100) : c_white);
                draw_text_transformed(_cdx + 14, _card_y + 42, _cdata.title, 0.92, 0.92, 0);

                draw_set_color(make_color_rgb(180, 210, 235));
                draw_text_ext_transformed(_cdx + 14, _card_y + 72, _cdata.lore, 16, floor((_card_w - 28) / 0.78), 0.78, 0.78, 0);

                draw_set_color(make_color_rgb(80, 255, 140));
                draw_text_ext_transformed(_cdx + 14, _card_y + 230, _cdata.bonus, 15, floor((_card_w - 28) / 0.74), 0.74, 0.74, 0);

                draw_set_color(make_color_rgb(255, 200, 90));
                draw_text_transformed(_cdx + 14, _card_y + 295, _cdata.diplo, 0.70, 0.70, 0);

                var _b_y = _card_y + _card_h - 36;
                scr_draw_snes_button(_cdx + 10, _b_y, _card_w - 20, 26, _is_sel ? "[ SELECTED PAST ]" : "SELECT ORIGIN", _chov || _is_sel, _is_sel, _is_sel ? _cdata.col : c_white);
            }
        }

        // =====================================================================
        // STEP 1: SCAVENGED JUNK RIG (4 OPTIONS)
        // =====================================================================
        else if (q_step == 1) {
            var _opts_1 = [
                {
                    title: "JURY-RIGGED IRONCLAD",
                    spec: "BULKHEAD BIPEDAL CHASSIS",
                    spr: spr_ms_custom_biped_heavy_idle,
                    col: make_color_rgb(0, 190, 255),
                    desc: "Rebuilt from a battered Terran hull frame. Armed with a cannibalized 120mm solid autocannon and scrap vulcan. Heavy armor, high stopping power."
                },
                {
                    title: "JURY-RIGGED AERO-STRIKER",
                    spec: "HIGH-MOBILITY INTERCEPTOR",
                    spr: spr_ms_custom_aero_striker_idle,
                    col: make_color_rgb(80, 240, 160),
                    desc: "Stripped-down frame with dual vernier thruster pods strapped to the spine. Armed with a patched beam pulse rifle and light homing missile cluster."
                },
                {
                    title: "CONVERTED HOVER-SNIPER",
                    spec: "RECON OPTIC PLATFORM",
                    spr: spr_ms_custom_hover_sniper_idle,
                    col: make_color_rgb(220, 130, 255),
                    desc: "Converted industrial zero-G hover loader fitted with high-gain sensor arrays and a precision capacitor railgun. Pinpoint extreme range."
                },
                {
                    title: "TREAD-BRAWLER DEMOLISHER",
                    spec: "HEAVY TRACTOR DEMOLITIONS",
                    spr: spr_ms_custom_tread_artillery_idle,
                    col: make_color_rgb(255, 170, 50),
                    desc: "Heavy ore-mining treads welded to reactive scrap plating. Armed with a hydraulic crusher claw and serrated flak scattergun. Unstoppable brawler."
                }
            ];

            var _card_w = floor((_cw - 36) / 4);
            var _card_h = 360;
            var _card_y = _cy + 52;

            for (var c1 = 0; c1 < 4; c1++) {
                var _cdata1 = _opts_1[c1];
                var _cdx1 = _cx + c1 * (_card_w + 12);
                var _is_sel1 = (q_choice_rig == c1);
                var _chov1 = (_mx >= _cdx1 && _mx <= _cdx1 + _card_w && _my >= _card_y && _my <= _card_y + _card_h);

                if (_chov1 && _click) {
                    q_choice_rig = c1;
                    scr_audio_play_ui("click");
                }

                draw_set_color(_is_sel1 ? make_color_rgb(24, 45, 75) : (_chov1 ? make_color_rgb(18, 28, 44) : make_color_rgb(12, 16, 24)));
                draw_rectangle(_cdx1, _card_y, _cdx1 + _card_w, _card_y + _card_h, false);
                draw_set_color(_is_sel1 ? _cdata1.col : (_chov1 ? make_color_rgb(100, 200, 255) : make_color_rgb(45, 75, 110)));
                draw_rectangle(_cdx1, _card_y, _cdx1 + _card_w, _card_y + _card_h, true);

                draw_set_color(_cdata1.col);
                draw_text_transformed(_cdx1 + 12, _card_y + 14, _cdata1.spec, 0.72, 0.72, 0);

                // Sprite preview canvas
                var _spx = _cdx1 + (_card_w - 96) / 2;
                var _spy = _card_y + 36;
                draw_set_color(make_color_rgb(18, 28, 42));
                draw_rectangle(_spx, _spy, _spx + 96, _spy + 96, false);
                draw_set_color(_cdata1.col);
                draw_rectangle(_spx, _spy, _spx + 96, _spy + 96, true);
                if (sprite_exists(_cdata1.spr)) {
                    draw_sprite_ext(_cdata1.spr, 0, _spx + 48, _spy + 80, 0.85, 0.85, 0, c_white, 1.0);
                }

                draw_set_color(_is_sel1 ? make_color_rgb(255, 230, 100) : c_white);
                draw_text_transformed(_cdx1 + 12, _card_y + 140, _cdata1.title, 0.85, 0.85, 0);

                draw_set_color(make_color_rgb(180, 210, 235));
                draw_text_ext_transformed(_cdx1 + 12, _card_y + 165, _cdata1.desc, 16, floor((_card_w - 24) / 0.76), 0.76, 0.76, 0);

                var _b_y1 = _card_y + _card_h - 36;
                scr_draw_snes_button(_cdx1 + 10, _b_y1, _card_w - 20, 26, _is_sel1 ? "[ SELECTED RIG ]" : "SELECT RIG", _chov1 || _is_sel1, _is_sel1, _is_sel1 ? _cdata1.col : c_white);
            }
        }

        // =====================================================================
        // STEP 2: COMBAT INSTINCT / TACTICAL CODE (4 OPTIONS)
        // =====================================================================
        else if (q_step == 2) {
            var _opts_2 = [
                {
                    title: "POINT-BLANK BREACH",
                    quote: "\"I aimed straight for their viewport and pulled the trigger. Dead corsairs don't contest salvage.\"",
                    col: make_color_rgb(255, 100, 80),
                    bonus: "Aggressive Doctrine: +10% Weapon Damage on close-range combat strikes."
                },
                {
                    title: "EVASIVE PLASMA DECOY",
                    quote: "\"I superheated the coolant, vented blinding plasma into their sensor domes, and slipped into the void shadow.\"",
                    col: make_color_rgb(80, 220, 255),
                    bonus: "Evasion Doctrine: +10% Thruster Evasion, +1 Action Point on initial sortie turn."
                },
                {
                    title: "SLICK HUSTLE",
                    quote: "\"I opened an encrypted channel, offered half my refined ore, and fed them dummy patrol coordinates. Survival is commerce.\"",
                    col: make_color_rgb(255, 215, 80),
                    bonus: "Cunning Doctrine: +20,000 Starting Credits, +10 Mercenary Syndicate Standing."
                },
                {
                    title: "UNBREAKABLE BULWARK",
                    quote: "\"I locked magnetic clamps into the rock and took their full volley until their magazines clicked empty, then crushed their treads.\"",
                    col: make_color_rgb(80, 255, 140),
                    bonus: "Resilience Doctrine: +15% Torso Core & Arm Armor Durability."
                }
            ];

            var _card_w = floor((_cw - 36) / 4);
            var _card_h = 360;
            var _card_y = _cy + 52;

            for (var c2 = 0; c2 < 4; c2++) {
                var _cdata2 = _opts_2[c2];
                var _cdx2 = _cx + c2 * (_card_w + 12);
                var _is_sel2 = (q_choice_code == c2);
                var _chov2 = (_mx >= _cdx2 && _mx <= _cdx2 + _card_w && _my >= _card_y && _my <= _card_y + _card_h);

                if (_chov2 && _click) {
                    q_choice_code = c2;
                    scr_audio_play_ui("click");
                }

                draw_set_color(_is_sel2 ? make_color_rgb(24, 45, 75) : (_chov2 ? make_color_rgb(18, 28, 44) : make_color_rgb(12, 16, 24)));
                draw_rectangle(_cdx2, _card_y, _cdx2 + _card_w, _card_y + _card_h, false);
                draw_set_color(_is_sel2 ? _cdata2.col : (_chov2 ? make_color_rgb(100, 200, 255) : make_color_rgb(45, 75, 110)));
                draw_rectangle(_cdx2, _card_y, _cdx2 + _card_w, _card_y + _card_h, true);

                draw_set_color(_is_sel2 ? make_color_rgb(255, 230, 100) : c_white);
                draw_text_transformed(_cdx2 + 14, _card_y + 16, _cdata2.title, 0.90, 0.90, 0);

                draw_set_color(make_color_rgb(200, 225, 245));
                draw_text_ext_transformed(_cdx2 + 14, _card_y + 48, _cdata2.quote, 16, floor((_card_w - 28) / 0.80), 0.80, 0.80, 0);

                draw_set_color(_cdata2.col);
                draw_text_ext_transformed(_cdx2 + 14, _card_y + 240, _cdata2.bonus, 15, floor((_card_w - 28) / 0.75), 0.75, 0.75, 0);

                var _b_y2 = _card_y + _card_h - 36;
                scr_draw_snes_button(_cdx2 + 10, _b_y2, _card_w - 20, 26, _is_sel2 ? "[ SELECTED CODE ]" : "SELECT DOCTRINE", _chov2 || _is_sel2, _is_sel2, _is_sel2 ? _cdata2.col : c_white);
            }
        }

        // =====================================================================
        // STEP 3: THE DISTRESS BEACON / HEPHAESTUS DISCOVERY (3 OPTIONS)
        // =====================================================================
        else if (q_step == 3) {
            var _opts_3 = [
                {
                    title: "MILITARY EMERGENCY CODE // FREQ SEC-00",
                    badge: "ENCRYPTED SOS TRANSMISSION",
                    col: make_color_rgb(0, 190, 255),
                    lore: "Your radio intercepted an automated high-priority naval distress beacon. Tracing the carrier ping into the Cascadia debris field, you discovered a smoldering communications relay and the drifting monolithic silhouette of the USN-X Hephaestus."
                },
                {
                    title: "UNCONTAINED FUSION ENERGY SPIKE",
                    badge: "ANOMALOUS THERMAL FLARE",
                    col: make_color_rgb(255, 140, 50),
                    lore: "Your scrapper Geiger array spiked into the red. In the shadow of a hollowed-out asteroid, an experimental pre-war dreadnought reactor had reactivated, burning radiation flares while scavenger hyenas prepared to dismantle it."
                },
                {
                    title: "PIRATE COMM INTERCEPT // DERELICT CLAIM",
                    badge: "BLACK MARKET FREE SALVAGE",
                    col: make_color_rgb(80, 240, 160),
                    lore: "You intercepted boastful comm chatter from outlaw corsairs claiming they had cornered an abandoned warship. Knowing that the first to dock holds legal salvage rights, you pushed your thrusters to maximum burn to claim it first."
                }
            ];

            var _card_w = floor((_cw - 32) / 3);
            var _card_h = 360;
            var _card_y = _cy + 52;

            for (var c3 = 0; c3 < 3; c3++) {
                var _cdata3 = _opts_3[c3];
                var _cdx3 = _cx + c3 * (_card_w + 16);
                var _is_sel3 = (q_choice_beacon == c3);
                var _chov3 = (_mx >= _cdx3 && _mx <= _cdx3 + _card_w && _my >= _card_y && _my <= _card_y + _card_h);

                if (_chov3 && _click) {
                    q_choice_beacon = c3;
                    scr_audio_play_ui("click");
                }

                draw_set_color(_is_sel3 ? make_color_rgb(24, 45, 75) : (_chov3 ? make_color_rgb(18, 28, 44) : make_color_rgb(12, 16, 24)));
                draw_rectangle(_cdx3, _card_y, _cdx3 + _card_w, _card_y + _card_h, false);
                draw_set_color(_is_sel3 ? _cdata3.col : (_chov3 ? make_color_rgb(100, 200, 255) : make_color_rgb(45, 75, 110)));
                draw_rectangle(_cdx3, _card_y, _cdx3 + _card_w, _card_y + _card_h, true);

                draw_set_color(_cdata3.col);
                draw_text_transformed(_cdx3 + 14, _card_y + 16, _cdata3.badge, 0.75, 0.75, 0);

                draw_set_color(_is_sel3 ? make_color_rgb(255, 230, 100) : c_white);
                draw_text_transformed(_cdx3 + 14, _card_y + 38, _cdata3.title, 0.90, 0.90, 0);

                draw_set_color(make_color_rgb(185, 215, 240));
                draw_text_ext_transformed(_cdx3 + 14, _card_y + 70, _cdata3.lore, 18, floor((_card_w - 28) / 0.84), 0.84, 0.84, 0);

                var _b_y3 = _card_y + _card_h - 36;
                scr_draw_snes_button(_cdx3 + 10, _b_y3, _card_w - 20, 26, _is_sel3 ? "[ LOCKED BEACON ]" : "SELECT BEACON", _chov3 || _is_sel3, _is_sel3, _is_sel3 ? _cdata3.col : c_white);
            }
        }

        // =====================================================================
        // STEP 4: DOSSIER CONFIRMATION & SALVAGE CLAIM
        // =====================================================================
        else if (q_step == 4) {
            var _past_titles = [
                "Void Scrapper // Ex-Terran Mutineer",
                "Void Scrapper // Escaped Jovian Miner",
                "Void Scrapper // Cybernetics Fugitive",
                "Void Scrapper // Born to the Rust"
            ];
            var _rig_names = [
                "Jury-Rigged Ironclad (Scav-Biped)",
                "Jury-Rigged Aero-Striker (Scav-High-Mobility)",
                "Converted Hover-Sniper (Scav-Optic)",
                "Tread-Brawler Demolisher (Scav-Tread)"
            ];
            var _rig_sprites = [
                spr_ms_custom_biped_heavy_idle,
                spr_ms_custom_aero_striker_idle,
                spr_ms_custom_hover_sniper_idle,
                spr_ms_custom_tread_artillery_idle
            ];
            var _traits = [
                "Veteran Spotter (+10% Kinetic DMG, +10% Accuracy)",
                "Vernier Drift (+15% Thruster Evasion, +10% Heat Venting)",
                "Neural Glitch (+15% Crit Chance, ECM Jammer)",
                "Scrap Harvester (+25% Battlefield Salvage, +15% Frame Durability)"
            ];
            var _portraits = [
                spr_portrait_commander_male,
                spr_portrait_commander_female,
                spr_portrait_null07,
                spr_portrait_cruz
            ];
            var _port_labels = ["[MALE SCRAPPER]", "[FEMALE SCRAPPER]", "[CYBER VOIDBORN]", "[SYNDICATE VET]"];

            var _p_cur = _portraits[q_portrait_idx];
            var _cur_callsign = q_callsigns[q_callsign_idx];

            var _col1_w = 420;
            var _col2_w = _cw - _col1_w - 24;
            var _col2_x = _cx + _col1_w + 24;
            var _col_h = 370;
            var _col_y = _cy + 52;

            // COLUMN 1: PILOT DOSSIER & CALLSIGN
            draw_set_color(make_color_rgb(12, 16, 24));
            draw_rectangle(_cx, _col_y, _cx + _col1_w, _col_y + _col_h, false);
            draw_set_color(make_color_rgb(45, 80, 120));
            draw_rectangle(_cx, _col_y, _cx + _col1_w, _col_y + _col_h, true);

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_cx + 16, _col_y + 12, "== COMMANDER SCRAPPER DOSSIER ==");

            // Portrait Canvas
            var _p_size = 110;
            var _px = _cx + 16;
            var _py = _col_y + 36;
            draw_set_color(make_color_rgb(18, 28, 42));
            draw_rectangle(_px, _py, _px + _p_size, _py + _p_size, false);
            if (sprite_exists(_p_cur)) {
                draw_sprite_ext(_p_cur, 0, _px, _py, _p_size / 200.0, _p_size / 200.0, 0, c_white, 1.0);
            }
            draw_set_color(make_color_rgb(0, 240, 255));
            draw_rectangle(_px, _py, _px + _p_size, _py + _p_size, true);

            // Portrait Switcher Buttons (Cycle 4 portraits)
            for (var pt = 0; pt < 4; pt++) {
                var _pt_y = _py + pt * 28;
                var _pt_x = _px + _p_size + 14;
                var _pt_w = _col1_w - (_p_size + 44);
                var _pt_sel = (q_portrait_idx == pt);
                var _pt_hov = (_mx >= _pt_x && _mx <= _pt_x + _pt_w && _my >= _pt_y && _my <= _pt_y + 24);
                if (_pt_hov && _click) {
                    q_portrait_idx = pt;
                    scr_audio_play_ui("click");
                }
                scr_draw_snes_button(_pt_x, _pt_y, _pt_w, 24, _port_labels[pt], _pt_hov || _pt_sel, _pt_sel, _pt_sel ? make_color_rgb(60, 240, 140) : make_color_rgb(160, 190, 220));
            }

            // Callsign Cycler Box
            var _cs_y = _py + _p_size + 18;
            draw_set_color(make_color_rgb(180, 210, 240));
            draw_text(_cx + 16, _cs_y, "REGISTERED CALLSIGN:");

            var _prev_hov = (_mx >= _cx + 16 && _mx <= _cx + 56 && _my >= _cs_y + 20 && _my <= _cs_y + 50);
            if (_prev_hov && _click) {
                q_callsign_idx = (q_callsign_idx - 1 + array_length(q_callsigns)) % array_length(q_callsigns);
                scr_audio_play_ui("click");
            }
            scr_draw_snes_button(_cx + 16, _cs_y + 20, 40, 30, "<", _prev_hov, false, c_white);

            draw_set_color(make_color_rgb(18, 30, 46));
            draw_rectangle(_cx + 62, _cs_y + 20, _cx + _col1_w - 62, _cs_y + 50, false);
            draw_set_color(make_color_rgb(0, 240, 255));
            draw_rectangle(_cx + 62, _cs_y + 20, _cx + _col1_w - 62, _cs_y + 50, true);
            draw_set_color(make_color_rgb(255, 230, 100));
            draw_text_transformed(_cx + 74, _cs_y + 26, "[" + _cur_callsign + "]", 1.05, 1.05, 0);

            var _nxt_hov = (_mx >= _cx + _col1_w - 56 && _mx <= _cx + _col1_w - 16 && _my >= _cs_y + 20 && _my <= _cs_y + 50);
            if (_nxt_hov && _click) {
                q_callsign_idx = (q_callsign_idx + 1) % array_length(q_callsigns);
                scr_audio_play_ui("click");
            }
            scr_draw_snes_button(_cx + _col1_w - 56, _cs_y + 20, 40, 30, ">", _nxt_hov, false, c_white);

            draw_set_color(make_color_rgb(140, 180, 215));
            draw_text_transformed(_cx + 16, _cs_y + 64, "ORIGIN: " + _past_titles[q_choice_past], 0.78, 0.78, 0);

            // COLUMN 2: PILOT ATTRIBUTES, SIGNATURE PERK & PROTOTYPE ASSET
            draw_set_color(make_color_rgb(12, 16, 24));
            draw_rectangle(_col2_x, _col_y, _col2_x + _col2_w, _col_y + _col_h, false);
            draw_set_color(make_color_rgb(45, 80, 120));
            draw_rectangle(_col2_x, _col_y, _col2_x + _col2_w, _col_y + _col_h, true);

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text(_col2_x + 16, _col_y + 12, "== PILOT ATTRIBUTES & SIGNATURE PERK ==");

            // Calculate live attributes
            var _gun = 40; var _eva = 40; var _mel = 40; var _eng = 40;
            if (q_choice_past == 0) { _gun += 15; _eva -= 5; }
            else if (q_choice_past == 1) { _eva += 15; _eng += 5; }
            else if (q_choice_past == 2) { _gun += 10; _eng += 10; }
            else { _mel += 10; _eng += 15; }
            if (q_choice_rig == 0) { _gun += 10; _mel += 10; }
            else if (q_choice_rig == 1) { _eva += 15; _gun += 5; }
            else if (q_choice_rig == 2) { _gun += 20; _mel -= 5; }
            else { _mel += 15; _eng += 10; }

            // 4 Core Attribute Readouts
            var _att_y = _col_y + 36;
            var _att_w = floor((_col2_w - 48) / 2);
            
            // Gunnery
            draw_set_color(make_color_rgb(18, 28, 44));
            draw_rectangle(_col2_x + 16, _att_y, _col2_x + 16 + _att_w, _att_y + 32, false);
            draw_set_color(make_color_rgb(0, 190, 255));
            draw_rectangle(_col2_x + 16, _att_y, _col2_x + 16 + _att_w, _att_y + 32, true);
            draw_text_transformed(_col2_x + 22, _att_y + 8, "GUNNERY: " + string(_gun) + " / 100", 0.78, 0.78, 0);

            // Evasion
            draw_set_color(make_color_rgb(18, 28, 44));
            draw_rectangle(_col2_x + 24 + _att_w, _att_y, _col2_x + 24 + _att_w * 2, _att_y + 32, false);
            draw_set_color(make_color_rgb(80, 240, 160));
            draw_rectangle(_col2_x + 24 + _att_w, _att_y, _col2_x + 24 + _att_w * 2, _att_y + 32, true);
            draw_text_transformed(_col2_x + 30 + _att_w, _att_y + 8, "EVASION: " + string(_eva) + " / 100", 0.78, 0.78, 0);

            // Melee
            draw_set_color(make_color_rgb(18, 28, 44));
            draw_rectangle(_col2_x + 16, _att_y + 38, _col2_x + 16 + _att_w, _att_y + 70, false);
            draw_set_color(make_color_rgb(255, 140, 90));
            draw_rectangle(_col2_x + 16, _att_y + 38, _col2_x + 16 + _att_w, _att_y + 70, true);
            draw_text_transformed(_col2_x + 22, _att_y + 46, "MELEE: " + string(_mel) + " / 100", 0.78, 0.78, 0);

            // Engineering
            draw_set_color(make_color_rgb(18, 28, 44));
            draw_rectangle(_col2_x + 24 + _att_w, _att_y + 38, _col2_x + 24 + _att_w * 2, _att_y + 70, false);
            draw_set_color(make_color_rgb(220, 140, 255));
            draw_rectangle(_col2_x + 24 + _att_w, _att_y + 38, _col2_x + 24 + _att_w * 2, _att_y + 70, true);
            draw_text_transformed(_col2_x + 30 + _att_w, _att_y + 46, "ENGINEERING: " + string(_eng) + " / 100", 0.78, 0.78, 0);

            // Signature Perk Box
            var _pk_y = _att_y + 78;
            var _perk_names = ["Point-Blank Specialist", "Chaff Decoy", "Smuggler Contacts", "Scrapper's Eye"];
            var _perk_descs = [
                "+20% Close-Range Kinetic DMG and instant Melee Counter-Attack opportunity.",
                "+25% Evasion vs guided missiles and +1 free thruster dash AP per round.",
                "+15% Sell Value on salvaged components, Black Market trade unlocked, +15,000 Cr upfront.",
                "+25% Battlefield Salvage and raw ore recovery from wrecks, -20% Repair costs."
            ];

            draw_set_color(make_color_rgb(26, 38, 24));
            draw_rectangle(_col2_x + 16, _pk_y, _col2_x + _col2_w - 16, _pk_y + 68, false);
            draw_set_color(make_color_rgb(60, 240, 140));
            draw_rectangle(_col2_x + 16, _pk_y, _col2_x + _col2_w - 16, _pk_y + 68, true);

            draw_set_color(make_color_rgb(255, 230, 100));
            draw_text_transformed(_col2_x + 24, _pk_y + 8, "[* SIGNATURE PERK: " + _perk_names[q_choice_code] + " *]", 0.88, 0.88, 0);
            draw_set_color(make_color_rgb(220, 245, 255));
            draw_text_ext_transformed(_col2_x + 24, _pk_y + 28, _perk_descs[q_choice_code], 16, floor((_col2_w - 48) / 0.78), 0.78, 0.78, 0);

            // Pre-War Relic Target Box (GHA-00 Genesis Prototype)
            var _rel_y = _pk_y + 76;
            draw_set_color(make_color_rgb(18, 24, 38));
            draw_rectangle(_col2_x + 16, _rel_y, _col2_x + _col2_w - 16, _rel_y + 115, false);
            draw_set_color(make_color_rgb(0, 210, 255));
            draw_rectangle(_col2_x + 16, _rel_y, _col2_x + _col2_w - 16, _rel_y + 115, true);

            var _ms_spr = spr_ms_custom_biped_heavy_idle;
            if (sprite_exists(_ms_spr)) {
                draw_sprite_ext(_ms_spr, 0, _col2_x + 60, _rel_y + 90, 0.85, 0.85, 0, c_white, 1.0);
            }
            draw_set_color(make_color_rgb(255, 220, 90));
            draw_text_transformed(_col2_x + 120, _rel_y + 10, "TARGET ASSET: GHA-00 GENESIS PROTOTYPE", 0.88, 0.88, 0);
            draw_set_color(make_color_rgb(160, 200, 235));
            draw_text_ext_transformed(_col2_x + 120, _rel_y + 30, "The first humanoid Mobile Suit ever constructed. Resting inside Hephaestus Vault Bay 1. Armed with 120mm Proto-Rail Vulcan, Beam Rifle, Plasma Saber, and VLS Missiles.", 16, floor((_col2_w - 140) / 0.76), 0.76, 0.76, 0);
            draw_set_color(make_color_rgb(100, 255, 140));
            draw_text_transformed(_col2_x + 120, _rel_y + 90, "INITIAL SALVAGE FUNDS: " + string((q_choice_code == 2) ? 65000 : 50000) + " Cr", 0.74, 0.74, 0);
        }

        // =====================================================================
        // BOTTOM NAVIGATION BUTTONS
        // =====================================================================
        // Previous Button
        var _back_w = 210;
        var _back_hov = (_mx >= _cx && _mx <= _cx + _back_w && _my >= _nav_y2 && _my <= _nav_y2 + 38);
        if (_back_hov && _click) {
            if (q_step == 0) {
                intro_page = 0;
            } else {
                q_step--;
            }
            scr_audio_play_ui("click");
        }
        var _back_txt = (q_step == 0) ? "< SITUATION BRIEFING" : "< PREVIOUS QUESTION";
        scr_draw_snes_button(_cx, _nav_y2, _back_w, 38, _back_txt, _back_hov, false, make_color_rgb(150, 180, 210));

        // Next / Confirm Button
        var _next_w = (q_step == 4) ? 480 : 260;
        var _next_x = _mx0 + _mw - _next_w - 32;
        var _next_hov = (_mx >= _next_x && _mx <= _next_x + _next_w && _my >= _nav_y2 && _my <= _nav_y2 + 38);

        if (_next_hov && _click) {
            if (q_step < 4) {
                q_step++;
                scr_audio_play_ui("click");
            } else {
                // Confirm Origin & Trigger Pirate Trap Encounter
                var _p_port = (q_portrait_idx == 0) ? spr_portrait_commander_male : ((q_portrait_idx == 1) ? spr_portrait_commander_female : ((q_portrait_idx == 2) ? spr_portrait_null07 : spr_portrait_cruz));
                var _p_call = q_callsigns[q_callsign_idx];

                if (instance_exists(obj_GameManager)) {
                    obj_GameManager.apply_salvager_origin(q_choice_past, q_choice_rig, q_choice_code, q_choice_beacon, _p_port, _p_call);
                }
                intro_active = false;
                show_commander_modal = false;
                _raw_click = false;
                scr_audio_play_ui("confirm");
                scr_vn_start_episode("ep_00_pirate_trap");
            }
        }
        var _next_txt = (q_step == 4) ? ">> COMMIT TO BOARDING BURN // ENTER AIRLOCK >>" : "NEXT QUESTION >>";
        var _next_col = (q_step == 4) ? make_color_rgb(60, 240, 140) : make_color_rgb(0, 240, 255);
        scr_draw_snes_button(_next_x, _nav_y2, _next_w, 38, _next_txt, _next_hov, false, _next_col);
    }
}

// =========================================================================
// OPERATION GROUNDWORK // CADRE TACTICAL WIRE (TUTORIAL DIRECTIVES - DOC 50)
// =========================================================================
var _has_cadre = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_active") && obj_GameManager.tutorial_active && !obj_GameManager.has_completed_tutorial && !intro_active && !show_commander_modal);

if (_has_cadre) {
    var _cd_x = 16;
    var _cd_y = 732;
    var _cd_w = _gw - 32;
    var _cd_h = 28;

    // Dark Panel Bezel
    draw_set_color(make_color_rgb(14, 18, 26));
    draw_rectangle(_cd_x + _sx, _cd_y + _sy, _cd_x + _cd_w + _sx, _cd_y + _cd_h + _sy, false);
    draw_set_color(make_color_rgb(255, 180, 40));
    draw_rectangle(_cd_x + _sx, _cd_y + _sy, _cd_x + _cd_w + _sx, _cd_y + _cd_h + _sy, true);

    // Glowing Amber Beacon
    var _beacon_pulse = 0.6 + 0.4 * sin(current_time * 0.008);
    draw_set_color(make_color_rgb(255, floor(140 + 80 * _beacon_pulse), 40));
    draw_rectangle(_cd_x + 4 + _sx, _cd_y + 5 + _sy, _cd_x + 12 + _sx, _cd_y + _cd_h - 5 + _sy, false);

    var _t_step = obj_GameManager.tutorial_step;
    var _step_badge = "[FORGE OS // STEP " + string(_t_step) + "/4]";
    var _step_msg = "";
    
    if (_t_step == 1) {
        _step_badge = "[FORGE OS 1/4: COLD-START CRUCIBLE]";
        _step_msg = "> Open [3] R&D FORGE -> Load 2x Tungsten + 1x Silica -> Heat 2425C (2200-2500C) -> COOK & QUENCH.";
    } else if (_t_step == 2) {
        _step_badge = "[FORGE OS 2/4: ASSEMBLE FIRST BIPED]";
        _step_msg = "> Open [2] HANGAR -> [2. MECH BUILDER] -> Forge humanity's very first Mobile Suit!";
    } else if (_t_step == 3) {
        _step_badge = "[FORGE OS 3/4: SYNDICATE BOARDERS!]";
        _step_msg = "> 3 Era-0 Raiders breaching outer dockyard apron! Deploy your solo prototype now ->";
    } else if (_t_step == 4) {
        _step_badge = "[FORGE OS 4/4: FIRST ERA-0 TRIAL]";
        _step_msg = "> Combat feed leaked! Superpowers demand a live trial -- pick your first Patron ->";
    } else if (_t_step >= 5) {
        _step_badge = "[SANDBOX UNLOCKED]";
        _step_msg = "> All decks and sectors are now under your command.";
    }

    var _badge_sc = 0.78;
    var _badge_w = ceil(string_width(_step_badge) * _badge_sc);
    draw_set_color(make_color_rgb(255, 215, 60));
    draw_text_transformed(_cd_x + 18 + _sx, _cd_y + 6 + _sy, _step_badge, _badge_sc, _badge_sc, 0);

    var _msg_x = _cd_x + 18 + _badge_w + 14;
    var _sk_w = 112;
    var _sk_x = _cd_x + _cd_w - _sk_w - 8;
    var _cta_reserve = (_t_step == 3) ? 182 : ((_t_step == 4) ? 268 : 0);
    var _max_msg_w = max(120, _sk_x - _cta_reserve - _msg_x - 10);
    var _msg_sc = min(0.76, _max_msg_w / max(1, string_width(_step_msg)));
    draw_set_color(make_color_rgb(230, 240, 255));
    draw_text_transformed(_msg_x + _sx, _cd_y + 6 + _sy, _step_msg, _msg_sc, _msg_sc, 0);

    // Beat 3 Action CTA: 1-Click [REPEL BOARDERS >>] Solo Maiden Defense!
    if (_t_step == 3) {
        var _bd_x = _sk_x - 178;
        var _bd_hov = (_mx >= _bd_x && _mx <= _bd_x + 170 && _my >= _cd_y + 3 && _my <= _cd_y + 25);
        if (_bd_hov && _click) {
            if (array_length(obj_GameManager.selected_sortie_indices) == 0 && array_length(obj_GameManager.inventory.deployable_mechs) > 0) {
                obj_GameManager.selected_sortie_indices = [0];
            }
            obj_GameManager.active_combat_context = {
                sector_id: "space_kepler_haven",
                sector_name: "USN-X HEPHAESTUS // OUTER DOCKYARD APRON",
                region: "SPACE",
                subregion: "ORBITAL DEBRIS BELT",
                controlling_faction: "faction_c",
                defense_rating: 15,
                garrison_unit: "Syndicate Boarding Wing",
                is_invasion: false,
                is_boarding_defense: true,
                mission_objective: "ELIMINATE"
            };
            scr_audio_play_ui("confirm");
            if (room_exists(rm_combat)) room_goto(rm_combat);
        }
        scr_draw_snes_button(_bd_x, _cd_y + 3, 170, 22, ">> REPEL BOARDERS <<", _bd_hov, false, make_color_rgb(255, 110, 75));
    }
    // Beat 4 Action CTA: Pick First Superpower Patron for Era-0 Trial!
    else if (_t_step == 4) {
        var _pat_btns = [
            { fid: "faction_a", lbl: "TERRAN",   col: make_color_rgb(115, 190, 255) },
            { fid: "faction_b", lbl: "COLONY",   col: make_color_rgb(105, 240, 190) },
            { fid: "faction_d", lbl: "ZAIBATSU", col: make_color_rgb(205, 160, 255) }
        ];
        for (var _pbi = 0; _pbi < 3; _pbi++) {
            var _pbx = _sk_x - 264 + _pbi * 86;
            var _pb_hov = (_mx >= _pbx && _mx <= _pbx + 82 && _my >= _cd_y + 3 && _my <= _cd_y + 25);
            if (_pb_hov && _click) {
                var _fm_m = (array_length(obj_GameManager.inventory.deployable_mechs) > 0) ? obj_GameManager.inventory.deployable_mechs[0] : undefined;
                var _p_sm = is_struct(_fm_m) ? {
                    mech_name: string(variable_struct_get(_fm_m, "name") ?? "MS-01 Prototype"),
                    grade: string(variable_struct_get(_fm_m, "quality_grade") ?? "A"),
                    mech_spr: variable_struct_get(_fm_m, "sprite_asset") ?? spr_ms_pmc_aegis_visor,
                    mech_col: variable_struct_get(_fm_m, "custom_paint_color") ?? c_white,
                    alloy_id: string(variable_struct_get(_fm_m, "alloy_id") ?? "alloy_vanguard_comp"),
                    alloy_name: string(variable_struct_get(_fm_m, "alloy_name") ?? "Vanguard Composite"),
                    final_hull: variable_struct_get(_fm_m, "max_hp") ?? 780,
                    final_spd: variable_struct_get(_fm_m, "speed_rating") ?? 62,
                    final_dmg: variable_struct_get(_fm_m, "weapon_damage") ?? 125,
                    final_ap: variable_struct_get(_fm_m, "max_ap") ?? 8,
                    final_acc: 90,
                    pedigree_bonus: 4
                } : { mech_name: "MS-01 Hephaestus", grade: "A", mech_spr: spr_ms_pmc_aegis_visor, mech_col: c_white, alloy_name: "Vanguard Composite", final_hull: 780, final_spd: 62, final_dmg: 125, final_ap: 8, final_acc: 90, pedigree_bonus: 4 };
                start_military_trial_showcase(_pat_btns[_pbi].fid, _p_sm);
            }
            scr_draw_snes_button(_pbx, _cd_y + 3, 82, 22, _pat_btns[_pbi].lbl, _pb_hov, false, _pat_btns[_pbi].col);
        }
    }

    // Skip Tutorial Button (Comfortably padded inside container)
    var _sk_y = _cd_y + 3;
    var _sk_hov = (_mx >= _sk_x && _mx <= _sk_x + _sk_w && _my >= _sk_y && _my <= _sk_y + 22);
    if (_sk_hov && _click) {
        obj_GameManager.skip_tutorial();
    }
    scr_draw_snes_button(_sk_x, _sk_y, _sk_w, 22, "SKIP GUIDE", _sk_hov, false, make_color_rgb(200, 150, 100));
}

// =========================================================================
// BOTTOM GALACTIC INTEL WIRE (TICKER)
// =========================================================================
if (!_has_cadre && !intro_active && !show_commander_modal && !scr_vn_is_active()) {
    var _tick_x = 16;
    var _tick_y = 732;
    var _tick_w = _gw - 32;
    var _tick_h = 28;

    draw_set_color(make_color_rgb(8, 12, 18));
    draw_rectangle(_tick_x + _sx, _tick_y + _sy, _tick_x + _tick_w + _sx, _tick_y + _tick_h + _sy, false);
    draw_set_color(make_color_rgb(30, 54, 82));
    draw_rectangle(_tick_x + _sx, _tick_y + _sy, _tick_x + _tick_w + _sx, _tick_y + _tick_h + _sy, true);

    // Glowing Signal Light
    draw_set_color(make_color_rgb(0, 240, 255));
    draw_rectangle(_tick_x + 4 + _sx, _tick_y + 5 + _sy, _tick_x + 12 + _sx, _tick_y + _tick_h - 5 + _sy, false);

    draw_set_color(make_color_rgb(255, 210, 90));
    draw_text_transformed(_tick_x + 18 + _sx, _tick_y + 5 + _sy, "GALACTIC INTEL WIRE //", 0.80, 0.80, 0);

    draw_set_color(make_color_rgb(200, 230, 255));
    var _wire_s = string(alerts_feed[alert_index]);
    var _wire_sc = min(0.80, (_tick_w - 196) / max(1, string_width(_wire_s)));
    draw_text_transformed(_tick_x + 180 + _sx, _tick_y + 5 + _sy, _wire_s, _wire_sc, _wire_sc, 0);
}
} // end if (!title_screen_active)


// =========================================================================
// 7B. DEDICATED MAIN TITLE SCREEN FLOW (MILESTONE 6)
// =========================================================================
if (title_screen_active) {
    var _ts_click = (show_settings_modal || save_modal_mode != "") ? false : _raw_click;
    draw_set_color(make_color_rgb(6, 10, 16));
    draw_rectangle(0, 0, _gw, _gh, false);

    if (sprite_exists(spr_loc_hangar_bay)) {
        draw_sprite_ext(spr_loc_hangar_bay, 0, 0, 0, _gw / 1024.0, _gh / 576.0, 0, c_white, 0.34);
    }

    // Scanline tactical backdrop grid
    draw_set_color(make_color_rgb(18, 32, 50));
    for (var tgx = 0; tgx < _gw; tgx += 64) draw_line(tgx, 0, tgx, _gh);
    for (var tgy = 0; tgy < _gh; tgy += 64) draw_line(0, tgy, _gw, tgy);

    // Center Title Banner
    var _tb_w = 820;
    var _tb_h = 640;
    var _tb_x = floor((_gw - _tb_w) / 2);
    var _tb_y = floor((_gh - _tb_h) / 2);
    scr_draw_snes_panel(_tb_x, _tb_y, _tb_w, _tb_h, "IRON VANGUARD // SOVEREIGN PMC FOUNDRY COMMAND", make_color_rgb(0, 220, 255), true, 0.05);

    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(255, 215, 70));
    draw_text_transformed(_gw * 0.5, _tb_y + 38, "MECHMAKER: IRON VANGUARD", 1.9, 1.9, 0);
    draw_set_color(make_color_rgb(140, 210, 245));
    draw_text_transformed(_gw * 0.5, _tb_y + 76, "BUILD CUSTOM MECHS  |  COMMAND YOUR SQUAD  |  CONQUER THE SOLAR SYSTEM", 0.86, 0.86, 0);
    draw_set_halign(fa_left);

    var _has_save = title_has_save;

    // Module 5: 3-Preset Difficulty Selector Row on Title Screen
    var _diff_defs = [
        { id: "STORY",    lbl: "STORY (EASY)",    mult: 0.75, desc: "175k Cr +8T/+4Tri | 1.35x Pay/Salvage | -25% Enemy DMG | KIA OFF", col: make_color_rgb(90, 225, 160) },
        { id: "STANDARD", lbl: "MERCENARY (STD)", mult: 1.00, desc: "100k Cr | 1.00x Baseline Economy & Combat | Merciful Permadeath", col: make_color_rgb(0, 220, 255) },
        { id: "IRONMAN",  lbl: "ACE IRONMAN",     mult: 1.50, desc: "75k Cr | 0.80x Pay | +25% Enemy HP/DMG | +15% KIA | 1.50x Score", col: make_color_rgb(255, 110, 80) }
    ];
    var _df_y = _tb_y + 102;
    var _df_w = floor((_tb_w - 120 - 16) / 3);
    for (var di = 0; di < 3; di++) {
        var _dfx = _tb_x + 60 + di * (_df_w + 8);
        var _df_sel = (title_difficulty_idx == di);
        var _df_hov = (_mx >= _dfx && _mx <= _dfx + _df_w && _my >= _df_y && _my <= _df_y + 26);
        if (_df_hov && _ts_click) {
            title_difficulty_idx = di;
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_dfx, _df_y, _df_w, 26, _diff_defs[di].lbl, _df_hov, _df_sel, _diff_defs[di].col);
    }
    draw_set_halign(fa_center);
    draw_set_color(_diff_defs[title_difficulty_idx].col);
    draw_text_transformed(_gw * 0.5, _df_y + 30, _diff_defs[title_difficulty_idx].desc, 0.70, 0.70, 0);
    draw_set_halign(fa_left);

    // Pass N: 4 Combinable Campaign Mutator Checkboxes + Live Score Multiplier
    var _mut_defs = [
        { id: "SCARCITY_PROTOCOL", lbl: "SCARCITY (1.35x)",   mult: 1.35, col: make_color_rgb(255, 185, 70) },
        { id: "RAPID_ARMS_RACE",   lbl: "ARMS RACE (1.25x)",  mult: 1.25, col: make_color_rgb(255, 120, 90) },
        { id: "LETHAL_COCKPITS",   lbl: "LETHAL KIA (1.40x)", mult: 1.40, col: make_color_rgb(255, 85, 115) },
        { id: "SOL_SHUFFLE",       lbl: "SOL SHUFFLE (1.15x)",mult: 1.15, col: make_color_rgb(120, 225, 255) }
    ];
    var _mut_y = _df_y + 52;
    var _mut_w = floor((_tb_w - 120 - 18) / 4);
    var _live_mult = _diff_defs[title_difficulty_idx].mult;
    for (var _mui = 0; _mui < 4; _mui++) {
        var _md = _mut_defs[_mui];
        var _mux = _tb_x + 60 + _mui * (_mut_w + 6);
        var _mu_on = (array_get_index(title_selected_mutators, _md.id) != -1);
        if (_mu_on) _live_mult *= _md.mult;
        var _mu_hov = (_mx >= _mux && _mx <= _mux + _mut_w && _my >= _mut_y && _my <= _mut_y + 26);
        if (_mu_hov && _ts_click) {
            var _ex_i = array_get_index(title_selected_mutators, _md.id);
            if (_ex_i == -1) array_push(title_selected_mutators, _md.id);
            else array_delete(title_selected_mutators, _ex_i, 1);
            scr_audio_play_ui("select");
        }
        scr_draw_snes_button(_mux, _mut_y, _mut_w, 26, (_mu_on ? "[X] " : "[ ] ") + _md.lbl, _mu_hov, _mu_on, _md.col);
    }
    var _mult_str = "TOTAL SCORE MULTIPLIER: " + string_format(_live_mult, 1, 2) + "x";
    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(255, 220, 95));
    draw_text_transformed(_gw * 0.5, _mut_y + 30, _mult_str, 0.72, 0.72, 0);
    draw_set_halign(fa_left);

    // Pass N: 1-Click NG+ Legacy Inheritance Toggle (visible when legacy_vault.json exists)
    var _btn_y0 = _mut_y + 52;
    if (is_struct(legacy_vault_cache)) {
        var _ng_x = _tb_x + 60;
        var _ng_w = _tb_w - 120;
        var _ng_hov = (_mx >= _ng_x && _mx <= _ng_x + _ng_w && _my >= _btn_y0 && _my <= _btn_y0 + 30);
        if (_ng_hov && _ts_click) {
            title_ng_plus_enabled = !title_ng_plus_enabled;
            scr_audio_play_ui("confirm");
        }
        var _ng_v = variable_struct_get(legacy_vault_cache, "victories_count") ?? 0;
        var _ng_lbl = (title_ng_plus_enabled ? "[X] " : "[ ] ") + "NG+ LEGACY INHERITANCE (ALL 3 HEIRLOOMS: ANCESTRAL BP + MENTOR + 2 ALLOYS | Wins:" + string(_ng_v) + ")";
        scr_draw_snes_button(_ng_x, _btn_y0, _ng_w, 30, _ng_lbl, _ng_hov, title_ng_plus_enabled, make_color_rgb(255, 215, 75));
        _btn_y0 += 40;
    } else {
        title_ng_plus_enabled = false;
    }

    var _ts_btns = [
        { id: "NEW",      lbl: ">> NEW CAMPAIGN (" + _diff_defs[title_difficulty_idx].lbl + ") <<", col: make_color_rgb(60, 240, 140), enabled: true },
        { id: "CONTINUE", lbl: _has_save ? ">> CONTINUE / LOAD CAMPAIGN SLOT <<" : "[ NO SAVE SLOT DETECTED ]", col: _has_save ? make_color_rgb(0, 220, 255) : make_color_rgb(90, 100, 115), enabled: _has_save },
        { id: "SETTINGS", lbl: "SYSTEM SETTINGS & AUDIO MIXER", col: make_color_rgb(255, 200, 70), enabled: true },
        { id: "QUIT",     lbl: "QUIT TO DESKTOP", col: make_color_rgb(240, 90, 85), enabled: true }
    ];

    for (var bi = 0; bi < array_length(_ts_btns); bi++) {
        var _tb = _ts_btns[bi];
        var _bx = _tb_x + 110;
        var _by = _btn_y0 + bi * 56;
        var _bw = _tb_w - 220;
        var _bh = 46;
        var _bhov = (_tb.enabled && _mx >= _bx && _mx <= _bx + _bw && _my >= _by && _my <= _by + _bh);

        if (_bhov && _ts_click) {
            _raw_click = false;
            if (_tb.id == "NEW") {
                title_screen_active = false;
                show_boot_continue_modal = false;
                intro_active = false;
                show_commander_modal = false;
                salvager_intro_active = true;
                salvager_intro_slide = 0;
                if (instance_exists(obj_GameManager)) {
                    obj_GameManager.apply_campaign_difficulty(_diff_defs[title_difficulty_idx].id, true);
                    obj_GameManager.has_dismissed_title_screen = true;
                    obj_GameManager.has_completed_intro = true;
                    obj_GameManager.has_completed_dossier = true;
                    obj_GameManager.has_seen_cabin_intro = true;
                    obj_GameManager.has_seen_ep01 = true;
                    obj_GameManager.has_seen_syndicate_standdown = true;
                    obj_GameManager.tutorial_step = 1;
                    obj_GameManager.tutorial_active = true;
                    obj_GameManager.has_completed_tutorial = false;
                    // True Zero-to-Hero Salvager Start: 0 Mobile Suits until Beat 2/3!
                    if (variable_struct_exists(obj_GameManager.inventory, "deployable_mechs")) {
                        obj_GameManager.inventory.deployable_mechs = [];
                        obj_GameManager.selected_sortie_indices = [];
                    }
                    obj_GameManager.add_raw_material("mat_tungsten", 4);
                    obj_GameManager.add_raw_material("mat_silica_carb", 3);
                    // Pass N Critical Order: Mutators & NG+ Legacy AFTER deployable_mechs = [] reset!
                    if (variable_instance_exists(obj_GameManager, "apply_campaign_mutators")) {
                        obj_GameManager.apply_campaign_mutators(title_selected_mutators);
                    }
                    if (title_ng_plus_enabled && variable_instance_exists(obj_GameManager, "apply_ng_plus_legacy")) {
                        obj_GameManager.apply_ng_plus_legacy();
                    }
                    showing_victory_modal = false;
                    showing_retire_modal = false;
                    campaign_victory_shown = false;
                    campaign_endless_mode = false;
                    obj_GameManager.pending_victory_modal = false;
                    obj_GameManager.campaign_victory_shown = false;
                    obj_GameManager.campaign_endless_mode = false;
                    obj_GameManager.flagship_captured_game_over = false;
                    if (variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship)) {
                        obj_GameManager.flagship.under_siege = false;
                        obj_GameManager.flagship.siege_attacker = "";
                        obj_GameManager.flagship.siege_attacker_name = "";
                    }
                }
                if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "factions") && is_struct(obj_FactionManager.factions)) {
                    var _rst_fkeys = variable_struct_get_names(obj_FactionManager.factions);
                    for (var _rfi_rs = 0; _rfi_rs < array_length(_rst_fkeys); _rfi_rs++) {
                        var _rf_s = variable_struct_get(obj_FactionManager.factions, _rst_fkeys[_rfi_rs]);
                        if (is_struct(_rf_s)) {
                            _rf_s.offensive_broken_turns = 0;
                            _rf_s.siege_cooldown = 0;
                        }
                    }
                }
                active_tab = 0; // Drop straight onto [3] R&D FORGE after Slide 3!
                scr_audio_play_ui("confirm");
            } else if (_tb.id == "CONTINUE") {
                open_save_modal("LOAD");
                _raw_click = false;
                _click = false;
                scr_audio_play_ui("click");
            } else if (_tb.id == "SETTINGS") {
                show_settings_modal = true;
                scr_audio_play_ui("click");
            } else if (_tb.id == "QUIT") {
                game_end();
            }
        }
        scr_draw_snes_button(_bx, _by, _bw, _bh, _tb.lbl, _bhov, false, _tb.col);
    }

    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(110, 140, 175));
    draw_text_transformed(_gw * 0.5, _tb_y + _tb_h - 32, "MECHMAKER: IRON VANGUARD v1.0  |  Press [O] for Audio & Settings", 0.78, 0.78, 0);
    draw_set_halign(fa_left);
}

// 8. SYSTEM CONFIGURATION & TACTICAL AUDIO MODAL (LEAD AUDIO ENGINEER SPEC)
// =========================================================================
if (show_settings_modal) {
    _click = _raw_click;
    _down = _raw_down;
    // 1. Full Screen Backdrop Dimmer
    draw_set_alpha(0.80);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    // 2. Modal Dimensions (800x540 centered dynamically)
    var _mw = 800;
    var _mh = 540;
    var _mx0 = floor((_gw - _mw) / 2);
    var _my0 = floor((_gh - _mh) / 2);

    // Tactical SNES Border Panel
    scr_draw_snes_panel(_mx0, _my0, _mw, _mh, "TERMINAL CONFIGURATION // AUDIO & SYSTEM SETTINGS", 0, true, 0.08);

    // Clear TAC-COM // OK on header bar before drawing top-right [X] close button
    draw_set_color(make_color_rgb(12, 17, 24));
    draw_rectangle(_mx0 + _mw - 142, _my0 + 9, _mx0 + _mw - 13, _my0 + 31, false);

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
    var _tab_y = _my0 + 44;
    var _t1_w = 260;
    var _t1_hov = (_mx >= _mx0 + 24 && _mx <= _mx0 + 24 + _t1_w && _my >= _tab_y && _my <= _tab_y + 28);
    if (_t1_hov && _click) { settings_active_tab = 0; scr_audio_play_ui("tab"); }
    scr_draw_snes_button(_mx0 + 24, _tab_y, _t1_w, 28, "1. AUDIO & MUTE CONTROL", _t1_hov || (settings_active_tab == 0), (settings_active_tab == 0), (settings_active_tab == 0) ? make_color_rgb(0, 240, 255) : c_white);

    var _t2_x = _mx0 + 24 + _t1_w + 12;
    var _t2_w = 260;
    var _t2_hov = (_mx >= _t2_x && _mx <= _t2_x + _t2_w && _my >= _tab_y && _my <= _tab_y + 28);
    if (_t2_hov && _click) { settings_active_tab = 1; scr_audio_play_ui("tab"); }
    scr_draw_snes_button(_t2_x, _tab_y, _t2_w, 28, "2. DISPLAY & SHORTCUTS", _t2_hov || (settings_active_tab == 1), (settings_active_tab == 1), (settings_active_tab == 1) ? make_color_rgb(0, 240, 255) : c_white);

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

        // 1. PRIMARY MASTER MUTE HERO BUTTON
        var _hero_x = _mx0 + 24;
        var _hero_y = _tab_y + 38;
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
        draw_text(_hero_x + 24, _hero_y + 10, _is_muted ? "[!] MASTER AUDIO IS CURRENTLY MUTED (DEFAULT)" : "[+] MASTER AUDIO IS ACTIVE & OPERATIONAL");
        draw_set_color(c_white);
        draw_text(_hero_x + 24, _hero_y + 30, _is_muted ? ">> CLICK HERE TO UNMUTE ALL AUDIO CHANNELS (Or press [M] on keyboard) <<" : ">> CLICK HERE TO MUTE ALL AUDIO (Silent Running Mode) <<");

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
        scr_draw_snes_button(_ts_x, _sm_y, _ts_w, 26, "TEST WEAPON SFX", _ts_hov, false, make_color_rgb(100, 220, 255));
        draw_set_color(make_color_rgb(150, 180, 210));
        draw_text(_ts_x + _ts_w + 14, _ch3_y + 44, "Mechanical hydraulics, beam discharge, plasma venting.");
    }

    // =====================================================================
    // TAB 1: DISPLAY SETTINGS & SHORTCUTS REFERENCE
    // =====================================================================
    else if (settings_active_tab == 1) {
        var _dsp_x = _mx0 + 24;
        var _dsp_y = _tab_y + 40;
        var _dsp_w = _mw - 48;
        var _gs_cfg = (variable_global_exists("game_settings") && is_struct(global.game_settings)) ? global.game_settings : scr_load_settings();

        // Visual Options Card (148px tall for two clean control rows)
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_dsp_x, _dsp_y, _dsp_x + _dsp_w, _dsp_y + 148, false);
        draw_set_color(make_color_rgb(32, 54, 82));
        draw_rectangle(_dsp_x, _dsp_y, _dsp_x + _dsp_w, _dsp_y + 148, true);

        draw_set_color(make_color_rgb(100, 210, 255));
        draw_text(_dsp_x + 14, _dsp_y + 12, "TACTICAL DISPLAY & VISUAL FILTER CONFIGURATION:");

        // Row 1: CRT Scanline Toggle + Screen Shake Toggle
        var _crt_w = 260;
        var _crt_hov = (_mx >= _dsp_x + 14 && _mx <= _dsp_x + 14 + _crt_w && _my >= _dsp_y + 38 && _my <= _dsp_y + 68);
        if (_crt_hov && _click) {
            settings_crt_scanlines = !settings_crt_scanlines;
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_dsp_x + 14, _dsp_y + 38, _crt_w, 30, settings_crt_scanlines ? "[+] CRT SCANLINES: ON" : "[X] CRT SCANLINES: OFF", _crt_hov, settings_crt_scanlines, settings_crt_scanlines ? make_color_rgb(0, 240, 140) : make_color_rgb(220, 100, 100));

        var _shk_x = _dsp_x + 14 + _crt_w + 16;
        var _shk_w = 260;
        var _shk_hov = (_mx >= _shk_x && _mx <= _shk_x + _shk_w && _my >= _dsp_y + 38 && _my <= _dsp_y + 68);
        if (_shk_hov && _click) {
            settings_screen_shake = !settings_screen_shake;
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_shk_x, _dsp_y + 38, _shk_w, 30, settings_screen_shake ? "[+] SCREEN SHAKE: ON" : "[X] SCREEN SHAKE: OFF", _shk_hov, settings_screen_shake, settings_screen_shake ? make_color_rgb(0, 240, 140) : make_color_rgb(220, 100, 100));

        // Row 2: Persistent Settings (Fullscreen, Combat Speed, 2D Duel Clashes)
        var _r2_y = _dsp_y + 76;
        var _r2_w = 232;
        var _fs_on = variable_struct_get(_gs_cfg, "fullscreen") ?? false;
        var _fs_hov = (_mx >= _dsp_x + 14 && _mx <= _dsp_x + 14 + _r2_w && _my >= _r2_y && _my <= _r2_y + 30);
        if (_fs_hov && _click) {
            var _next_fs_btn = !_fs_on;
            scr_save_settings({ fullscreen: _next_fs_btn });
            scr_apply_settings();
            last_win_w = -1;
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_dsp_x + 14, _r2_y, _r2_w, 30, _fs_on ? "FULLSCREEN: ON" : "FULLSCREEN: OFF", _fs_hov, _fs_on, _fs_on ? make_color_rgb(0, 240, 140) : make_color_rgb(160, 195, 225));

        var _cs_x = _dsp_x + 14 + _r2_w + 14;
        var _cs_val = variable_struct_get(_gs_cfg, "combat_speed") ?? 1.0;
        var _cs_lbl = (_cs_val >= 1.75) ? "2.0x" : ((_cs_val >= 1.25) ? "1.5x" : "1.0x");
        var _cs_hov = (_mx >= _cs_x && _mx <= _cs_x + _r2_w && _my >= _r2_y && _my <= _r2_y + 30);
        if (_cs_hov && _click) {
            var _next_cs = (_cs_val < 1.25) ? 1.5 : ((_cs_val < 1.75) ? 2.0 : 1.0);
            scr_save_settings({ combat_speed: _next_cs });
            scr_apply_settings();
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_cs_x, _r2_y, _r2_w, 30, "COMBAT SPEED: " + _cs_lbl, _cs_hov, (_cs_val > 1.05), make_color_rgb(100, 220, 255));

        var _du_x = _cs_x + _r2_w + 14;
        var _du_on = variable_struct_get(_gs_cfg, "duels_enabled") ?? true;
        var _du_hov = (_mx >= _du_x && _mx <= _du_x + _r2_w && _my >= _r2_y && _my <= _r2_y + 30);
        if (_du_hov && _click) {
            var _next_du = !_du_on;
            scr_save_settings({ duels_enabled: _next_du });
            scr_apply_settings();
            scr_audio_play_ui("click");
        }
        scr_draw_snes_button(_du_x, _r2_y, _r2_w, 30, _du_on ? "2D DUEL CLASHES: ON" : "2D DUEL CLASHES: OFF", _du_hov, _du_on, _du_on ? make_color_rgb(0, 240, 140) : make_color_rgb(220, 140, 80));

        draw_set_color(make_color_rgb(150, 180, 210));
        var _crt_desc_hq = "Display filters, fullscreen [F11], combat animation speed, and 2D duel stage toggles (saved to settings.json).";
        var _crt_sc_hq = min(0.80, (_dsp_w - 28) / max(1, string_width(_crt_desc_hq)));
        draw_text_transformed(_dsp_x + 14, _dsp_y + 116, _crt_desc_hq, _crt_sc_hq, _crt_sc_hq, 0);

        // Tactical Keyboard Shortcuts Cheatsheet Card
        var _kb_y = _dsp_y + 158;
        var _kb_h = 172;
        draw_set_color(make_color_rgb(12, 18, 28));
        draw_rectangle(_dsp_x, _kb_y, _dsp_x + _dsp_w, _kb_y + _kb_h, false);
        draw_set_color(make_color_rgb(32, 54, 82));
        draw_rectangle(_dsp_x, _kb_y, _dsp_x + _dsp_w, _kb_y + _kb_h, true);

        draw_set_color(make_color_rgb(255, 220, 90));
        draw_text(_dsp_x + 14, _kb_y + 12, "TACTICAL HOTKEYS & RAPID COMMAND SHORTCUTS:");

        var _shortcuts = [
            { key: "[M]", desc: "Toggle Master Audio Mute (Instant on/off anytime)" },
            { key: "[O]", desc: "Open / Close this System Settings & Audio Window" },
            { key: "[F11]", desc: "Toggle Fullscreen / Windowed mode (Alt+Enter)" },
            { key: "[F5]", desc: "Quick Save game state to local persistent memory" },
            { key: "[F9]", desc: "Quick Load last saved PMC career state" },
            { key: "[1 - 6]", desc: "Switch HQ Decks (1:War Map .. 6:Pilots)" },
            { key: "[L]", desc: "Open Turn Ledger & Transaction Briefing modal" },
            { key: "[?] / [F1]", desc: "Access the Field Manual & Tutorial Codex" }
        ];

        for (var ki = 0; ki < array_length(_shortcuts); ki++) {
            var _sc = _shortcuts[ki];
            var _row = ki % 4;
            var _col = floor(ki / 4);
            var _rx = _dsp_x + 18 + _col * 366;
            var _ry = _kb_y + 38 + _row * 32;

            draw_set_color(make_color_rgb(100, 220, 255));
            draw_text_transformed(_rx, _ry, _sc.key, 0.80, 0.80, 0);
            draw_set_color(make_color_rgb(200, 220, 240));
            var _dsc_hq = min(0.76, 258 / max(1, string_width(_sc.desc)));
            draw_text_transformed(_rx + 96, _ry + 1, _sc.desc, _dsc_hq, _dsc_hq, 0);
        }
    }

    // =====================================================================
    // BOTTOM CLOSE / CONFIRM BUTTON
    // =====================================================================
    var _btn_close_w = 260;
    var _btn_close_h = 38;
    var _btn_close_x = _mx0 + floor((_mw - _btn_close_w) / 2);
    var _btn_close_y = _my0 + _mh - 52;
    var _bc_hov = (_mx >= _btn_close_x && _mx <= _btn_close_x + _btn_close_w && _my >= _btn_close_y && _my <= _btn_close_y + _btn_close_h);

    if (_bc_hov && _click) {
        show_settings_modal = false;
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_btn_close_x, _btn_close_y, _btn_close_w, _btn_close_h, ">> CLOSE SETTINGS <<", _bc_hov, false, make_color_rgb(60, 240, 140));
}

// =========================================================================
// RETRO 16-BIT VISUAL NOVEL WAR ROOM EPISODE ENGINE OVERLAY (DOC 51)
// =========================================================================
if (scr_vn_is_active() && !title_screen_active) {
    var _vn_click = (show_settings_modal || show_boot_continue_modal) ? false : _raw_click;
    scr_vn_draw(_mx, _my, _vn_click);
}

// =========================================================================
// BOOT CONTINUE / NEW CAMPAIGN MODAL (C2)
// =========================================================================
if (show_boot_continue_modal && !title_screen_active) {
    draw_set_color(c_black);
    draw_set_alpha(0.78);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _bw = 500;
    var _bh = 220;
    var _bx0 = floor((_gw - _bw) * 0.5);
    var _by0 = floor((_gh - _bh) * 0.5);
    scr_draw_snes_panel(_bx0, _by0, _bw, _bh, "SAVED CAMPAIGN DETECTED", make_color_rgb(100, 220, 255), true);

    draw_set_color(c_white);
    draw_text_ext(_bx0 + 24, _by0 + 46, "A saved campaign (Slot 1) was found. Would you like to continue your campaign or start a new game?", 18, _bw - 48);

    var _cont_hov = (_mx >= _bx0 + 24 && _mx <= _bx0 + 242 && _my >= _by0 + 144 && _my <= _by0 + 186);
    var _new_hov  = (_mx >= _bx0 + 258 && _mx <= _bx0 + 476 && _my >= _by0 + 144 && _my <= _by0 + 186);
    if (_cont_hov && _raw_click) {
        if (scr_load_game()) {
            intro_active = false;
            show_commander_modal = false;
            if (scr_vn_is_active()) scr_vn_close();
        }
        show_boot_continue_modal = false;
    }
    if (_new_hov && _raw_click) {
        show_boot_continue_modal = false;
        showing_victory_modal = false;
        showing_retire_modal = false;
        campaign_victory_shown = false;
        campaign_endless_mode = false;
        if (instance_exists(obj_GameManager)) {
            obj_GameManager.pending_victory_modal = false;
            obj_GameManager.campaign_victory_shown = false;
            obj_GameManager.campaign_endless_mode = false;
            obj_GameManager.flagship_captured_game_over = false;
            if (variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship)) {
                obj_GameManager.flagship.under_siege = false;
                obj_GameManager.flagship.siege_attacker = "";
                obj_GameManager.flagship.siege_attacker_name = "";
            }
        }
        if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "factions") && is_struct(obj_FactionManager.factions)) {
            var _bc_fkeys = variable_struct_get_names(obj_FactionManager.factions);
            for (var _bfi_rs = 0; _bfi_rs < array_length(_bc_fkeys); _bfi_rs++) {
                var _bf_s = variable_struct_get(obj_FactionManager.factions, _bc_fkeys[_bfi_rs]);
                if (is_struct(_bf_s)) {
                    _bf_s.offensive_broken_turns = 0;
                    _bf_s.siege_cooldown = 0;
                }
            }
        }
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_bx0 + 24, _by0 + 144, 218, 42, ">> CONTINUE SAVED <<", _cont_hov, false, make_color_rgb(80, 230, 140));
    scr_draw_snes_button(_bx0 + 258, _by0 + 144, 218, 42, "[NEW CAMPAIGN]", _new_hov, false, make_color_rgb(240, 170, 60));
}

// =========================================================================
// FRONTLINE SECTOR COUNTER-OFFENSIVE DEFENSE MODAL (D1)
// =========================================================================
if (instance_exists(obj_GameManager) && !is_undefined(obj_GameManager.pending_sector_defense) && !show_boot_continue_modal && !scr_vn_is_active() && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _sd = obj_GameManager.pending_sector_defense;
    draw_set_color(c_black);
    draw_set_alpha(0.75);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _dw = 560;
    var _dh = 240;
    var _dx0 = floor((_gw - _dw) * 0.5);
    var _dy0 = floor((_gh - _dh) * 0.5);
    scr_draw_snes_panel(_dx0, _dy0, _dw, _dh, "FRONTLINE COUNTER-OFFENSIVE ALERT!", make_color_rgb(255, 80, 70), true);

    draw_set_color(make_color_rgb(255, 220, 100));
    draw_text(_dx0 + 24, _dy0 + 44, "HOSTILE VANGUARD ADVANCING ON: " + string_upper(_sd.sector_name));
    draw_set_color(c_white);
    draw_text_ext(_dx0 + 24, _dy0 + 70, "Enemy mobile suits from adjacent hostile territory are breaching your perimeter! Deploy your squad to defend the sector or authorize emergency fortification.", 18, _dw - 48);

    var _def_m_hov = (_mx >= _dx0 + 24 && _mx <= _dx0 + 290 && _my >= _dy0 + 170 && _my <= _dy0 + 212);
    var _def_a_hov = (_mx >= _dx0 + 306 && _mx <= _dx0 + 536 && _my >= _dy0 + 170 && _my <= _dy0 + 212);
    if (_def_m_hov && _raw_click && room_exists(rm_combat)) {
        obj_GameManager.active_combat_context = {
            sector_id: _sd.sector_id,
            sector_name: _sd.sector_name,
            region: _sd.region,
            subregion: _sd.subregion,
            controlling_faction: _sd.attacker_faction,
            defense_rating: _sd.defense_rating,
            garrison_unit: _sd.garrison_unit,
            is_invasion: false,
            origin_base_id: _sd.sector_id,
            mission_objective: variable_struct_get(_sd, "mission_objective_type") ?? (variable_struct_get(_sd, "mission_objective") ?? "ELIMINATE"),
            is_smuggler_intercept: variable_struct_get(_sd, "is_smuggler_intercept") ?? false
        };
        obj_GameManager.pending_sector_defense = undefined;
        scr_audio_play_ui("confirm");
        room_goto(rm_combat);
    }
    if (_def_a_hov && _raw_click) {
        if (obj_GameManager.spend_funds(5000)) {
            obj_GameManager.pending_sector_defense = undefined;
            scr_audio_play_ui("confirm");
            show_toast("PERIMETER FORTIFIED: Counter-offensive repulsed (-5,000 Cr)!", c_lime);
        } else {
            show_toast("INSUFFICIENT FUNDS (Requires 5,000 Cr) -- DEFEND MANUALLY!", c_red);
        }
    }
    scr_draw_snes_button(_dx0 + 24, _dy0 + 170, 266, 42, ">> DEFEND MANUALLY <<", _def_m_hov, false, make_color_rgb(255, 100, 80));
    scr_draw_snes_button(_dx0 + 306, _dy0 + 170, 230, 42, "[HOLD LINE -5k Cr]", _def_a_hov, false, make_color_rgb(80, 220, 140));
}

// =========================================================================
// PHASE E1: POST-BATTLE SALVAGE & YIELD DEBRIEF CARD MODAL
// =========================================================================
if (debrief_modal_open && !is_undefined(debrief_report) && !title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active() && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _dr = debrief_report;
    var _dwin = variable_struct_get(_dr, "is_win") ?? false;
    var _dsec = string_upper(string(variable_struct_get(_dr, "sector_name") ?? "COMBAT SECTOR"));
    var _dcr  = variable_struct_get(_dr, "credits_gained") ?? (_dwin ? 180000 : 0);
    var _dall = variable_struct_get(_dr, "alloy_gained") ?? (_dwin ? 4 : 0);
    var _dtng = variable_struct_get(_dr, "tungsten_gained") ?? (_dwin ? 25 : 0);
    var _dxp  = variable_struct_get(_dr, "xp_gained") ?? (_dwin ? 40 : 15);
    var _dkills = variable_struct_get(_dr, "enemy_kills") ?? 0;
    var _dmvp = string(variable_struct_get(_dr, "mvp_callsign") ?? "VANGUARD-1");
    var _dmvp_k = variable_struct_get(_dr, "mvp_kills") ?? 0;
    var _dlost = variable_struct_get(_dr, "lost_count") ?? 0;

    var _dmg_count = 0;
    var _rep_total_cr = 0;
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "inventory") && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs")) {
        var _dml = obj_GameManager.inventory.deployable_mechs;
        for (var di = 0; di < array_length(_dml); di++) {
            var _dm = _dml[di];
            if (is_struct(_dm)) {
                var _cpct = variable_struct_get(_dm, "current_condition_pct") ?? 1.0;
                if (_cpct < 0.99) {
                    _dmg_count++;
                    var _dpct = clamp(1.0 - _cpct, 0.01, 1.0);
                    _rep_total_cr += max(2500, floor(_dpct * 45000));
                }
            }
        }
    }

    var _db_sw = display_get_gui_width();
    var _db_sh = display_get_gui_height();
    draw_set_alpha(0.76);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _db_sw, _db_sh, false);
    draw_set_alpha(1);

    var _db_banter = variable_struct_get(debrief_report, "ace_banter") ?? "";
    var _dbw = 580;
    var _db_banter_txt = (_db_banter != "") ? ("ACE COMM // " + _db_banter) : "";
    var _db_banter_h = (_db_banter_txt != "") ? max(20, string_height_ext(_db_banter_txt, 18, _dbw - 64)) : 0;
    var _db_btn_off = (_db_banter_txt != "") ? (234 + _db_banter_h + 12) : 244;
    var _dbh = _db_btn_off + 42 + 22;
    var _dbx0 = floor((_db_sw - _dbw) * 0.5);
    var _dby0 = floor((_db_sh - _dbh) * 0.5);
    var _d_col = _dwin ? make_color_rgb(255, 215, 60) : make_color_rgb(255, 110, 90);
    var _d_hdr = _dwin ? "SORTIE DEBRIEF // TACTICAL VICTORY" : "SORTIE DEBRIEF // TACTICAL WITHDRAWAL";

    scr_draw_snes_panel(_dbx0, _dby0, _dbw, _dbh, _d_hdr, _d_col, true);

    draw_set_color(c_white);
    draw_text(_dbx0 + 24, _dby0 + 44, "THEATER SECTOR: " + _dsec);

    draw_set_color(make_color_rgb(120, 225, 255));
    draw_text(_dbx0 + 24, _dby0 + 74, "SALVAGE & COMBAT YIELD LOG:");

    draw_set_color(_dwin ? make_color_rgb(100, 255, 140) : make_color_rgb(180, 195, 210));
    draw_text(_dbx0 + 32, _dby0 + 98, "* Bounty Payout: +" + string(_dcr) + " Credits");
    draw_text(_dbx0 + 32, _dby0 + 118, "* Salvaged Alloys: +" + string(_dall) + "x Vanguard Composite Ingots");
    draw_text(_dbx0 + 32, _dby0 + 138, "* Rare Ore Recovered: +" + string(_dtng) + "x Raw Tungsten");
    draw_set_color(make_color_rgb(255, 220, 100));
    draw_text(_dbx0 + 32, _dby0 + 158, "* Active Pilot Combat XP: +" + string(_dxp) + " XP");
    draw_set_color(make_color_rgb(130, 225, 255));
    draw_text(_dbx0 + 32, _dby0 + 178, "* Squadron MVP: " + _dmvp + " (" + string(_dmvp_k) + " Kills) | Hostiles Neutralized: " + string(_dkills));

    draw_set_color(_dlost > 0 ? make_color_rgb(255, 80, 80) : (_dmg_count > 0 ? make_color_rgb(255, 165, 80) : make_color_rgb(100, 255, 140)));
    var _hull_line = (_dlost > 0)
        ? ("* CHASSIS LOST (KIA): " + string(_dlost) + " Unit(s) Destroyed | " + string(_dmg_count) + " Damaged")
        : ((_dmg_count > 0)
            ? ("* Hull Attrition: " + string(_dmg_count) + " Unit(s) Damaged (Full Repair: " + string(_rep_total_cr) + " Cr)")
            : "* Hull Attrition: All Mobile Suits at 100% Integrity");
    draw_text(_dbx0 + 32, _dby0 + 204, _hull_line);
    if (_db_banter_txt != "") {
        draw_set_color(make_color_rgb(255, 220, 110));
        draw_text_ext(_dbx0 + 32, _dby0 + 226, _db_banter_txt, 18, _dbw - 64);
    }

    var _db_by = _dby0 + _db_btn_off;
    var _raw_click_db = mouse_check_button_pressed(mb_left);
    if (_dmg_count > 0) {
        var _rep_hov = point_in_rectangle(_mx, _my, _dbx0 + 24, _db_by, _dbx0 + 354, _db_by + 42);
        var _cls_hov = point_in_rectangle(_mx, _my, _dbx0 + 368, _db_by, _dbx0 + 556, _db_by + 42);
        var _can_aff = (instance_exists(obj_GameManager) && obj_GameManager.funds >= _rep_total_cr);

        if (_rep_hov && _raw_click_db && instance_exists(obj_GameManager)) {
            if (_can_aff && obj_GameManager.spend_funds(_rep_total_cr)) {
                var _dml2 = obj_GameManager.inventory.deployable_mechs;
                for (var di2 = 0; di2 < array_length(_dml2); di2++) {
                    if (is_struct(_dml2[di2]) && (variable_struct_get(_dml2[di2], "current_condition_pct") ?? 1.0) < 0.99) {
                        _dml2[di2].current_condition_pct = 1.0;
                        _dml2[di2].status = "READY";
                    }
                }
                scr_audio_play_ui("confirm");
                show_toast("ALL DAMAGED SUITS REPAIRED (-" + string(_rep_total_cr) + " Cr)!", c_lime);
                debrief_modal_open = false;
                debrief_report = undefined;
            } else {
                scr_audio_play_ui("cancel");
                show_toast("INSUFFICIENT CREDITS (" + string(_rep_total_cr) + " Cr needed)!", c_red);
            }
        }
        if (_cls_hov && _raw_click_db) {
            scr_audio_play_ui("click");
            debrief_modal_open = false;
            debrief_report = undefined;
        }
        scr_draw_snes_button(_dbx0 + 24, _db_by, 330, 42, "[REPAIR ALL & RETURN -" + string(_rep_total_cr) + " Cr]", _rep_hov, false, _can_aff ? make_color_rgb(80, 220, 140) : make_color_rgb(160, 80, 80));
        scr_draw_snes_button(_dbx0 + 368, _db_by, 188, 42, "[RETURN TO HQ]", _cls_hov, false, make_color_rgb(120, 180, 220));
    } else {
        var _ok_bw = 240;
        var _ok_bx = _dbx0 + floor((_dbw - _ok_bw) * 0.5);
        var _ok_hov = point_in_rectangle(_mx, _my, _ok_bx, _db_by, _ok_bx + _ok_bw, _db_by + 42);
        if (_ok_hov && _raw_click_db) {
            scr_audio_play_ui("confirm");
            debrief_modal_open = false;
            debrief_report = undefined;
        }
        scr_draw_snes_button(_ok_bx, _db_by, _ok_bw, 42, "[REPAIR ALL & RETURN]", _ok_hov, false, make_color_rgb(80, 220, 140));
    }
}

// =========================================================================
// MODULE 2: INTERACTIVE FACTION LEADER DIPLOMATIC ULTIMATUM MODAL
// =========================================================================
if (!title_screen_active && !debrief_modal_open && !scr_vn_is_active() && !show_settings_modal && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_ultimatum") && is_struct(obj_GameManager.pending_ultimatum)) {
    var _ul = obj_GameManager.pending_ultimatum;
    var _uw = 700; var _uh = 350;
    var _ux0 = floor((_gw - _uw) * 0.5); var _uy0 = floor((_gh - _uh) * 0.5);
    draw_set_alpha(0.80); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    scr_draw_snes_panel(_ux0, _uy0, _uw, _uh, "PRIORITY BRIDGE HAIL // DIPLOMATIC ULTIMATUM", make_color_rgb(255, 85, 75), true, 0.04);

    // Leader Portrait (120x120)
    var _upx = _ux0 + 22; var _upy = _uy0 + 52;
    draw_set_color(make_color_rgb(12, 16, 24));
    draw_rectangle(_upx, _upy, _upx + 120, _upy + 120, false);
    if (sprite_exists(_ul.portrait_spr)) {
        draw_sprite_stretched(_ul.portrait_spr, 0, _upx + 2, _upy + 2, 116, 116);
    }
    draw_set_color(make_color_rgb(255, 95, 80));
    draw_rectangle(_upx, _upy, _upx + 120, _upy + 120, true);

    draw_set_color(make_color_rgb(255, 215, 80));
    draw_text_transformed(_ux0 + 158, _uy0 + 54, string_upper(_ul.leader_name) + "  [" + string_upper(_ul.faction_name) + "]", 0.96, 0.96, 0);
    draw_set_color(make_color_rgb(255, 120, 110));
    draw_text_transformed(_ux0 + 158, _uy0 + 76, _ul.leader_title + "  |  Current Standing: " + string(_ul.standing), 0.80, 0.80, 0);
    draw_set_color(c_white);
    draw_text_ext(_ux0 + 158, _uy0 + 104, "\"" + _ul.message + "\"", 20, _uw - 180);

    var _u_click = mouse_check_button_pressed(mb_left);
    var _ub_y = _uy0 + 206;
    var _ub_w = _uw - 44;
    var _can_trib = (obj_GameManager.funds >= 60000);
    var _can_brib = (obj_GameManager.funds >= 35000);

    var _u1_hov = point_in_rectangle(_mx, _my, _ux0 + 22, _ub_y, _ux0 + 22 + _ub_w, _ub_y + 38);
    var _u2_hov = point_in_rectangle(_mx, _my, _ux0 + 22, _ub_y + 44, _ux0 + 22 + _ub_w, _ub_y + 82);
    var _u3_hov = point_in_rectangle(_mx, _my, _ux0 + 22, _ub_y + 88, _ux0 + 22 + _ub_w, _ub_y + 126);

    if (_u1_hov && _u_click) {
        if (obj_GameManager.resolve_ultimatum("TRIBUTE")) scr_audio_play_ui("confirm"); else scr_audio_play_ui("cancel");
    } else if (_u2_hov && _u_click) {
        obj_GameManager.resolve_ultimatum("DEFY");
        scr_audio_play_ui("stamp");
    } else if (_u3_hov && _u_click) {
        if (obj_GameManager.resolve_ultimatum("BRIBE")) scr_audio_play_ui("confirm"); else scr_audio_play_ui("cancel");
    }

    scr_draw_snes_button(_ux0 + 22, _ub_y,      _ub_w, 38, "[1] PAY WAR TRIBUTE (-60,000 Cr)  --  Buy Peace (+25 Standing)", _u1_hov, false, _can_trib ? make_color_rgb(255, 200, 70) : make_color_rgb(130, 65, 65));
    scr_draw_snes_button(_ux0 + 22, _ub_y + 44, _ub_w, 38, "[2] DEFY THEM!  --  +5 Pilot Resolve, +15 Rival Rep, Brace for Retaliation!", _u2_hov, false, make_color_rgb(255, 90, 80));
    scr_draw_snes_button(_ux0 + 22, _ub_y + 88, _ub_w, 38, "[3] BRIBE LIAISON (-35,000 Cr)  --  Quietly Stall Sanctions (+12 Standing)", _u3_hov, false, _can_brib ? make_color_rgb(80, 210, 255) : make_color_rgb(130, 65, 65));
}

// =========================================================================
// MODULE 2: SRW CAMPAIGN HALL OF FAME & GRAND VICTORY MODAL (ALL 4 PATHS)
// =========================================================================
var _has_grand_vic = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "show_campaign_victory_modal") && obj_GameManager.show_campaign_victory_modal);
var _has_dom_vic   = (instance_exists(obj_FactionManager) && variable_struct_exists(obj_FactionManager.territory_control, "pmc_pct") && obj_FactionManager.territory_control.pmc_pct >= 75);
var _gm_vic_shown = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "campaign_victory_shown") && obj_GameManager.campaign_victory_shown);
if (!title_screen_active && !debrief_modal_open && !showing_victory_modal && !showing_retire_modal && !_siege_modal_open && !_game_over_open && !campaign_victory_shown && !_gm_vic_shown && !campaign_endless_mode && (_has_grand_vic || _has_dom_vic)) {
    var _vw = 880; var _vh = 560;
    var _vx0 = floor((_gw - _vw) * 0.5); var _vy0 = floor((_gh - _vh) * 0.5);
    draw_set_alpha(0.84); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    scr_draw_snes_panel(_vx0, _vy0, _vw, _vh, "IRON VANGUARD // CAMPAIGN HALL OF FAME & VICTORY EPILOGUE", make_color_rgb(255, 215, 70), true, 0.04);

    var _vd = (instance_exists(obj_GameManager) && is_struct(obj_GameManager.campaign_victory_data)) ? obj_GameManager.campaign_victory_data : {
        path: "WARLORD",
        title: "GALACTIC DOMINATION",
        subtitle: "Sovereign PMC Hegemony Across Sol",
        quote: "\"Steel forged in the belt now commands the stars.\"",
        chronicle: "Iron Ridge PMC has secured overwhelming strategic dominance over the theater, forcing every superpower to recognize your sovereign charter."
    };

    // Left Column: Victory Epilogue & Campaign Ledger
    var _lcx = _vx0 + 24; var _lcw = 390;
    draw_set_color(make_color_rgb(255, 225, 90));
    var _v_ttl = "== " + string_upper(variable_struct_get(_vd, "title") ?? "CAMPAIGN VICTORY") + " ==";
    var _v_sc = min(1.05, _lcw / max(1, string_width(_v_ttl)));
    draw_text_transformed(_lcx, _vy0 + 52, _v_ttl, _v_sc, _v_sc, 0);

    var _m2_vpath = variable_struct_get(_vd, "victory_path") ?? (variable_struct_get(_vd, "path") ?? "WARLORD");
    draw_set_color(make_color_rgb(110, 225, 255));
    draw_text_transformed(_lcx, _vy0 + 80, "PATH: " + string_upper(_m2_vpath) + "  |  " + string(variable_struct_get(_vd, "subtitle") ?? ""), 0.80, 0.80, 0);

    draw_set_color(make_color_rgb(230, 220, 160));
    draw_text_ext(_lcx, _vy0 + 108, string(variable_struct_get(_vd, "quote") ?? ""), 18, _lcw);

    draw_set_color(make_color_rgb(200, 220, 240));
    draw_text_ext(_lcx, _vy0 + 158, string(variable_struct_get(_vd, "chronicle") ?? ""), 19, _lcw);

    var _v_turns = instance_exists(obj_GameManager) ? obj_GameManager.current_turn : 1;
    var _v_era   = instance_exists(obj_GameManager) ? obj_GameManager.timeline_era : 1;
    var _v_funds = instance_exists(obj_GameManager) ? obj_GameManager.funds : 0;
    var _v_fleet = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "inventory")) ? array_length(obj_GameManager.inventory.deployable_mechs) : 0;
    var _v_pct   = (instance_exists(obj_FactionManager) && variable_struct_exists(obj_FactionManager.territory_control, "pmc_pct")) ? obj_FactionManager.territory_control.pmc_pct : 0;

    draw_set_color(make_color_rgb(16, 28, 42));
    draw_rectangle(_lcx, _vy0 + 290, _lcx + _lcw, _vy0 + 474, false);
    draw_set_color(make_color_rgb(70, 130, 180));
    draw_rectangle(_lcx, _vy0 + 290, _lcx + _lcw, _vy0 + 474, true);
    draw_set_color(make_color_rgb(255, 215, 80));
    draw_text(_lcx + 12, _vy0 + 300, "SOVEREIGN CAMPAIGN TELEMETRY:");
    draw_set_color(make_color_rgb(130, 255, 175));
    draw_text(_lcx + 12, _vy0 + 328, "* Campaign Duration: Turn " + string(_v_turns) + " (Era " + string(_v_era) + ")");
    draw_text(_lcx + 12, _vy0 + 354, "* War Map Control: " + string(_v_pct) + "% of Theater");
    draw_text(_lcx + 12, _vy0 + 380, "* Sovereign War Chest: " + string(_v_funds) + " Cr");
    draw_text(_lcx + 12, _vy0 + 406, "* Active Mobile Suit Fleet: " + string(_v_fleet) + " Frames");
    var _v_bps = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "certified_blueprints")) ? array_length(obj_GameManager.certified_blueprints) : 0;
    draw_text(_lcx + 12, _vy0 + 432, "* Certified Blueprints Forged: " + string(_v_bps) + " Specs");
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "compute_final_campaign_score")) {
        var _vb_sc = obj_GameManager.compute_base_campaign_score();
        var _vf_sc = obj_GameManager.compute_final_campaign_score(_vb_sc);
        draw_set_color(make_color_rgb(255, 220, 85));
        draw_text_transformed(_lcx + 12, _vy0 + 454, "* Score: " + string(_vf_sc) + " PTS (" + string(obj_GameManager.campaign_difficulty) + ") | LEGACY VAULT SEALED", 0.72, 0.72, 0);
    }

    // Right Column: Top Surviving Aces, Memorial Wall & Blueprint Legacy
    var _rcx = _vx0 + 436; var _rcw = 420;
    draw_set_color(make_color_rgb(14, 22, 34));
    draw_rectangle(_rcx, _vy0 + 52, _rcx + _rcw, _vy0 + 224, false);
    draw_set_color(make_color_rgb(255, 215, 70));
    draw_rectangle(_rcx, _vy0 + 52, _rcx + _rcw, _vy0 + 224, true);
    draw_text(_rcx + 12, _vy0 + 60, "TOP SURVIVING SQUADRON ACES:");
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
        var _rpl = obj_GameManager.facilities.roster_pilots;
        var _shown_a = 0;
        for (var ai = 0; ai < array_length(_rpl) && _shown_a < 4; ai++) {
            var _ap = _rpl[ai];
            if (!is_struct(_ap) || !(variable_struct_get(_ap, "is_alive") ?? true)) continue;
            scr_pilot_ensure_stats(_ap);
            var _ay = _vy0 + 86 + _shown_a * 32;
            draw_set_color(_ap.is_ace ? make_color_rgb(255, 225, 80) : c_white);
            var _al = (_ap.is_ace ? "[ACE] " : "[" + string(_ap.rank) + "] ") + _ap.name + "  --  " + string(_ap.kills) + " Kills";
            var _asc = min(0.84, (_rcw - 24) / max(1, string_width(_al)));
            draw_text_transformed(_rcx + 14, _ay, _al, _asc, _asc, 0);
            _shown_a++;
        }
    }

    // Fallen Memorial Wall Tribute
    draw_set_color(make_color_rgb(22, 14, 18));
    draw_rectangle(_rcx, _vy0 + 236, _rcx + _rcw, _vy0 + 350, false);
    draw_set_color(make_color_rgb(200, 90, 90));
    draw_rectangle(_rcx, _vy0 + 236, _rcx + _rcw, _vy0 + 350, true);
    draw_text(_rcx + 12, _vy0 + 244, "IN MEMORIAM // FALLEN PILOTS:");
    var _mem = [];
    if (instance_exists(obj_GameManager)) {
        if (variable_struct_exists(obj_GameManager.facilities, "pmc_memorial_wall") && is_array(obj_GameManager.facilities.pmc_memorial_wall)) {
            _mem = obj_GameManager.facilities.pmc_memorial_wall;
        } else if (variable_instance_exists(obj_GameManager, "pmc_memorial_wall") && is_array(obj_GameManager.pmc_memorial_wall)) {
            _mem = obj_GameManager.pmc_memorial_wall;
        }
    }
    if (array_length(_mem) == 0) {
        draw_set_color(make_color_rgb(130, 235, 160));
        draw_text_transformed(_rcx + 14, _vy0 + 276, "Zero Permanent Casualties -- Every Pilot Returned Home.", 0.82, 0.82, 0);
    } else {
        for (var mi = 0; mi < min(3, array_length(_mem)); mi++) {
            var _mm = _mem[mi];
            draw_set_color(make_color_rgb(235, 175, 175));
            draw_text_transformed(_rcx + 14, _vy0 + 270 + mi * 24, "- " + string(_mm.name) + " (" + string(_mm.rank) + ", " + string(_mm.kills) + " Kills)", 0.80, 0.80, 0);
        }
    }

    // Certified Blueprint Legacy
    draw_set_color(make_color_rgb(14, 24, 34));
    draw_rectangle(_rcx, _vy0 + 362, _rcx + _rcw, _vy0 + 474, false);
    draw_set_color(make_color_rgb(80, 210, 255));
    draw_rectangle(_rcx, _vy0 + 362, _rcx + _rcw, _vy0 + 474, true);
    draw_text(_rcx + 12, _vy0 + 370, "FOUNDRY BLUEPRINT LEGACY:");
    var _cbps = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "certified_blueprints") && is_array(obj_GameManager.certified_blueprints)) ? obj_GameManager.certified_blueprints : [];
    if (array_length(_cbps) == 0) {
        draw_set_color(make_color_rgb(160, 190, 210));
        draw_text_transformed(_rcx + 14, _vy0 + 402, "Victory won with frontline mercenary refits.", 0.82, 0.82, 0);
    } else {
        for (var bi = 0; bi < min(3, array_length(_cbps)); bi++) {
            var _cbp = _cbps[bi];
            draw_set_color(make_color_rgb(180, 235, 255));
            draw_text_transformed(_rcx + 14, _vy0 + 396 + bi * 24, "* [" + string(variable_struct_get(_cbp, "locked_grade") ?? "B") + "] " + string(_cbp.name) + " (CR " + string(variable_struct_get(_cbp, "combat_rating") ?? 500) + ")", 0.80, 0.80, 0);
        }
    }

    var _end_hov = point_in_rectangle(_mx, _my, _vx0 + 210, _vy0 + 494, _vx0 + 670, _vy0 + 540);
    if (_end_hov && _raw_click) {
        if (instance_exists(obj_GameManager)) {
            if (!variable_instance_exists(obj_GameManager, "post_victory_contract_mode") || obj_GameManager.post_victory_contract_mode == "") {
                if (_m2_vpath == "WARLORD") obj_GameManager.post_victory_contract_mode = "RECONSTRUCTION";
                else if (_m2_vpath == "MONOPOLIST") obj_GameManager.post_victory_contract_mode = "ANTITRUST_DEFENSE";
                else obj_GameManager.post_victory_contract_mode = "VOID_ANOMALY";
            }
            obj_GameManager.campaign_won = true;
            obj_GameManager.campaign_victory_claimed = true;
            obj_GameManager.campaign_victory_shown = true;
            obj_GameManager.campaign_endless_mode = true;
            obj_GameManager.pending_victory_modal = false;
            if (is_undefined(obj_GameManager.campaign_victory_data)) {
                obj_GameManager.campaign_victory_data = {
                    victory_path: _m2_vpath,
                    path: _m2_vpath,
                    title: string(variable_struct_get(_vd, "title") ?? "GALACTIC DOMINATION"),
                    subtitle: string(variable_struct_get(_vd, "subtitle") ?? "Sovereign PMC Hegemony Across Sol"),
                    badge: "* SOL HEGEMONY RATIFIED *",
                    quote: string(variable_struct_get(_vd, "quote") ?? "\"Steel forged in the belt now commands the stars.\""),
                    chronicle: string(variable_struct_get(_vd, "chronicle") ?? ""),
                    stat_highlights: [],
                    turn: _v_turns,
                    year: obj_GameManager.current_cycle_year,
                    day: obj_GameManager.current_cycle_day
                };
            }
            obj_GameManager.save_hall_of_fame_entry(_vd);
            if (variable_instance_exists(obj_GameManager, "save_legacy_vault")) {
                obj_GameManager.save_legacy_vault();
                legacy_vault_cache = obj_GameManager.load_legacy_vault();
            }
            obj_GameManager.show_campaign_victory_modal = false;
        }
        campaign_victory_shown = true;
        campaign_endless_mode = true;
        scr_audio_play_ui("confirm");
        show_toast("RECORDED TO HALL OF FAME & LEGACY VAULT! ENDLESS SANDBOX UNLOCKED!", c_lime);
    }
    scr_draw_snes_button(_vx0 + 210, _vy0 + 494, 460, 46, ">> RECORD TO HALL OF FAME & CONTINUE ENDLESS SANDBOX <<", _end_hov, false, make_color_rgb(255, 215, 70));
}

// =========================================================================
// MODULE 5: 3-SLOT + AUTOSAVE CAMPAIGN SAVE/LOAD PICKER MODAL
// =========================================================================
if (save_modal_mode != "") {
    var _sm_w = 680; var _sm_h = 440;
    var _sm_x = floor((_gw - _sm_w) * 0.5); var _sm_y = floor((_gh - _sm_h) * 0.5);
    draw_set_alpha(0.82); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _is_sv_m = (save_modal_mode == "SAVE");
    scr_draw_snes_panel(_sm_x, _sm_y, _sm_w, _sm_h, _is_sv_m ? "SOVEREIGN ARCHIVE // SAVE CAMPAIGN SLOT" : "SOVEREIGN ARCHIVE // LOAD CAMPAIGN SLOT", _is_sv_m ? make_color_rgb(80, 240, 140) : make_color_rgb(0, 220, 255), true, 0.04);

    var _slot_labels = ["AUTOSAVE (END-OF-TURN)", "MANUAL SLOT 1", "MANUAL SLOT 2", "MANUAL SLOT 3"];
    var _slot_files  = ["pmc_autosave.json", "pmc_save_slot_1.json", "pmc_save_slot_2.json", "pmc_save_slot_3.json"];
    var _sm_click = (_raw_click && mouse_check_button_pressed(mb_left));

    for (var si = 0; si < 4; si++) {
        var _sy_b = _sm_y + 54 + si * 76;
        var _meta = (si < array_length(save_slot_cache)) ? save_slot_cache[si] : { exists: false };
        var _row_can = _is_sv_m ? (si > 0) : _meta.exists;
        var _row_hov = (_row_can && point_in_rectangle(_mx, _my, _sm_x + 22, _sy_b, _sm_x + _sm_w - 22, _sy_b + 66));

        draw_set_color(_row_hov ? make_color_rgb(24, 52, 76) : make_color_rgb(14, 22, 32));
        draw_rectangle(_sm_x + 22, _sy_b, _sm_x + _sm_w - 22, _sy_b + 66, false);
        draw_set_color(_row_hov ? make_color_rgb(100, 235, 255) : (_meta.exists ? make_color_rgb(65, 115, 160) : make_color_rgb(45, 55, 70)));
        draw_rectangle(_sm_x + 22, _sy_b, _sm_x + _sm_w - 22, _sy_b + 66, true);

        draw_set_color(si == 0 ? make_color_rgb(255, 215, 75) : c_white);
        draw_text_transformed(_sm_x + 36, _sy_b + 8, _slot_labels[si], 0.90, 0.90, 0);

        if (_meta.exists) {
            draw_set_color(make_color_rgb(150, 225, 255));
            draw_text_transformed(_sm_x + 36, _sy_b + 30, string(_meta.commander) + "  |  Turn " + string(_meta.turn) + " (Era " + string(_meta.era) + ")  |  " + string(_meta.funds) + " Cr  |  [" + string(_meta.difficulty) + "]", 0.78, 0.78, 0);
        } else {
            draw_set_color(make_color_rgb(120, 135, 155));
            draw_text_transformed(_sm_x + 36, _sy_b + 30, _is_sv_m && si == 0 ? "[AUTOMATICALLY UPDATED EVERY TURN]" : "[ EMPTY ARCHIVE SLOT ]", 0.78, 0.78, 0);
        }

        if (_row_hov && _sm_click) {
            if (_is_sv_m) {
                scr_save_game(_slot_files[si], false);
                save_modal_mode = "";
                scr_audio_play_ui("confirm");
            } else {
                if (scr_load_game(_slot_files[si])) {
                    save_modal_mode = "";
                    title_screen_active = false;
                    show_boot_continue_modal = false;
                    intro_active = false;
                    show_commander_modal = false;
                    salvager_intro_active = false;
                    patron_summons_modal = false;
                    debrief_modal_open = false;
                    showing_victory_modal = false;
                    showing_retire_modal = false;
                    war_ledger_open = false;
                    if (scr_vn_is_active()) scr_vn_close();
                    if (instance_exists(obj_GameManager)) {
                        obj_GameManager.has_dismissed_title_screen = true;
                        obj_GameManager.flagship_captured_game_over = false;
                        campaign_victory_shown = variable_instance_exists(obj_GameManager, "campaign_victory_shown") ? obj_GameManager.campaign_victory_shown : false;
                        campaign_endless_mode = variable_instance_exists(obj_GameManager, "campaign_endless_mode") ? obj_GameManager.campaign_endless_mode : false;
                        showing_victory_modal = variable_instance_exists(obj_GameManager, "pending_victory_modal") ? obj_GameManager.pending_victory_modal : false;
                    }
                    scr_audio_play_ui("confirm");
                    scr_audio_play_location_bgm((active_tab == 0) ? "prototyping" : "hq");
                } else {
                    show_toast("FAILED TO LOAD " + _slot_labels[si] + "!", c_red);
                    scr_audio_play_ui("cancel");
                }
            }
        }
    }

    var _sm_cls_hov = point_in_rectangle(_mx, _my, _sm_x + 240, _sm_y + 374, _sm_x + 440, _sm_y + 416);
    if ((_sm_cls_hov && _sm_click) || keyboard_check_pressed(vk_escape)) {
        save_modal_mode = "";
        scr_audio_play_ui("cancel");
    }
    scr_draw_snes_button(_sm_x + 240, _sm_y + 374, 200, 42, "[ CLOSE ARCHIVE ]", _sm_cls_hov, false, make_color_rgb(200, 110, 110));
}

// =========================================================================
// ANIMATED 4-STAGE MILITARY ADOPTION TRIAL SHOWCASE ("SHOW, DON'T TELL!")
// Submitted to ONE specific superpower: Armor -> Speed -> Durability -> Live-Fire -> Verdict!
// =========================================================================
if (variable_instance_exists(id, "trial_showcase") && trial_showcase.active) {
    var _ts = trial_showcase;
    var _ft = variable_struct_exists(trial_faction_theater, _ts.faction_id) ? variable_struct_get(trial_faction_theater, _ts.faction_id) : trial_faction_theater.faction_a;
    var _shx = (_ts.shake > 0) ? random_range(-_ts.shake, _ts.shake) : 0;
    var _shy = (_ts.shake > 0) ? random_range(-_ts.shake, _ts.shake) : 0;

    draw_set_alpha(0.88);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _tw = 960;
    var _th = 580;
    var _tx0 = floor((_gw - _tw) * 0.5) + _shx;
    var _ty0 = floor((_gh - _th) * 0.5) + _shy;
    var _acc = _ts.accent_col;

    scr_draw_snes_panel(_tx0, _ty0, _tw, _th, string(_ts.faction_name) + " | " + string(_ts.venue_title), _acc, true, 0.04);

    // Top Stage Progress Strip
    var _st_names = ["1. ARMOR TRIAL", "2. SPEED SPRINT", "3. DURABILITY", "4. LIVE-FIRE", "5. VERDICT"];
    for (var _si = 0; _si < 5; _si++) {
        var _bx = _tx0 + 18 + _si * 156;
        var _by = _ty0 + 44;
        var _st_cur = (_ts.stage == _si);
        var _st_done = (_ts.stage > _si);
        draw_set_color(_st_cur ? make_color_rgb(35, 65, 95) : (_st_done ? make_color_rgb(16, 42, 30) : make_color_rgb(14, 18, 28)));
        draw_rectangle(_bx, _by, _bx + 148, _by + 24, false);
        draw_set_color(_st_cur ? make_color_rgb(255, 220, 80) : (_st_done ? c_lime : make_color_rgb(65, 85, 110)));
        draw_rectangle(_bx, _by, _bx + 148, _by + 24, true);
        draw_set_color(_st_cur ? make_color_rgb(255, 235, 120) : (_st_done ? c_lime : make_color_rgb(145, 165, 190)));
        draw_text_transformed(_bx + 8, _by + 5, _st_names[_si], 0.72, 0.72, 0);
    }

    // [NEXT STAGE] skip button while in animated stages 0..3
    if (_ts.stage >= 0 && _ts.stage < 4) {
        var _sk_hov = point_in_rectangle(_mx, _my, _tx0 + 804, _ty0 + 42, _tx0 + 944, _ty0 + 70);
        if (_sk_hov && _raw_click) {
            _ts.stage++;
            _ts.timer = 0;
            _ts.shells = [];
            _ts.explosions = [];
            _ts.rings = [];
            _ts.target_dead = false;
            scr_audio_play_ui("tab");
            if (_ts.stage == 4) {
                scr_audio_play_sfx(snd_discovery_fanfare, 0.95, 0.0);
                scr_audio_play_sfx(snd_ui_stamp, 0.9, 0.02);
            }
        }
        scr_draw_snes_button(_tx0 + 804, _ty0 + 42, 140, 28, "[SPACE: NEXT >>]", _sk_hov, false, make_color_rgb(255, 200, 75));
    }

    // Sub-header: Exact Prototype Under Evaluation (clean -- no duplicate [S] [S-TIER]!)
    draw_set_color(make_color_rgb(220, 238, 255));
    var _sub_hdr = "PROTOTYPE: " + string(_ts.mech_name) + " [" + string(_ts.mech_grade) + "-TIER]   |   TEST PILOT: " + string(_ts.test_pilot_name) + " [" + string(_ts.test_pilot_rank) + "]   |   " + string(_ts.range_tag);
    draw_text_transformed(_tx0 + 20, _ty0 + 76, _sub_hdr, min(0.74, 920 / max(1, string_width(_sub_hdr))), 0.74, 0);

    // =====================================================================
    // STAGE -1: PRE-TRIAL VS LINEUP CARD & TEST PILOT PICKER
    // =====================================================================
    if (_ts.stage < 0) {
        var _vx = _tx0 + 18;
        var _vy = _ty0 + 100;
        var _vw = _tw - 36;

        // Left Card: YOUR PROTOTYPE
        draw_set_color(make_color_rgb(12, 22, 36));
        draw_rectangle(_vx, _vy, _vx + 410, _vy + 318, false);
        draw_set_color(make_color_rgb(80, 230, 255));
        draw_rectangle(_vx, _vy, _vx + 410, _vy + 318, true);
        draw_set_color(make_color_rgb(90, 240, 255));
        draw_text_transformed(_vx + 16, _vy + 10, "IRON RIDGE PMC CHALLENGER:", 0.80, 0.80, 0);
        if (sprite_exists(_ts.mech_spr)) {
            draw_sprite_ext(_ts.mech_spr, 0, _vx + 205, _vy + 204, 1.18, 1.18, 0, _ts.mech_col, 1.0);
        }
        draw_set_color(make_color_rgb(255, 225, 85));
        draw_text_transformed(_vx + 16, _vy + 220, string(_ts.mech_name) + " [" + string(_ts.mech_grade) + "-TIER]", 0.84, 0.84, 0);
        draw_set_color(make_color_rgb(155, 225, 255));
        draw_text_transformed(_vx + 16, _vy + 242, "ALLOY: " + string(_ts.alloy_name), 0.74, 0.74, 0);
        draw_set_color(c_lime);
        draw_text_transformed(_vx + 16, _vy + 264, "HULL: " + string(_ts.final_hull) + " | SPD: " + string(_ts.final_spd) + " km/h | DMG: " + string(_ts.final_dmg), 0.74, 0.74, 0);
        draw_set_color(make_color_rgb(255, 215, 110));
        draw_text_transformed(_vx + 16, _vy + 286, string(_ts.doctrine_tag), min(0.66, 380 / max(1, string_width(string(_ts.doctrine_tag)))), 0.66, 0);

        // Center VS Badge
        draw_set_color(make_color_rgb(255, 200, 65));
        draw_circle(_tx0 + _tw * 0.5, _vy + 148, 36, false);
        draw_set_color(make_color_rgb(18, 14, 10));
        draw_circle(_tx0 + _tw * 0.5, _vy + 148, 31, false);
        draw_set_color(make_color_rgb(255, 225, 85));
        draw_text_transformed(_tx0 + _tw * 0.5 - 20, _vy + 135, "VS", 1.35, 1.35, 0);

        // Right Card: ERA-ACCURATE COMPETING PLATFORM (Conventional Tank/Gunship in Era 0 -> Rival MS in Era 1+!)
        var _rx_v = _vx + _vw - 410;
        draw_set_color(make_color_rgb(28, 14, 18));
        draw_rectangle(_rx_v, _vy, _rx_v + 410, _vy + 318, false);
        draw_set_color(make_color_rgb(245, 105, 85));
        draw_rectangle(_rx_v, _vy, _rx_v + 410, _vy + 318, true);
        draw_set_color(make_color_rgb(255, 130, 100));
        draw_text_transformed(_rx_v + 16, _vy + 10, _ts.rival_is_conv ? "INCUMBENT CONVENTIONAL PLATFORM:" : "COMPETING RIVAL MOBILE SUIT:", 0.80, 0.80, 0);
        if (sprite_exists(_ts.rival_spr)) {
            draw_sprite_ext(_ts.rival_spr, 0, _rx_v + 205, _vy + 204, -1.18, 1.18, 0, c_white, 1.0);
        }
        draw_set_color(make_color_rgb(255, 185, 105));
        draw_text_transformed(_rx_v + 16, _vy + 220, string(_ts.rival_name) + " (BENCH: " + string(_ts.rival_score) + "/100)", min(0.80, 380 / max(1, string_width(string(_ts.rival_name) + " (BENCH: " + string(_ts.rival_score) + "/100)"))), 0.80, 0);
        draw_set_color(make_color_rgb(220, 170, 160));
        draw_text_transformed(_rx_v + 16, _vy + 242, "BUILDER: " + string(_ts.rival_corp), 0.74, 0.74, 0);
        draw_set_color(c_white);
        draw_text_ext_transformed(_rx_v + 16, _vy + 266, string(_ts.rival_trash_talk), 18, 540, 0.68, 0.68, 0);

        // Bottom Test Pilot Picker Strip (+Showmanship Bonus & +40 XP!)
        var _py_s = _vy + 332;
        draw_set_color(make_color_rgb(14, 22, 34));
        draw_rectangle(_vx, _py_s, _vx + _vw, _py_s + 54, false);
        draw_set_color(_acc);
        draw_rectangle(_vx, _py_s, _vx + _vw, _py_s + 54, true);

        draw_set_color(make_color_rgb(255, 220, 85));
        draw_text_transformed(_vx + 16, _py_s + 8, "ASSIGN TEST PILOT (EARNS +40 XP, ZERO FATIGUE):", 0.74, 0.74, 0);
        draw_set_color(c_white);
        draw_text_transformed(_vx + 16, _py_s + 28, string(_ts.test_pilot_name) + "  [" + string(_ts.test_pilot_rank) + "]   |   SHOWMANSHIP BONUS: +" + string(_ts.test_pilot_bonus) + " PTS", 0.80, 0.80, 0);

        // [<] and [>] Pilot Cycle Buttons
        var _p_list = (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) ? obj_GameManager.facilities.roster_pilots : [];
        var _p_cnt = array_length(_p_list);
        var _pl_hov = (_p_cnt > 1 && point_in_rectangle(_mx, _my, _vx + _vw - 230, _py_s + 10, _vx + _vw - 125, _py_s + 44));
        var _pr_hov = (_p_cnt > 1 && point_in_rectangle(_mx, _my, _vx + _vw - 115, _py_s + 10, _vx + _vw - 10, _py_s + 44));
        if ((_pl_hov || _pr_hov) && _raw_click && _p_cnt > 1) {
            var _dir_p = _pr_hov ? 1 : -1;
            _ts.test_pilot_idx = (_ts.test_pilot_idx + _dir_p + _p_cnt) mod _p_cnt;
            var _np = _p_list[_ts.test_pilot_idx];
            var _nrk = string_upper(string(variable_struct_get(_np, "rank") ?? "REGULAR"));
            var _npb = (_nrk == "ACE") ? 8 : ((_nrk == "ELITE") ? 6 : ((_nrk == "VETERAN") ? 4 : ((_nrk == "REGULAR") ? 2 : 0)));
            _ts.test_pilot_name = string(variable_struct_get(_np, "name") ?? "PMC Pilot");
            _ts.test_pilot_rank = _nrk;
            _ts.test_pilot_bonus = _npb;
            _ts.test_pilot_callsign = string(variable_struct_get(_np, "callsign") ?? "IRON-01");
            _ts.final_score = clamp(_ts.base_score_no_pilot + _npb, 25, 100);
            _ts.won_flyoff = (_ts.final_score >= _ts.rival_score);
            _ts.offer_pay = 65000 + _ts.final_score * 1150;
            _ts.offer_royalty = 6500 + _ts.final_score * 120;
            _ts.open_pay = floor(_ts.offer_pay * 0.65);
            _ts.open_royalty = floor(_ts.offer_royalty * 0.70);
            _ts.blowout_active = (_ts.won_flyoff && (_ts.final_score >= _ts.rival_score + 15));
            _ts.spy_offer_pay = floor(_ts.offer_pay * 1.25);
            _ts.spy_offer_royalty = floor(_ts.offer_royalty * 1.20);
            scr_audio_play_ui("select");
        }
        scr_draw_snes_button(_vx + _vw - 230, _py_s + 10, 105, 34, "[< PREV]", _pl_hov, false, make_color_rgb(100, 195, 255));
        scr_draw_snes_button(_vx + _vw - 115, _py_s + 10, 105, 34, "[NEXT >]", _pr_hov, false, make_color_rgb(100, 195, 255));

        // Launch & Cancel Buttons
        var _lb_y = _py_s + 66;
        var _go_hov = point_in_rectangle(_mx, _my, _vx, _lb_y, _vx + 680, _lb_y + 62);
        if ((_go_hov && _raw_click) || keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_enter)) {
            _ts.stage = 0;
            _ts.timer = 0;
            _ts.verdict_timer = 0;
            scr_audio_play_ui("confirm");
            scr_audio_play_sfx(snd_mech_boost, 0.85, 0.05);
        }
        scr_draw_snes_button(_vx, _lb_y, 680, 62, ">> LAUNCH LIVE ADOPTION TRIAL (" + string(_ts.test_pilot_name) + " AT CONTROLS) <<", _go_hov, false, make_color_rgb(70, 235, 145));

        var _cn_hov = point_in_rectangle(_mx, _my, _vx + 696, _lb_y, _vx + _vw, _lb_y + 62);
        if ((_cn_hov && _raw_click) || keyboard_check_pressed(vk_escape)) {
            _ts.active = false;
            scr_audio_play_ui("cancel");
            scr_audio_play_location_bgm("hq");
        }
        scr_draw_snes_button(_vx + 696, _lb_y, _vw - 696, 62, "[CANCEL TRIAL]", _cn_hov, false, make_color_rgb(195, 95, 95));
    }
    // =====================================================================
    // STAGES 0..3: LIVE ANIMATED PROVING GROUNDS VIEWPORT
    // =====================================================================
    else if (_ts.stage < 4) {
        var _vx = _tx0 + 18;
        var _vy = _ty0 + 98;
        var _vw = _tw - 36;
        var _vh = 334;
        var _hor_y = _vy + 235;
        var _scroll_x = (_ts.stage == 1) ? ((_ts.timer * 18) mod 64) : 0;

        // 3 Faction-Unique Proving-Ground Backdrops + Animated Telemetry Environments
        if (_ts.faction_id == "faction_a") {
            // TERRAN: Mojave Blast Bunkers, Rotating Radar Sweep, Dust Haze & Horizon Muzzle Flickers
            draw_rectangle_color(_vx, _vy, _vx + _vw, _hor_y, make_color_rgb(16, 22, 34), make_color_rgb(16, 22, 34), make_color_rgb(46, 36, 28), make_color_rgb(46, 36, 28), false);
            draw_set_color(make_color_rgb(28, 30, 36));
            draw_rectangle(_vx + 60, _hor_y - 44, _vx + 195, _hor_y, false);
            draw_rectangle(_vx + 225, _hor_y - 26, _vx + 315, _hor_y, false);
            draw_rectangle(_vx + 680, _hor_y - 52, _vx + 840, _hor_y, false);
            // Distant horizon muzzle-flash flickers
            if ((_ts.timer mod 47) < 3) {
                var _mfl_x = _vx + 260 + (((_ts.timer div 47) * 193) mod 480);
                draw_set_alpha(0.70);
                draw_set_color(make_color_rgb(255, 195, 80));
                draw_circle(_mfl_x, _hor_y - 16, 7, false);
                draw_set_alpha(1.0);
            }
            // Radar Mast + Rotating Sweep Beam & Pulsing Blip
            draw_set_color(make_color_rgb(75, 95, 115));
            draw_line_width(_vx + 125, _hor_y - 44, _vx + 125, _hor_y - 96, 2);
            draw_circle(_vx + 125, _hor_y - 96, 5, true);
            var _rad_ang = (_ts.timer * 5.0) mod 360;
            draw_set_alpha(0.35);
            draw_set_color(make_color_rgb(90, 240, 145));
            draw_circle(_vx + 125, _hor_y - 96, 24, true);
            draw_line_width(_vx + 125, _hor_y - 96, _vx + 125 + lengthdir_x(24, _rad_ang), _hor_y - 96 + lengthdir_y(24, _rad_ang), 2);
            var _blip_a = 0.5 + 0.5 * sin(_ts.timer * 0.25);
            draw_set_alpha(_blip_a);
            draw_set_color(make_color_rgb(130, 255, 175));
            draw_circle(_vx + 137, _hor_y - 104, 2.5, false);
            draw_set_alpha(1.0);
            // Ground + Drifting Desert Dust Haze Streaks
            draw_set_color(make_color_rgb(38, 36, 28));
            draw_rectangle(_vx, _hor_y, _vx + _vw, _vy + _vh, false);
            draw_set_alpha(0.14);
            draw_set_color(make_color_rgb(205, 170, 115));
            for (var _dd = 0; _dd < 6; _dd++) {
                var _dhx = _vx + (((_dd * 185 - _ts.timer * (2 + (_dd mod 2)) - _scroll_x * 2) mod _vw + _vw) mod _vw);
                var _dhy = _hor_y + 12 + _dd * 14;
                draw_rectangle(_dhx, _dhy, min(_vx + _vw, _dhx + 95), _dhy + 3, false);
            }
            draw_set_alpha(1.0);
            // Scrolling Blast-Wall Range Markers during Stage 1
            if (_ts.stage == 1) {
                draw_set_color(make_color_rgb(165, 145, 95));
                for (var _mk_i = 0; _mk_i < 5; _mk_i++) {
                    var _mkx = _vx + (((_mk_i * 210 - _ts.timer * 14) mod _vw + _vw) mod _vw);
                    draw_rectangle(_mkx, _hor_y - 14, _mkx + 36, _hor_y, false);
                    draw_set_color(make_color_rgb(255, 215, 110));
                    draw_text_transformed(_mkx + 4, _hor_y - 13, string((_mk_i + 1) * 50) + "m", 0.52, 0.52, 0);
                    draw_set_color(make_color_rgb(165, 145, 95));
                }
            }
            draw_set_color(make_color_rgb(135, 115, 78));
            draw_line(_vx, _hor_y, _vx + _vw, _hor_y);
        } else if (_ts.faction_id == "faction_b") {
            // COLONY: L4 Zero-G Orbital Tether Track, Twinkling Starfield, Sun-Glint & Docking Beacons
            draw_set_color(make_color_rgb(6, 10, 20));
            draw_rectangle(_vx, _vy, _vx + _vw, _hor_y, false);
            for (var _st = 0; _st < 28; _st++) {
                var _stx = _vx + ((_st * 137 + 41) mod _vw);
                var _sty = _vy + ((_st * 73 + 19) mod 175);
                var _st_a = 0.45 + 0.55 * sin(_ts.timer * 0.14 + _st * 1.3);
                draw_set_alpha(_st_a);
                draw_set_color((_st mod 4 == 0) ? make_color_rgb(130, 240, 255) : make_color_rgb(195, 230, 255));
                draw_point(_stx, _sty);
            }
            // Drifting Zero-G Ice/Debris Motes
            draw_set_alpha(0.55);
            draw_set_color(make_color_rgb(140, 225, 240));
            for (var _mt = 0; _mt < 10; _mt++) {
                var _mtx = _vx + (((_mt * 113 - _ts.timer * (1.2 + (_mt mod 3) * 0.6) - _scroll_x) mod _vw + _vw) mod _vw);
                var _mty = _vy + 24 + ((_mt * 47 + floor(sin(_ts.timer * 0.05 + _mt) * 10)) mod 180);
                draw_circle(_mtx, _mty, (_mt mod 2 == 0) ? 1.5 : 2.2, false);
            }
            // Curved orbital planet limb + Sun-Glint Arc + Scrolling Tether Cables with Docking Beacons
            draw_set_alpha(0.22);
            draw_set_color(make_color_rgb(60, 195, 180));
            draw_circle(_vx + _vw * 0.5, _hor_y + 260, 420, false);
            draw_set_alpha(0.75);
            draw_set_color(make_color_rgb(160, 255, 245));
            draw_circle(_vx + _vw * 0.5, _hor_y + 260, 420, true);
            draw_set_alpha(0.35);
            draw_set_color(make_color_rgb(255, 245, 200));
            draw_line_width(_vx + _vw * 0.34, _hor_y - 146, _vx + _vw * 0.56, _hor_y - 158, 3);
            draw_set_alpha(1.0);
            for (var _tc = 0; _tc < 6; _tc++) {
                var _tcx = _vx + 90 + ((_tc * 165 - _scroll_x * 2 + _vw) mod _vw);
                draw_set_color(make_color_rgb(45, 95, 115));
                draw_line_width(_tcx, _vy, _tcx, _hor_y, 2);
                var _bc_a = 0.4 + 0.6 * abs(sin(_ts.timer * 0.12 + _tc * 0.9));
                draw_set_alpha(_bc_a);
                draw_set_color((_tc mod 2 == 0) ? make_color_rgb(255, 195, 65) : make_color_rgb(80, 245, 255));
                draw_circle(_tcx, _hor_y - 12, 3.5, false);
                draw_circle(_tcx, _vy + 14, 2.5, false);
                draw_set_alpha(1.0);
            }
            draw_set_color(make_color_rgb(16, 26, 36));
            draw_rectangle(_vx, _hor_y, _vx + _vw, _vy + _vh, false);
            draw_set_color(make_color_rgb(80, 220, 195));
            draw_line(_vx, _hor_y, _vx + _vw, _hor_y);
        } else {
            // ZAIBATSU: Shinsei Neon Geodesic Cyber Dome, Laser-Grid Scan, Holonodes & Equalizer Bars
            draw_rectangle_color(_vx, _vy, _vx + _vw, _hor_y, make_color_rgb(16, 10, 28), make_color_rgb(16, 10, 28), make_color_rgb(32, 16, 52), make_color_rgb(32, 16, 52), false);
            draw_set_alpha(0.32);
            draw_set_color(make_color_rgb(185, 95, 255));
            for (var _dr = 0; _dr < 8; _dr++) {
                var _drx = _vx + _dr * 135;
                draw_line(_drx, _vy, _drx + 95, _hor_y);
                draw_line(_drx + 95, _vy, _drx, _hor_y);
            }
            // Pulsing Holographic Ceiling Nodes
            for (var _nd = 0; _nd < 7; _nd++) {
                var _ndx = _vx + 48 + _nd * 135;
                var _ndy = _vy + 116;
                var _nd_a = 0.45 + 0.55 * sin(_ts.timer * 0.16 + _nd);
                draw_set_alpha(_nd_a);
                draw_set_color(make_color_rgb(90, 240, 255));
                draw_circle(_ndx, _ndy, 3.5, false);
            }
            // Horizontal Laser-Grid Scanner Sweep
            var _scan_y = _vy + 14 + floor((0.5 + 0.5 * sin(_ts.timer * 0.06)) * (_hor_y - _vy - 28));
            draw_set_alpha(0.55);
            draw_set_color(make_color_rgb(100, 245, 255));
            draw_line_width(_vx, _scan_y, _vx + _vw, _scan_y, 2);
            // Animated Cyber-Telemetry Spectrum Equalizer Bars along Back Wall
            draw_set_alpha(0.45);
            for (var _eq = 0; _eq < 22; _eq++) {
                var _eq_x = _vx + 28 + _eq * 40;
                var _eq_h = 8 + floor(abs(sin(_ts.timer * 0.18 + _eq * 0.65)) * 28);
                draw_set_color((_eq mod 2 == 0) ? make_color_rgb(195, 110, 255) : make_color_rgb(75, 235, 255));
                draw_rectangle(_eq_x, _hor_y - _eq_h, _eq_x + 14, _hor_y - 2, false);
            }
            draw_set_alpha(1.0);
            draw_set_color(make_color_rgb(20, 14, 34));
            draw_rectangle(_vx, _hor_y, _vx + _vw, _vy + _vh, false);
            draw_set_color(make_color_rgb(205, 130, 255));
            draw_line(_vx, _hor_y, _vx + _vw, _hor_y);
        }

        // Perspective Tactical Range Floor Grid
        draw_set_color(_ts.faction_id == "faction_a" ? make_color_rgb(72, 66, 50) : (_ts.faction_id == "faction_b" ? make_color_rgb(30, 68, 76) : make_color_rgb(65, 38, 95)));
        for (var _gx = _vx + 64 - _scroll_x; _gx < _vx + _vw; _gx += 64) {
            draw_line(_gx, _hor_y, _gx - 28, _vy + _vh);
        }
        draw_line(_vx, _vy + 270, _vx + _vw, _vy + 270);
        draw_line(_vx, _vy + 304, _vx + _vw, _vy + 304);

        // Speed-lines in Stage 1
        if (_ts.stage == 1) {
            draw_set_color(make_color_rgb(70, 210, 255));
            draw_set_alpha(0.35);
            for (var _sl = 0; _sl < 12; _sl++) {
                var _sly = _vy + 22 + _sl * 24;
                var _slx = _vx + _vw - (((_ts.timer * 34 + _sl * 97) mod (_vw + 140)));
                draw_line_width(_slx, _sly, _slx + 115, _sly, 2);
            }
            draw_set_alpha(1.0);
        }

        // Compute Mech Position & Active Animated Strip (origin yorigin=145 = feet!)
        var _mech_x = _tx0 + 270; // 430 on 1280x720
        var _mech_y = _ty0 + 310; // Feet cleanly planted on ground floor
        var _prog = clamp(_ts.timer / max(1, _ts.stage_len), 0, 1);
        var _draw_ms_spr = _ts.mech_spr;
        var _draw_ms_ang = 0;

        if (_ts.stage == 1) {
            // Speed Sprint: Gunship flies steady while YOUR mech ignites boost & overtakes it!
            var _chop_x = _vx + 170 + _prog * 510;
            var _chop_y = _vy + 138 + sin(_ts.timer * 0.18) * 6;
            if (sprite_exists(_ts.opfor_air_spr)) {
                draw_sprite_ext(_ts.opfor_air_spr, floor(_ts.timer * 0.28) mod max(1, sprite_get_number(_ts.opfor_air_spr)), _chop_x, _chop_y, 1.0, 1.0, 0, c_white, 1.0);
            }
            draw_set_color(make_color_rgb(255, 145, 115));
            draw_text_transformed(_chop_x - 62, _chop_y - 102, string(_ts.air_label), 0.66, 0.66, 0);

            var _fast_mult = (_ts.final_spd >= 55) ? 1.38 : 0.96;
            _mech_x = _vx + 110 + clamp(_prog * 660 * _fast_mult, 0, _vw - 180);
            _mech_y = _vy + 292 + sin(_ts.timer * 0.35) * 4;
            _draw_ms_spr = _ts.mech_boost_spr;
            if (_draw_ms_spr == _ts.mech_spr) _draw_ms_ang = -7;

            // Vernier cyan afterimage ghosts + Dynamic Afterburner Flame Cone + Mach Shock Chevron!
            if (sprite_exists(_draw_ms_spr)) {
                for (var _gh_i = 3; _gh_i >= 1; _gh_i--) {
                    draw_sprite_ext(_draw_ms_spr, 0, _mech_x - _gh_i * 34, _mech_y, 1.15, 1.15, _draw_ms_ang, make_color_rgb(70, 235, 255), 0.14 * (4 - _gh_i));
                }
            }
            var _fl_len = 52 + ((_ts.timer * 17) mod 26);
            var _fl_w = 12 + ((_ts.timer * 7) mod 6);
            draw_set_alpha(0.75);
            draw_set_color(make_color_rgb(65, 225, 255));
            draw_triangle(_mech_x - 24, _mech_y - 78 - _fl_w, _mech_x - 24, _mech_y - 78 + _fl_w, _mech_x - 24 - _fl_len, _mech_y - 78, false);
            draw_set_color(make_color_rgb(255, 235, 140));
            draw_triangle(_mech_x - 22, _mech_y - 78 - _fl_w * 0.45, _mech_x - 22, _mech_y - 78 + _fl_w * 0.45, _mech_x - 22 - _fl_len * 0.55, _mech_y - 78, false);
            draw_set_alpha(1.0);
            if (_ts.live_spd >= 55) {
                draw_set_alpha(0.65);
                draw_set_color(make_color_rgb(140, 250, 255));
                draw_line_width(_mech_x + 48, _mech_y - 72, _mech_x - 16, _mech_y - 134, 2);
                draw_line_width(_mech_x + 48, _mech_y - 72, _mech_x - 16, _mech_y - 10, 2);
                draw_set_alpha(1.0);
            }

            // Top Split-Lane Mini-Race Tracker + Climbing Speedometer HUD
            var _tr_x = _vx + 16; var _tr_y = _vy + 12; var _tr_w = 560;
            draw_set_color(make_color_rgb(10, 18, 28));
            draw_rectangle(_tr_x, _tr_y, _tr_x + _tr_w, _tr_y + 38, false);
            draw_set_color(make_color_rgb(65, 165, 220));
            draw_rectangle(_tr_x, _tr_y, _tr_x + _tr_w, _tr_y + 38, true);
            draw_set_color(make_color_rgb(255, 145, 115));
            draw_text_transformed(_tr_x + 8, _tr_y + 4, "GUNSHIP", 0.62, 0.62, 0);
            draw_rectangle(_tr_x + 80, _tr_y + 7, _tr_x + 80 + floor(460 * clamp((_chop_x - _vx) / _vw, 0, 1)), _tr_y + 15, false);
            draw_set_color(make_color_rgb(80, 240, 255));
            draw_text_transformed(_tr_x + 8, _tr_y + 20, "PROTOTYPE", 0.62, 0.62, 0);
            draw_rectangle(_tr_x + 80, _tr_y + 23, _tr_x + 80 + floor(460 * clamp((_mech_x - _vx) / _vw, 0, 1)), _tr_y + 31, false);

            var _sp_x = _vx + _vw - 240; var _sp_y = _vy + 12;
            draw_set_color(make_color_rgb(10, 18, 28));
            draw_rectangle(_sp_x, _sp_y, _sp_x + 224, _sp_y + 52, false);
            draw_set_color(make_color_rgb(80, 235, 255));
            draw_rectangle(_sp_x, _sp_y, _sp_x + 224, _sp_y + 52, true);
            draw_set_color(make_color_rgb(155, 225, 255));
            draw_text_transformed(_sp_x + 10, _sp_y + 6, "LIVE SPEEDOMETER:", 0.66, 0.66, 0);
            draw_set_color((_ts.live_spd >= 55) ? make_color_rgb(90, 255, 175) : make_color_rgb(255, 220, 85));
            draw_text_transformed(_sp_x + 10, _sp_y + 24, string(_ts.live_spd) + " km/h  (BENCH: 55)", 0.80, 0.80, 0);
        } else if (_ts.hit_flash > 0) {
            _draw_ms_spr = _ts.mech_hit_spr;
        } else if (_ts.mech_fire_timer > 0) {
            _draw_ms_spr = _ts.mech_fire_spr;
        }

        // S-Tier / A-Tier Golden/Cyan Aura Halo behind YOUR exact mech
        if (_ts.mech_grade == "S" || _ts.mech_grade == "A") {
            var _ap = 0.65 + 0.35 * sin(current_time * 0.01);
            draw_set_alpha(0.18 * _ap);
            draw_set_color(_ts.mech_grade == "S" ? make_color_rgb(255, 215, 65) : make_color_rgb(75, 225, 255));
            draw_circle(_mech_x, _mech_y - 68, 72, false);
            draw_set_alpha(0.72 * _ap);
            draw_circle(_mech_x, _mech_y - 68, 74, true);
            draw_set_alpha(1.0);
        }

        // Stage 2 Armor Heat Shimmer + Thermal Radiator Vent Wisps + Incoming Salvo Warning Arcs
        if (_ts.stage == 2) {
            draw_set_alpha(0.16 + 0.10 * sin(_ts.timer * 0.25));
            draw_set_color(make_color_rgb(255, 165, 55));
            draw_circle(_mech_x, _mech_y - 68, 66 + sin(_ts.timer * 0.3) * 6, false);
            for (var _wisp = 0; _wisp < 5; _wisp++) {
                var _wy_off = ((_ts.timer * 2 + _wisp * 18) mod 54);
                var _wx_off = sin((_ts.timer + _wisp * 14) * 0.18) * 10;
                var _w_alpha = (1.0 - _wy_off / 54.0) * 0.55;
                draw_set_alpha(_w_alpha);
                draw_set_color((_wisp mod 2 == 0) ? make_color_rgb(255, 155, 65) : make_color_rgb(100, 235, 255));
                draw_circle(_mech_x - 22 + _wisp * 11 + _wx_off, _mech_y - 98 - _wy_off, 5, false);
            }
            var _salvo_warn = ((_ts.timer mod 16) < 8);
            if (_salvo_warn) {
                draw_set_alpha(0.85);
                draw_set_color(make_color_rgb(255, 110, 65));
                for (var _wy_i = 0; _wy_i < 2; _wy_i++) {
                    var _warn_y = _vy + 78 + _wy_i * 86;
                    draw_triangle(_vx + _vw - 32, _warn_y - 12, _vx + _vw - 32, _warn_y + 12, _vx + _vw - 12, _warn_y, false);
                    draw_set_color(c_white);
                    draw_text_transformed(_vx + _vw - 29, _warn_y - 8, "!", 0.72, 0.72, 0);
                    draw_set_color(make_color_rgb(255, 110, 65));
                }
            }
            draw_set_alpha(1.0);
        }

        // Stage 0 Ground Impact Dust Plume under Feet
        if (_ts.stage == 0 && _ts.hit_flash > 0) {
            draw_set_alpha(clamp(_ts.hit_flash / 8.0, 0, 1) * 0.48);
            draw_set_color(make_color_rgb(190, 170, 130));
            draw_ellipse(_mech_x - 56, _mech_y - 12, _mech_x + 56, _mech_y + 10, false);
            draw_set_alpha(1.0);
        }

        // Draw YOUR EXACT BUILT MECH (with animated strip + brief white impact silhouette flash!)
        if (sprite_exists(_draw_ms_spr)) {
            var _m_off_x = (_ts.mech_fire_timer > 8) ? -7 : ((_ts.hit_flash > 4) ? -5 : 0);
            var _m_img = floor(_ts.timer * 0.22) mod max(1, sprite_get_number(_draw_ms_spr));
            if (_ts.hit_flash > 5) gpu_set_fog(true, c_white, 0, 0);
            draw_sprite_ext(_draw_ms_spr, _m_img, _mech_x + _m_off_x, _mech_y, 1.20, 1.20, _draw_ms_ang, _ts.mech_col, 1.0);
            if (_ts.hit_flash > 5) gpu_set_fog(false, c_white, 0, 0);
        }
        // Stage 0 Glowing Heat-Scorch Ring & Ballistic Stress Pulse on Armor Hit
        if (_ts.stage == 0 && _ts.timer >= 39) {
            var _sc_a = (_ts.hit_flash > 0) ? 0.85 : 0.35;
            draw_set_alpha(_sc_a);
            draw_set_color((_ts.deflection_pct >= 90) ? make_color_rgb(100, 245, 255) : make_color_rgb(255, 120, 55));
            draw_circle(_mech_x + 14, _mech_y - 72, (_ts.hit_flash > 0) ? 16 : 9, true);
            draw_set_alpha(1.0);
        }
        // Mech muzzle blast cone + Continuous High-Energy Tracer/Beam Flash on Stage 3 firing ticks
        if (_ts.stage == 3 && _ts.mech_fire_timer > 9) {
            var _beam_x2 = _tx0 + 700;
            var _beam_y2 = _ty0 + 250;
            draw_set_alpha(0.75);
            draw_set_color(make_color_rgb(80, 240, 255));
            draw_line_width(_mech_x + 48, _mech_y - 76, _beam_x2, _beam_y2, 6);
            draw_set_color(c_white);
            draw_line_width(_mech_x + 48, _mech_y - 76, _beam_x2, _beam_y2, 2);
            draw_set_alpha(1.0);
            draw_set_color(make_color_rgb(130, 245, 255));
            draw_ellipse(_mech_x + 42, _mech_y - 88, _mech_x + 92, _mech_y - 64, false);
            draw_set_color(c_white);
            draw_ellipse(_mech_x + 48, _mech_y - 82, _mech_x + 76, _mech_y - 70, false);
        }
        draw_set_color(make_color_rgb(120, 245, 255));
        draw_text_transformed(_mech_x - 68, _mech_y + 4, string(_ts.mech_name) + " [" + string(_ts.mech_grade) + "]", 0.68, 0.68, 0);

        // Stage 0 Top-Right Live Deflection Telemetry Box (with Shell Deflection Angle Readout)
        if (_ts.stage == 0) {
            var _df_x = _vx + _vw - 245; var _df_y = _vy + 12;
            var _can_ric_ui = (_ts.final_hull >= 650 || _ts.mech_grade == "S" || _ts.mech_grade == "A");
            draw_set_color(make_color_rgb(10, 18, 28));
            draw_rectangle(_df_x, _df_y, _df_x + 229, _df_y + 52, false);
            draw_set_color((_ts.deflection_pct >= 90) ? make_color_rgb(90, 245, 255) : make_color_rgb(255, 165, 75));
            draw_rectangle(_df_x, _df_y, _df_x + 229, _df_y + 52, true);
            draw_set_color(make_color_rgb(180, 225, 255));
            draw_text_transformed(_df_x + 10, _df_y + 6, _can_ric_ui ? "BALLISTIC: 42° RICOCHET" : "BALLISTIC: ARMOR STRESS", 0.64, 0.64, 0);
            draw_set_color((_ts.deflection_pct >= 90) ? make_color_rgb(100, 255, 210) : make_color_rgb(255, 165, 75));
            draw_text_transformed(_df_x + 10, _df_y + 24, "ARMOR DEFLECTION: " + string(_ts.deflection_pct) + "%", 0.78, 0.78, 0);
        }

        // Stage 0 & Stage 3 Target Tank / Drone on the Right (x = _tx0 + 700 = 860)
        if (_ts.stage == 0 || _ts.stage == 3) {
            var _tgt_x = _tx0 + 700;
            var _tgt_y = _ty0 + 310;
            if (!_ts.target_dead) {
                var _tk_draw_spr = (_ts.stage == 0 && _ts.tank_fire_timer > 0 && sprite_exists(_ts.opfor_tank_fire_spr)) ? _ts.opfor_tank_fire_spr : _ts.opfor_tank_spr;
                var _tk_recoil = (_ts.stage == 0 && _ts.tank_fire_timer > 12) ? 7 : 0;
                if (sprite_exists(_tk_draw_spr)) {
                    draw_sprite_ext(_tk_draw_spr, floor(_ts.timer * 0.22) mod max(1, sprite_get_number(_tk_draw_spr)), _tgt_x + _tk_recoil, _tgt_y, -1.15, 1.15, 0, c_white, 1.0);
                }
                // Tank muzzle blast cone on Stage 0 firing ticks
                if (_ts.stage == 0 && _ts.tank_fire_timer > 13) {
                    draw_set_color(make_color_rgb(255, 200, 70));
                    draw_ellipse(_tgt_x - 102, _tgt_y - 78, _tgt_x - 44, _tgt_y - 52, false);
                    draw_set_color(c_white);
                    draw_ellipse(_tgt_x - 84, _tgt_y - 72, _tgt_x - 52, _tgt_y - 58, false);
                }
                // Stage 3 Lock-On Reticle Snap (t=1..34)
                if (_ts.stage == 3 && _ts.timer < 86) {
                    var _lr = lerp(74, 34, clamp(_ts.timer / 28.0, 0, 1));
                    var _lcx = _tgt_x; var _lcy = _tgt_y - 62;
                    var _locked = (_ts.timer >= 28);
                    draw_set_color(_locked ? make_color_rgb(255, 80, 80) : make_color_rgb(255, 220, 80));
                    draw_line_width(_lcx - _lr, _lcy - _lr, _lcx - _lr + 14, _lcy - _lr, 2);
                    draw_line_width(_lcx - _lr, _lcy - _lr, _lcx - _lr, _lcy - _lr + 14, 2);
                    draw_line_width(_lcx + _lr, _lcy - _lr, _lcx + _lr - 14, _lcy - _lr, 2);
                    draw_line_width(_lcx + _lr, _lcy - _lr, _lcx + _lr, _lcy - _lr + 14, 2);
                    draw_line_width(_lcx - _lr, _lcy + _lr, _lcx - _lr + 14, _lcy + _lr, 2);
                    draw_line_width(_lcx - _lr, _lcy + _lr, _lcx - _lr, _lcy + _lr - 14, 2);
                    draw_line_width(_lcx + _lr, _lcy + _lr, _lcx + _lr - 14, _lcy + _lr, 2);
                    draw_line_width(_lcx + _lr, _lcy + _lr, _lcx + _lr, _lcy + _lr - 14, 2);
                    draw_text_transformed(_lcx - 56, _lcy - _lr - 18, _locked ? "LOCKED | DIST 420m" : "ACQUIRING LOCK...", 0.66, 0.66, 0);
                }
                draw_set_color(make_color_rgb(255, 145, 115));
                draw_text_transformed(_tgt_x - 68, _tgt_y + 4, _ts.stage == 0 ? string(_ts.tank_label) : string(_ts.drone_label), 0.66, 0.66, 0);
            } else {
                // Lingering smoke & glowing embers at [ TARGET VAPORIZED ]
                for (var _em = 0; _em < 6; _em++) {
                    var _em_y = ((_ts.timer * 1.4 + _em * 15) mod 56);
                    var _em_x = _tgt_x + sin(_ts.timer * 0.14 + _em * 1.7) * 26;
                    draw_set_alpha((1.0 - _em_y / 56.0) * 0.50);
                    draw_set_color((_em mod 2 == 0) ? make_color_rgb(95, 95, 105) : make_color_rgb(255, 165, 65));
                    draw_circle(_em_x, _tgt_y - 18 - _em_y, (_em mod 2 == 0) ? 7 : 2.5, false);
                }
                draw_set_alpha(1.0);
                draw_set_color(make_color_rgb(255, 95, 75));
                draw_text_transformed(_tgt_x - 62, _tgt_y - 10, "[ TARGET VAPORIZED ]", 0.72, 0.72, 0);
            }
        }

        // Stage 2: Live Durability, Thermal & Scrolling Reactor Oscilloscope on Right
        if (_ts.stage == 2) {
            var _gx0 = _tx0 + 518;
            var _gy0 = _ty0 + 132;
            draw_set_color(make_color_rgb(12, 20, 32));
            draw_rectangle(_gx0, _gy0, _gx0 + 390, _gy0 + 216, false);
            draw_set_color(make_color_rgb(70, 175, 225));
            draw_rectangle(_gx0, _gy0, _gx0 + 390, _gy0 + 216, true);
            draw_set_color(make_color_rgb(255, 220, 85));
            draw_text_transformed(_gx0 + 14, _gy0 + 10, "LIVE STRUCTURAL & REACTOR TELEMETRY:", 0.76, 0.76, 0);

            var _int_pct = clamp(_ts.score_durab, 40, 100);
            draw_set_color(c_lime);
            draw_text_transformed(_gx0 + 14, _gy0 + 36, "HULL INTEGRITY UNDER BARRAGE: " + string(_int_pct) + "%", 0.72, 0.72, 0);
            draw_set_color(make_color_rgb(24, 34, 48));
            draw_rectangle(_gx0 + 14, _gy0 + 54, _gx0 + 374, _gy0 + 70, false);
            draw_set_color(c_lime);
            draw_rectangle(_gx0 + 16, _gy0 + 56, _gx0 + 16 + floor(356 * (_int_pct / 100.0)), _gy0 + 68, false);

            var _thm_pct = clamp(24 + floor(sin(_ts.timer * 0.14) * 7) + floor(_prog * 18), 10, 95);
            draw_set_color(make_color_rgb(90, 225, 255));
            draw_text_transformed(_gx0 + 14, _gy0 + 82, "REACTOR THERMAL LOAD: " + string(_thm_pct) + "% (NOMINAL)", 0.72, 0.72, 0);
            draw_set_color(make_color_rgb(24, 34, 48));
            draw_rectangle(_gx0 + 14, _gy0 + 100, _gx0 + 374, _gy0 + 116, false);
            draw_set_color(make_color_rgb(70, 210, 255));
            draw_rectangle(_gx0 + 16, _gy0 + 102, _gx0 + 16 + floor(356 * (_thm_pct / 100.0)), _gy0 + 114, false);

            // Live Scrolling Reactor Oscilloscope Waveform
            var _ox0 = _gx0 + 14; var _oy0 = _gy0 + 128; var _ow = 360; var _oh = 54;
            draw_set_color(make_color_rgb(8, 16, 22));
            draw_rectangle(_ox0, _oy0, _ox0 + _ow, _oy0 + _oh, false);
            draw_set_color(make_color_rgb(35, 95, 75));
            draw_rectangle(_ox0, _oy0, _ox0 + _ow, _oy0 + _oh, true);
            draw_line(_ox0, _oy0 + _oh * 0.5, _ox0 + _ow, _oy0 + _oh * 0.5);
            draw_set_color(make_color_rgb(90, 255, 165));
            var _prev_wx = _ox0; var _prev_wy = _oy0 + _oh * 0.5;
            for (var _wx = 8; _wx <= _ow; _wx += 8) {
                var _amp = (_ts.hit_flash > 0) ? 14 : 7;
                var _wy = _oy0 + _oh * 0.5 + sin((_wx + _ts.timer * 7) * 0.14) * _amp;
                draw_line_width(_prev_wx, _prev_wy, _ox0 + _wx, _wy, 2);
                _prev_wx = _ox0 + _wx; _prev_wy = _wy;
            }
            draw_set_color(make_color_rgb(200, 235, 250));
            draw_text_transformed(_gx0 + 14, _gy0 + 190, "ALLOY: " + string(_ts.alloy_name) + " | HULL: " + string(_ts.final_hull) + " HP", 0.68, 0.68, 0);
        }

        // Draw Expanding Shockwave / Sonic Boom Rings
        for (var _rgi = 0; _rgi < array_length(_ts.rings); _rgi++) {
            var _rg = _ts.rings[_rgi];
            draw_set_alpha(clamp(_rg.alpha, 0, 1));
            draw_set_color(_rg.col);
            draw_ellipse(_rg.x - _rg.r * _rg.oval + _shx, _rg.y - _rg.r + _shy, _rg.x + _rg.r * _rg.oval + _shx, _rg.y + _rg.r + _shy, true);
            draw_set_alpha(1.0);
        }

        // Draw Live Projectiles & Spinning Ricochet AP Shells
        for (var _shi = 0; _shi < array_length(_ts.shells); _shi++) {
            var _sh = _ts.shells[_shi];
            draw_set_color(_sh.col);
            if (_sh.ricochet) {
                var _dx_r = lengthdir_x(16, _sh.ang);
                var _dy_r = lengthdir_y(16, _sh.ang);
                draw_line_width(_sh.x - _dx_r + _shx, _sh.y - _dy_r + _shy, _sh.x + _dx_r + _shx, _sh.y + _dy_r + _shy, 4);
                draw_set_color(c_white);
                draw_circle(_sh.x + _shx, _sh.y + _shy, 3, false);
            } else {
                draw_line_width(_sh.x + _shx, _sh.y + _shy, _sh.x - _sh.vx * 1.4 + _shx, _sh.y - _sh.vy * 1.4 + _shy, 4);
                draw_set_color(c_white);
                draw_circle(_sh.x + _shx, _sh.y + _shy, 4, false);
            }
        }

        // Draw Animated spr_fx_spark Hits
        if (sprite_exists(spr_fx_spark)) {
            var _sfn = max(1, sprite_get_number(spr_fx_spark));
            for (var _sfi = 0; _sfi < array_length(_ts.spark_fx); _sfi++) {
                var _sf = _ts.spark_fx[_sfi];
                var _sfr = min(_sfn - 1, floor((_sf.age / 20.0) * _sfn));
                draw_sprite_ext(spr_fx_spark, _sfr, _sf.x + _shx, _sf.y + _shy, _sf.sc, _sf.sc, 0, c_white, 1.0);
            }
        }

        // Draw Multi-Burst Chain Explosions
        if (sprite_exists(spr_fx_explosion)) {
            var _exn = max(1, sprite_get_number(spr_fx_explosion));
            for (var _exi = 0; _exi < array_length(_ts.explosions); _exi++) {
                var _ex = _ts.explosions[_exi];
                var _exr = min(_exn - 1, floor((_ex.age / 36.0) * _exn));
                draw_sprite_ext(spr_fx_explosion, _exr, _ex.x + _shx, _ex.y + _shy, _ex.sc, _ex.sc, 0, c_white, 1.0);
            }
        }

        // Draw Flying Sparks
        for (var _spi = 0; _spi < array_length(_ts.sparks); _spi++) {
            var _sp = _ts.sparks[_spi];
            draw_set_color(_sp.col);
            draw_circle(_sp.x + _shx, _sp.y + _shy, 3, false);
        }

        // Draw Impact / Telemetry Floating Popups
        for (var _ppi = 0; _ppi < array_length(_ts.popups); _ppi++) {
            var _pp = _ts.popups[_ppi];
            draw_set_alpha(clamp(_pp.life / 20.0, 0, 1));
            draw_set_color(c_black);
            draw_text_transformed(_pp.x - 88 + _shx, _pp.y + 2 + _shy, _pp.txt, 0.86, 0.86, 0);
            draw_set_color(_pp.col);
            draw_text_transformed(_pp.x - 90 + _shx, _pp.y + _shy, _pp.txt, 0.86, 0.86, 0);
            draw_set_alpha(1.0);
        }

        // White Impact Flash Overlay inside Viewport
        if (_ts.flash > 0.01) {
            draw_set_alpha(_ts.flash);
            draw_set_color(c_white);
            draw_rectangle(_vx, _vy, _vx + _vw, _vy + _vh, false);
            draw_set_alpha(1.0);
        }

        // Top-Left Live Competitor PiP Telemetry Feed (Stages 0, 2, 3 -- Stage 1 has the full Split-Lane Race Tracker!)
        if (_ts.stage != 1) {
            var _pip_x = _vx + 12; var _pip_y = _vy + 10; var _pip_w = 248; var _pip_h = 66;
            draw_set_color(make_color_rgb(16, 12, 18));
            draw_rectangle(_pip_x, _pip_y, _pip_x + _pip_w, _pip_y + _pip_h, false);
            draw_set_color(make_color_rgb(240, 105, 85));
            draw_rectangle(_pip_x, _pip_y, _pip_x + _pip_w, _pip_y + _pip_h, true);
            if (sprite_exists(_ts.rival_spr)) {
                draw_sprite_ext(_ts.rival_spr, 0, _pip_x + 34, _pip_y + 56, 0.36, 0.36, 0, c_white, 1.0);
            }
            var _my_st_sc = (_ts.stage == 0) ? _ts.score_armor : ((_ts.stage == 2) ? _ts.score_durab : _ts.score_combat);
            var _rv_st_sc = (_ts.stage == 0) ? _ts.rival_s_arm : ((_ts.stage == 2) ? _ts.rival_s_dur : _ts.rival_s_cmb);
            draw_set_color(make_color_rgb(255, 155, 115));
            draw_text_transformed(_pip_x + 68, _pip_y + 6, "COMPETITOR FEED:", 0.62, 0.62, 0);
            draw_set_color(c_white);
            draw_text_transformed(_pip_x + 68, _pip_y + 22, string(_ts.rival_name), min(0.68, 172 / max(1, string_width(string(_ts.rival_name)))), 0.68, 0);
            draw_set_color((_my_st_sc >= _rv_st_sc) ? c_lime : make_color_rgb(255, 125, 95));
            draw_text_transformed(_pip_x + 68, _pip_y + 42, "BENCH: " + string(_rv_st_sc) + " [" + ((_my_st_sc >= _rv_st_sc) ? "OUTCLASSED!" : "TRAILING!") + "]", 0.66, 0.66, 0);
        }

        draw_set_color(_acc);
        draw_rectangle(_vx, _vy, _vx + _vw, _vy + _vh, true);

        // Bottom Dual-Channel Radio Intercom Box (Fixed top-left portrait origin + Range Officer!)
        var _ob_y = _ty0 + 444;
        var _ob_h = _th - 460;
        draw_set_color(make_color_rgb(14, 20, 32));
        draw_rectangle(_vx, _ob_y, _vx + _vw, _ob_y + _ob_h, false);
        draw_set_color(_acc);
        draw_rectangle(_vx, _ob_y, _vx + _vw, _ob_y + _ob_h, true);

        // Framed Portrait Bezel (spr_portrait_* has top-left origin 0,0)
        var _pbox_x = _vx + 12; var _pbox_y = _ob_y + 10; var _pbox_s = 98;
        draw_set_color(make_color_rgb(8, 12, 20));
        draw_rectangle(_pbox_x, _pbox_y, _pbox_x + _pbox_s, _pbox_y + _pbox_s, false);
        if (sprite_exists(_ts.observer_spr)) {
            var _ps = min((_pbox_s - 4) / max(1, sprite_get_width(_ts.observer_spr)), (_pbox_s - 4) / max(1, sprite_get_height(_ts.observer_spr)));
            draw_sprite_ext(_ts.observer_spr, 0, _pbox_x + 2, _pbox_y + 2, _ps, _ps, 0, c_white, 1.0);
        }
        draw_set_color(_acc);
        draw_rectangle(_pbox_x, _pbox_y, _pbox_x + _pbox_s, _pbox_y + _pbox_s, true);

        draw_set_color(_acc);
        draw_text_transformed(_vx + 124, _ob_y + 10, string(_ts.observer_name) + " | " + string(_ts.faction_name) + " PROCUREMENT BOARD:", 0.80, 0.80, 0);
        draw_set_color(c_white);
        draw_text_ext_transformed(_vx + 124, _ob_y + 32, "\"" + string(_ts.observer_bark) + "\"", 22, 955, 0.80, 0.80, 0);
        draw_set_color(make_color_rgb(125, 240, 195));
        draw_text_transformed(_vx + 124, _ob_y + 92, string(_ts.range_bark), min(0.72, 780 / max(1, string_width(string(_ts.range_bark)))), 0.72, 0);
    }
    // =====================================================================
    // STAGE 4: FINAL FACTION VERDICT & EXCLUSIVE CONTRACT OFFER
    // =====================================================================
    else {
        var _vx = _tx0 + 18;
        var _vy = _ty0 + 102;
        var _vw = _tw - 36;

        // Left Card: Submitted Prototype (Turntable + Fixed Anchor) + Observer Bezel
        draw_set_color(make_color_rgb(12, 20, 32));
        draw_rectangle(_vx, _vy, _vx + 310, _vy + 356, false);
        draw_set_color(_acc);
        draw_rectangle(_vx, _vy, _vx + 310, _vy + 356, true);

        // Tactical Showcase Turntable Ellipse under feet
        draw_set_alpha(0.28);
        draw_set_color(_acc);
        draw_ellipse(_vx + 72, _vy + 186, _vx + 238, _vy + 216, false);
        draw_set_alpha(0.85);
        draw_ellipse(_vx + 72, _vy + 186, _vx + 238, _vy + 216, true);
        draw_set_alpha(1.0);

        // Fixed foot anchor (_vy + 206, scale 1.12 -> head sits cleanly inside card!)
        if (sprite_exists(_ts.mech_spr)) {
            draw_sprite_ext(_ts.mech_spr, 0, _vx + 155, _vy + 206, 1.12, 1.12, 0, _ts.mech_col, 1.0);
        }
        draw_set_color(make_color_rgb(255, 225, 85));
        var _v_title = string(_ts.mech_name) + " [" + string(_ts.mech_grade) + "-TIER]";
        draw_text_transformed(_vx + 14, _vy + 220, _v_title, min(0.80, 282 / max(1, string_width(_v_title))), 0.80, 0);
        draw_set_color(make_color_rgb(155, 225, 255));
        draw_text_transformed(_vx + 14, _vy + 240, "ALLOY: " + string(_ts.alloy_name), min(0.70, 282 / max(1, string_width("ALLOY: " + string(_ts.alloy_name)))), 0.70, 0);
        draw_set_color(c_lime);
        draw_text_transformed(_vx + 14, _vy + 258, "HULL: " + string(_ts.final_hull) + " | SPD: " + string(_ts.final_spd) + " | DMG: " + string(_ts.final_dmg), 0.66, 0.66, 0);
        draw_set_color(make_color_rgb(100, 240, 255));
        draw_text_transformed(_vx + 14, _vy + 271, "PILOT: " + string(_ts.test_pilot_name) + " (+40 XP, +" + string(_ts.test_pilot_bonus) + " PTS)", min(0.62, 282 / max(1, string_width("PILOT: " + string(_ts.test_pilot_name) + " (+40 XP, +" + string(_ts.test_pilot_bonus) + " PTS)"))), 0.62, 0);

        // Fixed top-left portrait bezel inside card (_vy + 286 .. 348)
        var _vp_x = _vx + 14; var _vp_y = _vy + 286; var _vp_s = 60;
        draw_set_color(make_color_rgb(8, 12, 20));
        draw_rectangle(_vp_x, _vp_y, _vp_x + _vp_s, _vp_y + _vp_s, false);
        if (sprite_exists(_ts.observer_spr)) {
            var _ps2 = min((_vp_s - 4) / max(1, sprite_get_width(_ts.observer_spr)), (_vp_s - 4) / max(1, sprite_get_height(_ts.observer_spr)));
            draw_sprite_ext(_ts.observer_spr, 0, _vp_x + 2, _vp_y + 2, _ps2, _ps2, 0, c_white, 1.0);
        }
        draw_set_color(_acc);
        draw_rectangle(_vp_x, _vp_y, _vp_x + _vp_s, _vp_y + _vp_s, true);

        draw_set_color(_acc);
        draw_text_transformed(_vx + 86, _vy + 282, string(_ts.observer_name), 0.72, 0.72, 0);
        var _vq = (_ts.final_score >= 90) ? _ft.verdict_s : ((_ts.final_score >= 78) ? _ft.verdict_a : _ft.verdict_b);
        draw_set_color(c_white);
        draw_text_ext_transformed(_vx + 86, _vy + 300, "\"" + _vq + "\"", 20, 315, 0.66, 0.66, 0);

        // Right Card: Head-to-Head Rival Fly-Off Scorecard + Doctrine Weights
        var _rx = _vx + 326;
        var _rw = _vw - 326;
        draw_set_color(make_color_rgb(14, 22, 34));
        draw_rectangle(_rx, _vy, _rx + _rw, _vy + 356, false);
        draw_set_color(_ts.won_flyoff ? make_color_rgb(255, 210, 75) : make_color_rgb(235, 95, 85));
        draw_rectangle(_rx, _vy, _rx + _rw, _vy + 356, true);

        draw_set_color(make_color_rgb(255, 220, 85));
        draw_text_transformed(_rx + 18, _vy + 10, "HEAD-TO-HEAD FLY-OFF: YOUR PROTOTYPE vs. " + string(_ts.rival_name), min(0.80, (_rw - 36) / max(1, string_width("HEAD-TO-HEAD FLY-OFF: YOUR PROTOTYPE vs. " + string(_ts.rival_name)))), 0.80, 0);
        var _desig_prev = string(_ts.desig_prefix) + " \"" + string_upper(_ts.mech_name) + "\"";
        draw_set_color(make_color_rgb(125, 240, 195));
        var _doc_line = string(_ts.doctrine_tag) + ((_ts.pedigree_bonus > 0) ? (" | +" + string(_ts.pedigree_bonus) + " PEDIGREE") : "");
        draw_text_transformed(_rx + 18, _vy + 30, _doc_line, min(0.68, (_rw - 36) / max(1, string_width(_doc_line))), 0.68, 0);

        var _cat_labels = ["1. BALLISTIC ARMOR TRIAL", "2. HIGH-SPEED VERNIER SPRINT", "3. DURABILITY & THERMAL STRESS", "4. AUTOMATED LIVE-FIRE COMBAT"];
        var _cat_scores = [_ts.score_armor, _ts.score_speed, _ts.score_durab, _ts.score_combat];
        var _riv_scores = [_ts.rival_s_arm, _ts.rival_s_spd, _ts.rival_s_dur, _ts.rival_s_cmb];
        var _cat_cols   = [make_color_rgb(100, 235, 255), make_color_rgb(90, 245, 165), make_color_rgb(255, 210, 80), make_color_rgb(255, 130, 95)];

        for (var _ci = 0; _ci < 4; _ci++) {
            var _cy = _vy + 52 + _ci * 50;
            var _cv = _cat_scores[_ci];
            var _rv = _riv_scores[_ci];
            draw_set_color(c_white);
            draw_text_transformed(_rx + 18, _cy, _cat_labels[_ci], 0.72, 0.72, 0);
            draw_set_color((_cv >= _rv) ? c_lime : make_color_rgb(255, 120, 100));
            draw_text_transformed(_rx + _rw - 185, _cy, "YOU: " + string(_cv) + "  vs  RIVAL: " + string(_rv), 0.72, 0.72, 0);
            draw_set_color(make_color_rgb(24, 34, 48));
            draw_rectangle(_rx + 18, _cy + 19, _rx + _rw - 18, _cy + 34, false);
            draw_set_color(_cat_cols[_ci]);
            draw_rectangle(_rx + 20, _cy + 21, _rx + 20 + floor((_rw - 40) * (_cv / 100.0)), _cy + 32, false);
            // Rival benchmark vertical marker line!
            var _rmx = _rx + 20 + floor((_rw - 40) * (_rv / 100.0));
            draw_set_color(make_color_rgb(255, 90, 90));
            draw_line_width(_rmx, _cy + 16, _rmx, _cy + 37, 2);
        }

        // Final Fly-Off Verdict & Contract Offer Box
        draw_set_color(_ts.won_flyoff ? make_color_rgb(24, 20, 12) : make_color_rgb(34, 14, 16));
        draw_rectangle(_rx + 18, _vy + 258, _rx + _rw - 18, _vy + 344, false);
        draw_set_color(_ts.won_flyoff ? make_color_rgb(255, 215, 70) : make_color_rgb(245, 95, 85));
        draw_rectangle(_rx + 18, _vy + 258, _rx + _rw - 18, _vy + 344, true);

        if (_ts.won_flyoff) {
            draw_set_color(make_color_rgb(255, 225, 85));
            var _v_win = "FLY-OFF VICTORY: " + string(_ts.final_score) + " vs " + string(_ts.rival_score) + " [" + (_ts.is_block_upgrade ? "BLOCK UPGRADE APPROVED!" : ("ADOPTING " + _desig_prev)) + "]";
            draw_text_transformed(_rx + 28, _vy + 266, _v_win, min(0.80, (_rw - 56) / max(1, string_width(_v_win))), 0.80, 0);
            draw_set_color(c_lime);
            draw_text_transformed(_rx + 28, _vy + 292, "EXCLUSIVE: +" + string(_ts.offer_pay) + " Cr | +" + string(_ts.offer_royalty) + " Cr/Turn | +25 Rep (Rivals -25)", 0.70, 0.70, 0);
            draw_set_color(make_color_rgb(130, 220, 255));
            draw_text_transformed(_rx + 28, _vy + 314, "OPEN EXPORT: +" + string(_ts.open_pay) + " Cr | +" + string(_ts.open_royalty) + " Cr/Turn | Pitch to Others (Arms Paradox)", 0.70, 0.70, 0);
        } else {
            draw_set_color(make_color_rgb(255, 110, 95));
            draw_text_transformed(_rx + 28, _vy + 268, "BID REJECTED -- TRAILED " + string(_ts.rival_name) + " (" + string(_ts.final_score) + " vs " + string(_ts.rival_score) + ")", 0.82, 0.82, 0);
            draw_set_color(make_color_rgb(235, 200, 185));
            draw_text_transformed(_rx + 28, _vy + 298, "Refit armor, thrusters, or weapons to match " + string(_ts.faction_name) + " doctrine & retry!", 0.72, 0.72, 0);
            draw_set_color(make_color_rgb(130, 225, 255));
            draw_text_transformed(_rx + 28, _vy + 320, "You keep your prototype + receive +15,000 Cr Proving Grounds Telemetry.", 0.70, 0.70, 0);
        }

        // Angled Military Rubber-Stamp Seal Slam-In Animation (Pure GML)
        var _st_t = clamp((variable_struct_exists(_ts, "verdict_timer") ? _ts.verdict_timer : 12) / 12.0, 0, 1);
        var _st_sc = lerp(1.85, 1.0, _st_t);
        var _st_cx = _rx + _rw - 124;
        var _st_cy = _vy + 226;
        var _st_ang = 11;
        var _st_col = _ts.won_flyoff ? make_color_rgb(255, 215, 70) : make_color_rgb(255, 85, 80);
        var _st_txt = _ts.won_flyoff ? "CONTRACT APPROVED" : "TRIAL REJECTED";
        var _st_bw = 96 * _st_sc;
        var _st_bh = 20 * _st_sc;
        draw_set_alpha(0.22 + 0.65 * _st_t);
        draw_set_color(make_color_rgb(12, 16, 22));
        draw_rectangle(_st_cx - _st_bw, _st_cy - _st_bh, _st_cx + _st_bw, _st_cy + _st_bh, false);
        draw_set_color(_st_col);
        draw_rectangle(_st_cx - _st_bw, _st_cy - _st_bh, _st_cx + _st_bw, _st_cy + _st_bh, true);
        draw_rectangle(_st_cx - _st_bw + 3, _st_cy - _st_bh + 3, _st_cx + _st_bw - 3, _st_cy + _st_bh - 3, true);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_text_transformed(_st_cx, _st_cy, _st_txt, 0.80 * _st_sc, 0.80 * _st_sc, _st_ang);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        draw_set_alpha(1.0);

        // Bottom Action Buttons: 3-Way Negotiation (+ Blowout Spy Counter-Bid!) OR Rejection Telemetry (if Lost)
        var _by_v = _ty0 + 478;
        var _kb_ok = (!variable_struct_exists(_ts, "verdict_timer") || _ts.verdict_timer >= 6);
        var _kb_go = (_kb_ok && (keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_enter)));
        var _kb_esc = (_kb_ok && keyboard_check_pressed(vk_escape));
        if (_ts.won_flyoff) {
            var _btn_cnt = _ts.blowout_active ? 4 : 3;
            var _b_gap = 10;
            var _b3_w = floor((_vw - _b_gap * (_btn_cnt - 1)) / _btn_cnt);
            // 1. EXCLUSIVE FLEET LICENSE
            var _ex_hov = point_in_rectangle(_mx, _my, _vx, _by_v, _vx + _b3_w, _by_v + 74);
            if ((_ex_hov && _raw_click) || _kb_go) {
                var _fake_mech = {
                    name: _desig_prev,
                    blueprint_id: "bp_trial_" + string_lower(string_replace_all(_ts.mech_name, " ", "_")),
                    quality_grade: _ts.mech_grade,
                    locked_grade: _ts.mech_grade,
                    sprite_asset: _ts.mech_spr,
                    armor_rating: _ts.final_hull,
                    combat_rating: _ts.final_score * 6,
                    cost_cr: 180000
                };
                if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "award_procurement_contract")) {
                    obj_FactionManager.award_procurement_contract(_ts.faction_id, _fake_mech, { composite_score: _ts.final_score });
                    if (variable_struct_exists(obj_FactionManager.mass_production_contracts, _ts.faction_id)) {
                        var _mpc_ex = variable_struct_get(obj_FactionManager.mass_production_contracts, _ts.faction_id);
                        _mpc_ex.royalty_per_turn = _ts.offer_royalty;
                        _mpc_ex.sprite_asset = _ts.mech_spr;
                        _mpc_ex.exported_sprite_asset = _ts.mech_spr;
                    }
                    obj_FactionManager.add_diplomatic_cable(
                        _ft.rival_sender,
                        "SOL INTELLIGENCE NETWORK",
                        "EMERGENCY ALERT: " + string(_ts.faction_name) + " FIELDS " + _desig_prev,
                        "High Command confirms " + string(_ts.faction_name) + " signed an EXCLUSIVE contract for Iron Ridge's " + _desig_prev + " (Beat " + string(_ts.rival_name) + " " + string(_ts.final_score) + " to " + string(_ts.rival_score) + "). Frontline regiments placed on DEFCON-2.",
                        "URGENT",
                        "HOSTILE"
                    );
                } else if (instance_exists(obj_GameManager)) {
                    obj_GameManager.add_funds(_ts.offer_pay);
                }
                if (is_array(alerts_feed)) {
                    var _wire_msg = "BREAKING INTEL: " + string(_ts.faction_name) + " SIGNS EXCLUSIVE DEAL FOR " + _desig_prev + " -- DEFEATING " + string(_ts.rival_name) + "!";
                    array_insert(alerts_feed, 0, _wire_msg);
                    if (array_length(alerts_feed) > 10) array_pop(alerts_feed);
                    alert_index = 0; alert_timer = 0;
                }
                _ts.active = false;
                scr_audio_play_sfx(snd_ui_stamp, 1.0, 0.0);
                scr_audio_play_location_bgm("hq");
                show_toast("* EXCLUSIVE CONTRACT SIGNED WITH " + string(_ts.faction_name) + "! " + _desig_prev + " ENTERING TOOLING! *", make_color_rgb(255, 215, 70));
            }
            scr_draw_snes_button(_vx, _by_v, _b3_w, 74, "1. EXCLUSIVE LICENSE\n+" + string(_ts.offer_pay) + " Cr | +25 Rep", _ex_hov, false, make_color_rgb(70, 235, 145));

            // 2. OPEN EXPORT LICENSE
            var _op_x = _vx + _b3_w + _b_gap;
            var _op_hov = point_in_rectangle(_mx, _my, _op_x, _by_v, _op_x + _b3_w, _by_v + 74);
            if (_op_hov && _raw_click) {
                if (instance_exists(obj_GameManager)) {
                    obj_GameManager.add_funds(_ts.open_pay);
                    if (variable_instance_exists(obj_GameManager, "register_exported_blueprint_weakness")) {
                        obj_GameManager.register_exported_blueprint_weakness("bp_open_" + string_lower(string_replace_all(_ts.mech_name, " ", "_")), _desig_prev);
                    }
                }
                if (instance_exists(obj_FactionManager)) {
                    obj_FactionManager.modify_standing(_ts.faction_id, 12);
                    if (variable_instance_exists(obj_FactionManager, "mass_production_contracts") && variable_struct_exists(obj_FactionManager.mass_production_contracts, _ts.faction_id)) {
                        var _mpc_op = variable_struct_get(obj_FactionManager.mass_production_contracts, _ts.faction_id);
                        _mpc_op.replaced = true;
                        _mpc_op.replacement_name = _desig_prev;
                        _mpc_op.royalty_per_turn = _ts.open_royalty;
                        _mpc_op.adoption_stage = "TOOLING";
                        _mpc_op.tooling_turns_remaining = 2;
                        _mpc_op.sprite_asset = _ts.mech_spr;
                        _mpc_op.exported_sprite_asset = _ts.mech_spr;
                    }
                }
                if (is_array(alerts_feed)) {
                    var _wire_op = "ARMS MARKET: IRON RIDGE LICENSES OPEN-EXPORT " + _desig_prev + " TO " + string(_ts.faction_name) + " -- RIVAL BIDS REMAIN OPEN!";
                    array_insert(alerts_feed, 0, _wire_op);
                    if (array_length(alerts_feed) > 10) array_pop(alerts_feed);
                    alert_index = 0; alert_timer = 0;
                }
                _ts.active = false;
                scr_audio_play_sfx(snd_ui_stamp, 0.95, 0.05);
                scr_audio_play_location_bgm("hq");
                show_toast("OPEN EXPORT SIGNED: +" + string(_ts.open_pay) + " Cr & +" + string(_ts.open_royalty) + " Cr/Turn (Pitchable to other buyers)!", make_color_rgb(100, 225, 255));
            }
            scr_draw_snes_button(_op_x, _by_v, _b3_w, 74, "2. OPEN EXPORT\n+" + string(_ts.open_pay) + " Cr | Keep Pitching", _op_hov, false, make_color_rgb(95, 205, 255));

            // 3. BLOWOUT SPY COUNTER-OFFER (High-Stakes Betrayal: +25% Cash, -30 Host Rep!)
            var _next_x = _op_x + _b3_w + _b_gap;
            if (_ts.blowout_active) {
                var _spy_hov = point_in_rectangle(_mx, _my, _next_x, _by_v, _next_x + _b3_w, _by_v + 74);
                if (_spy_hov && _raw_click) {
                    var _spy_ft = variable_struct_exists(trial_faction_theater, _ts.spy_fac_id) ? variable_struct_get(trial_faction_theater, _ts.spy_fac_id) : trial_faction_theater.faction_b;
                    var _spy_desig = _spy_ft.desig_prefix + " \"" + string_upper(_ts.mech_name) + "\"";
                    if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(_ts.spy_offer_pay);
                    if (instance_exists(obj_FactionManager)) {
                        obj_FactionManager.modify_standing(_ts.faction_id, -30); // Public humiliation of jilted host!
                        obj_FactionManager.modify_standing(_ts.spy_fac_id, 25);
                        if (variable_instance_exists(obj_FactionManager, "mass_production_contracts") && variable_struct_exists(obj_FactionManager.mass_production_contracts, _ts.spy_fac_id)) {
                            var _mpc_sp = variable_struct_get(obj_FactionManager.mass_production_contracts, _ts.spy_fac_id);
                            _mpc_sp.replaced = true;
                            _mpc_sp.replacement_name = _spy_desig;
                            _mpc_sp.royalty_per_turn = _ts.spy_offer_royalty;
                            _mpc_sp.adoption_stage = "TOOLING";
                            _mpc_sp.tooling_turns_remaining = 2;
                            _mpc_sp.sprite_asset = _ts.mech_spr;
                            _mpc_sp.exported_sprite_asset = _ts.mech_spr;
                        }
                        obj_FactionManager.add_diplomatic_cable(
                            string(_ts.faction_name),
                            "IRON RIDGE PMC",
                            "DIPLOMATIC OUTRAGE: PROVING GROUNDS BETRAYAL!",
                            "You used our proving grounds to stage a bidding war and sold " + _spy_desig + " to " + string(_ts.spy_fac_name) + " right under our noses! (-30 Standing)",
                            "URGENT",
                            "HOSTILE"
                        );
                    }
                    if (is_array(alerts_feed)) {
                        var _wire_sp = "SCANDAL: IRON RIDGE WALKS OUT ON " + string(_ts.faction_name) + " -- SELLS " + _spy_desig + " TO " + string(_ts.spy_fac_name) + " FOR +" + string(_ts.spy_offer_pay) + " Cr!";
                        array_insert(alerts_feed, 0, _wire_sp);
                        if (array_length(alerts_feed) > 10) array_pop(alerts_feed);
                        alert_index = 0; alert_timer = 0;
                    }
                    _ts.active = false;
                    scr_audio_play_sfx(snd_ui_stamp, 1.0, 0.0);
                    scr_audio_play_location_bgm("hq");
                    show_toast("* SPY COUNTER-BID ACCEPTED! +" + string(_ts.spy_offer_pay) + " Cr FROM " + string(_ts.spy_fac_name) + " (-30 HOST REP)! *", make_color_rgb(255, 185, 65));
                }
                scr_draw_snes_button(_next_x, _by_v, _b3_w, 74, "* SPY BID: " + ((_ts.spy_fac_id == "faction_b") ? "COLONY" : "TERRAN") + "\n+" + string(_ts.spy_offer_pay) + " Cr (-30 Host)", _spy_hov, false, make_color_rgb(255, 165, 60));
                _next_x += _b3_w + _b_gap;
            }

            // 4. DECLINE & KEEP PRIVATE FOR PMC
            var _dec_hov = point_in_rectangle(_mx, _my, _next_x, _by_v, _vx + _vw, _by_v + 74);
            if ((_dec_hov && _raw_click) || _kb_esc) {
                if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(25000);
                _ts.active = false;
                scr_audio_play_ui("cancel");
                scr_audio_play_location_bgm("hq");
                show_toast("DECLINED CONTRACT -- KEPT " + string(_ts.mech_name) + " EXCLUSIVE (+25,000 Cr Telemetry Bonus)!", make_color_rgb(180, 210, 240));
            }
            scr_draw_snes_button(_next_x, _by_v, _vx + _vw - _next_x, 74, "KEEP PRIVATE [ESC]\n+25,000 Cr Telemetry", _dec_hov, false, make_color_rgb(155, 175, 205));
        } else {
            // REJECTED: Keep Mech + Collect Telemetry to Refit & Retry!
            var _rej_hov = point_in_rectangle(_mx, _my, _vx + 160, _by_v, _vx + _vw - 160, _by_v + 74);
            if ((_rej_hov && _raw_click) || _kb_go || _kb_esc) {
                if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(15000);
                _ts.active = false;
                scr_audio_play_ui("cancel");
                scr_audio_play_location_bgm("hq");
                show_toast("TRIAL REJECTED -- +15,000 Cr TELEMETRY LOGGED. REFIT IN HANGAR & RETRY!", make_color_rgb(255, 175, 85));
            }
            scr_draw_snes_button(_vx + 160, _by_v, _vw - 320, 74, "[ RETURN TO HANGAR & COLLECT +15,000 Cr TELEMETRY TO REFIT ]", _rej_hov, false, make_color_rgb(255, 140, 90));
        }
    }
}

// =========================================================================
// BREAKTHROUGH / S-GRADE METALLURGICAL SPEC CARD MODAL (GLOWING INGOT + PATENT!)
// =========================================================================
if (variable_instance_exists(id, "alloy_spec_modal") && is_struct(alloy_spec_modal)) {
    var _as = alloy_spec_modal;
    draw_set_alpha(0.84); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);

    var _asw = 640; var _ash = 380;
    var _asx = floor((_gw - _asw) * 0.5); var _asy = floor((_gh - _ash) * 0.5);
    var _as_col = (_as.grade == "S") ? make_color_rgb(255, 215, 70) : make_color_rgb(90, 235, 255);
    scr_draw_snes_panel(_asx, _asy, _asw, _ash, _as.is_new ? "BREAKTHROUGH METALLURGICAL DISCOVERY!" : "S-GRADE MASTERWORK INGOT CERTIFIED!", _as_col, true, 0.04);

    // Glowing Ingot Swatch + Animated Diagonal Specular Sheen
    var _ix = _asx + 28; var _iy = _asy + 56; var _iw = 160; var _ih = 110;
    scr_draw_alloy_swatch(_ix, _iy, _iw, _ih, _as.alloy_id);
    var _sh_p = frac(current_time * 0.0008);
    var _sh_x = _ix + floor(_sh_p * (_iw - 24));
    draw_set_alpha(0.35); draw_set_color(c_white);
    draw_line_width(_sh_x, _iy + 4, _sh_x + 20, _iy + _ih - 4, 8);
    draw_set_alpha(1.0);
    draw_set_color(_as_col);
    draw_rectangle(_ix, _iy, _ix + _iw, _iy + _ih, true);

    // Grade Stamp Badge
    draw_set_color(make_color_rgb(24, 18, 10));
    draw_rectangle(_ix, _iy + 120, _ix + _iw, _iy + 168, false);
    draw_set_color(_as_col);
    draw_rectangle(_ix, _iy + 120, _ix + _iw, _iy + 168, true);
    draw_text_transformed(_ix + 14, _iy + 128, "GRADE: [" + string(_as.grade) + "-TIER]", 0.90, 0.90, 0);
    draw_set_color(c_lime);
    draw_text_transformed(_ix + 14, _iy + 148, "YIELD: +" + string(_as.qty) + "x INGOTS", 0.76, 0.76, 0);

    // Right Column: Alloy Name, Stats, Active Trait & Field Verdict
    var _rx = _asx + 208;
    var _rw = _asw - 228;
    draw_set_color(make_color_rgb(255, 225, 85));
    var _disp_nm = alloy_rename_active ? (alloy_rename_buf + "_") : string(_as.name);
    draw_text_transformed(_rx, _asy + 56, _disp_nm, min(0.95, _rw / max(1, string_width(_disp_nm))), 0.95, 0);
    draw_set_color(make_color_rgb(100, 240, 255));
    draw_text_transformed(_rx, _asy + 80, "ACTIVE TRAIT: [" + format_display_label(_as.primary_trait) + "]", 0.80, 0.80, 0);

    draw_set_color(make_color_rgb(14, 22, 34));
    draw_rectangle(_rx, _asy + 104, _rx + _rw, _asy + 196, false);
    draw_set_color(make_color_rgb(60, 125, 180));
    draw_rectangle(_rx, _asy + 104, _rx + _rw, _asy + 196, true);
    draw_set_color(c_lime);
    draw_text_transformed(_rx + 12, _asy + 112, "ARMOR HP: " + string(_as.armor_hp), 0.78, 0.78, 0);
    draw_text_transformed(_rx + 210, _asy + 112, "DENSITY: " + string(_as.density_g_cm3) + " g/cm3", 0.78, 0.78, 0);
    draw_set_color(make_color_rgb(120, 225, 255));
    draw_text_transformed(_rx + 12, _asy + 136, "HEAT VENT: " + string(_as.thermal_rate), 0.78, 0.78, 0);
    draw_text_transformed(_rx + 210, _asy + 136, "SUPERCON: " + string(_as.superconductivity), 0.78, 0.78, 0);
    draw_set_color(make_color_rgb(255, 225, 115));
    draw_text_transformed(_rx + 12, _asy + 164, "VERDICT: " + string(_as.field_verdict), min(0.72, (_rw - 24) / max(1, string_width("VERDICT: " + string(_as.field_verdict)))), 0.72, 0);

    // Inline Rename & Patent Row (for custom alloys!)
    if (_as.is_custom) {
        var _rn_hov = point_in_rectangle(_mx, _my, _rx, _asy + 208, _rx + 196, _asy + 240);
        if (_rn_hov && _raw_click) {
            if (alloy_rename_active) {
                alloy_rename_active = false;
                if (string_trim(alloy_rename_buf) != "") {
                    _as.name = string_trim(alloy_rename_buf);
                    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.alloy_catalog, _as.alloy_id)) {
                        variable_struct_get(obj_GameManager.alloy_catalog, _as.alloy_id).name = _as.name;
                    }
                    var _cdx_all = scr_alloy_codex_get_all();
                    for (var _ci2 = 0; _ci2 < array_length(_cdx_all); _ci2++) {
                        if (_cdx_all[_ci2].code == _as.alloy_id) _cdx_all[_ci2].name = _as.name;
                    }
                    show_toast("ALLOY RENAMED: " + _as.name + "!", c_lime);
                }
            } else {
                alloy_rename_active = true;
                alloy_rename_buf = _as.name;
                keyboard_lastchar = "";
            }
            scr_audio_play_ui("select");
        }
        scr_draw_snes_button(_rx, _asy + 208, 196, 32, alloy_rename_active ? "[SAVE CUSTOM NAME]" : "[RENAME ALLOY]", _rn_hov, alloy_rename_active, make_color_rgb(100, 200, 255));

        var _pt_hov = (!_as.patented && point_in_rectangle(_mx, _my, _rx + 206, _asy + 208, _rx + _rw, _asy + 240));
        if (_pt_hov && _raw_click && instance_exists(obj_GameManager)) {
            if (obj_GameManager.spend_funds(10000)) {
                _as.patented = true;
                obj_GameManager.alloy_patent_royalties += 4000;
                scr_audio_play_sfx(snd_ui_stamp, 1.0, 0.0);
                show_toast("* PATENT REGISTERED: " + _as.name + " (+4,000 Cr/Turn Passive Licensing)! *", make_color_rgb(255, 215, 70));
            } else {
                show_toast("NEED 10,000 Cr TO FILE PATENT!", c_red);
            }
        }
        scr_draw_snes_button(_rx + 206, _asy + 208, _rw - 206, 32, _as.patented ? "[* PATENTED (+4k/T)]" : "[PATENT ALLOY -10k]", _pt_hov, _as.patented, _as.patented ? c_lime : make_color_rgb(255, 200, 70));
    }

    // Bottom Actions: Use in Mech Builder OR Close
    var _ub_hov = point_in_rectangle(_mx, _my, _asx + 28, _asy + 314, _asx + 390, _asy + 358);
    if (_ub_hov && _raw_click) {
        pending_builder_alloy_id = _as.alloy_id;
        alloy_spec_modal = undefined;
        alloy_rename_active = false;
        active_tab = 1;
        factory_subtab = 1;
        scr_audio_play_ui("confirm");
        show_toast("LOADED INTO MECH BUILDER: " + _as.name + "!", c_lime);
    }
    scr_draw_snes_button(_asx + 28, _asy + 314, 362, 44, ">> USE IN MECH BUILDER <<", _ub_hov, false, make_color_rgb(70, 235, 145));

    var _cl_hov = point_in_rectangle(_mx, _my, _asx + 406, _asy + 314, _asx + _asw - 28, _asy + 358);
    if ((_cl_hov && _raw_click) || (!alloy_rename_active && keyboard_check_pressed(vk_escape))) {
        alloy_spec_modal = undefined;
        alloy_rename_active = false;
        scr_audio_play_ui("select");
    }
    scr_draw_snes_button(_asx + 406, _asy + 314, _asw - 434, 44, "[CONTINUE SMELTING]", _cl_hov, false, make_color_rgb(130, 195, 255));
}

// =========================================================================
// 3-SLIDE LONE SALVAGER DISCOVERY INTRO ("USN-X HEPHAESTUS // FORGE OS")
// =========================================================================
if (variable_instance_exists(id, "salvager_intro_active") && salvager_intro_active) {
    draw_set_alpha(0.94); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _sw = 820; var _sh = 440;
    var _sx0 = floor((_gw - _sw) * 0.5); var _sy0 = floor((_gh - _sh) * 0.5);

    var _slides = [
        {
            hdr: "TRANSMISSION 01/03 | LAGRANGE DEBRIS BELT -- TUG MULE-09",
            title: "DEAD DRIFT IN THE SCRAPLINE",
            body: "Three weeks without a salvage haul. Your belt tug Mule-09 is bleeding reactor coolant in the Lagrange graveyard -- until passive LiDAR pings a 400-meter radar-absorbing shadow buried beneath orbital slag.\n\nNo transponder. No hull registry. Just pre-war armor plate older than the Terran Coalition itself.",
            os: "FORGE OS: [DORMANT -- DETECTING EXTERNAL CUTTING TORCH ON AIRLOCK 04...]",
            col: make_color_rgb(100, 210, 255)
        },
        {
            hdr: "TRANSMISSION 02/03 | DERELICT HULL -- USN-X HEPHAESTUS",
            title: "THE PRE-WAR FOUNDRY DREADNOUGHT",
            body: "You torch through the airlock alone. Inside isn't a warship -- it's the USN-X Hephaestus, an abandoned pre-war Mobile Foundry Ship. Cold molecular crucibles, dead gantries, and in Bay 1: dusty blueprints for a 16-meter bipedal combat machine no modern army has ever built.\n\nPower bus 01 flickers alive under your suit battery.",
            os: "HEPHAESTUS FORGE OS v0.9: WELCOME, OPERATOR. ZERO COMBAT FRAMES IN BAY 1.",
            col: make_color_rgb(90, 245, 165)
        },
        {
            hdr: "TRANSMISSION 03/03 | IFF BEACON LEAK -- SYNDICATE BOARDERS!",
            title: "UNINVITED COMPANY AT THE AIRLOCK",
            body: "The moment the main bus wakes, Hephaestus blasts a 40-year-old pre-war military IFF ping across the entire Sol System -- and proximity sirens howl. Three Syndicate conventional raiders tagged your tug first and are burning straight for the outer dockyard apron to seize the wreck.\n\nThe superpowers will be tracking this signal within hours. Build humanity's first Mobile Suit before the pirates cut through the bay doors.",
            os: "HEPHAESTUS FORGE OS: DIRECTIVE 1 -- COLD-START CRUCIBLE & SINTER LOT-01 ALLOY.",
            col: make_color_rgb(255, 165, 70)
        }
    ];
    var _cur_sl = _slides[clamp(salvager_intro_slide, 0, 2)];
    scr_draw_snes_panel(_sx0, _sy0, _sw, _sh, _cur_sl.hdr, _cur_sl.col, true, 0.04);

    // Subtle Slide Progress Pills (01 / 02 / 03)
    for (var _spi_s = 0; _spi_s < 3; _spi_s++) {
        var _plx = _sx0 + _sw - 146 + _spi_s * 42;
        var _ply = _sy0 + 7;
        var _pl_act = (_spi_s == salvager_intro_slide);
        var _pl_done = (_spi_s < salvager_intro_slide);
        draw_set_color(_pl_act ? _cur_sl.col : (_pl_done ? make_color_rgb(35, 70, 52) : make_color_rgb(16, 24, 36)));
        draw_rectangle(_plx, _ply, _plx + 36, _ply + 16, false);
        draw_set_color(_pl_act ? c_white : make_color_rgb(65, 90, 120));
        draw_rectangle(_plx, _ply, _plx + 36, _ply + 16, true);
        draw_set_color(_pl_act ? c_black : make_color_rgb(175, 210, 240));
        draw_text_transformed(_plx + 10, _ply + 1, "0" + string(_spi_s + 1), 0.72, 0.72, 0);
    }

    // Starfield / Derelict Silhouette Viewport Header
    draw_set_color(make_color_rgb(8, 14, 22));
    draw_rectangle(_sx0 + 24, _sy0 + 50, _sx0 + _sw - 24, _sy0 + 148, false);
    draw_set_color(_cur_sl.col);
    draw_rectangle(_sx0 + 24, _sy0 + 50, _sx0 + _sw - 24, _sy0 + 148, true);
    draw_set_color(make_color_rgb(175, 220, 255));
    for (var _ssi = 0; _ssi < 24; _ssi++) {
        draw_point(_sx0 + 34 + ((_ssi * 97 + salvager_intro_slide * 53) mod (_sw - 68)), _sy0 + 58 + ((_ssi * 37) mod 82));
    }
    draw_set_color(_cur_sl.col);
    draw_text_transformed(_sx0 + 42, _sy0 + 82, _cur_sl.title, 1.35, 1.35, 0);

    // Story Copy (tightened wrap width inside _sw - 84)
    draw_set_color(make_color_rgb(225, 238, 255));
    draw_text_ext_transformed(_sx0 + 32, _sy0 + 168, _cur_sl.body, 26, floor((_sw - 84) / 0.86), 0.86, 0.86, 0);

    // Pre-War Ship AI Terminal Line
    draw_set_color(make_color_rgb(12, 22, 18));
    draw_rectangle(_sx0 + 24, _sy0 + 318, _sx0 + _sw - 24, _sy0 + 356, false);
    draw_set_color(_cur_sl.col);
    draw_rectangle(_sx0 + 24, _sy0 + 318, _sx0 + _sw - 24, _sy0 + 356, true);
    draw_text_transformed(_sx0 + 36, _sy0 + 330, _cur_sl.os, min(0.76, (_sw - 72) / max(1, string_width(_cur_sl.os))), 0.76, 0);

    // Buttons: [BACK] (on slides 2-3), Next / Begin Salvage & Skip to Sandbox
    var _has_back_s = (salvager_intro_slide > 0);
    var _nx_x = _has_back_s ? (_sx0 + 148) : (_sx0 + 24);
    var _nx_w = _has_back_s ? 392 : 516;
    if (_has_back_s) {
        var _bk_hov = point_in_rectangle(_mx, _my, _sx0 + 24, _sy0 + 372, _sx0 + 138, _sy0 + 420);
        if (_bk_hov && _raw_click) {
            salvager_intro_slide = max(0, salvager_intro_slide - 1);
            scr_audio_play_ui("tab");
        }
        scr_draw_snes_button(_sx0 + 24, _sy0 + 372, 114, 48, "[< BACK]", _bk_hov, false, make_color_rgb(130, 175, 220));
    }

    var _nx_hov = point_in_rectangle(_mx, _my, _nx_x, _sy0 + 372, _nx_x + _nx_w, _sy0 + 420);
    if ((_nx_hov && _raw_click) || keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_enter)) {
        if (salvager_intro_slide < 2) {
            salvager_intro_slide++;
            scr_audio_play_ui("tab");
        } else {
            salvager_intro_active = false;
            active_tab = 0; // Start directly in [3] R&D FORGE (Crucible)
            rd_subtab = 0;
            crucible_subview = 0;
            scr_audio_play_ui("confirm");
            scr_audio_play_location_bgm("prototyping");
            show_toast("FORGE OS ONLINE: Smelt your first alloy to plate humanity's first Mobile Suit!", c_lime);
        }
    }
    scr_draw_snes_button(_nx_x, _sy0 + 372, _nx_w, 48, (salvager_intro_slide < 2) ? ">> NEXT TRANSMISSION [SPACE] <<" : ">> WAKE CRUCIBLE & BEGIN SALVAGE <<", _nx_hov, false, make_color_rgb(70, 235, 145));

    var _sks_hov = point_in_rectangle(_mx, _my, _sx0 + 556, _sy0 + 372, _sx0 + _sw - 24, _sy0 + 420);
    if (_sks_hov && _raw_click) {
        if (instance_exists(obj_GameManager)) obj_GameManager.skip_tutorial();
        else salvager_intro_active = false;
    }
    scr_draw_snes_button(_sx0 + 556, _sy0 + 372, _sw - 580, 48, "[SKIP TO SANDBOX]", _sks_hov, false, make_color_rgb(215, 155, 85));
}

// =========================================================================
// GIHREN'S GREED LAST-STAND FACTION CRISIS INTERVENTION MODAL
// =========================================================================
if (instance_exists(obj_GameManager) && obj_GameManager.pending_crisis_modal && is_struct(obj_GameManager.active_faction_crisis) && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _cm = obj_GameManager.active_faction_crisis;
    draw_set_alpha(0.88); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _cw0 = 820; var _ch0 = 420;
    var _cx0 = floor((_gw - _cw0) * 0.5); var _cy0 = floor((_gh - _ch0) * 0.5);
    scr_draw_snes_panel(_cx0, _cy0, _cw0, _ch0, "SOL-WIDE RED ALERT // " + _cm.title, make_color_rgb(255, 75, 70), true, 0.04);

    draw_set_color(make_color_rgb(255, 215, 80));
    draw_text_transformed(_cx0 + 24, _cy0 + 46, "SOURCE: " + _cm.faction_name + "  |  COUNTDOWN: " + string(_cm.turns_left) + " TURN(S) REMAINING  |  INTERCEPT BOUNTY: +" + string(_cm.bounty_cr) + " Cr", 0.80, 0.80, 0);

    draw_set_color(make_color_rgb(225, 238, 255));
    draw_text_ext_transformed(_cx0 + 24, _cy0 + 78, _cm.brief, 22, 920, 0.84, 0.84, 0);

    // Choice 1: Launch Direct Intercept Sortie!
    var _cb1_y = _cy0 + 206;
    var _cb1_hov = point_in_rectangle(_mx, _my, _cx0 + 24, _cb1_y, _cx0 + _cw0 - 24, _cb1_y + 52);
    if (_cb1_hov && _raw_click && room_exists(rm_combat)) {
        var _csec = scr_territory_get(_cm.sector_id);
        obj_GameManager.pending_crisis_modal = false;
        obj_GameManager.active_combat_context = {
            sector_id: _cm.sector_id,
            sector_name: "CRISIS INTERCEPT // " + _cm.title,
            region: !is_undefined(_csec) ? _csec.region : "SPACE",
            subregion: _cm.faction_name,
            controlling_faction: _cm.faction_id,
            defense_rating: 85,
            garrison_unit: _cm.title + " Defense Guard",
            is_invasion: true,
            is_crisis_intercept: true,
            mission_objective: "DEMOLITION",
            recon_active: true,
            sabotaged_active: false,
            origin_base_id: obj_GameManager.flagship.current_sector_id
        };
        scr_audio_play_location_bgm("nemesis");
        if (_cm.faction_id != "pmc" && variable_instance_exists(obj_GameManager, "flag_bond_conflict_of_interest")) {
            obj_GameManager.flag_bond_conflict_of_interest(_cm.faction_id);
        }
        room_goto(rm_combat);
    }
    scr_draw_snes_button(_cx0 + 24, _cb1_y, _cw0 - 48, 52, ">> 1. LAUNCH DIRECT INTERCEPT SORTIE (STOP CRISIS & CLAIM +" + string(_cm.bounty_cr div 1000) + "k Cr) <<", _cb1_hov, false, make_color_rgb(255, 95, 80));

    // Choice 2: Moral-Dilemma Exploit / Crucible Countermeasure!
    var _cb2_y = _cy0 + 270;
    var _cb2_hov = point_in_rectangle(_mx, _my, _cx0 + 24, _cb2_y, _cx0 + _cw0 - 24, _cb2_y + 52);
    if (_cb2_hov && _raw_click) {
        var _eres = obj_GameManager.execute_crisis_exploit_choice();
        show_toast(_eres.msg, _eres.ok ? c_lime : c_orange);
        scr_audio_play_ui(_eres.ok ? "confirm" : "cancel");
    }
    scr_draw_snes_button(_cx0 + 24, _cb2_y, _cw0 - 48, 52, "2. " + _cm.exploit_lbl, _cb2_hov, false, make_color_rgb(255, 200, 65));

    // Choice 3: Hold / Monitor (prepare fleet or upgrade Forge first)
    var _cb3_y = _cy0 + 338;
    var _cb3_hov = point_in_rectangle(_mx, _my, _cx0 + 24, _cb3_y, _cx0 + _cw0 - 24, _cb3_y + 44);
    if (_cb3_hov && _raw_click) {
        obj_GameManager.pending_crisis_modal = false;
        scr_audio_play_ui("click");
    }
    scr_draw_snes_button(_cx0 + 24, _cb3_y, _cw0 - 48, 44, "3. [HOLD & MONITOR -- KEEP PREPARING (REOPEN FROM WAR MAP BANNER)]", _cb3_hov, false, make_color_rgb(100, 185, 235));
}

// =========================================================================
// HOI4-STYLE SOL WAR LEDGER MODAL (BILLIONS POPULATION, MANPOWER & WAR SCORE)
// =========================================================================
if (war_ledger_open && instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "war_demographics") && !title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active() && !debrief_modal_open && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _fm_wl = obj_FactionManager;
    draw_set_alpha(0.86); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _wlw = 1040; var _wlh = 684;
    var _wlx = floor((_gw - _wlw) * 0.5); var _wly = floor((_gh - _wlh) * 0.5);
    scr_draw_snes_panel(_wlx, _wly, _wlw, _wlh, "SOL SYSTEM WAR LEDGER // POPULATION, BONDS, CORRIDORS & WAR SCORE", make_color_rgb(255, 200, 70), true, 0.04);

    // Header Summary Ribbon + Phase Badge + Sub-View Toggle ([FACTION LEDGER] / [CAMPAIGN HORIZON])
    var _wl_pstat = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_campaign_phase_status"))
        ? obj_GameManager.get_campaign_phase_status()
        : {
            phase_num: 1,
            phase_name: "SURVIVAL & FOUNDATION",
            goal_summary: "Smelt alloys, build your vanguard squad, and secure regional footing.",
            paths: []
        };

    draw_set_color(make_color_rgb(255, 110, 95));
    draw_text_transformed(_wlx + 20, _wly + 43, "CASUALTIES: " + _fm_wl.format_pop_m(_fm_wl.global_casualties_m), 0.72, 0.72, 0);
    draw_set_color(make_color_rgb(90, 235, 165));
    draw_text_transformed(_wlx + 195, _wly + 43, "PMC: " + string(_fm_wl.pmc_war_contribution) + "%", 0.72, 0.72, 0);
    if (variable_instance_exists(_fm_wl, "counter_hegemony_bloc") && is_struct(_fm_wl.counter_hegemony_bloc)) {
        var _w_bloc = _fm_wl.counter_hegemony_bloc;
        draw_set_color(_w_bloc.active ? make_color_rgb(255, 140, 85) : make_color_rgb(140, 165, 195));
        var _w_bloc_str = _w_bloc.active ? ("BLOC: " + string(_w_bloc.cohesion) + "% (" + string(_w_bloc.peace_truce_turns_left) + "T)") : "BLOC: DORMANT (<38%)";
        draw_text_transformed(_wlx + 310, _wly + 43, _w_bloc_str, min(0.70, 190 / max(1, string_width(_w_bloc_str))), 0.70, 0);
    }

    // Compact Phase Badge in War Ledger Header
    var _wl_pbx = _wlx + 508; var _wl_pby = _wly + 38;
    draw_set_color(make_color_rgb(18, 28, 44));
    draw_rectangle(_wl_pbx, _wl_pby, _wl_pbx + 98, _wl_pby + 26, false);
    draw_set_color(make_color_rgb(255, 215, 75));
    draw_rectangle(_wl_pbx, _wl_pby, _wl_pbx + 98, _wl_pby + 26, true);
    draw_text_transformed(_wl_pbx + 10, _wl_pby + 6, "PHASE " + string(_wl_pstat.phase_num) + "/3", 0.72, 0.72, 0);

    // Sub-View Toggle Buttons
    var _vt1_x = _wlx + 616; var _vt1_w = 144;
    var _vt1_hov = point_in_rectangle(_mx, _my, _vt1_x, _wly + 38, _vt1_x + _vt1_w, _wly + 64);
    if (_vt1_hov && _raw_click) {
        war_ledger_view = "LEDGER";
        scr_audio_play_ui("tab");
    }
    scr_draw_snes_button(_vt1_x, _wly + 38, _vt1_w, 26, "[FACTION LEDGER]", _vt1_hov, (war_ledger_view == "LEDGER"), make_color_rgb(100, 215, 255));

    var _vt2_x = _wlx + 766; var _vt2_w = 152;
    var _vt2_hov = point_in_rectangle(_mx, _my, _vt2_x, _wly + 38, _vt2_x + _vt2_w, _wly + 64);
    if (_vt2_hov && _raw_click) {
        war_ledger_view = "HORIZON";
        scr_audio_play_ui("tab");
    }
    scr_draw_snes_button(_vt2_x, _wly + 38, _vt2_w, 26, "[CAMPAIGN HORIZON]", _vt2_hov, (war_ledger_view == "HORIZON"), make_color_rgb(255, 215, 75));

    var _wcl_hov = point_in_rectangle(_mx, _my, _wlx + _wlw - 114, _wly + 38, _wlx + _wlw - 20, _wly + 64);
    if (_wcl_hov && _raw_click) { war_ledger_open = false; scr_audio_play_ui("cancel"); }
    scr_draw_snes_button(_wlx + _wlw - 114, _wly + 38, 94, 26, "[CLOSE]", _wcl_hov, false, make_color_rgb(240, 95, 85));

    if (war_ledger_view == "HORIZON") {
        // 3-Tier Progression Horizon Strip
        var _tier_defs = [
            { num: 1, title: "PHASE 1: SURVIVAL & FOUNDATION", desc: "Smelt alloys, forge your first Mobile Suit, clear early contracts & survive Syndicate raids." },
            { num: 2, title: "PHASE 2: INDUSTRIAL ARMS RACE",  desc: "Upgrade Hephaestus Foundry, replace Superpower MP lines & climb the Sol power balance." },
            { num: 3, title: "PHASE 3: ENDGAME HEGEMONY",      desc: "Conquer theaters, repel Flagship Sieges, defeat Era-4 Crises & claim Grand Victory." }
        ];
        var _tc_w = 324;
        for (var _ti_h = 0; _ti_h < 3; _ti_h++) {
            var _td_h = _tier_defs[_ti_h];
            var _tc_x = _wlx + 20 + _ti_h * (_tc_w + 14);
            var _tc_y = _wly + 74;
            var _is_cur_t = (_wl_pstat.phase_num == _td_h.num);
            var _is_done_t = (_wl_pstat.phase_num > _td_h.num);
            var _tc_col = _is_cur_t ? make_color_rgb(0, 235, 255) : (_is_done_t ? make_color_rgb(80, 235, 145) : make_color_rgb(70, 90, 120));
            draw_set_color(_is_cur_t ? make_color_rgb(16, 36, 54) : (_is_done_t ? make_color_rgb(14, 30, 22) : make_color_rgb(12, 18, 28)));
            draw_rectangle(_tc_x, _tc_y, _tc_x + _tc_w, _tc_y + 104, false);
            draw_set_color(_tc_col);
            draw_rectangle(_tc_x, _tc_y, _tc_x + _tc_w, _tc_y + 104, true);
            draw_text_transformed(_tc_x + 12, _tc_y + 8, _td_h.title, min(0.74, (_tc_w - 24) / max(1, string_width(_td_h.title))), 0.74, 0);
            var _st_tag_h = _is_cur_t ? "[ACTIVE PHASE]" : (_is_done_t ? "[COMPLETED]" : "[LOCKED TIER]");
            draw_set_color(_is_cur_t ? make_color_rgb(255, 220, 85) : (_is_done_t ? c_lime : make_color_rgb(120, 140, 165)));
            draw_text_transformed(_tc_x + 12, _tc_y + 28, _st_tag_h, 0.70, 0.70, 0);
            draw_set_color(make_color_rgb(200, 220, 240));
            draw_text_ext_transformed(_tc_x + 12, _tc_y + 48, _td_h.desc, 18, floor((_tc_w - 24) / 0.70), 0.70, 0.70, 0);
        }

        // Current Directive Summary Bar
        var _gs_y = _wly + 188;
        draw_set_color(make_color_rgb(14, 24, 38));
        draw_rectangle(_wlx + 20, _gs_y, _wlx + _wlw - 20, _gs_y + 38, false);
        draw_set_color(make_color_rgb(255, 215, 75));
        draw_rectangle(_wlx + 20, _gs_y, _wlx + _wlw - 20, _gs_y + 38, true);
        var _gs_txt = "CURRENT OBJECTIVE (" + string(_wl_pstat.phase_name) + "): " + string(_wl_pstat.goal_summary);
        draw_text_transformed(_wlx + 32, _gs_y + 11, _gs_txt, min(0.78, (_wlw - 64) / max(1, string_width(_gs_txt))), 0.78, 0);

        // 4 Grand Victory Paths Tracker
        var _vp_arr = (variable_struct_exists(_wl_pstat, "paths") && is_array(_wl_pstat.paths) && array_length(_wl_pstat.paths) > 0)
            ? _wl_pstat.paths
            : [
                { id: "MONOPOLIST",    label: "CORPORATE MONOPOLIST (3/4 MP Contracts or 3/4 Maj. Equity)", cur: 0, target: 3, pct: 0, met: false },
                { id: "WARLORD",       label: "WARLORD HEGEMON (60% Sol Territory or 3/3 Capitals)", cur: 0, target: 60, pct: 0, met: false },
                { id: "ARCHEOTECH",    label: "ARCHEOTECH TRANSCENDENT (8/8 Flagship T5 or 30 Techs)", cur: 0, target: 8, pct: 0, met: false },
                { id: "CRISIS_SAVIOR", label: "CRISIS SAVIOR (Repel Era-4 Sol Anomaly / 15+ Sorties)", cur: 0, target: 15, pct: 0, met: false }
            ];
        var _vp_cols = [
            make_color_rgb(255, 215, 80),
            make_color_rgb(255, 110, 90),
            make_color_rgb(100, 220, 255),
            make_color_rgb(120, 240, 180)
        ];
        for (var _vpi = 0; _vpi < min(4, array_length(_vp_arr)); _vpi++) {
            var _vp = _vp_arr[_vpi];
            var _vy_p = _wly + 236 + _vpi * 98;
            var _vcol_p = _vp_cols[_vpi % 4];
            var _v_met = (_vp[$ "met"] ?? false);
            var _v_cur = _vp[$ "cur"] ?? 0;
            var _v_tgt = max(1, _vp[$ "target"] ?? 1);
            var _v_pct_raw = _vp[$ "pct"] ?? 0;
            var _v_fill = clamp(_v_cur / _v_tgt, 0, 1);
            if (_v_pct_raw > 1.0) _v_fill = clamp(_v_pct_raw / 100.0, 0, 1);
            else if (_v_pct_raw > 0 && _v_pct_raw <= 1.0 && _v_cur == 0) _v_fill = clamp(_v_pct_raw, 0, 1);
            if (_v_met) _v_fill = 1.0;

            draw_set_color(_v_met ? make_color_rgb(18, 42, 28) : make_color_rgb(12, 19, 30));
            draw_rectangle(_wlx + 20, _vy_p, _wlx + _wlw - 20, _vy_p + 86, false);
            draw_set_color(_v_met ? make_color_rgb(90, 245, 150) : _vcol_p);
            draw_rectangle(_wlx + 20, _vy_p, _wlx + _wlw - 20, _vy_p + 86, true);
            draw_rectangle(_wlx + 20, _vy_p, _wlx + 25, _vy_p + 86, false);

            var _vp_title = string(_vp[$ "id"] ?? "PATH") + " // " + string(_vp[$ "label"] ?? "");
            draw_set_color(_vcol_p);
            draw_text_transformed(_wlx + 36, _vy_p + 10, _vp_title, min(0.84, (_wlw - 280) / max(1, string_width(_vp_title))), 0.84, 0);

            var _vp_stat_s = _v_met ? "[VICTORY CONDITION MET]" : (string(_v_cur) + " / " + string(_v_tgt) + " (" + string(floor(_v_fill * 100)) + "%)");
            draw_set_color(_v_met ? c_lime : c_white);
            draw_text_transformed(_wlx + _wlw - 236, _vy_p + 12, _vp_stat_s, 0.78, 0.78, 0);

            // Progress Bar
            var _pbar_x = _wlx + 36; var _pbar_y = _vy_p + 44; var _pbar_w = _wlw - 76; var _pbar_h = 22;
            draw_set_color(make_color_rgb(18, 26, 38));
            draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w, _pbar_y + _pbar_h, false);
            draw_set_color(_v_met ? make_color_rgb(80, 245, 145) : _vcol_p);
            draw_rectangle(_pbar_x, _pbar_y, _pbar_x + floor(_pbar_w * _v_fill), _pbar_y + _pbar_h, false);
            draw_set_color(make_color_rgb(65, 95, 130));
            draw_rectangle(_pbar_x, _pbar_y, _pbar_x + _pbar_w, _pbar_y + _pbar_h, true);
        }
    } else {
    // Table Rows for 6 Major Powers
    var _wf_list = [
        { k: "faction_a", col: make_color_rgb(90, 175, 255) },
        { k: "faction_b", col: make_color_rgb(70, 235, 195) },
        { k: "faction_d", col: make_color_rgb(195, 130, 255) },
        { k: "faction_e", col: make_color_rgb(130, 150, 255) },
        { k: "faction_f", col: make_color_rgb(255, 95, 85) },
        { k: "faction_c", col: make_color_rgb(255, 175, 65) }
    ];
    for (var _wi = 0; _wi < array_length(_wf_list); _wi++) {
        var _wfk = _wf_list[_wi].k;
        var _wcol = _wf_list[_wi].col;
        if (!variable_struct_exists(_fm_wl.war_demographics, _wfk)) continue;
        var _wd = variable_struct_get(_fm_wl.war_demographics, _wfk);
        var _ry = _wly + 70 + _wi * 69;
        var _aud_fk = _wfk;
        var _is_wl_sel = (war_ledger_selected_fid == _aud_fk);
        var _wl_row_hov = point_in_rectangle(_mx, _my, _wlx + 20, _ry, _wlx + _wlw - 260, _ry + 64);
        if (_wl_row_hov && _raw_click) {
            war_ledger_selected_fid = _aud_fk;
            scr_audio_play_ui("click");
        }

        draw_set_color(_is_wl_sel ? make_color_rgb(20, 32, 48) : make_color_rgb(12, 19, 30));
        draw_rectangle(_wlx + 20, _ry, _wlx + _wlw - 20, _ry + 64, false);
        draw_set_color(_wd.capitulated ? make_color_rgb(120, 60, 60) : (_is_wl_sel ? make_color_rgb(255, 220, 85) : _wcol));
        draw_rectangle(_wlx + 20, _ry, _wlx + _wlw - 20, _ry + 64, true);

        // Name + Conscription Law + Armed By PMC Tag
        draw_set_color(_wcol);
        draw_text_transformed(_wlx + 30, _ry + 5, _wd.name + (_wd.capitulated ? " [CAPITULATED]" : ""), 0.80, 0.80, 0);
        var _has_mp_row = variable_struct_exists(_fm_wl.mass_production_contracts, _wfk);
        var _mp_row = _has_mp_row ? variable_struct_get(_fm_wl.mass_production_contracts, _wfk) : undefined;
        var _is_armed = (is_struct(_mp_row) && (_mp_row.replaced ?? false));
        if (_is_armed) {
            draw_set_color(make_color_rgb(90, 245, 150));
            draw_text_transformed(_wlx + 280, _ry + 6, "* PMC ARMED", 0.70, 0.70, 0);
        }
        draw_set_color(_wd.conscription_lvl >= 3 ? make_color_rgb(255, 90, 80) : make_color_rgb(255, 210, 90));
        draw_text_transformed(_wlx + 410, _ry + 6, "LAW: " + _fm_wl.get_conscription_label(_wd.conscription_lvl) + " | WAR SCORE: " + string(_wd.war_score) + "%", 0.70, 0.70, 0);

        // Population, Manpower Bar, Casualties & Exhaustion
        draw_set_color(make_color_rgb(190, 220, 245));
        draw_text_transformed(_wlx + 30, _ry + 24, "POP: " + _fm_wl.format_pop_m(_wd.pop_m), 0.70, 0.70, 0);
        draw_set_color(make_color_rgb(120, 235, 255));
        draw_text_transformed(_wlx + 142, _ry + 24, "MANPOWER: " + _fm_wl.format_pop_m(_wd.mp_m), 0.68, 0.68, 0);
        var _mp_bx = _wlx + 282; var _mp_bw = 112;
        draw_set_color(make_color_rgb(20, 26, 36));
        draw_rectangle(_mp_bx, _ry + 27, _mp_bx + _mp_bw, _ry + 38, false);
        draw_set_color(_wd.conscription_lvl >= 3 ? make_color_rgb(255, 85, 80) : make_color_rgb(75, 225, 145));
        draw_rectangle(_mp_bx, _ry + 27, _mp_bx + floor(_mp_bw * clamp(_wd.mp_m / max(0.1, _wd.mp_max_m), 0, 1)), _ry + 38, false);
        draw_set_color(make_color_rgb(70, 100, 135));
        draw_rectangle(_mp_bx, _ry + 27, _mp_bx + _mp_bw, _ry + 38, true);

        draw_set_color(make_color_rgb(255, 135, 115));
        draw_text_transformed(_wlx + 406, _ry + 24, "WAR EXH: " + string(floor(_wd.war_exhaustion)) + "%", 0.68, 0.68, 0);

        // Pass C & J: Arms Race, Corridor Integrity & Smuggler Charter
        var _ar_idx = 50; var _ar_emb = false;
        if (variable_instance_exists(_fm_wl, "arms_race_state") && variable_struct_exists(_fm_wl.arms_race_state, _aud_fk)) {
            var _ar_st = variable_struct_get(_fm_wl.arms_race_state, _aud_fk);
            _ar_idx = _ar_st.index;
            _ar_emb = _ar_st.embargo;
        }
        draw_set_color(_ar_emb ? make_color_rgb(255, 90, 90) : make_color_rgb(255, 205, 95));
        draw_text_transformed(_wlx + 530, _ry + 24, "ARMS RACE: " + string(_ar_idx) + "/100" + (_ar_emb ? " [EMBARGO]" : ""), 0.68, 0.68, 0);

        // Pass J: Supply Corridor Integrity Bar + Escort Sweep + Smuggler Charter
        if (_is_armed && is_struct(_mp_row)) {
            var _corr_v = variable_struct_get(_mp_row, "corridor_integrity") ?? 100;
            var _corr_mult = clamp(_corr_v / 100.0, 0.35, 1.00);
            draw_set_color(make_color_rgb(120, 225, 255));
            draw_text_transformed(_wlx + 30, _ry + 43, "CORRIDOR: " + string(_corr_v) + "% (Royalty x" + string_format(_corr_mult, 1, 2) + ")", 0.66, 0.66, 0);
            var _cbx = _wlx + 265; var _cbw = 130;
            draw_set_color(make_color_rgb(16, 22, 30));
            draw_rectangle(_cbx, _ry + 46, _cbx + _cbw, _ry + 55, false);
            draw_set_color((_corr_v >= 70) ? make_color_rgb(75, 225, 145) : ((_corr_v >= 45) ? make_color_rgb(255, 200, 70) : make_color_rgb(255, 85, 80)));
            draw_rectangle(_cbx, _ry + 46, _cbx + floor(_cbw * clamp(_corr_v / 100.0, 0, 1)), _ry + 55, false);
            draw_set_color(make_color_rgb(65, 95, 130));
            draw_rectangle(_cbx, _ry + 46, _cbx + _cbw, _ry + 55, true);

            var _sw_x = _wlx + 410; var _sw_y = _ry + 40;
            var _sw_hov = point_in_rectangle(_mx, _my, _sw_x, _sw_y, _sw_x + 150, _sw_y + 20);
            if (_sw_hov && _raw_click) {
                if (_fm_wl.run_escort_drone_sweep(_wfk)) scr_audio_play_ui("confirm"); else scr_audio_play_ui("cancel");
            }
            scr_draw_snes_button(_sw_x, _sw_y, 150, 20, "[ESCORT SWEEP 12k+1T]", _sw_hov, false, make_color_rgb(90, 225, 255));
        }

        if (_ar_emb && _has_mp_row && is_struct(_mp_row)) {
            var _smg_on = variable_struct_get(_mp_row, "smuggler_charter_active") ?? false;
            var _sm_x = _wlx + 570; var _sm_y = _ry + 40;
            var _sm_hov = point_in_rectangle(_mx, _my, _sm_x, _sm_y, _sm_x + 168, _sm_y + 20);
            if (_sm_hov && _raw_click) {
                if (_fm_wl.toggle_smuggler_charter(_wfk)) scr_audio_play_ui("confirm"); else scr_audio_play_ui("cancel");
            }
            scr_draw_snes_button(_sm_x, _sm_y, 168, 20, _smg_on ? "[SMUGGLER: ON 15k/T]" : "[SMUGGLER CHARTER 15k/T]", _sm_hov, _smg_on, make_color_rgb(255, 175, 65));
        }

        var _ab_x = _wlx + _wlw - 134; var _ab_y = _ry + 34;
        var _ab_hov = point_in_rectangle(_mx, _my, _ab_x, _ab_y, _ab_x + 106, _ab_y + 24);
        if (_ab_hov && _raw_click) {
            audience_faction_id = _aud_fk;
            war_ledger_open = false;
            scr_audio_play_ui("confirm");
            scr_audio_play_location_bgm("audience_" + _aud_fk);
        }
        scr_draw_snes_button(_ab_x, _ab_y, 106, 24, "[AUDIENCE]", _ab_hov, false, _wcol);
    }

    // Pass H: Sovereign War Bonds & Collapse Shorts Desk inside War Ledger
    var _bd_y = _wly + 488;
    draw_set_color(make_color_rgb(14, 22, 36));
    draw_rectangle(_wlx + 20, _bd_y, _wlx + _wlw - 20, _bd_y + 124, false);
    draw_set_color(make_color_rgb(255, 205, 70));
    draw_rectangle(_wlx + 20, _bd_y, _wlx + _wlw - 20, _bd_y + 124, true);

    var _wl_tgt_name = string_upper(format_display_label(war_ledger_selected_fid));
    draw_set_color(make_color_rgb(255, 215, 80));
    draw_text_transformed(_wlx + 32, _bd_y + 8, "SOVEREIGN BOND & SHORT DESK // TARGET: " + _wl_tgt_name + "  (Click any faction row above to switch)", 0.78, 0.78, 0);

    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "buy_war_bond")) {
        var _wb_defs = [
            { kind: "WAR_BOND",       amt: 25000,  lbl: "[25k Cr 5T BOND]",            col: make_color_rgb(90, 225, 165) },
            { kind: "WAR_BOND",       amt: 50000,  lbl: "[50k Cr 5T BOND]",            col: make_color_rgb(90, 225, 165) },
            { kind: "WAR_BOND",       amt: 100000, lbl: "[100k Cr 5T BOND]",           col: make_color_rgb(90, 225, 165) },
            { kind: "COLLAPSE_SHORT", amt: 30000,  lbl: "[30k Cr COLLAPSE SHORT 2.4x]", col: make_color_rgb(255, 130, 90) }
        ];
        var _wb_w = 228;
        for (var _wbi = 0; _wbi < 4; _wbi++) {
            var _wbd = _wb_defs[_wbi];
            var _wbx = _wlx + 32 + _wbi * (_wb_w + 14);
            var _wby = _bd_y + 32;
            var _wb_hov = point_in_rectangle(_mx, _my, _wbx, _wby, _wbx + _wb_w, _wby + 30);
            if (_wb_hov && _raw_click) {
                if (obj_GameManager.buy_war_bond(war_ledger_selected_fid, _wbd.kind, _wbd.amt)) scr_audio_play_ui("confirm");
                else scr_audio_play_ui("cancel");
            }
            scr_draw_snes_button(_wbx, _wby, _wb_w, 30, _wbd.lbl, _wb_hov, false, _wbd.col);
        }

        // Display active war_bond_portfolio holdings for selected faction
        var _h_str = "ACTIVE HOLDINGS (" + _wl_tgt_name + "): ";
        var _h_cnt = 0;
        var _wbp = obj_GameManager.war_bond_portfolio;
        for (var _hbi = 0; _hbi < array_length(_wbp); _hbi++) {
            var _hb = _wbp[_hbi];
            if (is_struct(_hb) && _hb.status == "ACTIVE" && _hb.faction_id == war_ledger_selected_fid) {
                _h_cnt++;
                if (_h_cnt <= 3) {
                    _h_str += "[" + (_hb.kind == "WAR_BOND" ? "WAR BOND" : "COLLAPSE SHORT") + " " + string(_hb.principal_cr div 1000) + "k / " + string(_hb.turns_remaining) + "T] ";
                }
            }
        }
        if (_h_cnt == 0) _h_str += "None. (Anti-cheese: attacking a bonded faction voids coupon & costs -12 Rep!)";
        draw_set_color(make_color_rgb(190, 225, 250));
        draw_text_transformed(_wlx + 32, _bd_y + 72, _h_str, min(0.72, (_wlw - 64) / max(1, string_width(_h_str))), 0.72, 0);
        draw_set_color(make_color_rgb(155, 190, 220));
        draw_text_transformed(_wlx + 32, _bd_y + 94, "Collapse Shorts pay 2.4x (72k Cr) if target capitulates within 6T. Corridor Sweep restores +30% Integrity.", 0.68, 0.68, 0);
    }
    } // end else (war_ledger_view == "LEDGER")

    // Bottom Arms Dealer Economy & Refugee Note
    draw_set_color(make_color_rgb(175, 210, 235));
    var _ref_note = (_fm_wl.global_casualties_m >= 50.0) ? "WAR REFUGEE SURGE ACTIVE: Displaced ace veterans flooding Hiring Board & Black-Market Salvage!" : "TIP: Extensive/Scraping-Barrel factions pay +25% to +50% more for your Mobile Suits; licensed suits cut their losses by -45%!";
    draw_text_transformed(_wlx + 22, _wly + _wlh - 32, _ref_note, 0.74, 0.74, 0);
}

// =========================================================================
// INTERACTIVE PEACE SETTLEMENT MODAL (UPON FACTION CAPITULATION)
// =========================================================================
if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "pending_peace_settlement") && is_struct(obj_FactionManager.pending_peace_settlement) && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _ps = obj_FactionManager.pending_peace_settlement;
    draw_set_alpha(0.90); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _psw = 780; var _psh = 380;
    var _psx = floor((_gw - _psw) * 0.5); var _psy = floor((_gh - _psh) * 0.5);
    scr_draw_snes_panel(_psx, _psy, _psw, _psh, "SOL PEACE CONFERENCE // " + _ps.faction_name + " CAPITULATED", make_color_rgb(255, 215, 70), true, 0.04);

    draw_set_color(c_white);
    draw_text_ext_transformed(_psx + 24, _psy + 48, _ps.faction_name + " has exhausted its manpower reserves after suffering " + _ps.casualties_str + " total casualties. With your PMC War Contribution at " + string(obj_FactionManager.pmc_war_contribution) + "%, you hold decisive leverage at the Peace Conference:", 22, floor((_psw - 56) / 0.84), 0.84, 0.84, 0);

    var _p1_hov = point_in_rectangle(_mx, _my, _psx + 24, _psy + 150, _psx + _psw - 24, _psy + 202);
    if (_p1_hov && _raw_click) {
        var _pr1 = obj_FactionManager.resolve_peace_settlement(1);
        show_toast(_pr1.msg, _pr1.ok ? c_lime : c_orange);
        scr_audio_play_ui(_pr1.ok ? "confirm" : "cancel");
    }
    scr_draw_snes_button(_psx + 24, _psy + 150, _psw - 48, 52, "1. ANNEX 1-2 PRIME SECTORS FOR YOUR PMC (REQUIRES >=20% CONTRIBUTION)", _p1_hov, false, make_color_rgb(80, 235, 145));

    var _p2_hov = point_in_rectangle(_mx, _my, _psx + 24, _psy + 216, _psx + _psw - 24, _psy + 268);
    if (_p2_hov && _raw_click) {
        var _pr2 = obj_FactionManager.resolve_peace_settlement(2);
        show_toast(_pr2.msg, _pr2.ok ? c_lime : c_orange);
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_psx + 24, _psy + 216, _psw - 48, 52, "2. AUCTION SURRENDERED SECTORS TO RIVAL SUPERPOWERS (+250,000 Cr)", _p2_hov, false, make_color_rgb(255, 205, 65));

    var _p3_hov = point_in_rectangle(_mx, _my, _psx + 24, _psy + 282, _psx + _psw - 24, _psy + 334);
    if (_p3_hov && _raw_click) {
        var _pr3 = obj_FactionManager.resolve_peace_settlement(3);
        show_toast(_pr3.msg, _pr3.ok ? c_lime : c_orange);
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_psx + 24, _psy + 282, _psw - 48, 52, "3. GUARANTEE CLIENT STATE (+40 REP, RESTORES 25% RESERVES & PROTECTS ROYALTIES)", _p3_hov, false, make_color_rgb(90, 215, 255));
}

// =========================================================================
// BEAT 4->5: THREE-WAY COLD WAR DEADLOCK -- VEILED SUPERPOWER HAILS!
// =========================================================================
if (variable_instance_exists(id, "patron_summons_modal") && patron_summons_modal && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    draw_set_alpha(0.88); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _pw = 920; var _ph = 500;
    var _px0 = floor((_gw - _pw) * 0.5); var _py0 = floor((_gh - _ph) * 0.5);
    scr_draw_snes_panel(_px0, _py0, _pw, _ph, "PRIORITY INTERCEPT | THREE-WAY STANDOFF OVER USN-X HEPHAESTUS", make_color_rgb(255, 185, 70), true, 0.04);

    draw_set_color(make_color_rgb(225, 238, 255));
    draw_text_ext_transformed(_px0 + 22, _py0 + 46, "All three superpowers picked up Hephaestus's pre-war IFF ping and the leaked pirate combat feed. None can seize your dreadnought without triggering a Sol-wide war -- so each is offering a veiled lifeline: prove your walking weapon on their proving grounds in exchange for a legitimate PMC Charter:", 21, floor((_pw - 52) / 0.78), 0.78, 0.78, 0);

    var _pats = [
        {
            fid: "faction_a", name: "GEN. GREGORY BRIGGS", fac: "TERRAN COALITION", spr: spr_portrait_briggs, col: make_color_rgb(115, 190, 255),
            msg: "\"Unidentified salvager -- USN-X Hephaestus is legally Terran military property. I can send cruisers to impound you tomorrow... OR bring that walking frame to Fortress Granite under temporary immunity. Beat our Mammoth Tank, and I'll sign your PMC Charter myself.\"",
            btn: "[ACCEPT TERRAN SUMMONS]"
        },
        {
            fid: "faction_b", name: "ADM. HELMUT ZHAO", fac: "OUTER COLONY LEAGUE", spr: spr_portrait_zhao, col: make_color_rgb(105, 240, 190),
            msg: "\"You woke the deadliest ghost in the Belt, salvager -- and Terran Intel is already drafting confiscation orders. You won't survive alone. Bring your machine to Phobos Dock; outfly our Valkyries, and the League guarantees your ship's sovereignty.\"",
            btn: "[ACCEPT COLONY SUMMONS]"
        },
        {
            fid: "faction_d", name: "DIR. KURODA", fac: "APEX ZAIBATSU", spr: spr_portrait_kuroda, col: make_color_rgb(205, 160, 255),
            msg: "\"An unregistered scavenger reactivating a pre-war molecular foundry? Terran will arrest you; the Colonies will nationalize you. Apex offers corporate immunity, a laundered PMC Charter, and unlimited capital -- if your toy beats our Kurogane.\"",
            btn: "[ACCEPT ZAIBATSU SUMMONS]"
        }
    ];

    var _cw = 282; var _ch = 316;
    for (var _pi = 0; _pi < 3; _pi++) {
        var _pt = _pats[_pi];
        var _cx = _px0 + 22 + _pi * (_cw + 15);
        var _cy = _py0 + 108;
        draw_set_color(make_color_rgb(12, 20, 32));
        draw_rectangle(_cx, _cy, _cx + _cw, _cy + _ch, false);
        draw_set_color(_pt.col);
        draw_rectangle(_cx, _cy, _cx + _cw, _cy + _ch, true);

        // Framed Portrait (top-left origin 0,0)
        var _pbx = _cx + 96; var _pby = _cy + 10; var _pbs = 84;
        draw_set_color(make_color_rgb(8, 12, 20));
        draw_rectangle(_pbx, _pby, _pbx + _pbs, _pby + _pbs, false);
        if (sprite_exists(_pt.spr)) {
            var _ps = min((_pbs - 4) / max(1, sprite_get_width(_pt.spr)), (_pbs - 4) / max(1, sprite_get_height(_pt.spr)));
            draw_sprite_ext(_pt.spr, 0, _pbx + 2, _pby + 2, _ps, _ps, 0, c_white, 1.0);
        }
        draw_set_color(_pt.col);
        draw_rectangle(_pbx, _pby, _pbx + _pbs, _pby + _pbs, true);

        draw_set_color(_pt.col);
        draw_text_transformed(_cx + 12, _cy + 100, _pt.fac, 0.76, 0.76, 0);
        draw_set_color(c_white);
        draw_text_transformed(_cx + 12, _cy + 116, _pt.name, 0.70, 0.70, 0);
        draw_set_color(make_color_rgb(205, 222, 240));
        draw_text_ext_transformed(_cx + 12, _cy + 136, _pt.msg, 19, floor((_cw - 28) / 0.66), 0.66, 0.66, 0);

        var _ab_hov = point_in_rectangle(_mx, _my, _cx + 12, _cy + _ch - 42, _cx + _cw - 12, _cy + _ch - 8);
        if (_ab_hov && _raw_click) {
            patron_summons_modal = false;
            var _fm_m = (instance_exists(obj_GameManager) && array_length(obj_GameManager.inventory.deployable_mechs) > 0) ? obj_GameManager.inventory.deployable_mechs[0] : undefined;
            var _p_sm = is_struct(_fm_m) ? {
                mech_name: string(variable_struct_get(_fm_m, "name") ?? "MS-01 Prototype"),
                grade: string(variable_struct_get(_fm_m, "quality_grade") ?? "A"),
                mech_spr: variable_struct_get(_fm_m, "sprite_asset") ?? spr_ms_pmc_aegis_visor,
                mech_col: variable_struct_get(_fm_m, "custom_paint_color") ?? c_white,
                alloy_id: string(variable_struct_get(_fm_m, "alloy_id") ?? "alloy_vanguard_comp"),
                alloy_name: string(variable_struct_get(_fm_m, "alloy_name") ?? "Vanguard Composite"),
                final_hull: variable_struct_get(_fm_m, "max_hp") ?? 780,
                final_spd: variable_struct_get(_fm_m, "speed_rating") ?? 62,
                final_dmg: variable_struct_get(_fm_m, "weapon_damage") ?? 125,
                final_ap: variable_struct_get(_fm_m, "max_ap") ?? 8,
                final_acc: 90,
                pedigree_bonus: 4
            } : { mech_name: "MS-01 Hephaestus", grade: "A", mech_spr: spr_ms_pmc_aegis_visor, mech_col: c_white, alloy_name: "Vanguard Composite", final_hull: 780, final_spd: 62, final_dmg: 125, final_ap: 8, final_acc: 90, pedigree_bonus: 4 };
            start_military_trial_showcase(_pt.fid, _p_sm);
        }
        scr_draw_snes_button(_cx + 12, _cy + _ch - 42, _cw - 24, 34, _pt.btn, _ab_hov, false, _pt.col);
    }

    var _def_hov = point_in_rectangle(_mx, _my, _px0 + 300, _py0 + _ph - 48, _px0 + _pw - 300, _py0 + _ph - 14);
    if ((_def_hov && _raw_click) || keyboard_check_pressed(vk_escape)) {
        patron_summons_modal = false;
        scr_audio_play_ui("select");
    }
    scr_draw_snes_button(_px0 + 300, _py0 + _ph - 48, _pw - 600, 34, "[STAY DARK FOR NOW -- RETURN TO HQ]", _def_hov, false, make_color_rgb(155, 175, 200));
}

// =========================================================================
// PASS E: CIVILIZATION-STYLE FACTION LEADER DIPLOMATIC AUDIENCE ROOM
// =========================================================================
if (variable_instance_exists(id, "audience_faction_id") && audience_faction_id != "" && instance_exists(obj_FactionManager) && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _afid = audience_faction_id;
    var _fm_a = obj_FactionManager;
    var _a_cfg = {
        title: "GRANITE DEEP COMMAND WAR ROOM",
        leader: "GEN. GREGORY BRIGGS",
        faction: "TERRAN COALITION",
        spr: spr_portrait_briggs,
        bg_top: make_color_rgb(18, 28, 44),
        bg_bot: make_color_rgb(10, 16, 24),
        accent: make_color_rgb(90, 175, 255),
        quote: "Earth's granite bastions do not bend to freelance profiteers. Speak your terms clearly, Commander."
    };
    if (_afid == "faction_b") {
        _a_cfg = {
            title: "ZERO-G ORBITAL BRIDGE // LAGRANGE-4",
            leader: "ADM. HELMUT ZHAO",
            faction: "OUTER COLONY LEAGUE",
            spr: spr_portrait_zhao,
            bg_top: make_color_rgb(10, 34, 46),
            bg_bot: make_color_rgb(6, 16, 24),
            accent: make_color_rgb(70, 235, 195),
            quote: "From this bridge we watch Earth's fleets burn. Help the Colonies breathe free, and we'll fund your gantry."
        };
    } else if (_afid == "faction_c") {
        _a_cfg = {
            title: "ASTEROID SCRAPYARD CANTINA // BAY 9",
            leader: "WARLORD JAX 'JACKAL' VEX",
            faction: "IRON SYNDICATE",
            spr: spr_portrait_jackal,
            bg_top: make_color_rgb(42, 24, 14),
            bg_bot: make_color_rgb(18, 12, 10),
            accent: make_color_rgb(255, 175, 65),
            quote: "Credits talk, scrap walks. Keep our raiders supplied and we won't carve your flagship for hull plates."
        };
    } else if (_afid == "faction_d") {
        _a_cfg = {
            title: "SHINSEI ARCOLOGY PENTHOUSE // NEO-TOKYO",
            leader: "DIRECTOR KURODA",
            faction: "APEX ZAIBATSU",
            spr: spr_portrait_kuroda,
            bg_top: make_color_rgb(32, 14, 48),
            bg_bot: make_color_rgb(14, 8, 22),
            accent: make_color_rgb(195, 130, 255),
            quote: "Every conflict is a balance sheet. Show me superior metallurgy, and Kuroda Capital will open its vaults."
        };
    } else if (_afid == "faction_e") {
        _a_cfg = {
            title: "HIGH-ORBIT ARCHON CITADEL // LAGRANGE-5",
            leader: "ARCHON SOREN KAELEN",
            faction: "SIDEREAL SOVEREIGN LEAGUE",
            spr: spr_portrait_sorren,
            bg_top: make_color_rgb(16, 20, 46),
            bg_bot: make_color_rgb(8, 10, 24),
            accent: make_color_rgb(130, 150, 255),
            quote: "Earth's gravity wells are relics of a dying age. Prove your zero-G doctrine before treating with the Sidereal League."
        };
    } else if (_afid == "faction_f") {
        _a_cfg = {
            title: "OLYMPUS CALDERA DOME CITADEL // MARS",
            leader: "CONSENSUS NODE 0-PRIME",
            faction: "RED MARS / THARSIS",
            spr: spr_portrait_node0,
            bg_top: make_color_rgb(48, 14, 18),
            bg_bot: make_color_rgb(20, 8, 12),
            accent: make_color_rgb(255, 95, 85),
            quote: "Martian dust remembers every broken oath. Prove your lance in orbit before asking for Tharsis steel."
        };
    }

    draw_set_alpha(0.92); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _aw = 1040; var _ah = 620;
    var _ax = floor((_gw - _aw) * 0.5); var _ay = floor((_gh - _ah) * 0.5);

    // Bespoke 16-bit SNES War Room Backdrop
    draw_rectangle_color(_ax, _ay, _ax + _aw, _ay + _ah, _a_cfg.bg_top, _a_cfg.bg_top, _a_cfg.bg_bot, _a_cfg.bg_bot, false);
    draw_set_color(_a_cfg.accent);
    draw_set_alpha(0.18);
    for (var _bg_l = 0; _bg_l < 12; _bg_l++) {
        draw_line(_ax + 24, _ay + 70 + _bg_l * 44, _ax + _aw - 24, _ay + 70 + _bg_l * 44);
    }
    draw_set_alpha(1.0);
    draw_rectangle(_ax, _ay, _ax + _aw, _ay + _ah, true);

    draw_set_color(_a_cfg.accent);
    draw_text_transformed(_ax + 26, _ay + 18, "DIPLOMATIC AUDIENCE // " + _a_cfg.title, 0.96, 0.96, 0);

    // Large Expressive Leader Portrait
    var _lpx = _ax + 32; var _lpy = _ay + 58; var _lps = 200;
    draw_set_color(make_color_rgb(10, 14, 22));
    draw_rectangle(_lpx, _lpy, _lpx + _lps, _lpy + _lps, false);
    if (sprite_exists(_a_cfg.spr)) {
        var _lpsc = min((_lps - 8) / max(1, sprite_get_width(_a_cfg.spr)), (_lps - 8) / max(1, sprite_get_height(_a_cfg.spr)));
        draw_sprite_ext(_a_cfg.spr, 0, _lpx + 4, _lpy + 4, _lpsc, _lpsc, 0, c_white, 1.0);
    }
    draw_set_color(_a_cfg.accent);
    draw_rectangle(_lpx, _lpy, _lpx + _lps, _lpy + _lps, true);

    // Pass H & J Left-Column Desk: Sovereign War Bonds, Collapse Shorts & Corridor/Smuggling (Dynamically Sized!)
    var _ld_y = _lpy + _lps + 14;
    var _ld_w = 340;
    var _aud_mp = (variable_struct_exists(_fm_a.mass_production_contracts, _afid)) ? variable_struct_get(_fm_a.mass_production_contracts, _afid) : undefined;
    var _cur_emb_a = _fm_a.is_faction_embargoed(_afid);
    var _has_corr_a = (is_struct(_aud_mp) && (_aud_mp.replaced ?? false));
    var _has_smug_a = (_cur_emb_a && is_struct(_aud_mp));
    var _has_auc_a = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "black_market_auction") && is_struct(obj_GameManager.black_market_auction));
    var _ld_h = 124 + (_has_corr_a ? 72 : 0) + (_has_smug_a ? 36 : 0) + (_has_auc_a ? 36 : 0);

    draw_set_color(make_color_rgb(12, 18, 30));
    draw_rectangle(_lpx, _ld_y, _lpx + _ld_w, _ld_y + _ld_h, false);
    draw_set_color(_a_cfg.accent);
    draw_rectangle(_lpx, _ld_y, _lpx + _ld_w, _ld_y + _ld_h, true);
    draw_set_color(make_color_rgb(255, 215, 80));
    draw_text_transformed(_lpx + 10, _ld_y + 8, "SOVEREIGN BOND & CORRIDOR DESK:", 0.74, 0.74, 0);

    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "buy_war_bond")) {
        var _aud_b_defs = [
            { kind: "WAR_BOND",       amt: 25000,  lbl: "25k 5T BOND" },
            { kind: "WAR_BOND",       amt: 50000,  lbl: "50k 5T BOND" },
            { kind: "WAR_BOND",       amt: 100000, lbl: "100k 5T BOND" },
            { kind: "COLLAPSE_SHORT", amt: 30000,  lbl: "30k SHORT 2.4x" }
        ];
        for (var _abi = 0; _abi < 4; _abi++) {
            var _abd = _aud_b_defs[_abi];
            var _abx = _lpx + 10 + (_abi % 2) * 162;
            var _aby = _ld_y + 30 + floor(_abi / 2) * 32;
            var _ab_h = point_in_rectangle(_mx, _my, _abx, _aby, _abx + 154, _aby + 26);
            if (_ab_h && _raw_click) {
                if (obj_GameManager.buy_war_bond(_afid, _abd.kind, _abd.amt)) scr_audio_play_ui("confirm");
                else scr_audio_play_ui("cancel");
            }
            scr_draw_snes_button(_abx, _aby, 154, 26, _abd.lbl, _ab_h, false, (_abd.kind == "WAR_BOND") ? make_color_rgb(90, 225, 165) : make_color_rgb(255, 130, 90));
        }
        var _ah_cnt = 0;
        var _ah_lbl = "Holdings: ";
        for (var _ahi = 0; _ahi < array_length(obj_GameManager.war_bond_portfolio); _ahi++) {
            var _ahb = obj_GameManager.war_bond_portfolio[_ahi];
            if (is_struct(_ahb) && _ahb.status == "ACTIVE" && _ahb.faction_id == _afid) {
                _ah_cnt++;
                if (_ah_cnt <= 2) _ah_lbl += (_ahb.kind == "WAR_BOND" ? "BOND " : "SHORT ") + string(_ahb.principal_cr div 1000) + "k(" + string(_ahb.turns_remaining) + "T) ";
            }
        }
        if (_ah_cnt == 0) _ah_lbl += "None active";
        draw_set_color(make_color_rgb(185, 220, 245));
        draw_text_transformed(_lpx + 10, _ld_y + 98, _ah_lbl, 0.68, 0.68, 0);
    }

    // Pass J: Corridor Integrity + Escort Sweep + Smuggler Charter in Audience Room (Dynamic Y)
    var _cur_ld_y = _ld_y + 122;
    if (_has_corr_a) {
        var _acorr = variable_struct_get(_aud_mp, "corridor_integrity") ?? 100;
        var _acorr_sc = clamp(_acorr / 100.0, 0.35, 1.00);
        draw_set_color(make_color_rgb(110, 225, 255));
        draw_text_transformed(_lpx + 10, _cur_ld_y, "CORRIDOR INTEGRITY: " + string(_acorr) + "% (Royalty x" + string_format(_acorr_sc, 1, 2) + ")", 0.68, 0.68, 0);
        draw_set_color(make_color_rgb(18, 24, 34));
        draw_rectangle(_lpx + 10, _cur_ld_y + 18, _lpx + _ld_w - 10, _cur_ld_y + 28, false);
        draw_set_color((_acorr >= 70) ? make_color_rgb(80, 235, 150) : make_color_rgb(255, 175, 70));
        draw_rectangle(_lpx + 10, _cur_ld_y + 18, _lpx + 10 + floor((_ld_w - 20) * clamp(_acorr / 100.0, 0, 1)), _cur_ld_y + 28, false);
        draw_set_color(make_color_rgb(65, 95, 130));
        draw_rectangle(_lpx + 10, _cur_ld_y + 18, _lpx + _ld_w - 10, _cur_ld_y + 28, true);

        var _asw_hov = point_in_rectangle(_mx, _my, _lpx + 10, _cur_ld_y + 36, _lpx + _ld_w - 10, _cur_ld_y + 64);
        if (_asw_hov && _raw_click) {
            if (_fm_a.run_escort_drone_sweep(_afid)) scr_audio_play_ui("confirm"); else scr_audio_play_ui("cancel");
        }
        scr_draw_snes_button(_lpx + 10, _cur_ld_y + 36, _ld_w - 20, 28, "[ESCORT SWEEP 12k+1T] (+30%)", _asw_hov, false, make_color_rgb(90, 225, 255));
        _cur_ld_y += 72;
    }
    if (_has_smug_a) {
        var _asm_on = variable_struct_get(_aud_mp, "smuggler_charter_active") ?? false;
        var _asm_hov = point_in_rectangle(_mx, _my, _lpx + 10, _cur_ld_y, _lpx + _ld_w - 10, _cur_ld_y + 28);
        if (_asm_hov && _raw_click) {
            if (_fm_a.toggle_smuggler_charter(_afid)) scr_audio_play_ui("confirm"); else scr_audio_play_ui("cancel");
        }
        scr_draw_snes_button(_lpx + 10, _cur_ld_y, _ld_w - 20, 28, _asm_on ? "[SMUGGLER CHARTER: ACTIVE 15k/T]" : "[SMUGGLER CHARTER 15k/T] (70%)", _asm_hov, _asm_on, make_color_rgb(255, 175, 65));
        _cur_ld_y += 36;
    }
    if (_has_auc_a) {
        var _aau_hov = point_in_rectangle(_mx, _my, _lpx + 10, _cur_ld_y, _lpx + _ld_w - 10, _cur_ld_y + 28);
        if (_aau_hov && _raw_click) { auction_drawer_open = true; scr_audio_play_ui("click"); }
        scr_draw_snes_button(_lpx + 10, _cur_ld_y, _ld_w - 20, 28, "[OPEN BLACK-MARKET AUCTION]", _aau_hov, false, make_color_rgb(205, 130, 255));
    }

    // Leader Dossier & Live Arms Race Readout (Right Column)
    if (audience_last_fid != _afid) {
        audience_last_fid = _afid;
        audience_banter_idx = 0;
    }
    var _aud_ace_id = "char_terran_briggs";
    if (_afid == "faction_b") _aud_ace_id = "char_colony_helmut_zhao";
    else if (_afid == "faction_c") _aud_ace_id = "pilot_syndicate_jackal";
    else if (_afid == "faction_d") _aud_ace_id = "char_zaibatsu_shiro_kuroda";
    else if (_afid == "faction_e") _aud_ace_id = "";
    else if (_afid == "faction_f") _aud_ace_id = "char_martian_node0";
    var _aud_prof = (_aud_ace_id != "") ? scr_ace_get_profile(_aud_ace_id) : undefined;
    var _aud_chassis = is_struct(_aud_prof) ? string(variable_struct_get(_aud_prof, "preferred_chassis") ?? "None") : "AST-01";

    var _adx = _lpx + _ld_w + 26;
    var _ab_w = (_ax + _aw - 28) - _adx;
    var _cur_st = _fm_a.get_standing(_afid);
    var _cur_emb = _cur_emb_a;
    var _cur_ari = (variable_instance_exists(_fm_a, "arms_race_state") && variable_struct_exists(_fm_a.arms_race_state, _afid)) ? variable_struct_get(_fm_a.arms_race_state, _afid).index : 50;

    var _aud_ldr_txt = _a_cfg.faction + " -- " + _a_cfg.leader;
    var _aud_ldr_sc = min(0.94, _ab_w / max(1, string_width(_aud_ldr_txt)));
    draw_set_color(_a_cfg.accent);
    draw_text_transformed(_adx, _ay + 58, _aud_ldr_txt, _aud_ldr_sc, _aud_ldr_sc, 0);

    var _aud_stat_txt = "STANDING: " + string(_cur_st) + "  |  ARMS RACE: " + string(_cur_ari) + "/100" + (_cur_emb ? "  |  [EMBARGO]" : "");
    var _aud_stat_sc = min(0.80, _ab_w / max(1, string_width(_aud_stat_txt)));
    draw_set_color(c_white);
    draw_text_transformed(_adx, _ay + 86, _aud_stat_txt, _aud_stat_sc, _aud_stat_sc, 0);

    // Personal Livery Strip + Compact Tinted Silhouette
    if (is_struct(_aud_prof)) {
        ace_draw_livery_swatch(_adx, _ay + 110, _ab_w - 32, 26, _aud_prof);
        ace_draw_mini_silhouette(_adx + _ab_w - 28, _ay + 110, 28, 26, _aud_ace_id, _aud_chassis);
    } else {
        draw_set_color(make_color_rgb(14, 18, 28));
        draw_rectangle(_adx, _ay + 110, _adx + _ab_w, _ay + 136, false);
        draw_set_color(_a_cfg.accent);
        draw_rectangle(_adx, _ay + 110, _adx + _ab_w, _ay + 136, true);
        draw_set_color(make_color_rgb(75, 90, 195));
        draw_rectangle(_adx + 5, _ay + 114, _adx + 22, _ay + 132, false);
        draw_set_color(make_color_rgb(200, 215, 255));
        draw_rectangle(_adx + 25, _ay + 114, _adx + 42, _ay + 132, false);
        draw_set_color(make_color_rgb(120, 235, 255));
        draw_rectangle(_adx + 45, _ay + 114, _adx + 62, _ay + 132, false);
        draw_set_color(make_color_rgb(215, 228, 250));
        draw_text_transformed(_adx + 70, _ay + 116, "SIDEREAL SOVEREIGN LIVERY // AST-01 CHARIOT", 0.74, 0.74, 0);
    }

    // Rotating / Selectable Cross-Character Banter & Rivalry Quote Box
    var _aud_banters = ace_get_banter_entries(_aud_ace_id);
    var _aud_quotes = [];
    for (var _aud_bi = 0; _aud_bi < array_length(_aud_banters); _aud_bi++) {
        var _aud_bw = _aud_banters[_aud_bi];
        array_push(_aud_quotes, {
            hdr: "RIVALRY WIRE // VS " + _aud_bw.rival_name + " [" + string_upper(_aud_bw.tag) + "]",
            body: "\"" + _aud_bw.quote_self + "\"\n" + _aud_bw.rival_name + ": \"" + _aud_bw.quote_rival + "\""
        });
    }
    var _aud_fe_line = scr_ace_get_rivalry_line(_aud_ace_id, "first_encounter");
    if (_aud_fe_line != "") {
        array_push(_aud_quotes, {
            hdr: "RIVALRY DOSSIER // FIRST ENCOUNTER",
            body: "\"" + _aud_fe_line + "\""
        });
    }
    array_push(_aud_quotes, {
        hdr: "AUDIENCE BRIEFING // " + _a_cfg.leader,
        body: "\"" + _a_cfg.quote + "\""
    });

    var _aud_q_cnt = array_length(_aud_quotes);
    audience_banter_idx = (_aud_q_cnt > 0) ? clamp(audience_banter_idx, 0, _aud_q_cnt - 1) : 0;

    var _aud_qb_x = _adx;
    var _aud_qb_y = _ay + 142;
    var _aud_qb_w = _ab_w;
    var _aud_qb_h = 110;
    draw_set_color(make_color_rgb(16, 22, 34));
    draw_rectangle(_aud_qb_x, _aud_qb_y, _aud_qb_x + _aud_qb_w, _aud_qb_y + _aud_qb_h, false);
    draw_set_color(_a_cfg.accent);
    draw_rectangle(_aud_qb_x, _aud_qb_y, _aud_qb_x + _aud_qb_w, _aud_qb_y + _aud_qb_h, true);

    var _aud_wire_btn_w = 176;
    var _aud_wire_btn_x = _aud_qb_x + _aud_qb_w - _aud_wire_btn_w - 8;
    var _aud_wire_btn_y = _aud_qb_y + 6;
    var _aud_wire_hov = point_in_rectangle(_mx, _my, _aud_wire_btn_x, _aud_wire_btn_y, _aud_wire_btn_x + _aud_wire_btn_w, _aud_wire_btn_y + 22);
    if (_aud_wire_hov && _raw_click && _aud_q_cnt > 1) {
        audience_banter_idx = (audience_banter_idx + 1 >= _aud_q_cnt) ? 0 : (audience_banter_idx + 1);
        scr_audio_play_ui("click");
    }
    scr_draw_snes_button(_aud_wire_btn_x, _aud_wire_btn_y, _aud_wire_btn_w, 22, "[RIVALRY WIRE: NEXT]", _aud_wire_hov, false, make_color_rgb(100, 220, 255));

    var _aud_cur_q = _aud_quotes[audience_banter_idx];
    var _aud_q_hdr = _aud_cur_q.hdr + " (" + string(audience_banter_idx + 1) + "/" + string(_aud_q_cnt) + ")";
    var _aud_q_hsc = min(0.74, (_aud_qb_w - _aud_wire_btn_w - 26) / max(1, string_width(_aud_q_hdr)));
    draw_set_color(make_color_rgb(120, 230, 255));
    draw_text_transformed(_aud_qb_x + 12, _aud_qb_y + 9, _aud_q_hdr, _aud_q_hsc, _aud_q_hsc, 0);

    draw_set_color(make_color_rgb(55, 80, 115));
    draw_line(_aud_qb_x + 8, _aud_qb_y + 32, _aud_qb_x + _aud_qb_w - 8, _aud_qb_y + 32);

    draw_set_color(make_color_rgb(225, 238, 250));
    draw_text_ext_transformed(_aud_qb_x + 12, _aud_qb_y + 38, _aud_cur_q.body, 16, floor((_aud_qb_w - 24) / 0.72), 0.72, 0.72, 0);

    // 4 Interactive Diplomatic Actions (Right Column below Quote)
    var _ab_y0 = _ay + 266;
    var _ab_h = 44;

    var _b1_hov = point_in_rectangle(_mx, _my, _adx, _ab_y0, _adx + _ab_w, _ab_y0 + _ab_h);
    if (_b1_hov && _raw_click) {
        if (_fm_a.lift_faction_embargo(_afid, 35000)) {
            scr_audio_play_ui("confirm");
            show_toast("TRADE TRIBUTE ACCEPTED: Embargo Lifted & +20 Standing with " + _a_cfg.faction + "!", c_lime);
        } else {
            scr_audio_play_ui("cancel");
            show_toast("Insufficient Credits (35,000 Cr required for Diplomatic Tribute).", c_red);
        }
    }
    scr_draw_snes_button(_adx, _ab_y0, _ab_w, _ab_h, "[1] OFFER TRADE TRIBUTE (-35,000 Cr -> LIFT EMBARGO & +20 REP)", _b1_hov, false, make_color_rgb(90, 235, 150));

    var _b2_hov = point_in_rectangle(_mx, _my, _adx, _ab_y0 + 54, _adx + _ab_w, _ab_y0 + 54 + _ab_h);
    if (_b2_hov && _raw_click) {
        _fm_a.modify_standing(_afid, 12);
        scr_audio_play_ui("confirm");
        show_toast("TELEMETRY INTEL SHARED: +12 Standing with " + _a_cfg.faction + "!", c_aqua);
    }
    scr_draw_snes_button(_adx, _ab_y0 + 54, _ab_w, _ab_h, "[2] SHARE BATTLEFIELD TELEMETRY (+12 STANDING)", _b2_hov, false, make_color_rgb(100, 210, 255));

    var _b3_hov = point_in_rectangle(_mx, _my, _adx, _ab_y0 + 108, _adx + _ab_w, _ab_y0 + 108 + _ab_h);
    if (_b3_hov && _raw_click) {
        if (_cur_st >= 20 && instance_exists(obj_GameManager)) {
            obj_GameManager.add_funds(25000);
            _fm_a.modify_standing(_afid, -10);
            scr_audio_play_ui("confirm");
            show_toast("SUBSIDY GRANTED: +25,000 Cr (-10 Standing).", c_yellow);
        } else {
            scr_audio_play_ui("cancel");
            show_toast("Requires >= 20 Standing to request an Emergency Subsidy.", c_orange);
        }
    }
    scr_draw_snes_button(_adx, _ab_y0 + 108, _ab_w, _ab_h, "[3] REQUEST EMERGENCY FOUNDRY SUBSIDY (+25k Cr | Req: 20+ Rep)", _b3_hov, false, make_color_rgb(255, 210, 80));

    var _b4_hov = point_in_rectangle(_mx, _my, _adx, _ab_y0 + 162, _adx + _ab_w, _ab_y0 + 162 + _ab_h);
    if (_b4_hov && _raw_click) {
        audience_faction_id = "";
        scr_audio_play_ui("select");
        scr_audio_play_location_bgm((active_tab == 0) ? "prototyping" : "hq");
    }
    scr_draw_snes_button(_adx, _ab_y0 + 162, _ab_w, _ab_h, "[ESC] CONCLUDE AUDIENCE & RETURN TO HEPHAESTUS", _b4_hov, false, make_color_rgb(240, 100, 90));
}

// =========================================================================
// PASS H: SUB-CONTRACTING CARTEL MODAL (OUTSOURCE CERTIFIED BLUEPRINT)
// =========================================================================
if (variable_instance_exists(id, "subcontract_modal_bp_id") && subcontract_modal_bp_id >= 0 && instance_exists(obj_GameManager) && instance_exists(obj_FactionManager) && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _gm_sc = obj_GameManager;
    var _fm_sc = obj_FactionManager;
    if (subcontract_modal_bp_id >= array_length(_gm_sc.certified_blueprints)) {
        subcontract_modal_bp_id = -1;
    } else {
        var _sc_bp = _gm_sc.certified_blueprints[subcontract_modal_bp_id];
        draw_set_alpha(0.88); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
        var _scw = 760; var _sch = 504;
        var _scx = floor((_gw - _scw) * 0.5); var _scy = floor((_gh - _sch) * 0.5);
        scr_draw_snes_panel(_scx, _scy, _scw, _sch, "SUB-CONTRACTING CARTEL // OUTSOURCE FABRICATION", make_color_rgb(255, 195, 75), true, 0.04);

        var _sc_cost = floor((variable_struct_get(_sc_bp, "cost_cr") ?? 65000) * 1.22);
        var _sc_al = variable_struct_get(_sc_bp, "alloy_id") ?? "alloy_vanguard_comp";
        var _sc_al_req = variable_struct_get(_sc_bp, "alloy_req") ?? 3;
        draw_set_color(c_white);
        draw_text_transformed(_scx + 22, _scy + 44, "BLUEPRINT: " + string(_sc_bp.name) + " [" + string(_sc_bp.grade) + "]  |  FEE: " + string(_sc_cost) + " Cr (+22%) + " + string(_sc_al_req) + "x Alloy", 0.80, 0.80, 0);
        draw_set_color(make_color_rgb(255, 175, 90));
        draw_text_transformed(_scx + 22, _scy + 66, "BUILD TIME: 2 TURNS (50% FASTER)  |  +8 ARMS RACE/T  |  12%/T ESPIONAGE LEAK RISK (KNOCKOFFS + WEAKNESS INTEL)", 0.70, 0.70, 0);

        var _sc_fids = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
        var _sc_names = ["TERRAN COALITION", "OUTER COLONIES", "IRON SYNDICATE (CARTEL)", "APEX ZAIBATSU", "SIDEREAL LEAGUE", "RED MARS / THARSIS"];
        for (var _sfi = 0; _sfi < array_length(_sc_fids); _sfi++) {
            var _sfk = _sc_fids[_sfi];
            var _sry = _scy + 94 + _sfi * 56;
            var _sstd = _fm_sc.get_standing(_sfk);
            var _semb = _fm_sc.is_faction_embargoed(_sfk);
            var _scan = _gm_sc.can_subcontract_order(subcontract_modal_bp_id, _sfk);
            var _spen = (_sstd >= 40) ? "0% Tolerance Loss" : "-5% Armor Tolerance (Rep < 40)";

            draw_set_color(make_color_rgb(14, 22, 34));
            draw_rectangle(_scx + 22, _sry, _scx + _scw - 22, _sry + 50, false);
            draw_set_color(_scan ? make_color_rgb(90, 225, 165) : make_color_rgb(110, 80, 85));
            draw_rectangle(_scx + 22, _sry, _scx + _scw - 22, _sry + 50, true);

            draw_set_color(c_white);
            draw_text_transformed(_scx + 34, _sry + 6, _sc_names[_sfi] + " (Standing: " + string(_sstd) + (_semb ? " | EMBARGOED" : "") + ")", 0.78, 0.78, 0);
            draw_set_color(make_color_rgb(175, 210, 240));
            draw_text_transformed(_scx + 34, _sry + 26, _spen + ((_sfk == "faction_c") ? " | Syndicate Cartel Eligible" : " | Req: Standing >= 15"), 0.70, 0.70, 0);

            var _sbx = _scx + _scw - 210;
            var _sbhov = point_in_rectangle(_mx, _my, _sbx, _sry + 9, _sbx + 176, _sry + 41);
            if (_sbhov && _raw_click) {
                if (_gm_sc.create_subcontract_order(subcontract_modal_bp_id, _sfk, 4)) {
                    subcontract_modal_bp_id = -1;
                    scr_audio_play_ui("confirm");
                    break;
                } else {
                    scr_audio_play_ui("cancel");
                }
            }
            scr_draw_snes_button(_sbx, _sry + 9, 176, 32, _scan ? "[ORDER CARTEL BUILD]" : "[INELIGIBLE]", _sbhov, false, _scan ? make_color_rgb(80, 235, 145) : make_color_rgb(130, 80, 80));
        }

        var _sc_cls_hov = point_in_rectangle(_mx, _my, _scx + _scw - 170, _scy + _sch - 46, _scx + _scw - 22, _scy + _sch - 14);
        if (_sc_cls_hov && _raw_click) { subcontract_modal_bp_id = -1; scr_audio_play_ui("cancel"); }
        scr_draw_snes_button(_scx + _scw - 170, _scy + _sch - 46, 148, 32, "[ESC] CANCEL", _sc_cls_hov, false, make_color_rgb(240, 100, 90));
    }
}

// =========================================================================
// PASS H: BLACK-MARKET SALVAGE AUCTION DRAWER
// =========================================================================
if (variable_instance_exists(id, "auction_drawer_open") && auction_drawer_open && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    draw_set_alpha(0.86); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _auw = 660; var _auh = 340;
    var _aux = floor((_gw - _auw) * 0.5); var _auy = floor((_gh - _auh) * 0.5);
    scr_draw_snes_panel(_aux, _auy, _auw, _auh, "BLACK-MARKET SALVAGE AUCTION // SHADOW BROKER LOT", make_color_rgb(205, 130, 255), true, 0.04);

    var _auc_d = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "black_market_auction")) ? obj_GameManager.black_market_auction : undefined;
    if (!is_struct(_auc_d)) {
        draw_set_color(make_color_rgb(185, 210, 235));
        draw_text_transformed(_aux + 28, _auy + 80, "No active Shadow Auction this turn. Auctions rotate every 4 turns.", 0.84, 0.84, 0);
    } else {
        draw_set_color(make_color_rgb(255, 215, 80));
        draw_text_transformed(_aux + 26, _auy + 52, "LOT: " + string(_auc_d.lot_name) + "  [" + string(_auc_d.lot_type) + "]", 0.92, 0.92, 0);
        draw_set_color(c_white);
        draw_text_transformed(_aux + 26, _auy + 86, "CURRENT BID: " + string(_auc_d.current_bid_cr) + " Cr  |  RESERVE: " + string(_auc_d.base_reserve_cr) + " Cr", 0.84, 0.84, 0);
        draw_set_color((_auc_d.high_bidder == "pmc") ? make_color_rgb(90, 245, 150) : make_color_rgb(255, 145, 85));
        draw_text_transformed(_aux + 26, _auy + 116, "HIGH BIDDER: " + string_upper(_auc_d.high_bidder != "" ? _auc_d.high_bidder : "OPEN FLOOR") + "  |  TURNS LEFT: " + string(_auc_d.turns_left), 0.84, 0.84, 0);
        draw_set_color(make_color_rgb(180, 220, 245));
        var _lot_desc = (_auc_d.lot_type == "ARCHEOTECH_CORE")
            ? "Install in Hangar (+15 Net Power, +12 Heat Dispersion, +150 Armor, 4 Alloy ingots)."
            : ((_auc_d.lot_type == "ACE_PART") ? "Salvaged Ace Component (+16% WPN DMG / +120 Armor)." : "Rare Periodic Dopant Cache (+2x Tier-5 Dopant).");
        draw_text_ext_transformed(_aux + 26, _auy + 150, _lot_desc + "\nNOTE: Outbidding a superpower by >=40% over reserve lowers their standing by -5.", 20, floor((_auw - 52) / 0.78), 0.78, 0.78, 0);

        var _abid_hov = point_in_rectangle(_mx, _my, _aux + 26, _auy + 230, _aux + 340, _auy + 276);
        if (_abid_hov && _raw_click) {
            if (obj_GameManager.place_auction_bid()) scr_audio_play_ui("confirm");
            else scr_audio_play_ui("cancel");
        }
        scr_draw_snes_button(_aux + 26, _auy + 230, 314, 46, "[BID +10k Cr -> " + string(_auc_d.current_bid_cr + 10000) + " Cr]", _abid_hov, false, make_color_rgb(205, 130, 255));
    }

    var _acls_hov = point_in_rectangle(_mx, _my, _aux + _auw - 170, _auy + _auh - 54, _aux + _auw - 26, _auy + _auh - 18);
    if (_acls_hov && _raw_click) { auction_drawer_open = false; scr_audio_play_ui("select"); }
    scr_draw_snes_button(_aux + _auw - 170, _auy + _auh - 54, 144, 36, "[ESC] CLOSE", _acls_hov, false, make_color_rgb(240, 100, 90));
}

// =========================================================================
// PASS J: FOUNDRY COMPLIANCE AUDIT TRIBUNAL MODAL
// =========================================================================
if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "pending_foundry_audit") && is_struct(obj_GameManager.pending_foundry_audit) && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _au = obj_GameManager.pending_foundry_audit;
    draw_set_alpha(0.90); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _auw2 = 800; var _auh2 = 440;
    var _aux2 = floor((_gw - _auw2) * 0.5); var _auy2 = floor((_gh - _auh2) * 0.5);
    scr_draw_snes_panel(_aux2, _auy2, _auw2, _auh2, "FOUNDRY COMPLIANCE AUDIT TRIBUNAL // " + string_upper(_au.faction_name), make_color_rgb(255, 185, 70), true, 0.04);

    draw_set_color(c_white);
    draw_text_transformed(_aux2 + 26, _auy2 + 46, "INSPECTED PRODUCTION FRAME: " + string(_au.blueprint_name), 0.88, 0.88, 0);
    draw_set_color(_au.passed_spec ? make_color_rgb(90, 245, 150) : make_color_rgb(255, 100, 90));
    draw_text_transformed(_aux2 + 26, _auy2 + 72, _au.passed_spec ? "VERDICT: MEETS ALL ISO-MIL SPEC BASELINES (+10% Royalties for 5T, +6 Rep)" : "VERDICT: SPEC DEFICIENCY DETECTED (65,000 Cr Recall Fine & -18 Rep)", 0.78, 0.78, 0);

    var _au_rows = [
        { lbl: "ARMOR RATING",    act: string(_au.armor_actual),  req: ">= " + string(_au.req_armor_integrity), ok: (_au.armor_actual >= _au.req_armor_integrity) },
        { lbl: "NET POWER",       act: string(_au.power_actual),  req: ">= " + string(_au.req_net_power),       ok: (_au.power_actual >= _au.req_net_power) },
        { lbl: "HEAT DISPERSION", act: string(_au.heat_actual),   req: ">= " + string(_au.req_heat_dispersion), ok: (_au.heat_actual >= _au.req_heat_dispersion) },
        { lbl: "ALLOY REQ / CERT",act: string(_au.alloy_id) + " (" + string(_au.req_alloy_req) + "x)", req: "Unlocked & Crucible T1+", ok: _au.alloy_ok }
    ];
    for (var _ari = 0; _ari < 4; _ari++) {
        var _arow = _au_rows[_ari];
        var _ary = _auy2 + 106 + _ari * 44;
        draw_set_color(make_color_rgb(14, 22, 34));
        draw_rectangle(_aux2 + 26, _ary, _aux2 + _auw2 - 26, _ary + 36, false);
        draw_set_color(_arow.ok ? make_color_rgb(80, 230, 145) : make_color_rgb(255, 95, 85));
        draw_rectangle(_aux2 + 26, _ary, _aux2 + _auw2 - 26, _ary + 36, true);
        draw_set_color(c_white);
        draw_text_transformed(_aux2 + 38, _ary + 9, _arow.lbl + ": " + _arow.act + "  (Req: " + _arow.req + ")", 0.78, 0.78, 0);
        draw_set_color(_arow.ok ? make_color_rgb(90, 245, 150) : make_color_rgb(255, 95, 85));
        draw_text_transformed(_aux2 + _auw2 - 110, _ary + 9, _arow.ok ? "[PASS]" : "[FAIL]", 0.80, 0.80, 0);
    }

    var _sig_t = variable_struct_exists(obj_GameManager.flagship, "upgrades") ? (obj_GameManager.flagship.upgrades.sigint_tier ?? 1) : 1;
    var _fal_pct = clamp(65 + _sig_t * 5, 0, 95);
    var _aub_y = _auy2 + 312;
    var _aub1_hov = point_in_rectangle(_mx, _my, _aux2 + 26, _aub_y, _aux2 + 268, _aub_y + 46);
    var _aub2_hov = point_in_rectangle(_mx, _my, _aux2 + 280, _aub_y, _aux2 + 522, _aub_y + 46);
    var _aub3_hov = point_in_rectangle(_mx, _my, _aux2 + 534, _aub_y, _aux2 + _auw2 - 26, _aub_y + 46);
    if (_aub1_hov && _raw_click && _au.passed_spec) {
        obj_GameManager.resolve_foundry_audit("CERTIFY_PASS");
        scr_audio_play_ui("confirm");
    }
    if (_aub2_hov && _raw_click) {
        obj_GameManager.resolve_foundry_audit("ACCEPT_FINE");
        scr_audio_play_ui("cancel");
    }
    if (_aub3_hov && _raw_click && _sig_t >= 3) {
        obj_GameManager.resolve_foundry_audit("FALSIFY_TELEMETRY");
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_aux2 + 26, _aub_y, 242, 46, "[CERTIFY PASS]", _aub1_hov && _au.passed_spec, false, _au.passed_spec ? make_color_rgb(80, 240, 145) : make_color_rgb(100, 110, 125));
    scr_draw_snes_button(_aux2 + 280, _aub_y, 242, 46, "[PAY 65k FINE]", _aub2_hov, false, make_color_rgb(255, 165, 70));
    scr_draw_snes_button(_aux2 + 534, _aub_y, _auw2 - 560, 46, (_sig_t >= 3) ? ("[FALSIFY TELEMETRY " + string(_fal_pct) + "%]") : "[FALSIFY: REQ SIGINT 3+]", _aub3_hov && (_sig_t >= 3), false, (_sig_t >= 3) ? make_color_rgb(205, 130, 255) : make_color_rgb(110, 95, 125));
}

// =========================================================================
// PASS M: SOL PEACE & PARTITION CONFERENCE MODAL (COUNTER-HEGEMONY BLOC)
// =========================================================================
if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "pending_sol_peace_conference") && obj_FactionManager.pending_sol_peace_conference && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    var _fm_pc = obj_FactionManager;
    var _bloc_pc = _fm_pc.counter_hegemony_bloc;
    draw_set_alpha(0.90); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _pcw = 820; var _pch = 420;
    var _pcx = floor((_gw - _pcw) * 0.5); var _pcy = floor((_gh - _pch) * 0.5);
    scr_draw_snes_panel(_pcx, _pcy, _pcw, _pch, "SOL PEACE & PARTITION CONFERENCE // COUNTER-HEGEMONY SUMMIT", make_color_rgb(255, 215, 70), true, 0.04);

    draw_set_color(c_white);
    draw_text_ext_transformed(_pcx + 26, _pcy + 48, "The Counter-Hegemony Bloc (Cohesion: " + string(_bloc_pc.cohesion) + "% | Members: " + string(array_length(_bloc_pc.member_factions)) + ") has convened an emergency Sol Summit. With PMC War Contribution at " + string(_fm_pc.pmc_war_contribution) + "%, issue your binding resolution:", 20, floor((_pcw - 52) / 0.80), 0.80, 0.80, 0);

    var _pc1_hov = point_in_rectangle(_mx, _my, _pcx + 26, _pcy + 146, _pcx + _pcw - 26, _pcy + 206);
    var _pc2_hov = point_in_rectangle(_mx, _my, _pcx + 26, _pcy + 220, _pcx + _pcw - 26, _pcy + 280);
    var _pc3_hov = point_in_rectangle(_mx, _my, _pcx + 26, _pcy + 294, _pcx + _pcw - 26, _pcy + 354);
    if (_pc1_hov && _raw_click) {
        var _r_pc1 = _fm_pc.resolve_sol_peace_summit("SOL_CHARTER_FEDERATION");
        show_toast(_r_pc1.msg, c_lime);
        scr_audio_play_ui("confirm");
    } else if (_pc2_hov && _raw_click) {
        var _r_pc2 = _fm_pc.resolve_sol_peace_summit("PARTITION_TREATY");
        show_toast(_r_pc2.msg, c_yellow);
        scr_audio_play_ui("confirm");
    } else if (_pc3_hov && _raw_click) {
        var _r_pc3 = _fm_pc.resolve_sol_peace_summit("TOTAL_LIQUIDATION");
        show_toast(_r_pc3.msg, c_orange);
        scr_audio_play_ui("confirm");
    }
    scr_draw_snes_button(_pcx + 26, _pcy + 146, _pcw - 52, 60, "1. SOL CHARTER FEDERATION (8-Turn Truce, +25 Standing, Peaceful Annex Only)", _pc1_hov, false, make_color_rgb(90, 235, 155));
    scr_draw_snes_button(_pcx + 26, _pcy + 220, _pcw - 52, 60, "2. PARTITION TREATY (Annex up to 3 Frontline Bloc Sectors, -35 Rep, +15% Cohesion)", _pc2_hov, false, make_color_rgb(255, 205, 70));
    scr_draw_snes_button(_pcx + 26, _pcy + 294, _pcw - 52, 60, "3. TOTAL LIQUIDATION (+15 Pilot Resolve, 2x Sortie Salvage, Era-4 Counter-Offensive)", _pc3_hov, false, make_color_rgb(255, 100, 90));
}

// =========================================================================
// PASS I: [?] TACTICAL & FOUNDRY FIELD GUIDE MODAL (PAGINATED >= 0.78 SCALE)
// Field Guide Wave 2 sections: PASS H, PASS J, PASS K, PASS L, PASSES M-N
// =========================================================================
if (variable_instance_exists(id, "field_guide_open") && field_guide_open && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal) {
    draw_set_alpha(0.88); draw_set_color(c_black); draw_rectangle(0, 0, _gw, _gh, false); draw_set_alpha(1.0);
    var _fgw = 1020; var _fgh = 650;
    var _fgx = floor((_gw - _fgw) * 0.5); var _fgy = floor((_gh - _fgh) * 0.5);
    scr_draw_snes_panel(_fgx, _fgy, _fgw, _fgh, "HEPHAESTUS FIELD GUIDE // CORE & ADVANCED SYSTEMS (PAGE " + string(field_guide_page + 1) + "/2)", make_color_rgb(100, 225, 255), true, 0.04);

    var _fg_items = [
        { h: "1. PILOT-MECH ACE CUSTOM BOND (3+ SORTIES)", b: "Deploying the same pilot in the same chassis for 3+ sorties mints an [ACE CUSTOM] suit (+10 Acc/Eva, +10 Starting Will, -5 SP Spirit cost) and unlocks custom Ace Callsigns." },
        { h: "2. HOME-FACTION LOYALTY & [FORMER RIVAL]", b: "Pilots fighting their home faction with Bond < 2 suffer -8 Morale & radio protests. Aces recruited from the Brig keep [FORMER RIVAL] (+12% DMG vs. their former faction)." },
        { h: "3. NAMED FACTION RIVALS & ACE SALVAGE", b: "5 Signature Rivals stalk each major power, lock personal vendettas, and escalate from Era 0 -> 4. Defeating Aces drops Salvaged Ace Parts ([+EQUIP ACE SALVAGE PART] in Hangar)." },
        { h: "4. WAR LEDGER, ARMS RACE & [AUDIENCE] ROOMS", b: "Open [WAR LEDGER] to monitor Sol casualties, Arms Race tension, and Trade Embargoes. Click [AUDIENCE] on any faction row to enter their War Room and lift embargoes." },
        { h: "5. WINGMAN SUPPORT FIRE & TILE HAZARDS", b: "Attacking within 2 hexes of an allied wingman triggers +25% Support Fire (1/turn per wingman). Watch top-down tiles: Debris (+15% Eva), Crater (-20% DMG), Ion (+15 Heat)." },
        { h: "6. ENDGAME CRISES & HEPHAESTUS TRANSIT", b: "Fly USN-X Hephaestus within 2 hops to launch sorties. Clear Syndicate Kessler Shroud (blocks Orbital Jumps) and Anti-PMC Embargo Coalitions via combat or covert deals." },
        { h: "7. WAR BONDS, SUBCONTRACTS & SHADOW AUCTIONS", b: "Buy 25k-100k 5T War Bonds or 30k 2.4x Collapse Shorts; outsource blueprints (+22% Cr, 50% time, +8 Arms Race/T, 12% leak -> Rival Knockoffs); bid on 4T Shadow Auctions." },
        { h: "8. SUPPLY CORRIDORS, SMUGGLING & AUDITS", b: "Frontline war drains Corridors (-8/T; Hephaestus +20/T; Escort Sweep 12k+1T); Iron Syndicate Smuggling (70% trade) risks Escort intercept; 8T Audits check Armor/Power/Heat." },
        { h: "9. FORMATIONS, WINGMAN GUARD & CIWS", b: "Toggle Spearhead Wedge / Aegis Phalanx / Skirmish ECW in Hangar or [+ TACTICS] (2 AP); bonded allies auto-intercept lethal hits (0.65x, +8 Will); [OVERWATCH CIWS] cuts missiles -45%." },
        { h: "10. E-WAR LOCK-ON, COVER & PILOT TRAUMA", b: "[EW PING] applies EW Lock Stacks or ECM Chaff Cloud (hazard 4); Cover (220/100) craters at 0 HP; treat Shell Shock / Hyper-Vigilance / Phantom Pain via Counsel (8k) or Splice (28k)." },
        { h: "11. BLOCS, ENDLESS OPS & NG+ LEGACY VAULT", b: "Counter-Hegemony Bloc (>=38% PMC) opens Peace Conference; Endless unlocks Reconstruction / Antitrust Defense / Void Anomaly; Legacy Vault carries all 3 Heirlooms + Mutators." },
        { h: "12. SRW TWIN / COMBO TEAM ATTACKS", b: "Position two allied units adjacent (hex_dist == 1) with Bond Rank >= 2 or >= 2 Shared Sorties. Press [T] TWIN ATTACK (-35 SP) for a Dual Cut-In synchronized strike: 1.65x combined damage & 35% target armor pierce." }
    ];
    var _fg_start = field_guide_page * 6;
    var _fg_end = min(array_length(_fg_items), _fg_start + 6);
    for (var fgi = _fg_start; fgi < _fg_end; fgi++) {
        var _slot_fg = fgi - _fg_start;
        var _fiy = _fgy + 48 + _slot_fg * 88;
        draw_set_color(make_color_rgb(14, 22, 34));
        draw_rectangle(_fgx + 20, _fiy, _fgx + _fgw - 20, _fiy + 78, false);
        draw_set_color(make_color_rgb(45, 78, 115));
        draw_rectangle(_fgx + 20, _fiy, _fgx + _fgw - 20, _fiy + 78, true);
        draw_set_color(make_color_rgb(255, 215, 80));
        draw_text_transformed(_fgx + 30, _fiy + 8, _fg_items[fgi].h, 0.84, 0.84, 0);
        draw_set_color(make_color_rgb(205, 228, 248));
        draw_text_ext_transformed(_fgx + 30, _fiy + 30, _fg_items[fgi].b, 19, floor((_fgw - 64) / 0.78), 0.78, 0.78, 0);
    }

    var _fgp_hov = point_in_rectangle(_mx, _my, _fgx + 20, _fgy + _fgh - 48, _fgx + 210, _fgy + _fgh - 14);
    if (_fgp_hov && _raw_click) {
        field_guide_page = (field_guide_page + 1) mod 2;
        scr_audio_play_ui("tab");
    }
    scr_draw_snes_button(_fgx + 20, _fgy + _fgh - 48, 190, 34, (field_guide_page == 0) ? "[NEXT: PAGE 2/2 >]" : "[< PREV: PAGE 1/2]", _fgp_hov, false, make_color_rgb(100, 215, 255));

    var _fgc_hov = point_in_rectangle(_mx, _my, _fgx + _fgw - 170, _fgy + _fgh - 48, _fgx + _fgw - 20, _fgy + _fgh - 14);
    if ((_fgc_hov && _raw_click) || keyboard_check_pressed(vk_escape)) {
        field_guide_open = false;
        scr_audio_play_ui("select");
    }
    scr_draw_snes_button(_fgx + _fgw - 170, _fgy + _fgh - 48, 150, 34, "[ESC] CLOSE", _fgc_hov, false, make_color_rgb(240, 100, 90));
}

// =========================================================================
// URGENT FLAGSHIP SIEGE MODAL: OPERATION FORGE BREACH
// =========================================================================
if (_siege_modal_open && !title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active()) {
    var _sg_pulse = 0.55 + 0.45 * sin(current_time * 0.012);
    var _sg_crim = make_color_rgb(255, floor(45 + 35 * _sg_pulse), floor(45 + 35 * _sg_pulse));
    var _sg_fid = string(obj_GameManager.flagship[$ "siege_attacker"] ?? "faction_a");
    var _sg_fname = string(obj_GameManager.flagship[$ "siege_attacker_name"] ?? "");
    if (_sg_fname == "") {
        if (instance_exists(obj_FactionManager) && variable_struct_exists(obj_FactionManager.factions, _sg_fid)) {
            _sg_fname = string(variable_struct_get(obj_FactionManager.factions, _sg_fid).name);
        } else {
            _sg_fname = format_display_label(_sg_fid);
        }
    }

    draw_set_alpha(0.92);
    draw_set_color(make_color_rgb(16, 4, 6));
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _sgw = 780; var _sgh = 410;
    var _sgx = floor((_gw - _sgw) * 0.5); var _sgy = floor((_gh - _sgh) * 0.5);
    scr_draw_snes_panel(_sgx, _sgy, _sgw, _sgh, "RED ALERT // OPERATION FORGE BREACH", _sg_crim, true, 0.04);

    // Inner Crimson Warning Banner
    draw_set_color(make_color_rgb(56, 12, 16));
    draw_rectangle(_sgx + 22, _sgy + 46, _sgx + _sgw - 22, _sgy + 114, false);
    draw_set_color(_sg_crim);
    draw_rectangle(_sgx + 22, _sgy + 46, _sgx + _sgw - 22, _sgy + 114, true);

    draw_set_color(_sg_crim);
    draw_text_transformed(_sgx + 36, _sgy + 54, "!! FLAGSHIP UNDER SIEGE -- HULL BREACH IMMINENT !!", 1.05, 1.05, 0);
    draw_set_color(make_color_rgb(255, 220, 120));
    draw_text_transformed(_sgx + 36, _sgy + 84, "ASSAILANT: " + string_upper(_sg_fname) + " BOARDING ARMADA", 0.90, 0.90, 0);

    draw_set_color(c_white);
    draw_text_ext_transformed(
        _sgx + 26,
        _sgy + 132,
        "Hostile gunships and marine shock mobile suits are cutting into the dorsal armor of USN-X Hephaestus! Proximity alarms lock all bridge decks.\n\n" +
        "* DEFEAT CONSEQUENCE: Foundry capture & immediate Campaign Loss (Game Over).\n" +
        "* VICTORY REWARD: Break " + _sg_fname + " offensive capacity for 20 turns + rare pre-war isotopes & naval salvage.",
        22,
        floor((_sgw - 52) / 0.84),
        0.84,
        0.84,
        0
    );

    var _sg_btn_x = _sgx + 36;
    var _sg_btn_y = _sgy + _sgh - 78;
    var _sg_btn_w = _sgw - 72;
    var _sg_btn_h = 52;
    var _sg_hov = point_in_rectangle(_mx, _my, _sg_btn_x, _sg_btn_y, _sg_btn_x + _sg_btn_w, _sg_btn_y + _sg_btn_h);
    if (_sg_hov && _raw_click && room_exists(rm_combat)) {
        obj_GameManager.active_combat_context = {
            sector_id: obj_GameManager.flagship.current_sector_id,
            sector_name: "USN-X HEPHAESTUS // EXTERIOR HULL",
            region: "SPACE",
            subregion: "Flagship Exterior Hull",
            controlling_faction: _sg_fid,
            defense_rating: 95,
            garrison_unit: _sg_fname + " Boarding Armada",
            is_invasion: false,
            is_flagship_siege: true,
            mission_objective: "ELIMINATE",
            origin_base_id: obj_GameManager.flagship.current_sector_id
        };
        scr_audio_play_ui("confirm");
        scr_audio_play_location_bgm("flagship_siege");
        room_goto(rm_combat);
    }
    scr_draw_snes_button(_sg_btn_x, _sg_btn_y, _sg_btn_w, _sg_btn_h, ">> DEPLOY TO EXTERIOR HULL (FLAGSHIP DEFENSE) <<", _sg_hov, false, _sg_crim);
}

// =========================================================================
// FOUNDRY CAPTURED // GAME OVER MODAL
// =========================================================================
if (_game_over_open && !title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active()) {
    draw_set_alpha(0.94);
    draw_set_color(make_color_rgb(10, 4, 6));
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1.0);

    var _gow = 760; var _goh = 390;
    var _gox = floor((_gw - _gow) * 0.5); var _goy = floor((_gh - _goh) * 0.5);
    scr_draw_snes_panel(_gox, _goy, _gow, _goh, "FOUNDRY CAPTURED // GAME OVER", make_color_rgb(255, 60, 60), true, 0.04);

    draw_set_color(make_color_rgb(48, 12, 16));
    draw_rectangle(_gox + 24, _goy + 48, _gox + _gow - 24, _goy + 114, false);
    draw_set_color(make_color_rgb(255, 70, 70));
    draw_rectangle(_gox + 24, _goy + 48, _gox + _gow - 24, _goy + 114, true);
    draw_set_color(make_color_rgb(255, 95, 95));
    draw_text_transformed(_gox + 38, _goy + 58, "CRITICAL FAILURE: USN-X HEPHAESTUS LOST IN COMBAT", 1.02, 1.02, 0);
    draw_set_color(make_color_rgb(255, 210, 120));
    var _go_turn = instance_exists(obj_GameManager) ? obj_GameManager.current_turn : 1;
    var _go_year = instance_exists(obj_GameManager) ? obj_GameManager.current_cycle_year : 214;
    draw_text_transformed(_gox + 38, _goy + 84, "Turn " + string(_go_turn) + " (Year " + string(_go_year) + ")  |  Pre-War Molecular Foundry Seized", 0.84, 0.84, 0);

    draw_set_color(make_color_rgb(225, 232, 240));
    draw_text_ext_transformed(
        _gox + 28,
        _goy + 134,
        "Your exterior hull defense collapsed under enemy boarding fire. Without the USN-X Hephaestus crucibles and command bridge, Iron Ridge PMC has ceased to exist as an independent force.\n\nLoad a saved campaign slot to recover command, or return to the Title Screen to launch a fresh campaign.",
        22,
        floor((_gow - 56) / 0.86),
        0.86,
        0.86,
        0
    );

    var _go_ld_x = _gox + 28;
    var _go_ld_y = _goy + _goh - 78;
    var _go_ld_w = 340;
    var _go_ld_h = 52;
    var _go_ld_hov = point_in_rectangle(_mx, _my, _go_ld_x, _go_ld_y, _go_ld_x + _go_ld_w, _go_ld_y + _go_ld_h);
    if (_go_ld_hov && _raw_click) {
        open_save_modal("LOAD");
        scr_audio_play_ui("click");
    }
    scr_draw_snes_button(_go_ld_x, _go_ld_y, _go_ld_w, _go_ld_h, "[LOAD CAMPAIGN SLOT]", _go_ld_hov, false, make_color_rgb(0, 220, 255));

    var _go_tt_x = _gox + _gow - 368;
    var _go_tt_w = 340;
    var _go_tt_hov = point_in_rectangle(_mx, _my, _go_tt_x, _go_ld_y, _go_tt_x + _go_tt_w, _go_ld_y + _go_ld_h);
    if (_go_tt_hov && _raw_click) {
        if (instance_exists(obj_GameManager)) {
            obj_GameManager.flagship_captured_game_over = false;
            if (variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship)) {
                obj_GameManager.flagship.under_siege = false;
                obj_GameManager.flagship.siege_attacker = "";
                obj_GameManager.flagship.siege_attacker_name = "";
            }
        }
        title_screen_active = true;
        show_boot_continue_modal = false;
        save_modal_mode = "";
        scr_audio_play_ui("cancel");
    }
    scr_draw_snes_button(_go_tt_x, _go_ld_y, _go_tt_w, _go_ld_h, "[RETURN TO TITLE / NEW CAMPAIGN]", _go_tt_hov, false, make_color_rgb(255, 110, 90));
}

draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_alpha(1.0);
