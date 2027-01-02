/// @description obj_BattleManager Draw Event
// Renders 2:1 Front Mission Axonometric Battlefield, 3D Elevation Cliffs, Depth-Sorted Mobile Suits & Physical Projectiles
// Strictly implements docs/17_grand_scale_isometric_combat_system.md

var _sx = random_range(-screen_shake, screen_shake);
var _sy = random_range(-screen_shake, screen_shake);

// 0. Active Map Theater Backdrop Fill
var _cur_map = map_definitions[current_map_id];
var _is_space_map = (variable_struct_exists(_cur_map, "theater") && string_upper(string(_cur_map.theater)) == "SPACE");
draw_clear(_is_space_map ? make_color_rgb(4, 7, 15) : _cur_map.bg_col);

// Performance Optimization: Skip world map rendering while full-screen Battle Clash cinematic covers viewport
if (variable_instance_exists(id, "battle_cinematic") && battle_cinematic.active) {
    exit;
}

// 0B. THEATER ARENA BACKDROP SPRITE (48px Parallax Overscan) & PROCEDURAL ATMOSPHERE
var _view_w = max(room_width, display_get_gui_width());
var _view_h = max(room_height, display_get_gui_height());
var _arena_th = resolve_arena_theater(-1);
var _arena_spr = spr_bg_arena_earth_badlands;
if (_arena_th == "HEPHAESTUS_HULL") _arena_spr = spr_bg_arena_hephaestus_hull;
else if (_arena_th == "DEEP_SPACE") _arena_spr = spr_bg_arena_deep_space;
else if (_arena_th == "MARS_SLAG") _arena_spr = spr_bg_arena_mars_slag;
else if (_arena_th == "COASTAL_WATER") _arena_spr = spr_bg_arena_coastal_water;

var _has_arena_spr = sprite_exists(_arena_spr);
if (_has_arena_spr) {
    var _px = clamp(cam_x * 0.08, -44, 44);
    var _py = clamp(cam_y * 0.08, -44, 44);
    draw_sprite_stretched_ext(_arena_spr, 0, -48 + _px, -48 + _py, _view_w + 96, _view_h + 96, c_white, 1.0);
}

if (_arena_th == "DEEP_SPACE" || _arena_th == "HEPHAESTUS_HULL" || _is_space_map) {
    draw_set_circle_precision(48);

    // Subtle Multi-Ring Feathered Cosmic Nebula Glow (harmonized over spr_bg_arena_*)
    var _neb_a1 = _has_arena_spr ? 0.015 : 0.032;
    var _neb_a2 = _has_arena_spr ? 0.014 : 0.028;
    var _neb1_x = _view_w * 0.24; var _neb1_y = _view_h * 0.34;
    draw_set_color(make_color_rgb(20, 48, 105));
    for (var nr = 5; nr >= 1; nr--) {
        draw_set_alpha(_neb_a1);
        draw_circle(_neb1_x, _neb1_y, nr * 64, false);
    }
    var _neb2_x = _view_w * 0.74; var _neb2_y = _view_h * 0.26;
    draw_set_color(make_color_rgb(56, 26, 94));
    for (var nr = 5; nr >= 1; nr--) {
        draw_set_alpha(_neb_a2);
        draw_circle(_neb2_x, _neb2_y, nr * 54, false);
    }

    // Fallback Distant Planetary Horizon Limb when backdrop sprite is absent
    if (!_has_arena_spr) {
        draw_set_alpha(0.45);
        draw_set_color(make_color_rgb(10, 32, 66));
        draw_circle(_view_w * 0.88, _view_h * 1.15, 380, false);
        draw_set_alpha(0.50);
        draw_set_color(make_color_rgb(75, 185, 255));
        draw_circle(_view_w * 0.88, _view_h * 1.15, 382, true);
        draw_set_alpha(0.18);
        draw_circle(_view_w * 0.88, _view_h * 1.15, 392, true);
    }
    draw_set_alpha(1.0);

    // 140 Twinkling Parallax Stars in 1 Single GPU pr_pointlist Batch!
    var _px_off = cam_x * 0.12;
    var _py_off = cam_y * 0.12;
    var _st_t = current_time * 0.0022;
    var _st_scale = _has_arena_spr ? 0.65 : 1.0;
    draw_primitive_begin(pr_pointlist);
    for (var _si = 0; _si < 140; _si++) {
        var _stx = ((_si * 211 + 47 + floor(_px_off)) mod _view_w + _view_w) mod _view_w;
        var _sty = ((_si * 137 + 29 + floor(_py_off)) mod _view_h + _view_h) mod _view_h;
        var _sta = (0.35 + 0.65 * abs(sin(_st_t + _si * 0.7))) * _st_scale;
        var _stc = (_si % 5 == 0) ? make_color_rgb(150, 215, 255) : ((_si % 7 == 0) ? make_color_rgb(255, 230, 180) : c_white);
        draw_vertex_color(_stx, _sty, _stc, _sta);
        if (_si % 9 == 0) {
            draw_vertex_color(_stx + 1, _sty, _stc, _sta * 0.7);
            draw_vertex_color(_stx, _sty + 1, _stc, _sta * 0.7);
        }
    }
    draw_primitive_end();

    // Hephaestus Exterior Hull Beacon Pulses along perimeter flanks
    if (_arena_th == "HEPHAESTUS_HULL") {
        var _hb_t = current_time * 0.004;
        for (var _hbi = 0; _hbi < 6; _hbi++) {
            var _hbx = (_view_w * 0.12) + _hbi * (_view_w * 0.15);
            var _hby = (_hbi % 2 == 0) ? (_view_h * 0.08) : (_view_h * 0.92);
            var _hbp = 0.20 + 0.65 * max(0.0, sin(_hb_t + _hbi * 1.2));
            draw_set_alpha(_hbp * 0.55);
            draw_set_color((_hbi % 2 == 0) ? make_color_rgb(255, 190, 60) : make_color_rgb(90, 230, 255));
            draw_circle(_hbx, _hby, 3.0, false);
            draw_set_alpha(_hbp * 0.18);
            draw_circle(_hbx, _hby, 8.0, false);
        }
        draw_set_alpha(1.0);
    }
} else if (_arena_th == "COASTAL_WATER") {
    // Subtle Coastal Wave Glints in 1 GPU pr_linelist Batch
    var _wg_t = current_time * 0.0025;
    var _wg_ox = cam_x * 0.10;
    var _wg_oy = cam_y * 0.10;
    draw_primitive_begin(pr_linelist);
    for (var _wgi = 0; _wgi < 28; _wgi++) {
        var _wgx = ((_wgi * 229 + 31 + floor(_wg_ox + current_time * 0.02 * ((_wgi % 2 == 0) ? 1 : -1))) mod _view_w + _view_w) mod _view_w;
        var _wgy = ((_wgi * 139 + 19 + floor(_wg_oy)) mod _view_h + _view_h) mod _view_h;
        var _wgl = 10 + (_wgi % 4) * 5;
        var _wga = 0.14 + 0.20 * abs(sin(_wg_t + _wgi * 0.9));
        var _wgc = (_wgi % 3 == 0) ? make_color_rgb(160, 235, 255) : make_color_rgb(95, 185, 230);
        draw_vertex_color(_wgx, _wgy, _wgc, _wga);
        draw_vertex_color(_wgx + _wgl, _wgy, _wgc, _wga * 0.25);
    }
    draw_primitive_end();
} else if (_arena_th == "MARS_SLAG") {
    // Subtle Rising Mars Embers in 1 GPU pr_pointlist Batch
    var _em_ox = cam_x * 0.10;
    var _em_oy = cam_y * 0.10;
    draw_primitive_begin(pr_pointlist);
    for (var _emi = 0; _emi < 36; _emi++) {
        var _em_rise = (current_time * (0.018 + (_emi % 4) * 0.006) + _emi * 47) mod _view_h;
        var _emx = ((_emi * 193 + 53 + floor(_em_ox + sin(current_time * 0.002 + _emi) * 12)) mod _view_w + _view_w) mod _view_w;
        var _emy = ((_view_h - _em_rise + floor(_em_oy)) mod _view_h + _view_h) mod _view_h;
        var _ema = 0.22 + 0.45 * abs(sin(current_time * 0.0035 + _emi * 0.8));
        var _emc = (_emi % 3 == 0) ? make_color_rgb(255, 215, 95) : make_color_rgb(255, 115, 45);
        draw_vertex_color(_emx, _emy, _emc, _ema);
        if (_emi % 4 == 0) {
            draw_vertex_color(_emx + 1, _emy, _emc, _ema * 0.7);
        }
    }
    draw_primitive_end();
} else {
    // Subtle Earth Badlands Drifting Dust Motes in 1 GPU pr_pointlist Batch
    var _dm_ox = cam_x * 0.10;
    var _dm_oy = cam_y * 0.10;
    draw_primitive_begin(pr_pointlist);
    for (var _dmi = 0; _dmi < 32; _dmi++) {
        var _dmx = ((_dmi * 217 + 41 + floor(_dm_ox + current_time * (0.015 + (_dmi % 3) * 0.007))) mod _view_w + _view_w) mod _view_w;
        var _dmy = ((_dmi * 149 + 23 + floor(_dm_oy + sin(current_time * 0.0015 + _dmi) * 8)) mod _view_h + _view_h) mod _view_h;
        var _dma = 0.16 + 0.24 * abs(sin(current_time * 0.002 + _dmi * 0.7));
        var _dmc = (_dmi % 2 == 0) ? make_color_rgb(205, 180, 140) : make_color_rgb(155, 145, 130);
        draw_vertex_color(_dmx, _dmy, _dmc, _dma);
    }
    draw_primitive_end();
}

// =========================================================================
// 1. RENDER GIHREN'S GREED TOP-DOWN FLAT-TOP HEX TACTICAL MAP (GPU-BATCHED)
// =========================================================================
var _hex_rad = 33.0 * zoom;
var _hex_dx = 34.0 * 1.5 * zoom;
var _hex_dy = 34.0 * 1.7320508 * zoom;
var _cam_px = cam_x + _sx;
var _cam_py = cam_y + _sy;

