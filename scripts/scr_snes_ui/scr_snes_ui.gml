/// @description 16-Bit Super Nintendo UI Rendering Engine (Front Mission SNES & Gihren's Greed)
/// Provides authentic 16-bit militaristic beveled panels, tactile mechanical push-buttons,
/// discrete segmented LED tick gauges, stamped folder tabs, hazard warning trims, and CRT scanlines.

/// @function scr_draw_snes_panel(_x, _y, _w, _h, _title, _accent_col, _has_rivets, _scanline_alpha)
/// @description Draws a heavy 16-bit industrial metal console panel with 3D bevels, rivets, and CRT scanlines.
function scr_draw_snes_panel(_x, _y, _w, _h, _title = "", _accent_col = -1, _has_rivets = true, _scanline_alpha = 0.05) {
    // 1. Outer deep drop-border
    draw_set_color(make_color_rgb(8, 11, 16));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);

    // 2. Specular Top & Left 3D Bevel Ridge (16-bit metallic rim)
    draw_set_color(make_color_rgb(122, 144, 168));
    draw_line(_x + 1, _y + 1, _x + _w - 1, _y + 1);
    draw_line(_x + 1, _y + 1, _x + 1, _y + _h - 1);
    draw_set_color(make_color_rgb(160, 185, 210));
    draw_point(_x + 2, _y + 2); // Specular glint

    // 3. Recessed Bottom & Right 3D Shadow
    draw_set_color(make_color_rgb(14, 20, 28));
    draw_line(_x + 1, _y + _h - 1, _x + _w - 1, _y + _h - 1);
    draw_line(_x + _w - 1, _y + 1, _x + _w - 1, _y + _h - 1);

    // 4. Panel Console Surface (Deep Front Mission slate)
    draw_set_color(make_color_rgb(20, 27, 36));
    draw_rectangle(_x + 2, _y + 2, _x + _w - 2, _y + _h - 2, false);

    // 5. Inner Secondary Bezel
    draw_set_color(make_color_rgb(32, 44, 58));
    draw_rectangle(_x + 4, _y + 4, _x + _w - 4, _y + _h - 4, true);

    // 6. CRT Phosphor Horizontal Scanlines (Batched into 1 single GPU pr_linelist call!)
    if (_scanline_alpha > 0) {
        var _sl_col = make_color_rgb(4, 8, 12);
        var _sl_x1 = _x + 4;
        var _sl_x2 = _x + _w - 4;
        draw_primitive_begin(pr_linelist);
        for (var sl = _y + 4; sl < _y + _h - 4; sl += 3) {
            draw_vertex_color(_sl_x1, sl, _sl_col, _scanline_alpha);
            draw_vertex_color(_sl_x2, sl, _sl_col, _scanline_alpha);
        }
        draw_primitive_end();
    }

    // 7. Corner Brackets & Hex Rivets
    if (_has_rivets) {
        if (sprite_exists(spr_snes_panel_corner)) {
            draw_sprite(spr_snes_panel_corner, 0, _x, _y);
            draw_sprite(spr_snes_panel_corner, 1, _x + _w - 32, _y);
            draw_sprite(spr_snes_panel_corner, 2, _x, _y + _h - 32);
            draw_sprite(spr_snes_panel_corner, 3, _x + _w - 32, _y + _h - 32);
        } else {
            // Procedural 16-bit hex rivets
            var _rx = [_x + 7, _x + _w - 8, _x + 7, _x + _w - 8];
            var _ry = [_y + 7, _y + 7, _y + _h - 8, _y + _h - 8];
            for (var r = 0; r < 4; r++) {
                draw_set_color(make_color_rgb(10, 14, 20));
                draw_rectangle(_rx[r] - 2, _ry[r] - 2, _rx[r] + 2, _ry[r] + 2, false);
                draw_set_color(make_color_rgb(130, 150, 175));
                draw_rectangle(_rx[r] - 1, _ry[r] - 1, _rx[r] + 1, _ry[r] + 1, false);
                draw_set_color(make_color_rgb(220, 240, 255));
                draw_point(_rx[r] - 1, _ry[r] - 1);
            }
        }
    }

    // 8. Stamped Military Title Header Bar
    if (_title != "") {
        var _th_x = _x + 10;
        var _th_y = _y + 8;
        var _th_w = _w - 20;
        var _th_h = 24;

        // Recessed header plate
        draw_set_color(make_color_rgb(12, 17, 24));
        draw_rectangle(_th_x, _th_y, _th_x + _th_w, _th_y + _th_h, false);
        draw_set_color(make_color_rgb(45, 62, 82));
        draw_rectangle(_th_x, _th_y, _th_x + _th_w, _th_y + _th_h, true);

        // Accent indicator notch
        var _acc = (_accent_col != -1) ? _accent_col : make_color_rgb(80, 190, 255);
        draw_set_color(_acc);
        draw_rectangle(_th_x + 2, _th_y + 2, _th_x + 6, _th_y + _th_h - 2, false);

        // Glowing LED Beacon
        draw_set_color(_acc);
        draw_circle(_th_x + 16, _th_y + 12, 3, false);
        draw_set_color(c_white);
        draw_circle(_th_x + 16, _th_y + 12, 1, false);

        // Crisp Title
        draw_set_color(c_white);
        draw_text(_th_x + 26, _th_y + 4, string_upper(_title));

        // Subtle Right-Side Telemetry only if width allows and no collision with title
        var _t_len = string_width(string_upper(_title));
        if (_th_w > 550 && (_th_x + 30 + _t_len + 140 < _th_x + _th_w)) {
            draw_set_color(make_color_rgb(85, 120, 155));
            draw_text(_th_x + _th_w - 120, _th_y + 4, "TAC-COM // OK");
        }
    }
}

/// @function scr_draw_snes_button(_x, _y, _w, _h, _text, _hovered, _active, _accent_col, _subtext)
/// @description Draws a physical 16-bit push button with tactile raised/depressed bevels and phosphor hover glow.
function scr_draw_snes_button(_x, _y, _w, _h, _text, _hovered, _active, _accent_col = -1, _subtext = "") {
    var _offset = _active ? 1 : 0;
    var _acc = (_accent_col != -1) ? _accent_col : make_color_rgb(255, 180, 50);

    // Outer dark housing
    draw_set_color(make_color_rgb(8, 12, 16));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);

    if (_active) {
        // Inverted depressed bevel (button physically sunk into console)
        draw_set_color(make_color_rgb(10, 14, 18));
        draw_line(_x + 1, _y + 1, _x + _w - 1, _y + 1);
        draw_line(_x + 1, _y + 1, _x + 1, _y + _h - 1);
        draw_set_color(make_color_rgb(60, 78, 98));
        draw_line(_x + 1, _y + _h - 1, _x + _w - 1, _y + _h - 1);
        draw_line(_x + _w - 1, _y + 1, _x + _w - 1, _y + _h - 1);
        // Sunken button face
        draw_set_color(make_color_rgb(20, 28, 38));
        draw_rectangle(_x + 2, _y + 2, _x + _w - 2, _y + _h - 2, false);
    } else if (_hovered) {
        // Raised 3D button with phosphor glow
        draw_set_color(_acc);
        draw_rectangle(_x + 1, _y + 1, _x + _w - 1, _y + _h - 1, true);
        // Specular highlight
        draw_set_color(make_color_rgb(190, 220, 250));
        draw_line(_x + 2, _y + 2, _x + _w - 2, _y + 2);
        draw_line(_x + 2, _y + 2, _x + 2, _y + _h - 2);
        // Drop shadow
        draw_set_color(make_color_rgb(12, 16, 22));
        draw_line(_x + 2, _y + _h - 2, _x + _w - 2, _y + _h - 2);
        draw_line(_x + _w - 2, _y + 2, _x + _w - 2, _y + _h - 2);
        // Brightened face
        draw_set_color(make_color_rgb(38, 52, 70));
        draw_rectangle(_x + 3, _y + 3, _x + _w - 3, _y + _h - 3, false);
    } else {
        // Standard raised 16-bit push button
        draw_set_color(make_color_rgb(115, 138, 162));
        draw_line(_x + 1, _y + 1, _x + _w - 1, _y + 1);
        draw_line(_x + 1, _y + 1, _x + 1, _y + _h - 1);
        draw_set_color(make_color_rgb(12, 16, 22));
        draw_line(_x + 1, _y + _h - 1, _x + _w - 1, _y + _h - 1);
        draw_line(_x + _w - 1, _y + 1, _x + _w - 1, _y + _h - 1);
        // Gunmetal face
        draw_set_color(make_color_rgb(28, 38, 50));
        draw_rectangle(_x + 2, _y + 2, _x + _w - 2, _y + _h - 2, false);
        draw_set_color(make_color_rgb(44, 60, 80));
        draw_rectangle(_x + 2, _y + 2, _x + _w - 2, _y + _h - 2, true);
    }

    // Left Cursor Arrow & Edge-Triggered Console Relay Hover Tick (zero spam!)
    if (_hovered) {
        static _last_hov_key = "";
        static _last_hov_frame = -1;
        var _hkey = string(floor(_x)) + "_" + string(floor(_y)) + "_" + string(_text);
        if (_hkey != _last_hov_key && current_time - _last_hov_frame > 45) {
            _last_hov_key = _hkey;
            _last_hov_frame = current_time;
            scr_audio_play_ui("hover");
        }
        draw_set_color(_acc);
        draw_text(_x + 6 + _offset, _y + floor((_h - 16) / 2) + _offset, ">");
        // Corner LED flare on hovered console button
        draw_rectangle(_x + _w - 6, _y + 4, _x + _w - 3, _y + 7, false);
    }

    // Text label (shifted +1px when active, auto-scaled so labels never overflow button borders)
    var _tx = _hovered ? (_x + 18 + _offset) : (_x + 12 + _offset);
    var _ty = _y + floor((_h - 16) / 2) + _offset;
    var _max_tw = max(24, _w - (_hovered ? 24 : 18));
    var _tsc = min(1.0, _max_tw / max(1, string_width(_text)));

    draw_set_color(_hovered ? c_white : (_active ? make_color_rgb(220, 240, 255) : make_color_rgb(190, 215, 235)));
    draw_text_transformed(_tx, _ty + floor((1.0 - _tsc) * 7), _text, _tsc, _tsc, 0);

    if (_subtext != "") {
        var _ssc = min(1.0, _max_tw / max(1, string_width(_subtext)));
        draw_set_color(make_color_rgb(130, 160, 185));
        draw_text_transformed(_tx, _ty + 14, _subtext, _ssc, _ssc, 0);
    }
}