// Screen Frustum Culling Bounds
var _cull_pad = _hex_rad * 2.0;

var _col_road   = make_color_rgb(44, 54, 68);
var _col_rubble = make_color_rgb(62, 52, 44);
var _col_space  = make_color_rgb(8, 12, 22);
var _col_w1     = make_color_rgb(16, 56, 94);
var _col_w2     = make_color_rgb(30, 92, 140);
var _col_l1     = make_color_rgb(160, 48, 16);
var _col_l2     = make_color_rgb(220, 100, 24);
var _col_elev3  = merge_color(_cur_map.grid_col_elev2, c_white, 0.25);
var _col_border = make_color_rgb(42, 66, 92);
var _col_ering  = make_color_rgb(120, 165, 210);
var _time_w     = current_time * 0.003;
var _time_l     = current_time * 0.005;

// Compute tight visible column range from camera frustum
var _c_min = clamp(floor((-_cull_pad - _cam_px) / max(1, _hex_dx)) - 1, 0, grid_cols - 1);
var _c_max = clamp(ceil((_view_w + _cull_pad - _cam_px) / max(1, _hex_dx)) + 1, 0, grid_cols - 1);
var _r_min = clamp(floor((-_cull_pad - _cam_py) / max(1, _hex_dy)) - 1, 0, grid_rows - 1);
var _r_max = clamp(ceil((_view_h + _cull_pad - _cam_py) / max(1, _hex_dy)) + 1, 0, grid_rows - 1);

// PASS 1A: Visible Filled Hexes + Static Cover/Base Fills (Flushed per-column to avoid GM immediate-mode vertex cap!)
for (var c = _c_min; c <= _c_max; c++) {
    draw_primitive_begin(pr_trianglelist);
    var _hx = floor(c * _hex_dx + _cam_px);
    var _odd_off = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
    for (var r = _r_min; r <= _r_max; r++) {
        var _hy = floor(r * _hex_dy + _odd_off + _cam_py);
        var _elev = grid_elev[c][r];
        var _terr = grid_terrain[c][r];

        var _tile_col = _cur_map.grid_col_base;
        if (_elev == 1) _tile_col = _cur_map.grid_col_elev1;
        else if (_elev == 2) _tile_col = _cur_map.grid_col_elev2;
        else if (_elev >= 3) _tile_col = _col_elev3;

        if (_terr == 1 && _elev == 0) _tile_col = _col_road;
        else if (_terr == 1 && _elev > 0) _tile_col = merge_color(_tile_col, _col_road, 0.35);
        else if (_terr == 2) _tile_col = _col_rubble;
        else if (_terr == 3) _tile_col = merge_color(_col_w1, _col_w2, 0.5 + 0.5 * sin(_time_w + c * 0.5 + r * 0.7));
        else if (_terr == 4) _tile_col = _col_space;
        else if (_terr == 5) _tile_col = merge_color(_col_l1, _col_l2, 0.5 + 0.5 * sin(_time_l + c * 0.8 + r * 0.4));

        var _hex_fill_a = 0.78;
        if (_terr == 4) _hex_fill_a = 0.20;
        else if (_terr == 3 || _terr == 5) _hex_fill_a = 0.64;
        else if (_elev >= 1 || _terr == 1) _hex_fill_a = 0.92;
        draw_hex_batch_fill_verts(_hx, _hy, _hex_rad, _tile_col, _hex_fill_a);

        // Static Cover / Base Fill directly inside same column batch
        var _cv = grid_cover[c][r];
        if (_cv > 0) {
            var _fc = make_color_rgb(82, 72, 54);
            if (_cv == 2) {
                var _b_own = is_array(grid_base_owner) ? grid_base_owner[c][r] : "NEUTRAL";
                if (_b_own == "ALLIED") _fc = make_color_rgb(18, 86, 98);
                else if (_b_own == "HOSTILE") _fc = make_color_rgb(98, 26, 32);
                else _fc = make_color_rgb(36, 72, 112);
            }
            draw_hex_batch_fill_verts(_hx, _hy, 24.0 * zoom, _fc, 0.55);
        }
    }
    draw_primitive_end();
}

// Resolve active Iconic Ace passive aura source (hovered living Ace takes priority, else selected living Ace)
var _aura_u = undefined;
var _aura_au = undefined;
var _aura_col = c_white;
var _aura_ring_col = c_white;
var _aura_rad_hex = 2;
if (hover_c >= 0 && hover_c < grid_cols && hover_r >= 0 && hover_r < grid_rows) {
    if (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
        var _su = units[selected_unit_idx];
        if (is_struct(_su) && !(_su[$ "is_destroyed"] ?? false) && _su.grid_c == hover_c && _su.grid_r == hover_r) {
            var _s_cid = _su[$ "ace_character_id"] ?? "";
            if (_s_cid != "") {
                var _s_au = scr_ace_get_passive_aura(_s_cid);
                if (is_struct(_s_au)) {
                    _aura_u = _su;
                    _aura_au = _s_au;
                }
            }
        }
    }
    if (is_undefined(_aura_u)) {
        for (var _ahu = 0; _ahu < array_length(units); _ahu++) {
            var _hu = units[_ahu];
            if (!is_struct(_hu) || (_hu[$ "is_destroyed"] ?? false)) continue;
            if (_hu.grid_c != hover_c || _hu.grid_r != hover_r) continue;
            var _h_cid = _hu[$ "ace_character_id"] ?? "";
            if (_h_cid == "") continue;
            var _h_au = scr_ace_get_passive_aura(_h_cid);
            if (is_struct(_h_au)) {
                _aura_u = _hu;
                _aura_au = _h_au;
                break;
            }
        }
    }
}
if (is_undefined(_aura_u) && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    var _su = units[selected_unit_idx];
    if (is_struct(_su) && !(_su[$ "is_destroyed"] ?? false)) {
        var _s_cid = _su[$ "ace_character_id"] ?? "";
        if (_s_cid != "") {
            var _s_au = scr_ace_get_passive_aura(_s_cid);
            if (is_struct(_s_au)) {
                _aura_u = _su;
                _aura_au = _s_au;
            }
        }
    }
}
if (!is_undefined(_aura_u) && is_struct(_aura_au)) {
    _aura_rad_hex = max(1, _aura_au[$ "radius_hex"] ?? 2);
    _aura_col = _aura_u[$ "ace_livery_color"] ?? scr_ace_get_livery_color(_aura_u.ace_character_id);
    _aura_ring_col = merge_color(_aura_col, c_white, 0.35);
}

// PASS 1A-2: Direct O(K) Movement / Attack Range Fill Overlays in a clean dedicated batch!
draw_primitive_begin(pr_trianglelist);
if (!is_undefined(_aura_u) && is_struct(_aura_au)) {
    var _af_rad = _hex_rad * 0.95;
    var _ac0 = max(_c_min, _aura_u.grid_c - _aura_rad_hex);
    var _ac1 = min(_c_max, _aura_u.grid_c + _aura_rad_hex);
    var _ar0 = max(_r_min, _aura_u.grid_r - _aura_rad_hex);
    var _ar1 = min(_r_max, _aura_u.grid_r + _aura_rad_hex);
    for (var c = _ac0; c <= _ac1; c++) {
        var _ahx = floor(c * _hex_dx + _cam_px);
        var _aodd = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
        for (var r = _ar0; r <= _ar1; r++) {
            if (calculate_distance(_aura_u.grid_c, _aura_u.grid_r, c, r) <= _aura_rad_hex) {
                draw_hex_batch_fill_verts(_ahx, floor(r * _hex_dy + _aodd + _cam_py), _af_rad, _aura_col, 0.18);
            }
        }
    }
}
if (state == COMBAT_STATE.MOVE_MODE) {
    var _mv_fill = make_color_rgb(50, 190, 255);
    var _mv_rad = _hex_rad * 0.94;
    for (var m = 0; m < array_length(valid_move_tiles); m++) {
        var _vt = valid_move_tiles[m];
        if (_vt.col < _c_min || _vt.col > _c_max || _vt.row < _r_min || _vt.row > _r_max) continue;
        var _mx_h = floor(_vt.col * _hex_dx + _cam_px);
        var _my_h = floor((_vt.row + (((_vt.col & 1) == 1) ? 0.5 : 0.0)) * _hex_dy + _cam_py);
        draw_hex_batch_fill_verts(_mx_h, _my_h, _mv_rad, _mv_fill, 0.34);
    }
} else if ((state == COMBAT_STATE.TARGET_MODE || state == COMBAT_STATE.WEAPON_PICKER) && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    var _cur_u = units[selected_unit_idx];
    var _mode_wpns = [];
    var _max_box = 1;
    var _ovr_m = variable_instance_exists(id, "weapon_override_mode") ? weapon_override_mode : "AUTO";
    for (var _mwi = 0; _mwi < array_length(_cur_u.weapons); _mwi++) {
        var _mw = _cur_u.weapons[_mwi];
        if (!is_struct(_mw)) continue;
        if (!can_unit_use_weapon(_cur_u, _mw, -1, undefined, false).ok) continue;
        var _is_mel = is_weapon_melee_class(_mw);
        var _is_spc = is_weapon_special_class(_mw);
        var _match = (_ovr_m == "AUTO")
            || (_ovr_m == "RANGED" && !_is_mel && !_is_spc)
            || (_ovr_m == "MELEE" && _is_mel)
            || (_ovr_m == "SPECIAL" && _is_spc);
        if (_match) {
            array_push(_mode_wpns, _mw);
            _max_box = max(_max_box, (_mw[$ "range_max"] ?? 1) + 4);
        }
    }
    if (array_length(_mode_wpns) > 0) {
        var _atk_fill = make_color_rgb(220, 40, 45);
        var _atk_rad = _hex_rad * 0.92;
        var _tc0 = max(_c_min, _cur_u.grid_c - _max_box);
        var _tc1 = min(_c_max, _cur_u.grid_c + _max_box);
        var _tr0 = max(_r_min, _cur_u.grid_r - _max_box);
        var _tr1 = min(_r_max, _cur_u.grid_r + _max_box);
        var _atk_is_air = (_cur_u[$ "is_aircraft"] ?? false);
        for (var c = _tc0; c <= _tc1; c++) {
            var _hx = floor(c * _hex_dx + _cam_px);
            var _odd_off = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
            for (var r = _tr0; r <= _tr1; r++) {
                var _d = calculate_distance(_cur_u.grid_c, _cur_u.grid_r, c, r);
                var _tile_ok = false;
                for (var _mwi2 = 0; _mwi2 < array_length(_mode_wpns); _mwi2++) {
                    var _mw2 = _mode_wpns[_mwi2];
                    var _eff_max = _mw2.range_max + max(0, _cur_u.elev - grid_elev[c][r]);
                    if (_d >= _mw2.range_min && _d <= _eff_max) {
                        var _melee_air_block = false;
                        if (is_weapon_melee_class(_mw2) && !_atk_is_air) {
                            var _hg = false;
                            var _ha = false;
                            for (var _uh = 0; _uh < array_length(units); _uh++) {
                                var _hu = units[_uh];
                                if (_hu.team == "HOSTILE" && !_hu.is_destroyed && _hu.grid_c == c && _hu.grid_r == r) {
                                    if ((_hu[$ "is_aircraft"] ?? false) || (_hu[$ "move_type"] ?? "") == "aero") _ha = true;
                                    else _hg = true;
                                }
                            }
                            if (_ha && !_hg) _melee_air_block = true;
                        }
                        if (!_melee_air_block) { _tile_ok = true; break; }
                    }
                }
                if (_tile_ok) {
                    draw_hex_batch_fill_verts(_hx, floor(r * _hex_dy + _odd_off + _cam_py), _atk_rad, _atk_fill, 0.30);
                }
            }
        }
    }
} else if (state == COMBAT_STATE.EW_PING_MODE && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    var _cur_u = units[selected_unit_idx];
    var _ew_max = 6 + ((variable_instance_exists(id, "active_squad_formation") && active_squad_formation == "SKIRMISH_ECW") ? 1 : 0) + (_cur_u[$ "doc_ew_range_bonus"] ?? 0);
    var _ew_fill = make_color_rgb(60, 230, 240);
    var _ew_rad = _hex_rad * 0.92;
    var _ec0 = max(_c_min, _cur_u.grid_c - _ew_max);
    var _ec1 = min(_c_max, _cur_u.grid_c + _ew_max);
    var _er0 = max(_r_min, _cur_u.grid_r - _ew_max);
    var _er1 = min(_r_max, _cur_u.grid_r + _ew_max);
    for (var c = _ec0; c <= _ec1; c++) {
        var _ehx = floor(c * _hex_dx + _cam_px);
        var _eodd = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
        for (var r = _er0; r <= _er1; r++) {
            var _ed = calculate_distance(_cur_u.grid_c, _cur_u.grid_r, c, r);
            if (_ed >= 1 && _ed <= _ew_max) {
                draw_hex_batch_fill_verts(_ehx, floor(r * _hex_dy + _eodd + _cam_py), _ew_rad, _ew_fill, 0.22);
            }
        }
    }
}
draw_primitive_end();