/// @function scr_draw_snes_gauge(_x, _y, _w, _h, _val, _max, _fill_col, _empty_col, _segment_w)
/// @description Draws a Front Mission 16-bit discrete segmented LED tick gauge.
function scr_draw_snes_gauge(_x, _y, _w, _h, _val, _max, _fill_col = c_lime, _empty_col = -1, _segment_w = 6) {
    // 1. Recessed dark housing
    draw_set_color(make_color_rgb(8, 12, 16));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    draw_set_color(make_color_rgb(36, 48, 64));
    draw_rectangle(_x, _y, _x + _w, _y + _h, true);

    // Inner shadow bevel
    draw_set_color(make_color_rgb(5, 7, 10));
    draw_line(_x + 1, _y + 1, _x + _w - 1, _y + 1);
    draw_line(_x + 1, _y + 1, _x + 1, _y + _h - 1);

    // 2. Calculate Discrete LED Segments
    var _gap = 2;
    var _step = _segment_w + _gap;
    var _inner_w = _w - 4;
    var _inner_h = _h - 4;
    var _total_segs = max(1, floor(_inner_w / _step));
    var _norm = clamp(_val / max(_max, 0.001), 0, 1);
    var _lit_segs = round(_norm * _total_segs);

    var _e_col = (_empty_col != -1) ? _empty_col : make_color_rgb(20, 28, 38);

    // 3. Render Segments
    for (var s = 0; s < _total_segs; s++) {
        var _sx = _x + 2 + s * _step;
        var _sy = _y + 2;
        var _is_lit = (s < _lit_segs);

        if (_is_lit) {
            // Main illuminated LED block
            draw_set_color(_fill_col);
            draw_rectangle(_sx, _sy, _sx + _segment_w - 1, _sy + _inner_h - 1, false);

            // Specular top highlight (brightened LED rim)
            draw_set_color(c_white);
            draw_set_alpha(0.5);
            draw_line(_sx, _sy, _sx + _segment_w - 1, _sy);
            draw_set_alpha(1.0);

            // Bottom shadow line
            draw_set_color(make_color_rgb(0, 0, 0));
            draw_set_alpha(0.4);
            draw_line(_sx, _sy + _inner_h - 1, _sx + _segment_w - 1, _sy + _inner_h - 1);
            draw_set_alpha(1.0);
        } else {
            // Inactive unlit LED slot
            draw_set_color(_e_col);
            draw_rectangle(_sx, _sy, _sx + _segment_w - 1, _sy + _inner_h - 1, false);
            draw_set_color(make_color_rgb(10, 14, 20));
            draw_rectangle(_sx, _sy, _sx + _segment_w - 1, _sy + _inner_h - 1, true);
        }

        // Tick scale every 5th segment
        if (s % 5 == 0 && s > 0) {
            draw_set_color(make_color_rgb(60, 80, 105));
            draw_point(_sx - 1, _y - 1);
            draw_point(_sx - 1, _y + _h + 1);
        }
    }
}

/// @function scr_draw_snes_header_tab(_x, _y, _w, _h, _text, _is_active, _is_hovered, _badge_text)
/// @description Draws a stamped 16-bit tactical military index tab.
function scr_draw_snes_header_tab(_x, _y, _w, _h, _text, _is_active, _is_hovered, _badge_text = "") {
    // Outer shadow
    draw_set_color(make_color_rgb(8, 12, 16));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);

    if (_is_active) {
        // Raised Active Tab
        draw_set_color(make_color_rgb(32, 54, 80));
        draw_rectangle(_x + 1, _y + 1, _x + _w - 1, _y + _h, false);

        // Bright top highlight
        draw_set_color(make_color_rgb(120, 190, 255));
        draw_line(_x + 2, _y + 1, _x + _w - 2, _y + 1);
        draw_line(_x + 1, _y + 2, _x + 1, _y + _h);
        draw_line(_x + _w - 1, _y + 2, _x + _w - 1, _y + _h);

        // Tactical amber indicator bar across the bottom
        draw_set_color(make_color_rgb(255, 185, 50));
        draw_rectangle(_x + 2, _y + _h - 3, _x + _w - 2, _y + _h, false);

        // LED indicator pip
        if (sprite_exists(spr_snes_led_indicators)) {
            draw_sprite(spr_snes_led_indicators, 0, _x + 8, _y + floor((_h - 16) / 2));
        }

        // Active crisp white text
        draw_set_color(c_white);
        draw_text(_x + 28, _y + floor((_h - 16) / 2), _text);
    } else if (_is_hovered) {
        // Hovered Tab
        draw_set_color(make_color_rgb(24, 38, 54));
        draw_rectangle(_x + 1, _y + 1, _x + _w - 1, _y + _h, false);

        // Tactical amber rim
        draw_set_color(make_color_rgb(240, 180, 60));
        draw_rectangle(_x + 1, _y + 1, _x + _w - 1, _y + _h, true);

        // Hover text
        draw_set_color(make_color_rgb(230, 240, 255));
        draw_text(_x + 16, _y + floor((_h - 16) / 2), _text);
    } else {
        // Inactive Tab
        draw_set_color(make_color_rgb(16, 22, 30));
        draw_rectangle(_x + 1, _y + 1, _x + _w - 1, _y + _h, false);
        draw_set_color(make_color_rgb(36, 48, 64));
        draw_rectangle(_x + 1, _y + 1, _x + _w - 1, _y + _h, true);

        // Inactive text
        draw_set_color(make_color_rgb(130, 155, 180));
        draw_text(_x + 16, _y + floor((_h - 16) / 2), _text);
    }

    // Optional Badge Count (e.g. "[3]")
    if (_badge_text != "") {
        draw_set_color(make_color_rgb(255, 210, 60));
        draw_text(_x + _w - 40, _y + floor((_h - 16) / 2), _badge_text);
    }
}