// PASS 1B: Visible Hex Outlines, Elevation Rings & Cover Borders (Flushed per-column to avoid GM vertex cap!)
for (var c = _c_min; c <= _c_max; c++) {
    draw_primitive_begin(pr_linelist);
    var _hx = floor(c * _hex_dx + _cam_px);
    var _odd_off = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
    for (var r = _r_min; r <= _r_max; r++) {
        var _hy = floor(r * _hex_dy + _odd_off + _cam_py);
        var _bd_a = (grid_terrain[c][r] == 4 && grid_elev[c][r] == 0) ? 0.34 : 0.88;
        draw_hex_batch_line_verts(_hx, _hy, _hex_rad, _col_border, _bd_a);
        if (grid_elev[c][r] > 0) {
            draw_hex_batch_line_verts(_hx, _hy, _hex_rad * 0.84, _col_ering, 0.45);
        }
        var _cv = grid_cover[c][r];
        if (_cv > 0) {
            var _fb = make_color_rgb(185, 165, 120);
            if (_cv == 2) {
                var _b_own = is_array(grid_base_owner) ? grid_base_owner[c][r] : "NEUTRAL";
                if (_b_own == "ALLIED") _fb = make_color_rgb(60, 240, 200);
                else if (_b_own == "HOSTILE") _fb = make_color_rgb(255, 95, 95);
                else _fb = make_color_rgb(110, 190, 255);
            }
            draw_hex_batch_line_verts(_hx, _hy, 24.0 * zoom, _fb, 0.85);
        }
    }
    draw_primitive_end();
}

// PASS 1B-2: Range Outlines & Hover Reticle in a clean dedicated batch!
draw_primitive_begin(pr_linelist);

if (!is_undefined(_aura_u) && is_struct(_aura_au)) {
    var _al_rad = _hex_rad * 0.90;
    var _lc0 = max(_c_min, _aura_u.grid_c - _aura_rad_hex);
    var _lc1 = min(_c_max, _aura_u.grid_c + _aura_rad_hex);
    var _lr0 = max(_r_min, _aura_u.grid_r - _aura_rad_hex);
    var _lr1 = min(_r_max, _aura_u.grid_r + _aura_rad_hex);
    for (var c = _lc0; c <= _lc1; c++) {
        var _lhx = floor(c * _hex_dx + _cam_px);
        var _lodd = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
        for (var r = _lr0; r <= _lr1; r++) {
            var _ld = calculate_distance(_aura_u.grid_c, _aura_u.grid_r, c, r);
            if (_ld <= _aura_rad_hex) {
                draw_hex_batch_line_verts(_lhx, floor(r * _hex_dy + _lodd + _cam_py), _al_rad, _aura_ring_col, 0.85);
            }
        }
    }
}

if (state == COMBAT_STATE.MOVE_MODE) {
    var _mv_bd = make_color_rgb(110, 235, 255);
    var _mv_rad = _hex_rad * 0.94;
    for (var m = 0; m < array_length(valid_move_tiles); m++) {
        var _vt = valid_move_tiles[m];
        if (_vt.col < _c_min || _vt.col > _c_max || _vt.row < _r_min || _vt.row > _r_max) continue;
        var _mx_h = floor(_vt.col * _hex_dx + _cam_px);
        var _my_h = floor((_vt.row + (((_vt.col & 1) == 1) ? 0.5 : 0.0)) * _hex_dy + _cam_py);
        draw_hex_batch_line_verts(_mx_h, _my_h, _mv_rad, _mv_bd, 0.95);
    }
} else if ((state == COMBAT_STATE.TARGET_MODE || state == COMBAT_STATE.WEAPON_PICKER) && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    var _cur_u = units[selected_unit_idx];
    var _mode_wpns2 = [];
    var _max_box2 = 1;
    var _ovr_m2 = variable_instance_exists(id, "weapon_override_mode") ? weapon_override_mode : "AUTO";
    for (var _mwi3 = 0; _mwi3 < array_length(_cur_u.weapons); _mwi3++) {
        var _mw3 = _cur_u.weapons[_mwi3];
        if (!is_struct(_mw3)) continue;
        if (!can_unit_use_weapon(_cur_u, _mw3, -1, undefined, false).ok) continue;
        var _is_mel2 = is_weapon_melee_class(_mw3);
        var _is_spc2 = is_weapon_special_class(_mw3);
        var _match2 = (_ovr_m2 == "AUTO")
            || (_ovr_m2 == "RANGED" && !_is_mel2 && !_is_spc2)
            || (_ovr_m2 == "MELEE" && _is_mel2)
            || (_ovr_m2 == "SPECIAL" && _is_spc2);
        if (_match2) {
            array_push(_mode_wpns2, _mw3);
            _max_box2 = max(_max_box2, (_mw3[$ "range_max"] ?? 1) + 4);
        }
    }
    if (array_length(_mode_wpns2) > 0) {
        var _atk_bd = make_color_rgb(255, 90, 90);
        var _atk_rad = _hex_rad * 0.92;
        var _tc0 = max(_c_min, _cur_u.grid_c - _max_box2);
        var _tc1 = min(_c_max, _cur_u.grid_c + _max_box2);
        var _tr0 = max(_r_min, _cur_u.grid_r - _max_box2);
        var _tr1 = min(_r_max, _cur_u.grid_r + _max_box2);
        var _atk_is_air2 = (_cur_u[$ "is_aircraft"] ?? false);
        for (var c = _tc0; c <= _tc1; c++) {
            var _hx = floor(c * _hex_dx + _cam_px);
            var _odd_off = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
            for (var r = _tr0; r <= _tr1; r++) {
                var _d = calculate_distance(_cur_u.grid_c, _cur_u.grid_r, c, r);
                var _tile_ok2 = false;
                for (var _mwi4 = 0; _mwi4 < array_length(_mode_wpns2); _mwi4++) {
                    var _mw4 = _mode_wpns2[_mwi4];
                    var _eff_max = _mw4.range_max + max(0, _cur_u.elev - grid_elev[c][r]);
                    if (_d >= _mw4.range_min && _d <= _eff_max) {
                        var _melee_air_block2 = false;
                        if (is_weapon_melee_class(_mw4) && !_atk_is_air2) {
                            var _hg2 = false;
                            var _ha2 = false;
                            for (var _uh2 = 0; _uh2 < array_length(units); _uh2++) {
                                var _hu2 = units[_uh2];
                                if (_hu2.team == "HOSTILE" && !_hu2.is_destroyed && _hu2.grid_c == c && _hu2.grid_r == r) {
                                    if ((_hu2[$ "is_aircraft"] ?? false) || (_hu2[$ "move_type"] ?? "") == "aero") _ha2 = true;
                                    else _hg2 = true;
                                }
                            }
                            if (_ha2 && !_hg2) _melee_air_block2 = true;
                        }
                        if (!_melee_air_block2) { _tile_ok2 = true; break; }
                    }
                }
                if (_tile_ok2) {
                    draw_hex_batch_line_verts(_hx, floor(r * _hex_dy + _odd_off + _cam_py), _atk_rad, _atk_bd, 0.88);
                }
            }
        }
    }
} else if (state == COMBAT_STATE.EW_PING_MODE && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    var _cur_u = units[selected_unit_idx];
    var _ew_max = 6 + ((variable_instance_exists(id, "active_squad_formation") && active_squad_formation == "SKIRMISH_ECW") ? 1 : 0) + (_cur_u[$ "doc_ew_range_bonus"] ?? 0);
    var _ew_bd = make_color_rgb(90, 245, 255);
    var _ew_rad = _hex_rad * 0.92;
    var _ec0 = max(_c_min, _cur_u.grid_c - _ew_max);
    var _ec1 = min(_c_max, _cur_u.grid_c + _ew_max);
    var _er0 = max(_r_min, _cur_u.grid_r - _ew_max);
    var _er1 = min(_r_max, _cur_u.grid_r + _ew_max);
    for (var c = _ec0; c <= _ec1; c++) {
        var _ehx = floor(c * _hex_dx + _cam_px);
        var _eodd = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
        for (var r = _er0; r <= _er1; r++) {
            var _ed = calculate_distance(_cur_u.grid_c, _cur_u.grid_r, c, r);
            if (_ed >= 1 && _ed <= _ew_max) {
                draw_hex_batch_line_verts(_ehx, floor(r * _hex_dy + _eodd + _cam_py), _ew_rad, _ew_bd, 0.78);
            }
        }
    }
}