/// @function scr_draw_snes_hazard_bar(_x, _y, _w, _h, _is_warning)
/// @description Draws a repeating 16-bit diagonal caution/warning hazard strip.
function scr_draw_snes_hazard_bar(_x, _y, _w, _h, _is_warning = false) {
    var _fr = _is_warning ? 1 : 0;
    if (sprite_exists(spr_snes_hazard_stripe)) {
        var _sw = 64;
        var _steps = ceil(_w / _sw);
        for (var i = 0; i < _steps; i++) {
            var _draw_w = min(_sw, _w - (i * _sw));
            draw_sprite_part(spr_snes_hazard_stripe, _fr, 0, 0, _draw_w, min(16, _h), _x + (i * _sw), _y);
        }
    } else {
        draw_set_color(_is_warning ? c_orange : c_yellow);
        draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    }
}

/// @function scr_draw_snes_faction_crest(_x, _y, _size, _faction_id)
/// @description Draws the 16-bit military crest for the respective faction with beveled badge backer.
function scr_draw_snes_faction_crest(_x, _y, _size, _faction_id) {
    var _frame = 0;
    if (_faction_id == "faction_terran" || _faction_id == "terran") _frame = 0;
    else if (_faction_id == "faction_colony" || _faction_id == "colony") _frame = 1;
    else if (_faction_id == "faction_syndicate" || _faction_id == "syndicate") _frame = 2;
    else if (_faction_id == "faction_zaibatsu" || _faction_id == "zaibatsu") _frame = 3;

    if (sprite_exists(spr_snes_faction_crests)) {
        var _spr_w = sprite_get_width(spr_snes_faction_crests);
        var _scale = _size / _spr_w;
        draw_sprite_ext(spr_snes_faction_crests, _frame, _x, _y, _scale, _scale, 0, c_white, 1.0);
    }
}

/// @function scr_draw_snes_crt_overlay(_x, _y, _w, _h, _alpha)
/// @description Draws an authentic CRT monitor scanline raster overlay (GPU-batched pr_linelist).
function scr_draw_snes_crt_overlay(_x, _y, _w, _h, _alpha = 0.06) {
    if (_alpha <= 0) return;
    var _sl_col = make_color_rgb(0, 4, 8);
    var _x2 = _x + _w;
    draw_primitive_begin(pr_linelist);
    for (var sl = _y; sl < _y + _h; sl += 3) {
        draw_vertex_color(_x, sl, _sl_col, _alpha);
        draw_vertex_color(_x2, sl, _sl_col, _alpha);
    }
    draw_primitive_end();
}

/// @function scr_draw_snes_window_modal(_x, _y, _w, _h, _title, _subtitle)
/// @description Draws a heavy 16-bit modal briefing dialog window.
function scr_draw_snes_window_modal(_x, _y, _w, _h, _title, _subtitle = "") {
    // Backdrop shadow / dimming
    draw_set_color(c_black);
    draw_set_alpha(0.65);
    draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
    draw_set_alpha(1.0);

    // Main beveled chassis
    scr_draw_snes_panel(_x, _y, _w, _h, _title, make_color_rgb(255, 190, 50), true, 0.08);

    // Hazard warning strip below title
    scr_draw_snes_hazard_bar(_x + 10, _y + 34, _w - 20, 6, false);

    if (_subtitle != "") {
        draw_set_color(make_color_rgb(160, 195, 225));
        draw_text(_x + 16, _y + 44, _subtitle);
    }
}

/// @function scr_draw_snes_trial_stamp(_x, _y, _stamp_idx)
/// @description Draws a stamped 16-bit evaluation badge (Grade S, A, Conditional, Rejected, Modernized, Tooling).
function scr_draw_snes_trial_stamp(_x, _y, _stamp_idx) {
    if (sprite_exists(spr_snes_trial_stamps)) {
        draw_sprite(spr_snes_trial_stamps, clamp(_stamp_idx, 0, 5), _x, _y);
    } else {
        draw_set_color(make_color_rgb(14, 24, 36));
        draw_rectangle(_x, _y, _x + 84, _y + 26, false);
        draw_set_color(make_color_rgb(100, 220, 255));
        draw_rectangle(_x, _y, _x + 84, _y + 26, true);
        draw_text(_x + 6, _y + 6, "STAMP #" + string(_stamp_idx));
    }
}

/// @function scr_faction_get_livery_color(_faction_id)
/// @description Returns the signature military paint tint for adopted/faction mobile suits.
function scr_faction_get_livery_color(_faction_id) {
    var _fk = string_lower(string(_faction_id));
    if (_fk == "faction_a" || string_pos("terran", _fk) > 0) return make_color_rgb(105, 170, 240);
    if (_fk == "faction_b" || string_pos("colony", _fk) > 0) return make_color_rgb(105, 230, 185);
    if (_fk == "faction_c" || string_pos("syndicate", _fk) > 0) return make_color_rgb(235, 165, 70);
    if (_fk == "faction_d" || string_pos("zaibatsu", _fk) > 0) return make_color_rgb(195, 140, 255);
    if (_fk == "faction_e" || string_pos("astran", _fk) > 0 || string_pos("sidereal", _fk) > 0) return make_color_rgb(235, 205, 100);
    if (_fk == "faction_f" || string_pos("martian", _fk) > 0 || string_pos("tharsis", _fk) > 0) return make_color_rgb(220, 105, 80);
    return c_white;
}

/// @function scr_faction_generate_adopted_designation(_faction_id, _base_name, _block_level)
/// @description Generates a faction-themed military designation for an adopted player mobile suit.
function scr_faction_generate_adopted_designation(_faction_id, _base_name, _block_level = 1) {
    var _fk = string_lower(string(_faction_id));
    var _raw = string_trim(string(_base_name));
    if (_raw == "") _raw = "Prototype";
    var _h = 0;
    var _len = string_length(_raw);
    for (var _i = 1; _i <= _len; _i++) {
        _h = (_h * 31 + ord(string_char_at(_raw, _i))) mod 10000;
    }
    var _num = 10 + (_h mod 89);
    var _pref = "TH";
    var _pool = ["Bastion", "Legion", "Bulwark", "Paladin", "Phalanx"];
    if (_fk == "faction_b" || string_pos("colony", _fk) > 0) {
        _pref = "OCL";
        _pool = ["Astral", "Zephyr", "Valkyrie", "Nebula", "Sylph"];
    } else if (_fk == "faction_c" || string_pos("syndicate", _fk) > 0) {
        _pref = "RS";
        _pool = ["Marauder", "Fang", "Reaver", "Viper", "Jackal"];
    } else if (_fk == "faction_d" || string_pos("zaibatsu", _fk) > 0) {
        _pref = "ZAI";
        _pool = ["Kensei", "Kurogane", "Raijin", "Shinobi", "Hayabusa"];
    } else if (_fk == "faction_e" || string_pos("astran", _fk) > 0 || string_pos("sidereal", _fk) > 0) {
        _pref = "AST";
        _pool = ["Sovereign", "Seraph", "Archon", "Solstice"];
    } else if (_fk == "faction_f" || string_pos("martian", _fk) > 0 || string_pos("tharsis", _fk) > 0) {
        _pref = "MAR";
        _pool = ["Phobos", "Deimos", "Basalt", "Obsidian"];
    }
    var _codename = _pool[_h mod array_length(_pool)];
    var _blk_suf = (_block_level >= 3) ? " Mk-III" : ((_block_level == 2) ? " Mk-II" : "");
    return _pref + "-" + string(_num) + " " + _codename + _blk_suf;
}