// Hover Reticle (Crisp Gold-White Hex Outline inside same line batch)
if (hover_c >= _c_min && hover_c <= _c_max && hover_r >= _r_min && hover_r <= _r_max) {
    var _hov_x = floor(hover_c * _hex_dx + _cam_px);
    var _hov_y = floor((hover_r + (((hover_c & 1) == 1) ? 0.5 : 0.0)) * _hex_dy + _cam_py);
    draw_hex_batch_line_verts(_hov_x, _hov_y, _hex_rad * 0.97, make_color_rgb(255, 235, 120), 1.0);
    draw_hex_batch_line_verts(_hov_x, _hov_y, _hex_rad * 0.88, c_white, 0.7);
}
draw_primitive_end();

// PASS 1B-3: Map 24 (USN-X Hephaestus Exterior Hull) Bulkhead Seam Lines & Dorsal Warning Chevrons
if (current_map_id == 24) {
    var _h_seam_col = make_color_rgb(135, 175, 225);
    var _h_chev_col = make_color_rgb(245, 190, 65);
    var _h_gant_col = make_color_rgb(90, 235, 255);
    draw_primitive_begin(pr_linelist);
    for (var _hc24 = _c_min; _hc24 <= _c_max; _hc24++) {
        var _hx24 = floor(_hc24 * _hex_dx + _cam_px);
        var _odd24 = ((_hc24 & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
        // Fore (r == 3) and Aft (r == 16) hull edge seam lines and warning chevrons
        var _hy_top = floor(3 * _hex_dy + _odd24 + _cam_py);
        var _hy_bot = floor(16 * _hex_dy + _odd24 + _cam_py);
        var _is_gantry_col = (_hc24 == 5 || _hc24 == 14);
        var _edge_c = _is_gantry_col ? _h_gant_col : _h_chev_col;

        // Top deck bulkhead seam (upper edge of r == 3) & warning chevrons
        draw_vertex_color(_hx24 - 16 * zoom, _hy_top - 22 * zoom, _h_seam_col, 0.45);
        draw_vertex_color(_hx24 + 16 * zoom, _hy_top - 22 * zoom, _h_seam_col, 0.45);
        draw_vertex_color(_hx24 - 10 * zoom, _hy_top - 16 * zoom, _edge_c, 0.60);
        draw_vertex_color(_hx24, _hy_top - 21 * zoom, _edge_c, 0.60);
        draw_vertex_color(_hx24, _hy_top - 21 * zoom, _edge_c, 0.60);
        draw_vertex_color(_hx24 + 10 * zoom, _hy_top - 16 * zoom, _edge_c, 0.60);

        // Bottom deck bulkhead seam (lower edge of r == 16) & warning chevrons
        draw_vertex_color(_hx24 - 16 * zoom, _hy_bot + 22 * zoom, _h_seam_col, 0.45);
        draw_vertex_color(_hx24 + 16 * zoom, _hy_bot + 22 * zoom, _h_seam_col, 0.45);
        draw_vertex_color(_hx24 - 10 * zoom, _hy_bot + 16 * zoom, _edge_c, 0.60);
        draw_vertex_color(_hx24, _hy_bot + 21 * zoom, _edge_c, 0.60);
        draw_vertex_color(_hx24, _hy_bot + 21 * zoom, _edge_c, 0.60);
        draw_vertex_color(_hx24 + 10 * zoom, _hy_bot + 16 * zoom, _edge_c, 0.60);

        // Dorsal armor spine longitudinal seam lines along r == 7..12
        if (_hc24 >= 6 && _hc24 <= 13) {
            var _hy_d1 = floor(7 * _hex_dy + _odd24 + _cam_py);
            var _hy_d2 = floor(12 * _hex_dy + _odd24 + _cam_py);
            draw_vertex_color(_hx24 - 14 * zoom, _hy_d1 - 20 * zoom, _h_seam_col, 0.35);
            draw_vertex_color(_hx24 + 14 * zoom, _hy_d1 - 20 * zoom, _h_seam_col, 0.35);
            draw_vertex_color(_hx24 - 14 * zoom, _hy_d2 + 20 * zoom, _h_seam_col, 0.35);
            draw_vertex_color(_hx24 + 14 * zoom, _hy_d2 + 20 * zoom, _h_seam_col, 0.35);
        }
    }
    draw_primitive_end();
}

// PASS 1C: Batched Text Pass (Elevation & Cover/Base labels -- single font texture bind!)
var _el_col = make_color_rgb(140, 200, 240);
var _el_sc = 0.52 * zoom;
var _cv_sc = 0.50 * zoom;
draw_set_halign(fa_center);
for (var c = _c_min; c <= _c_max; c++) {
    var _hx = floor(c * _hex_dx + _cam_px);
    var _odd_off = ((c & 1) == 1) ? (0.5 * _hex_dy) : 0.0;
    for (var r = _r_min; r <= _r_max; r++) {
        var _hy = floor(r * _hex_dy + _odd_off + _cam_py);
        var _cv = grid_cover[c][r];
        if (_cv > 0) {
            var _fb = make_color_rgb(185, 165, 120);
            var _lbl = "COVER";
            if (_cv == 2) {
                var _b_own = is_array(grid_base_owner) ? grid_base_owner[c][r] : "NEUTRAL";
                if (_b_own == "ALLIED") { _fb = make_color_rgb(60, 240, 200); _lbl = "BASE [PMC]"; }
                else if (_b_own == "HOSTILE") { _fb = make_color_rgb(255, 95, 95); _lbl = "BASE [FOE]"; }
                else { _fb = make_color_rgb(110, 190, 255); _lbl = "BASE"; }
            }
            draw_set_color(_fb);
            draw_text_transformed(_hx, _hy + 11 * zoom, _lbl, _cv_sc, _cv_sc, 0);
        } else if (variable_instance_exists(id, "grid_hazards") && grid_hazards[c][r] > 0) {
            var _hz_v = grid_hazards[c][r];
            var _hz_col = (_hz_v == 1) ? make_color_rgb(160, 210, 240) : ((_hz_v == 2) ? make_color_rgb(200, 155, 95) : ((_hz_v == 4) ? make_color_rgb(140, 245, 255) : make_color_rgb(110, 235, 255)));
            var _hz_t = (variable_instance_exists(id, "grid_hazard_timers") && is_array(grid_hazard_timers)) ? grid_hazard_timers[c][r] : 2;
            var _hz_lbl = (_hz_v == 1) ? "DEBRIS" : ((_hz_v == 2) ? "CRATER" : ((_hz_v == 4) ? ("ECM CHAFF [" + string(max(1, _hz_t)) + "T]") : "ION"));
            if (_hz_v == 4) {
                // Pure-GML cyan/silver drifting chaff dots for ECM_CHAFE_CLOUD
                for (var _cf_i = 0; _cf_i < 6; _cf_i++) {
                    var _cfx = _hx + sin(current_time * 0.003 + _cf_i * 1.1 + c) * 16 * zoom;
                    var _cfy = _hy + cos(current_time * 0.0025 + _cf_i * 1.7 + r) * 11 * zoom;
                    draw_set_color((_cf_i % 2 == 0) ? make_color_rgb(110, 240, 255) : make_color_rgb(210, 225, 240));
                    draw_circle(_cfx, _cfy, 1.8 * zoom, false);
                }
            }
            draw_set_color(_hz_col);
            draw_text_transformed(_hx, _hy + 12 * zoom, _hz_lbl, _cv_sc, _cv_sc, 0);
        } else if (grid_elev[c][r] > 0) {
            draw_set_color(_el_col);
            draw_text_transformed(_hx, _hy + 14 * zoom, "E+" + string(grid_elev[c][r]), _el_sc, _el_sc, 0);
        }
    }
}
draw_set_halign(fa_left);

// =========================================================================
// 1A. GIHREN'S GREED QUEUED ATTACK ORDER VECTORS (Glowing Firing Lines)
// =========================================================================
if (variable_instance_exists(id, "queued_attack_orders") && is_array(queued_attack_orders) && array_length(queued_attack_orders) > 0) {
    var _qpulse = 0.72 + 0.28 * sin(current_time * 0.01);
    for (var qi = 0; qi < array_length(queued_attack_orders); qi++) {
        var _qo = queued_attack_orders[qi];
        if (is_undefined(_qo.attacker) || is_undefined(_qo.defender) || _qo.attacker.is_destroyed || _qo.defender.is_destroyed) continue;
        var _qx1 = iso_to_screen_x(_qo.attacker.grid_c, _qo.attacker.grid_r, _qo.attacker.elev, cam_x, cam_y, zoom);
        var _qy1 = iso_to_screen_y(_qo.attacker.grid_c, _qo.attacker.grid_r, _qo.attacker.elev, cam_x, cam_y, zoom);
        var _qx2 = iso_to_screen_x(_qo.defender.grid_c, _qo.defender.grid_r, _qo.defender.elev, cam_x, cam_y, zoom);
        var _qy2 = iso_to_screen_y(_qo.defender.grid_c, _qo.defender.grid_r, _qo.defender.elev, cam_x, cam_y, zoom);
        var _qcol = (_qo.stance == "CHARGE") ? make_color_rgb(255, 85, 70) : ((_qo.stance == "DEFEND") ? make_color_rgb(80, 235, 175) : make_color_rgb(255, 200, 60));
        draw_set_alpha(_qpulse);
        draw_set_color(_qcol);
        draw_line_width(_qx1, _qy1, _qx2, _qy2, 3.0 * zoom);
        draw_circle(_qx2, _qy2, 16 * zoom, true);
        var _qmx = (_qx1 + _qx2) * 0.5;
        var _qmy = (_qy1 + _qy2) * 0.5 - 8 * zoom;
        draw_set_halign(fa_center);
        draw_text_transformed(_qmx, _qmy, "[" + _qo.stance + "]", 0.62 * zoom, 0.62 * zoom, 0);
        draw_set_halign(fa_left);
        draw_set_alpha(1.0);
    }
}

// =========================================================================
// 1B. GROUND-LEVEL TACTICAL VECTOR MARCH PATH (Dashed March Route)
// =========================================================================
if (state == COMBAT_STATE.MOVE_MODE && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    var _cur_sel = units[selected_unit_idx];
    if (hover_c >= 0 && hover_r >= 0 && (hover_c != _cur_sel.grid_c || hover_r != _cur_sel.grid_r)) {
        var _hover_vt = undefined;
        for (var m = 0; m < array_length(valid_move_tiles); m++) {
            if (valid_move_tiles[m].col == hover_c && valid_move_tiles[m].row == hover_r) {
                _hover_vt = valid_move_tiles[m];
                break;
            }
        }

        if (!is_undefined(_hover_vt)) {
            var _src_x = iso_to_screen_x(_cur_sel.grid_c, _cur_sel.grid_r, _cur_sel.elev, cam_x, cam_y, zoom);
            var _src_y = iso_to_screen_y(_cur_sel.grid_c, _cur_sel.grid_r, _cur_sel.elev, cam_x, cam_y, zoom);
            var _dx = iso_to_screen_x(hover_c, hover_r, grid_elev[hover_c][hover_r], cam_x, cam_y, zoom);
            var _dy = iso_to_screen_y(hover_c, hover_r, grid_elev[hover_c][hover_r], cam_x, cam_y, zoom);

            var _dist_px = point_distance(_src_x, _src_y, _dx, _dy);
            var _dir_deg = point_direction(_src_x, _src_y, _dx, _dy);

            // Pulsing Ground Target Diamond
            var _ring_pulse = 0.5 + 0.5 * sin(current_time * 0.012);
            var _rx = (18 + _ring_pulse * 4) * zoom;
            var _ry = (9 + _ring_pulse * 2) * zoom;
            draw_set_color(make_color_rgb(64, 224, 255));
            draw_set_alpha(0.75);
            draw_ellipse(_dx - _rx, _dy - _ry, _dx + _rx, _dy + _ry, true);
            draw_set_alpha(0.35);
            draw_ellipse(_dx - _rx * 0.6, _dy - _ry * 0.6, _dx + _rx * 0.6, _dy + _ry * 0.6, true);
            draw_set_alpha(1.0);

            // Animated Marching Dashed Line Vector
            var _dash_len = 10 * zoom;
            var _gap_len = 6 * zoom;
            var _seg_len = _dash_len + _gap_len;
            var _march_anim = (current_time * 0.035) % _seg_len;

            var _p = _march_anim;
            while (_p < _dist_px) {
                var _x1 = _src_x + lengthdir_x(_p, _dir_deg);
                var _y1 = _src_y + lengthdir_y(_p, _dir_deg);
                var _x2 = _src_x + lengthdir_x(min(_dist_px, _p + _dash_len), _dir_deg);
                var _y2 = _src_y + lengthdir_y(min(_dist_px, _p + _dash_len), _dir_deg);

                // Contrast Shadow
                draw_set_color(make_color_rgb(10, 24, 40));
                draw_line_width(_x1, _y1 + 1, _x2, _y2 + 1, 3.5 * zoom);
                // Tactical Cyan Marching Vector
                draw_set_color(make_color_rgb(64, 224, 255));
                draw_line_width(_x1, _y1, _x2, _y2, 2.0 * zoom);

                _p += _seg_len;
            }
        }
    }
}

// 2. DEPTH-SORTED DYNAMIC ENTITY RENDERING (Units, Projectiles & FX only)
// =========================================================================
var _draw_list = [];

// A. Mobile Suits
for (var u = 0; u < array_length(units); u++) {
    var _u = units[u];
    var _dying_fx = (_u.is_destroyed && (variable_struct_get(_u, "death_fx_timer") ?? 0) > 0);
    if (_u.is_destroyed && !_dying_fx) continue;
    array_push(_draw_list, {
        type: "UNIT",
        unit: _u,
        sort_y: (_u.grid_c + _u.grid_r) * 1000 + _u.elev * 100 + 50
    });
}

// B. In-Flight Physical Projectiles
for (var p = 0; p < array_length(projectiles); p++) {
    var _proj = projectiles[p];
    var _pc = screen_to_iso_col(_proj.cur_x, _proj.cur_y, cam_x, cam_y, zoom);
    var _pr = screen_to_iso_row(_proj.cur_x, _proj.cur_y, cam_x, cam_y, zoom);
    array_push(_draw_list, {
        type: "PROJECTILE",
        proj: _proj,
        sort_y: (_pc + _pr) * 1000 + 70
    });
}

// C. Explosions & Sparks FX
for (var f = 0; f < array_length(combat_fx); f++) {
    var _fx = combat_fx[f];
    var _fc = screen_to_iso_col(_fx.x, _fx.y, cam_x, cam_y, zoom);
    var _fr = screen_to_iso_row(_fx.x, _fx.y, cam_x, cam_y, zoom);
    array_push(_draw_list, {
        type: "FX",
        fx: _fx,
        sort_y: (_fc + _fr) * 1000 + 90
    });
}

// Simple insertion sort by sort_y ascending (back-to-front painter algorithm)
var _len = array_length(_draw_list);
for (var i = 1; i < _len; i++) {
    var _key = _draw_list[i];
    var j = i - 1;
    while (j >= 0 && _draw_list[j].sort_y > _key.sort_y) {
        _draw_list[j + 1] = _draw_list[j];
        j = j - 1;
    }
    _draw_list[j + 1] = _key;
}

// RENDER ALL DEPTH-SORTED ENTITIES
for (var i = 0; i < _len; i++) {
    var _item = _draw_list[i];

    // --- Render Gihren's Greed Top-Down Hex Tactical Unit Stack Counter ---
    if (_item.type == "UNIT") {
        var _u = _item.unit;
        var _dying_fx = (_u.is_destroyed && (variable_struct_get(_u, "death_fx_timer") ?? 0) > 0);
        if (_u.is_destroyed && !_dying_fx) continue;

        // Only draw 1 crisp stack counter per occupied hex (lead unit represents the hex stack)
        var _stk = get_stack_at_tile(_u.grid_c, _u.grid_r, _u.team);
        if (!_dying_fx && array_length(_stk) > 1 && _stk[0] != _u) continue;

        var _d_alpha = 1.0;
        var _d_sx = 0.0;
        var _d_sy = 0.0;
        if (_dying_fx) {
            _d_alpha = clamp(variable_struct_get(_u, "death_alpha") ?? (_u.death_fx_timer / 40.0), 0.0, 1.0);
            _d_sx = random_range(-3, 3) * zoom;
            _d_sy = random_range(-3, 3) * zoom;
        }
        var _vx = _u.visual_x + (_u.recoil_x * zoom) + _sx + _d_sx;
        var _vy = _u.visual_y + (_u.recoil_y * zoom) + _sy + _d_sy;
        var _is_sel = (selected_unit_idx >= 0 && selected_unit_idx < array_length(units) && units[selected_unit_idx].grid_c == _u.grid_c && units[selected_unit_idx].grid_r == _u.grid_r && units[selected_unit_idx].team == _u.team);

        var _is_allied = (_u.team == "ALLIED");
        var _tok_bg = _is_allied ? make_color_rgb(18, 42, 74) : make_color_rgb(76, 20, 24);
        var _tok_bd = _is_sel ? make_color_rgb(255, 235, 90) : (_is_allied ? make_color_rgb(70, 220, 255) : make_color_rgb(255, 90, 90));
        var _tok_rad = 26.0 * zoom;

        // Pulsing Selection Halo
        if (_is_sel && !_dying_fx) {
            var _spulse = 1.0 + 0.08 * sin(current_time * 0.01);
            draw_hex_polygon(_vx, _vy, (_tok_rad + 5 * zoom) * _spulse, make_color_rgb(255, 235, 90), 0.85, true);
        }

        // Darken exhausted units (0 AP / Braced / Acted) for instant SRW-style turn readability!
        var _is_exhausted = (_u[$ "has_acted"] ?? false) || ((_u[$ "current_ap"] ?? 0) <= 0) || (_u[$ "braced"] ?? false);
        var _plate_bg = _is_exhausted ? merge_color(_tok_bg, c_black, 0.55) : _tok_bg;
        var _plate_bd = _is_exhausted ? merge_color(_tok_bd, c_dkgray, 0.60) : _tok_bd;
        var _spr_tint = _is_exhausted ? merge_color(_u.image_blend, make_color_rgb(70, 75, 85), 0.65) : _u.image_blend;
        if (_dying_fx) {
            var _df_col = ((_u.death_fx_timer mod 6) < 3) ? c_white : make_color_rgb(255, 140, 40);
            _plate_bg = merge_color(_plate_bg, _df_col, 0.55);
            _plate_bd = merge_color(_plate_bd, _df_col, 0.70);
            _spr_tint = merge_color(_spr_tint, _df_col, 0.75);
        }

        // Hexagonal Military Counter Plate
        draw_hex_polygon(_vx, _vy, _tok_rad, _plate_bg, (_is_exhausted ? 0.80 : 0.94) * _d_alpha, false);
        draw_hex_polygon(_vx, _vy, _tok_rad, _plate_bd, _d_alpha, true);
        draw_hex_polygon(_vx, _vy, _tok_rad * 0.86, _plate_bd, 0.35 * _d_alpha, true);

        // J2: Dedicated Top-Down Tactical Bust Icon inside Counter (Full 160x160 animations play in Battle Clash Cut-In!)
        var _spr = variable_instance_exists(id, "get_unit_token_sprite") ? get_unit_token_sprite(_u) : get_unit_sprite(_u);
        if (sprite_exists(_spr)) {
            var _sw = max(1, sprite_get_width(_spr));
            var _sh = max(1, sprite_get_height(_spr));
            var _icon_sc = (34.0 / max(_sw, _sh)) * zoom;
            var _f_sign = (_u.facing == 3) ? -1.0 : ((_u.facing == 0) ? 1.0 : (_is_allied ? 1.0 : -1.0));
            var _ox_off = (sprite_get_xoffset(_spr) - _sw * 0.5) * _icon_sc * _f_sign;
            var _oy_off = (sprite_get_yoffset(_spr) - _sh * 0.5) * _icon_sc;
            var _sub_img = (sprite_get_number(_spr) > 1) ? floor(_u.anim_frame) : 0;
            draw_sprite_ext(_spr, _sub_img, _vx + _ox_off, _vy - (2 * zoom) + _oy_off, _icon_sc * _f_sign, _icon_sc, 0, _spr_tint, (_is_exhausted ? 0.78 : 1.0) * _d_alpha);
        }

        // Unified HP Bar inside bottom of Hex Counter
        draw_set_alpha(_d_alpha);
        var _bar_w = 34.0 * zoom;
        var _bar_h = 4.0 * zoom;
        var _by = _vy + (13.0 * zoom);
        var _hp_norm = clamp(_u.components.torso.cur / max(1, _u.components.torso.max), 0, 1);
        draw_set_color(make_color_rgb(10, 14, 20));
        draw_rectangle(_vx - _bar_w * 0.5, _by, _vx + _bar_w * 0.5, _by + _bar_h, false);
        draw_set_color(_is_allied ? c_lime : make_color_rgb(255, 80, 80));
        draw_rectangle(_vx - _bar_w * 0.5, _by, _vx - _bar_w * 0.5 + (_bar_w * _hp_norm), _by + _bar_h, false);

        // Crisp Stack / Ace Badge at Top of Counter (null-safe for dynamically spawned units)
        var _stk_cnt = max(1, array_length(_stk));
        var _u_sqtype = variable_struct_get(_u, "squad_type") ?? "SQUAD";
        var _u_sqmem  = variable_struct_get(_u, "squad_members_count") ?? 1;
        var _badge_txt = (_stk_cnt > 1) ? ("x" + string(_stk_cnt)) : ((_u_sqtype == "SUPER_ACE") ? "ACE" : ("x" + string(max(1, _u_sqmem))));
        draw_set_halign(fa_center);
        draw_set_color(make_color_rgb(10, 16, 26));
        draw_rectangle(_vx - 16 * zoom, _vy - 27 * zoom, _vx + 16 * zoom, _vy - 16 * zoom, false);
        draw_set_color(_plate_bd);
        draw_rectangle(_vx - 16 * zoom, _vy - 27 * zoom, _vx + 16 * zoom, _vy - 16 * zoom, true);
        draw_set_color((_u_sqtype == "SUPER_ACE") ? make_color_rgb(255, 220, 80) : (_is_exhausted ? make_color_rgb(130, 140, 155) : c_white));
        draw_text_transformed(_vx, _vy - 26 * zoom, _badge_txt, 0.56 * zoom, 0.56 * zoom, 0);

        // G4: Bottom Role / Brace / Done Tag on Top-Down Tactical Token (VGD / AST / SUP / BRACE / DONE)
        var _is_br = (variable_struct_exists(_u, "braced") && _u.braced);
        var _role_code = _is_exhausted ? "DONE" : (_is_br ? "BRACE" : ((_u.mech_type == "vanguard") ? "VGD" : ((_u.mech_type == "support") ? "SUP" : "AST")));
        var _role_col = _is_exhausted ? make_color_rgb(120, 130, 145) : (_is_br ? make_color_rgb(100, 235, 255) : (_is_allied ? make_color_rgb(140, 240, 170) : make_color_rgb(255, 160, 140)));
        draw_set_color(make_color_rgb(10, 16, 26));
        draw_rectangle(_vx - 16 * zoom, _vy + 18 * zoom, _vx + 16 * zoom, _vy + 28 * zoom, false);
        draw_set_color(_plate_bd);
        draw_rectangle(_vx - 16 * zoom, _vy + 18 * zoom, _vx + 16 * zoom, _vy + 28 * zoom, true);
        draw_set_color(_role_col);
        draw_text_transformed(_vx, _vy + 18 * zoom, _role_code, 0.50 * zoom, 0.50 * zoom, 0);
        // Pass L: Pulsing Amber Sensor Lock-On Diamond Reticle (ew_lock_stacks > 0)
        var _ew_stk = variable_struct_get(_u, "ew_lock_stacks") ?? 0;
        if (_ew_stk > 0) {
            var _lck_r = (28 + 3 * sin(current_time * 0.014)) * zoom;
            draw_set_color(make_color_rgb(255, 200, 50));
            draw_line_width(_vx, _vy - _lck_r, _vx + _lck_r, _vy, 2.0 * zoom);
            draw_line_width(_vx + _lck_r, _vy, _vx, _vy + _lck_r, 2.0 * zoom);
            draw_line_width(_vx, _vy + _lck_r, _vx - _lck_r, _vy, 2.0 * zoom);
            draw_line_width(_vx - _lck_r, _vy, _vx, _vy - _lck_r, 2.0 * zoom);
            draw_text_transformed(_vx, _vy - 38 * zoom, "LOCK x" + string(_ew_stk), 0.52 * zoom, 0.52 * zoom, 0);
        }
        // Goal G: Crisp ASCII [APEX BOSS] OUROBOROS Overhead Badge & Phase Barrier Bar
        if ((variable_struct_exists(_u, "is_apex_boss") && _u.is_apex_boss) || (variable_struct_exists(_u, "is_boss") && _u.is_boss)) {
            var _boss_bw = 74.0 * zoom;
            var _boss_by = _vy - 44 * zoom;
            draw_set_color(make_color_rgb(35, 10, 18));
            draw_rectangle(_vx - _boss_bw, _boss_by, _vx + _boss_bw, _boss_by + 13 * zoom, false);
            draw_set_color(make_color_rgb(255, 200, 70));
            draw_rectangle(_vx - _boss_bw, _boss_by, _vx + _boss_bw, _boss_by + 13 * zoom, true);
            draw_set_color(make_color_rgb(255, 225, 95));
            draw_text_transformed(_vx, _boss_by + 2 * zoom, "[APEX BOSS] OUROBOROS", 0.52 * zoom, 0.52 * zoom, 0);
            if (variable_struct_exists(_u, "barrier_max") && _u.barrier_max > 0) {
                var _bcur = variable_struct_get(_u, "barrier_cur") ?? 0;
                var _bmax = max(1, _u.barrier_max);
                var _bnrm = clamp(_bcur / _bmax, 0, 1);
                var _sh_w = 46.0 * zoom;
                var _sh_y = _boss_by + 14 * zoom;
                draw_set_color(make_color_rgb(10, 22, 36));
                draw_rectangle(_vx - _sh_w, _sh_y, _vx + _sh_w, _sh_y + 4 * zoom, false);
                draw_set_color(make_color_rgb(80, 225, 255));
                draw_rectangle(_vx - _sh_w, _sh_y, _vx - _sh_w + (_sh_w * 2 * _bnrm), _sh_y + 4 * zoom, false);
            }
        }
        draw_set_halign(fa_left);
        draw_set_alpha(1.0);
    }

    // --- Render In-Flight Projectiles ---
    else if (_item.type == "PROJECTILE") {
        var _p = _item.proj;
        if (sprite_exists(_p.sprite)) {
            draw_sprite_ext(_p.sprite, 0, _p.cur_x + _sx, _p.cur_y + _sy, zoom, zoom, _p.angle, c_white, 1.0);
        }
    }

    // --- Render Combat Explosions & Sparks ---
    else if (_item.type == "FX") {
        var _fx = _item.fx;
        if (_fx.frame >= 0 && sprite_exists(_fx.sprite)) {
            draw_sprite_ext(_fx.sprite, floor(_fx.frame), _fx.x + _sx, _fx.y + _sy, _fx.scale, _fx.scale, 0, c_white, 1.0);
        }
    }
}

// SRW Twin / Combo Team Attack Pulsing Gold Link & Twin-Star Ring
if (selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    var _tw_u0 = units[selected_unit_idx];
    var _show_twin_link = (variable_instance_exists(id, "twin_attack_armed") && twin_attack_armed) || (variable_instance_exists(id, "twin_ui_hovered") && twin_ui_hovered);
    if (_show_twin_link && !is_undefined(_tw_u0)) {
        var _tw_inf = get_twin_attack_partner(_tw_u0);
        if (_tw_inf.eligible && !is_undefined(_tw_inf.partner)) {
            var _tw_p = _tw_inf.partner;
            var _tx1 = iso_to_screen_x(_tw_u0.grid_c, _tw_u0.grid_r, _tw_u0.elev, cam_x + _sx, cam_y + _sy, zoom);
            var _ty1 = iso_to_screen_y(_tw_u0.grid_c, _tw_u0.grid_r, _tw_u0.elev, cam_x + _sx, cam_y + _sy, zoom);
            var _tx2 = iso_to_screen_x(_tw_p.grid_c, _tw_p.grid_r, _tw_p.elev, cam_x + _sx, cam_y + _sy, zoom);
            var _ty2 = iso_to_screen_y(_tw_p.grid_c, _tw_p.grid_r, _tw_p.elev, cam_x + _sx, cam_y + _sy, zoom);
            var _tw_pulse = 0.65 + 0.35 * sin(current_time * 0.012);
            var _tw_rad = (30 + 3 * sin(current_time * 0.012)) * zoom;
            var _tw_col = make_color_rgb(255, 220, 70);

            draw_set_alpha(_tw_pulse);
            draw_set_color(_tw_col);
            draw_line_width(_tx1, _ty1, _tx2, _ty2, 4.0 * zoom);
            draw_circle(_tx1, _ty1, _tw_rad, true);
            draw_circle(_tx2, _ty2, _tw_rad, true);
            // Twin-star cross markers on both linked units
            var _star_r = 9.0 * zoom;
            draw_line_width(_tx1 - _star_r, _ty1 - 30 * zoom, _tx1 + _star_r, _ty1 - 30 * zoom, 2.0 * zoom);
            draw_line_width(_tx1, _ty1 - 30 * zoom - _star_r, _tx1, _ty1 - 30 * zoom + _star_r, 2.0 * zoom);
            draw_line_width(_tx2 - _star_r, _ty2 - 30 * zoom, _tx2 + _star_r, _ty2 - 30 * zoom, 2.0 * zoom);
            draw_line_width(_tx2, _ty2 - 30 * zoom - _star_r, _tx2, _ty2 - 30 * zoom + _star_r, 2.0 * zoom);
            var _is_wm_duo = (is_struct(_tw_u0[$ "pilot_struct"]) && is_struct(_tw_p[$ "pilot_struct"]) && scr_pilot_are_wingman_duo(_tw_u0.pilot_struct, _tw_p.pilot_struct));
            var _tw_lbl_txt = _is_wm_duo ? "WINGMAN DUO // TWIN LINK" : "TWIN LINK";
            draw_set_halign(fa_center);
            draw_text_transformed((_tx1 + _tx2) * 0.5, (_ty1 + _ty2) * 0.5 - 12 * zoom, _tw_lbl_txt, 0.58 * zoom, 0.58 * zoom, 0);
            draw_set_halign(fa_left);
            draw_set_alpha(1.0);
        }
    }
}

// =========================================================================
// =========================================================================
// 7B. FLOATING MARCH TELEMETRY CHIP & TARGETING BRACKETS
// =========================================================================
if (state == COMBAT_STATE.MOVE_MODE && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    var _cur_sel = units[selected_unit_idx];
    if (hover_c >= 0 && hover_r >= 0 && (hover_c != _cur_sel.grid_c || hover_r != _cur_sel.grid_r)) {
        var _hover_vt = undefined;
        for (var m = 0; m < array_length(valid_move_tiles); m++) {
            if (valid_move_tiles[m].col == hover_c && valid_move_tiles[m].row == hover_r) {
                _hover_vt = valid_move_tiles[m];
                break;
            }
        }

        if (!is_undefined(_hover_vt)) {
            var _moving_cnt = 0;
            if (split_mode_active) {
                var _keys = variable_struct_get_names(split_selected_units);
                for (var k = 0; k < array_length(_keys); k++) {
                    if (variable_struct_get(split_selected_units, _keys[k])) _moving_cnt++;
                }
                if (_moving_cnt == 0) _moving_cnt = 1;
            } else {
                _moving_cnt = array_length(get_stack_at_tile(_cur_sel.grid_c, _cur_sel.grid_r, _cur_sel.team));
            }

            var _dx = iso_to_screen_x(hover_c, hover_r, grid_elev[hover_c][hover_r], cam_x, cam_y, zoom);
            var _dy = iso_to_screen_y(hover_c, hover_r, grid_elev[hover_c][hover_r], cam_x, cam_y, zoom);
            var _chip_w = 114.0 * zoom;
            var _chip_h = 16.0 * zoom;
            var _chip_y = _dy - (32.0 * zoom);

            draw_set_color(make_color_rgb(14, 22, 32));
            draw_rectangle(_dx - _chip_w * 0.5, _chip_y, _dx + _chip_w * 0.5, _chip_y + _chip_h, false);
            draw_set_color(make_color_rgb(64, 224, 255));
            draw_rectangle(_dx - _chip_w * 0.5, _chip_y, _dx + _chip_w * 0.5, _chip_y + _chip_h, true);
            draw_set_halign(fa_center);
            draw_set_color(make_color_rgb(64, 224, 255));
            draw_text_transformed(_dx, _chip_y + 3 * zoom, "MARCH AP: -" + string(_hover_vt.cost) + " | " + string(_moving_cnt) + " UNIT(S)", 0.55 * zoom, 0.55 * zoom, 0);
            draw_set_halign(fa_left);
        }
    }
}

if ((state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.TARGET_MODE) && selected_unit_idx >= 0 && selected_unit_idx < array_length(units)) {
    if (hover_c >= 0 && hover_r >= 0) {
        var _tgt_stack = get_stack_at_tile(hover_c, hover_r, "HOSTILE");
        if (array_length(_tgt_stack) > 0) {
            var _tgt_u = _tgt_stack[0];
            var _cur_u = units[selected_unit_idx];
            if (_cur_u.team == "ALLIED" && !_cur_u.is_destroyed) {
                var _d = calculate_distance(_cur_u.grid_c, _cur_u.grid_r, hover_c, hover_r);
                var _ovr_h = variable_instance_exists(id, "weapon_override_mode") ? weapon_override_mode : "AUTO";
                var _smart_hw = select_smart_context_weapon(_cur_u, _tgt_u, _d, _ovr_h);
                var _friendly_stack = get_stack_at_tile(_cur_u.grid_c, _cur_u.grid_r, _cur_u.team);
                var _fp = get_stack_max_firepower(_friendly_stack, _tgt_u, _d, _cur_u, _smart_hw);
                var _tw_hov = (variable_instance_exists(id, "twin_attack_armed") && twin_attack_armed) ? get_twin_attack_partner(_cur_u, _tgt_u) : { eligible: false, partner: undefined };
                var _disp_u = _cur_u;
                var _disp_w = _smart_hw;
                if (is_undefined(_disp_w) && !_tw_hov.eligible && _fp.unit_count > 0) {
                    _disp_u = _fp.plan[0].unit;
                    _disp_w = _fp.plan[0].weapon;
                }

                var _tx = iso_to_screen_x(hover_c, hover_r, _tgt_u.elev, cam_x, cam_y, zoom);
                var _ty = iso_to_screen_y(hover_c, hover_r, _tgt_u.elev, cam_x, cam_y, zoom);
                var _cy_mid = _ty - 24 * zoom;

                // 4 Corner Targeting Brackets
                var _bw = 36 * zoom;
                var _bh = 40 * zoom;
                var _b_pulse = sin(current_time * 0.015) * 3 * zoom;
                var _arm = 10 * zoom;

                var _left = _tx - _bw - _b_pulse;
                var _right = _tx + _bw + _b_pulse;
                var _top = _cy_mid - _bh;
                var _bot = _cy_mid + _bh;

                draw_set_color(!is_undefined(_disp_w) ? make_color_rgb(255, 65, 65) : make_color_rgb(160, 175, 195));
                // Top-Left corner
                draw_line_width(_left, _top, _left + _arm, _top, 2.5 * zoom);
                draw_line_width(_left, _top, _left, _top + _arm, 2.5 * zoom);
                // Top-Right corner
                draw_line_width(_right, _top, _right - _arm, _top, 2.5 * zoom);
                draw_line_width(_right, _top, _right, _top + _arm, 2.5 * zoom);
                // Bottom-Left corner
                draw_line_width(_left, _bot, _left + _arm, _bot, 2.5 * zoom);
                draw_line_width(_left, _bot, _left, _bot - _arm, 2.5 * zoom);
                // Bottom-Right corner
                draw_line_width(_right, _bot, _right - _arm, _bot, 2.5 * zoom);
                draw_line_width(_right, _bot, _right, _bot - _arm, 2.5 * zoom);

                // Center Reticle
                draw_set_color(make_color_rgb(255, 215, 60));
                draw_circle(_tx, _cy_mid, 2.5 * zoom, false);

                // A-148 Inline Hover Telemetry Badge: WEAPON NAME | HIT % | DMG | KILL! + counter risk
                var _hdr_str = "[OUT OF RANGE / AP] DIST " + string(_d);
                var _col_hdr = make_color_rgb(180, 185, 195);
                if (!is_undefined(_disp_w)) {
                    var _fc_h = calc_forecast_preview(_disp_u, _tgt_u, _disp_w, _d, _tw_hov.eligible, "COUNTER");
                    var _salvo_dmg = _fc_h.dmg;
                    if (!_tw_hov.eligible && _fp.unit_count > 1) {
                        _salvo_dmg = 0;
                        for (var _fpi = 0; _fpi < array_length(_fp.plan); _fpi++) {
                            var _fp_it = _fp.plan[_fpi];
                            var _fp_fc = calc_forecast_preview(_fp_it.unit, _tgt_u, _fp_it.weapon, _d, false, "COUNTER");
                            _salvo_dmg += _fp_fc.dmg;
                        }
                    }
                    var _ctr_opts = get_valid_counter_options(_tgt_u, _disp_u, _d);
                    var _has_ctr = (array_length(_ctr_opts) > 0) && !(_tgt_u[$ "braced"] ?? false);
                    var _kill_str = (_salvo_dmg >= _tgt_u.hp) ? " | KILL!" : "";
                    var _ctr_str = _has_ctr ? " | CTR!" : " | SAFE";
                    var _salvo_str = _tw_hov.eligible ? " [TWIN COMBO]" : ((_fp.unit_count > 1) ? (" [x" + string(_fp.unit_count) + "]") : ((_disp_u != _cur_u) ? (" [" + string_upper(_disp_u.callsign) + "]") : ""));
                    _hdr_str = string_upper(_disp_w.short_name) + _salvo_str + " | " + string(_fc_h.hit_pct) + "% | " + string(_salvo_dmg) + " DMG" + _kill_str + _ctr_str;
                    _col_hdr = (_kill_str != "") ? make_color_rgb(255, 225, 65) : (_has_ctr ? make_color_rgb(255, 165, 80) : make_color_rgb(110, 235, 255));
                }
                var _tw = max(136.0, string_width(_hdr_str) * 0.56 + 16.0) * zoom;
                var _th = 16.0 * zoom;
                var _tb_y = _top - 19 * zoom;

                draw_set_color(make_color_rgb(14, 19, 28));
                draw_rectangle(_tx - _tw * 0.5, _tb_y, _tx + _tw * 0.5, _tb_y + _th, false);
                draw_set_color(_col_hdr);
                draw_rectangle(_tx - _tw * 0.5, _tb_y, _tx + _tw * 0.5, _tb_y + _th, true);
                draw_set_halign(fa_center);
                draw_text_transformed(_tx, _tb_y + 3 * zoom, _hdr_str, 0.54 * zoom, 0.54 * zoom, 0);
                draw_set_halign(fa_left);
            }
        }
    }
}

// 8. PROCEDURAL NEMESIS DROP-POD AMBUSH WORLD RENDERING (Document 19)
// =========================================================================
if (state == COMBAT_STATE.NEMESIS_INCURSION || incursion_data.impact_fx_played) {
    var _tc = incursion_data.target_c;
    var _tr = incursion_data.target_r;
    var _te = grid_elev[_tc][_tr];
    var _tx = iso_to_screen_x(_tc, _tr, _te, cam_x + _sx, cam_y + _sy, zoom);
    var _ty = iso_to_screen_y(_tc, _tr, _te, cam_x + _sx, cam_y + _sy, zoom);

    // 1. Landing Target Reticle & Blast Ring
    if (state == COMBAT_STATE.NEMESIS_INCURSION && incursion_data.pod_altitude > 0) {
        var _pulse = 0.5 + 0.5 * sin(current_time * 0.015);
        draw_set_color(make_color_rgb(255, 60, 40));
        draw_set_alpha(0.7 * _pulse);
        draw_ellipse(_tx - 32 * zoom, _ty - 16 * zoom, _tx + 32 * zoom, _ty + 16 * zoom, true);
        draw_ellipse(_tx - 16 * zoom, _ty - 8 * zoom, _tx + 16 * zoom, _ty + 8 * zoom, true);
        draw_line(_tx - 40 * zoom, _ty, _tx + 40 * zoom, _ty);
        draw_line(_tx, _ty - 20 * zoom, _tx, _ty + 20 * zoom);
        draw_set_alpha(1.0);

        // 2. Descending Atmospheric Drop-Pod Capsule & Plasma Streak
        var _pod_y = _ty - incursion_data.pod_altitude * zoom;

        // Plasma trail / fire streak extending upward
        draw_set_color(make_color_rgb(255, 120, 30));
        draw_line_width(_tx, _pod_y, _tx - 4 * zoom, _pod_y - 120 * zoom, 4.0 * zoom);
        draw_set_color(make_color_rgb(255, 230, 100));
        draw_line_width(_tx, _pod_y, _tx - 2 * zoom, _pod_y - 80 * zoom, 2.0 * zoom);

        // Armored Drop-Pod Cone (Titanium Capsule with Ablative Heat Shield)
        draw_set_color(make_color_rgb(45, 50, 60)); // Dark hull
        draw_triangle(_tx - 14 * zoom, _pod_y - 28 * zoom, _tx + 14 * zoom, _pod_y - 28 * zoom, _tx, _pod_y, false);
        draw_set_color(make_color_rgb(255, 90, 40)); // Glowing ablative nose
        draw_triangle(_tx - 6 * zoom, _pod_y - 10 * zoom, _tx + 6 * zoom, _pod_y - 10 * zoom, _tx, _pod_y, false);
        draw_set_color(make_color_rgb(200, 210, 225));
        draw_triangle(_tx - 14 * zoom, _pod_y - 28 * zoom, _tx + 14 * zoom, _pod_y - 28 * zoom, _tx, _pod_y, true);
    }

    // 3. Persistent Ground Scorch & Detonation Crater
    if (incursion_data.impact_fx_played) {
        draw_set_color(make_color_rgb(25, 20, 20));
        draw_set_alpha(0.65);
        draw_ellipse(_tx - 28 * zoom, _ty - 14 * zoom, _tx + 28 * zoom, _ty + 14 * zoom, false);
        draw_set_color(make_color_rgb(180, 70, 30));
        draw_ellipse(_tx - 18 * zoom, _ty - 9 * zoom, _tx + 18 * zoom, _ty + 9 * zoom, true);
        draw_set_alpha(1.0);
    }
}

// 9. USN-X HEPHAESTUS 600MM MASS-DRIVER ORBITAL STRIKE BEAM & SHOCKWAVE VFX
// =========================================================================
if (variable_instance_exists(id, "orbital_fx") && orbital_fx.active) {
    var _oc = orbital_fx.c;
    var _or = orbital_fx.r;
    var _oe = grid_elev[_oc][_or];
    var _ox = iso_to_screen_x(_oc, _or, _oe, cam_x + _sx, cam_y + _sy, zoom);
    var _oy = iso_to_screen_y(_oc, _or, _oe, cam_x + _sx, cam_y + _sy, zoom);
    var _prog = 1.0 - (orbital_fx.timer / max(1, orbital_fx.max_timer));
    var _beam_a = clamp(1.0 - _prog * 1.15, 0.0, 1.0);
    var _beam_w = (26.0 * (1.0 - _prog * 0.7)) * zoom;

    // Outer Cyan-Gold Orbital Column
    draw_set_alpha(_beam_a * 0.65);
    draw_set_color(make_color_rgb(80, 235, 255));
    draw_rectangle(_ox - _beam_w, _oy - 900, _ox + _beam_w, _oy, false);
    // White-Hot Core Lance
    draw_set_alpha(_beam_a);
    draw_set_color(c_white);
    draw_rectangle(_ox - _beam_w * 0.42, _oy - 900, _ox + _beam_w * 0.42, _oy, false);

    // Expanding Ground Shockwave Rings
    var _ring_r = (24 + _prog * 130) * zoom;
    draw_set_color(make_color_rgb(255, 220, 90));
    draw_set_alpha(clamp(1.0 - _prog, 0.0, 1.0));
    draw_ellipse(_ox - _ring_r, _oy - _ring_r * 0.5, _ox + _ring_r, _oy + _ring_r * 0.5, true);
    draw_set_color(make_color_rgb(90, 240, 255));
    draw_ellipse(_ox - _ring_r * 0.65, _oy - _ring_r * 0.32, _ox + _ring_r * 0.65, _oy + _ring_r * 0.32, true);
    draw_set_alpha(1.0);
}

// 10. WAVE 2 PASS K: CYAN WINGMAN SHIELD-ARC & CIWS FLAK TRACER VFX
// =========================================================================
if (variable_instance_exists(id, "support_guard_vfx") && support_guard_vfx.active) {
    var _sg_a = clamp(support_guard_vfx.timer / max(1, support_guard_vfx.max_timer), 0, 1);
    var _sg_gx = iso_to_screen_x(support_guard_vfx.gc, support_guard_vfx.gr, grid_elev[support_guard_vfx.gc][support_guard_vfx.gr], cam_x + _sx, cam_y + _sy, zoom);
    var _sg_gy = iso_to_screen_y(support_guard_vfx.gc, support_guard_vfx.gr, grid_elev[support_guard_vfx.gc][support_guard_vfx.gr], cam_x + _sx, cam_y + _sy, zoom);
    var _sg_tx = iso_to_screen_x(support_guard_vfx.tc, support_guard_vfx.tr, grid_elev[support_guard_vfx.tc][support_guard_vfx.tr], cam_x + _sx, cam_y + _sy, zoom);
    var _sg_ty = iso_to_screen_y(support_guard_vfx.tc, support_guard_vfx.tr, grid_elev[support_guard_vfx.tc][support_guard_vfx.tr], cam_x + _sx, cam_y + _sy, zoom);
    var _sg_mx = (_sg_gx + _sg_tx) * 0.5;
    var _sg_my = (_sg_gy + _sg_ty) * 0.5;
    gpu_set_blendmode(bm_add);
    draw_set_alpha(_sg_a * 0.85);
    draw_set_color(make_color_rgb(80, 240, 255));
    draw_line_width(_sg_gx, _sg_gy, _sg_tx, _sg_ty, 4.0 * zoom);
    draw_circle(_sg_tx, _sg_ty, (26 + (1.0 - _sg_a) * 18) * zoom, true);
    draw_circle(_sg_mx, _sg_my, 20 * zoom, true);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1.0);
}

if (variable_instance_exists(id, "ciws_flak_fx") && is_array(ciws_flak_fx)) {
    for (var _ci_k = 0; _ci_k < array_length(ciws_flak_fx); _ci_k++) {
        var _cf_item = ciws_flak_fx[_ci_k];
        var _cf_a = clamp(_cf_item.timer / max(1, _cf_item.max_timer), 0, 1);
        draw_set_alpha(_cf_a);
        for (var _ti_f = 0; _ti_f < 6; _ti_f++) {
            var _fx_o = _cf_item.tx + ((_ti_f - 2.5) * 18) * zoom;
            var _fy_o = _cf_item.ty - (240 + _ti_f * 25) * zoom;
            draw_set_color(c_white);
            draw_line_width(_fx_o, _fy_o, _cf_item.tx + ((_ti_f - 2.5) * 5) * zoom, _cf_item.ty - 10 * zoom, 2.0 * zoom);
            draw_set_color(make_color_rgb(255, 220, 120));
            draw_circle(_cf_item.tx + ((_ti_f - 2.5) * 8) * zoom, _cf_item.ty - 12 * zoom, 4.5 * zoom, true);
        }
        draw_set_alpha(1.0);
    }
}