/// @function scr_draw_pmc_emblem(_x, _y, _size, _col, _callsign, _emblem_id)
/// @description Draws the Player PMC geometric crest badge (6 selectable shapes) with dynamic 2-letter callsign initials.
function scr_draw_pmc_emblem(_x, _y, _size, _col, _callsign = "IRON RIDGE", _emblem_id = "") {
    var _s = max(14, _size);
    var _cx = _x + _s * 0.5;
    var _cy = _y + _s * 0.5;
    var _bot_y = _y + _s;
    var _dark = make_color_rgb(12, 18, 28);
    var _trim = merge_color(_col, c_white, 0.45);
    var _eid = string_upper(string(_emblem_id ?? ""));
    if (_eid == "") {
        if (instance_exists(obj_GameManager) && is_struct(obj_GameManager.pmc_profile) && variable_struct_exists(obj_GameManager.pmc_profile, "emblem_id")) {
            _eid = string_upper(string(obj_GameManager.pmc_profile.emblem_id));
        }
        if (_eid == "") _eid = "SHIELD";
    }

    draw_set_alpha(1.0);
    var _p = max(2, floor(_s * 0.12));
    var _lw = max(1, floor(_s * 0.08));

    if (_eid == "WING") {
        // Swept Valkyrie Wing Emblem
        draw_set_color(_dark);
        draw_triangle(_x, _y + floor(_s * 0.18), _x + _s, _y + floor(_s * 0.18), _cx, _bot_y, false);
        draw_triangle(_x, _y + floor(_s * 0.05), _cx, _y + floor(_s * 0.36), _x + floor(_s * 0.32), _y + floor(_s * 0.62), false);
        draw_triangle(_x + _s, _y + floor(_s * 0.05), _cx, _y + floor(_s * 0.36), _x + floor(_s * 0.68), _y + floor(_s * 0.62), false);
        draw_set_color(_col);
        draw_triangle(_x + _p, _y + floor(_s * 0.22), _x + _s - _p, _y + floor(_s * 0.22), _cx, _bot_y - _p, false);
        draw_set_color(_trim);
        draw_line_width(_x + 1, _y + floor(_s * 0.14), _cx, _y + floor(_s * 0.48), _lw);
        draw_line_width(_x + _s - 1, _y + floor(_s * 0.14), _cx, _y + floor(_s * 0.48), _lw);
        draw_set_color(c_white);
        draw_line(_x, _y + floor(_s * 0.14), _cx, _y + floor(_s * 0.28));
        draw_line(_x + _s, _y + floor(_s * 0.14), _cx, _y + floor(_s * 0.28));
        draw_line(_x, _y + floor(_s * 0.14), _cx, _bot_y);
        draw_line(_x + _s, _y + floor(_s * 0.14), _cx, _bot_y);
    } else if (_eid == "GEAR") {
        // Forge Cogwheel Emblem
        var _r_out = _s * 0.46;
        var _r_in = _s * 0.34;
        draw_set_color(_dark);
        draw_circle(_cx, _cy, _r_out, false);
        for (var _ti = 0; _ti < 6; _ti++) {
            var _ang = _ti * 60;
            var _tx = _cx + lengthdir_x(_r_out, _ang);
            var _ty = _cy + lengthdir_y(_r_out, _ang);
            draw_rectangle(_tx - _p, _ty - _p, _tx + _p, _ty + _p, false);
        }
        draw_set_color(_col);
        draw_circle(_cx, _cy, _r_in, false);
        draw_set_color(_trim);
        draw_circle(_cx, _cy, max(2, _r_in * 0.72), true);
        draw_set_color(c_white);
        draw_circle(_cx, _cy, _r_out, true);
    } else if (_eid == "CROSSHAIR") {
        // Target Reticle Diamond Emblem
        var _r_ret = _s * 0.44;
        draw_set_color(_dark);
        draw_circle(_cx, _cy, _r_ret, false);
        draw_set_color(_col);
        draw_circle(_cx, _cy, _r_ret - _p, false);
        draw_set_color(_trim);
        draw_line_width(_x, _cy, _x + _p + 2, _cy, _lw);
        draw_line_width(_x + _s - _p - 2, _cy, _x + _s, _cy, _lw);
        draw_line_width(_cx, _y, _cx, _y + _p + 2, _lw);
        draw_line_width(_cx, _bot_y - _p - 2, _cx, _bot_y, _lw);
        draw_set_color(c_white);
        draw_circle(_cx, _cy, _r_ret, true);
    } else if (_eid == "BLADE") {
        // Lance Blade / Spearhead Emblem
        var _mid_y = _y + floor(_s * 0.42);
        draw_set_color(_dark);
        draw_triangle(_cx, _y, _x + _s, _mid_y, _x, _mid_y, false);
        draw_triangle(_x, _mid_y, _x + _s, _mid_y, _cx, _bot_y, false);
        draw_set_color(_col);
        draw_triangle(_cx, _y + _p, _x + _s - _p, _mid_y, _x + _p, _mid_y, false);
        draw_triangle(_x + _p, _mid_y, _x + _s - _p, _mid_y, _cx, _bot_y - _p, false);
        draw_set_color(_trim);
        draw_line_width(_cx, _y + _p, _cx, _bot_y - _p, _lw);
        draw_set_color(c_white);
        draw_line(_cx, _y, _x + _s, _mid_y);
        draw_line(_x + _s, _mid_y, _cx, _bot_y);
        draw_line(_cx, _bot_y, _x, _mid_y);
        draw_line(_x, _mid_y, _cx, _y);
    } else if (_eid == "PHOENIX") {
        // Solar Phoenix Crest Emblem
        var _top_p = _y + floor(_s * 0.34);
        draw_set_color(_dark);
        draw_triangle(_x, _y + 1, _cx, _top_p, _x + floor(_s * 0.34), _bot_y - _p, false);
        draw_triangle(_x + _s, _y + 1, _cx, _top_p, _x + floor(_s * 0.66), _bot_y - _p, false);
        draw_triangle(_cx, _y, _x + _p, _y + floor(_s * 0.56), _x + _s - _p, _y + floor(_s * 0.56), false);
        draw_triangle(_x + _p, _y + floor(_s * 0.56), _x + _s - _p, _y + floor(_s * 0.56), _cx, _bot_y, false);
        draw_set_color(_col);
        draw_triangle(_x + _p, _y + floor(_s * 0.14), _x + _s - _p, _y + floor(_s * 0.14), _cx, _bot_y - _p, false);
        draw_set_color(_trim);
        draw_line_width(_x + 1, _y + 2, _cx, _y + floor(_s * 0.48), _lw);
        draw_line_width(_x + _s - 1, _y + 2, _cx, _y + floor(_s * 0.48), _lw);
        draw_set_color(c_white);
        draw_line(_cx, _y, _x + _s, _y + floor(_s * 0.20));
        draw_line(_x + _s, _y + floor(_s * 0.20), _cx, _bot_y);
        draw_line(_cx, _bot_y, _x, _y + floor(_s * 0.20));
        draw_line(_x, _y + floor(_s * 0.20), _cx, _y);
    } else {
        // Default: Aegis Shield Crest
        var _top_h = floor(_s * 0.62);
        draw_set_color(_dark);
        draw_rectangle(_x, _y, _x + _s, _y + _top_h, false);
        draw_triangle(_x, _y + _top_h, _x + _s, _y + _top_h, _cx, _bot_y, false);
        draw_set_color(_col);
        draw_rectangle(_x + _p, _y + _p, _x + _s - _p, _y + _top_h, false);
        draw_triangle(_x + _p, _y + _top_h, _x + _s - _p, _y + _top_h, _cx, _bot_y - _p, false);
        draw_set_color(_trim);
        draw_line_width(_x + _p, _y + _p + 2, _cx, _y + _top_h - 1, _lw);
        draw_line_width(_cx, _y + _top_h - 1, _x + _s - _p, _y + _p + 2, _lw);
        draw_set_color(c_white);
        draw_line(_x, _y, _x + _s, _y);
        draw_line(_x, _y, _x, _y + _top_h);
        draw_line(_x + _s, _y, _x + _s, _y + _top_h);
        draw_line(_x, _y + _top_h, _cx, _bot_y);
        draw_line(_x + _s, _y + _top_h, _cx, _bot_y);
    }

    // Dynamic 2-letter PMC monogram extracted from callsign
    var _cs = string_replace_all(string_replace_all(string_upper(string_trim(string(_callsign))), "_", " "), "-", " ");
    while (string_pos("  ", _cs) > 0) _cs = string_replace_all(_cs, "  ", " ");
    _cs = string_trim(_cs);
    var _mono = "IR";
    if (string_length(_cs) >= 1) {
        var _c1 = string_char_at(_cs, 1);
        var _sp_i = string_pos(" ", _cs);
        var _c2 = (_sp_i > 0 && _sp_i < string_length(_cs))
            ? string_char_at(_cs, _sp_i + 1)
            : ((string_length(_cs) >= 2) ? string_char_at(_cs, 2) : "");
        _mono = _c1 + _c2;
    }
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    var _ty_off = (_eid == "SHIELD") ? floor(_s * 0.44) : floor(_s * 0.50);
    var _tsc = clamp((_s - 4) / max(1, string_width(_mono)) * 0.72, 0.36, 0.85);
    draw_set_color(_dark);
    draw_text_transformed(_cx + 1, _y + _ty_off + 1, _mono, _tsc, _tsc, 0);
    draw_set_color(c_white);
    draw_text_transformed(_cx, _y + _ty_off, _mono, _tsc, _tsc, 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
