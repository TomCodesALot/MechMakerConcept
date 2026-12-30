/// @description Universal Mobile Suit Animator & Modular Custom Socket Renderer
// Renders 160x160 3/4 isometric combat mechs with multi-frame idle, thruster pulse, weapon recoil, and faction paletting across both FRONT and BACK perspectives.
// Fully implements docs/13_modular_parts_and_assembly_system.md, docs/29_expanded_mobile_suit_universe_mass_production_variance_and_animation.md,
// docs/48_combat_concept_mockups_and_visual_direction.md, and docs/49_modular_combat_clash_and_dynamic_mecha_animation_engine.md.

/// @function scr_get_chassis_sockets(_chassis_type)
/// @description Returns standardized 160x160 bone socket anchor coordinates for modular custom mechs.
function scr_get_chassis_sockets(_chassis_type) {
    static _socket_db = {
        biped: {
            front: {
                torso:    { x: 0,   y: -44, depth_layer: 5 },
                head:     { x: 2,   y: -78, depth_layer: 1 },
                l_arm:    { x: -24, y: -48, depth_layer: 15 }, // Background arm
                r_arm:    { x: 24,  y: -44, depth_layer: 0 },  // Foreground weapon arm
                backpack: { x: -12, y: -62, depth_layer: 12 }  // Thrusters
            },
            back: {
                torso:    { x: 0,   y: -44, depth_layer: 5 },
                head:     { x: 2,   y: -80, depth_layer: 8 },
                l_arm:    { x: 24,  y: -48, depth_layer: 15 },
                r_arm:    { x: -24, y: -44, depth_layer: 0 },
                backpack: { x: 0,   y: -60, depth_layer: 2 }   // Prominent twin verniers
            }
        },
        hover: {
            front: {
                torso:    { x: 2,   y: -42, depth_layer: 5 },
                head:     { x: 6,   y: -76, depth_layer: 1 },
                l_arm:    { x: -20, y: -44, depth_layer: 15 },
                r_arm:    { x: 28,  y: -40, depth_layer: 0 },
                backpack: { x: -16, y: -56, depth_layer: 12 }
            },
            back: {
                torso:    { x: 2,   y: -42, depth_layer: 5 },
                head:     { x: 6,   y: -78, depth_layer: 8 },
                l_arm:    { x: 20,  y: -44, depth_layer: 15 },
                r_arm:    { x: -28, y: -40, depth_layer: 0 },
                backpack: { x: -4,  y: -56, depth_layer: 2 }
            }
        },
        tread: {
            front: {
                torso:    { x: 0,   y: -38, depth_layer: 5 },
                head:     { x: 0,   y: -70, depth_layer: 1 },
                l_arm:    { x: -30, y: -42, depth_layer: 15 },
                r_arm:    { x: 30,  y: -42, depth_layer: 0 },
                backpack: { x: -18, y: -54, depth_layer: 12 }
            },
            back: {
                torso:    { x: 0,   y: -38, depth_layer: 5 },
                head:     { x: 0,   y: -72, depth_layer: 8 },
                l_arm:    { x: 30,  y: -42, depth_layer: 15 },
                r_arm:    { x: -30, y: -42, depth_layer: 0 },
                backpack: { x: -6,  y: -54, depth_layer: 2 }
            }
        },
        aero: {
            front: {
                torso:    { x: 4,   y: -44, depth_layer: 5 },
                head:     { x: 10,  y: -78, depth_layer: 1 },
                l_arm:    { x: -18, y: -46, depth_layer: 15 },
                r_arm:    { x: 26,  y: -42, depth_layer: 0 },
                backpack: { x: -14, y: -60, depth_layer: 12 }
            },
            back: {
                torso:    { x: 4,   y: -44, depth_layer: 5 },
                head:     { x: 10,  y: -80, depth_layer: 8 },
                l_arm:    { x: 18,  y: -46, depth_layer: 15 },
                r_arm:    { x: -26, y: -42, depth_layer: 0 },
                backpack: { x: -2,  y: -60, depth_layer: 2 }
            }
        }
    };

    var _key = "biped";
    if (string_pos("hover", _chassis_type) > 0 || string_pos("sniper", _chassis_type) > 0) _key = "hover";
    else if (string_pos("tread", _chassis_type) > 0 || string_pos("artillery", _chassis_type) > 0 || string_pos("brawler", _chassis_type) > 0) _key = "tread";
    else if (string_pos("aero", _chassis_type) > 0 || string_pos("interceptor", _chassis_type) > 0 || string_pos("striker", _chassis_type) > 0) _key = "aero";

    return variable_struct_get(_socket_db, _key) ?? _socket_db.biped;
}

/// @function scr_get_mech_barrel_socket(_suit_data, _x, _y, _scale, _facing)
/// @description Returns exact world/screen barrel muzzle & shell ejection coordinates anchored to foot (_x, _y).
function scr_get_mech_barrel_socket(_suit_data, _x, _y, _scale = 1.0, _facing = 1) {
    var _sid = "";
    if (is_struct(_suit_data)) {
        var _mtype = string_lower(string(variable_struct_get(_suit_data, "mech_type") ?? ""));
        var _uid_s = string_lower(string(variable_struct_get(_suit_data, "id") ?? ""));
        var _spr_s = "";
        var _sa = variable_struct_get(_suit_data, "sprite_asset");
        if (is_undefined(_sa)) _sa = variable_struct_get(_suit_data, "sprite_idle");
        if (is_string(_sa)) _spr_s = string_lower(_sa);
        else if (is_numeric(_sa) && sprite_exists(_sa)) _spr_s = string_lower(sprite_get_name(_sa));

        if (_mtype != "" && _mtype != "undefined") {
            _sid = _mtype + " " + _spr_s;
        } else {
            _sid = _uid_s + " " + _spr_s;
        }
    } else if (is_numeric(_suit_data) && sprite_exists(_suit_data)) {
        _sid = string_lower(sprite_get_name(_suit_data));
    } else if (is_string(_suit_data)) {
        _sid = string_lower(_suit_data);
    }

    var _mx_off = 48;
    var _my_off = -84;
    var _ex_off = 20;
    var _ey_off = -88;

    // Era-0 Conventional Vehicles (measured directly on 160x160 sprites relative to origin 80,145)
    if (string_pos("terran_mammoth", _sid) > 0 || string_pos("mammoth", _sid) > 0) {
        _mx_off = 65; _my_off = -63; _ex_off = 8; _ey_off = -79;
    } else if (string_pos("terran_skyhammer", _sid) > 0 || string_pos("skyhammer", _sid) > 0) {
        _mx_off = 64; _my_off = -19; _ex_off = 42; _ey_off = -30;
    } else if (string_pos("terran_sabre", _sid) > 0 || string_pos("sabre", _sid) > 0) {
        _mx_off = -12; _my_off = -33; _ex_off = -28; _ey_off = -37;
    } else if (string_pos("colony_stiletto", _sid) > 0 || string_pos("stiletto", _sid) > 0) {
        _mx_off = -8; _my_off = -27; _ex_off = -24; _ey_off = -37;
    } else if (string_pos("colony_gunship", _sid) > 0 || string_pos("gunship", _sid) > 0) {
        _mx_off = 56; _my_off = -15; _ex_off = 20; _ey_off = -31;
    } else if (string_pos("colony_dart", _sid) > 0 || string_pos("dart", _sid) > 0) {
        _mx_off = 57; _my_off = -26; _ex_off = 32; _ey_off = -39;
    } else if (string_pos("syndicate_technical", _sid) > 0 || string_pos("technical", _sid) > 0) {
        _mx_off = 41; _my_off = -82; _ex_off = -4; _ey_off = -89;
    } else if (string_pos("syndicate_chopper", _sid) > 0 || string_pos("chopper", _sid) > 0) {
        _mx_off = 0; _my_off = -38; _ex_off = -18; _ey_off = -43;
    } else if (string_pos("syndicate_bomber", _sid) > 0 || string_pos("bomber", _sid) > 0) {
        _mx_off = 64; _my_off = -23; _ex_off = 36; _ey_off = -33;
    } else if (string_pos("zaibatsu_kurogane", _sid) > 0 || string_pos("kurogane", _sid) > 0) {
        _mx_off = 61; _my_off = -52; _ex_off = 16; _ey_off = -61;
    } else if (string_pos("zaibatsu_rotor", _sid) > 0) {
        _mx_off = 51; _my_off = -23; _ex_off = 28; _ey_off = -37;
    } else if (string_pos("zaibatsu_drone_jet", _sid) > 0 || string_pos("drone_jet", _sid) > 0) {
        _mx_off = 68; _my_off = -32; _ex_off = 36; _ey_off = -43;
    } else if (string_pos("ballista", _sid) > 0) {
        _mx_off = 41; _my_off = -109; _ex_off = 14; _ey_off = -100;
    } else if (string_pos("trenchcoat", _sid) > 0) {
        _mx_off = 50; _my_off = -81; _ex_off = 0; _ey_off = -81;
    } else if (string_pos("centurion", _sid) > 0) {
        _mx_off = 39; _my_off = -93; _ex_off = 18; _ey_off = -90;
    } else if (string_pos("ironclad", _sid) > 0) {
        _mx_off = 51; _my_off = -98; _ex_off = 20; _ey_off = -96;
    } else if (string_pos("vandal", _sid) > 0 || string_pos("scrapper_01", _sid) > 0) {
        _mx_off = 56; _my_off = -64; _ex_off = 34; _ey_off = -71;
    } else if (string_pos("hyena", _sid) > 0 || string_pos("slag_lobber", _sid) > 0) {
        _mx_off = 49; _my_off = -56; _ex_off = 22; _ey_off = -62;
    } else if (string_pos("aegis", _sid) > 0 || string_pos("custom_biped", _sid) > 0 || string_pos("vanguard_heavy", _sid) > 0 || string_pos("pmc_01", _sid) > 0 || string_pos("hephaestus", _sid) > 0) {
        _mx_off = 50; _my_off = -72; _ex_off = 18; _ey_off = -76;
    } else if (string_pos("siegebreaker", _sid) > 0 || string_pos("behemoth", _sid) > 0) {
        _mx_off = 60; _my_off = -116; _ex_off = 22; _ey_off = -108;
    } else if (string_pos("stratos", _sid) > 0 || string_pos("custom_aero", _sid) > 0 || string_pos("pmc_03", _sid) > 0) {
        _mx_off = 36; _my_off = -90; _ex_off = 18; _ey_off = -91;
    } else if (string_pos("zephyr", _sid) > 0 || string_pos("sylph", _sid) > 0) {
        _mx_off = 41; _my_off = -87; _ex_off = 8; _ey_off = -78;
    } else if (string_pos("aether", _sid) > 0 || string_pos("pmc_04", _sid) > 0) {
        _mx_off = 51; _my_off = -85; _ex_off = 20; _ey_off = -88;
    } else if (string_pos("kamaitachi", _sid) > 0) {
        _mx_off = 55; _my_off = -77; _ex_off = 24; _ey_off = -80;
    } else if (string_pos("muramasa", _sid) > 0) {
        _mx_off = 55; _my_off = -78; _ex_off = 16; _ey_off = -77;
    } else if (string_pos("colossus", _sid) > 0 || string_pos("pmc_02", _sid) > 0) {
        _mx_off = 42; _my_off = -58; _ex_off = 14; _ey_off = -64;
    } else if (string_pos("kepler", _sid) > 0) {
        _mx_off = 65; _my_off = -66; _ex_off = 12; _ey_off = -76;
    } else if (string_pos("custom_hover", _sid) > 0 || string_pos("ghost_sniper", _sid) > 0) {
        _mx_off = 48; _my_off = -86; _ex_off = 18; _ey_off = -88;
    } else if (string_pos("gorgon", _sid) > 0) {
        _mx_off = 58; _my_off = -68; _ex_off = 27; _ey_off = -83;
    } else if (string_pos("tread", _sid) > 0) {
        _mx_off = 52; _my_off = -78; _ex_off = 20; _ey_off = -80;
    } else if (string_pos("titan", _sid) > 0 || string_pos("juggernaut", _sid) > 0) {
        _mx_off = 39; _my_off = -124; _ex_off = 8; _ey_off = -112;
    } else if (string_pos("oberon", _sid) > 0) {
        _mx_off = 52; _my_off = -76; _ex_off = 12; _ey_off = -78;
    } else if (string_pos("bloodhound", _sid) > 0) {
        _mx_off = 41; _my_off = -67; _ex_off = 27; _ey_off = -72;
    } else if (string_pos("marauder", _sid) > 0) {
        _mx_off = 43; _my_off = -93; _ex_off = 18; _ey_off = -95;
    } else if (string_pos("ronin", _sid) > 0) {
        _mx_off = 54; _my_off = -77; _ex_off = 16; _ey_off = -76;
    } else if (string_pos("kage", _sid) > 0) {
        _mx_off = 53; _my_off = -78; _ex_off = 6; _ey_off = -76;
    } else if (string_pos("tessen", _sid) > 0) {
        _mx_off = 66; _my_off = -72; _ex_off = 34; _ey_off = -70;
    } else if (string_pos("iron_reaver", _sid) > 0) {
        _mx_off = 60; _my_off = -51; _ex_off = 18; _ey_off = -80;
    } else if (string_pos("chronos", _sid) > 0) {
        _mx_off = 62; _my_off = -71; _ex_off = 8; _ey_off = -78;
    } else if (string_pos("seeker", _sid) > 0) {
        _mx_off = 50; _my_off = -86; _ex_off = 16; _ey_off = -88;
    } else if (string_pos("cassian", _sid) > 0) {
        _mx_off = 54; _my_off = -70; _ex_off = 8; _ey_off = -73;
    } else if (string_pos("takahashi", _sid) > 0) {
        _mx_off = 56; _my_off = -71; _ex_off = 30; _ey_off = -71;
    }

    if (is_struct(_suit_data) && variable_struct_exists(_suit_data, "overlay_primary_offset") && is_struct(_suit_data.overlay_primary_offset)) {
        _mx_off += _suit_data.overlay_primary_offset.x * 0.5;
        _my_off += _suit_data.overlay_primary_offset.y * 0.35;
    }

    return {
        muzzle_x: _x + (_mx_off * _facing * _scale),
        muzzle_y: _y + (_my_off * _scale),
        eject_x:  _x + (_ex_off * _facing * _scale),
        eject_y:  _y + (_ey_off * _scale)
    };
}

/// @function scr_draw_custom_mobile_suit(_suit_data, _x, _y, _scale, _facing, _state, _subimg_override, _custom_blend, _perspective)
/// @description Multi-pass depth-sorted composite renderer for player-forged custom mobile suits with metallurgy alloy finishes.
function scr_draw_custom_mobile_suit(_suit_data, _x, _y, _scale = 1.0, _facing = 1, _state = "idle", _subimg_override = -1, _custom_blend = c_white, _perspective = "front") {
    var _is_back = (_perspective == "back" || _perspective == "rear");
    if (is_string(_x)) _x = real(_x) ?? 0;
    if (is_string(_y)) _y = real(_y) ?? 0;
    if (!is_numeric(_scale)) _scale = 1.0;

    // 1. Resolve Chassis Type and Metadata
    var _chassis_type = "biped";
    var _suit_id_str = "";
    var _components = undefined;
    var _torso_alloy = "alloy_vanguard_comp";
    var _weapon_type = "KINETIC_CANNON";

    if (is_struct(_suit_data)) {
        _suit_id_str = variable_struct_get(_suit_data, "id") ?? (variable_struct_get(_suit_data, "mech_type") ?? "custom_biped");
        _chassis_type = variable_struct_get(_suit_data, "move_type") ?? (variable_struct_get(_suit_data, "chassis_type") ?? "biped");
        _components = variable_struct_get(_suit_data, "components");
        _torso_alloy = variable_struct_get(_suit_data, "alloy_id") ?? _torso_alloy;
        if (variable_struct_exists(_suit_data, "weapons") && is_array(_suit_data.weapons) && array_length(_suit_data.weapons) > 0) {
            _weapon_type = variable_struct_get(_suit_data.weapons[0], "proj_type") ?? _weapon_type;
        }
    } else if (is_string(_suit_data)) {
        _suit_id_str = _suit_data;
        if (string_pos("hover", _suit_data) > 0 || string_pos("sniper", _suit_data) > 0) _chassis_type = "hover";
        else if (string_pos("tread", _suit_data) > 0 || string_pos("artillery", _suit_data) > 0 || string_pos("brawler", _suit_data) > 0) _chassis_type = "tread";
        else if (string_pos("aero", _suit_data) > 0 || string_pos("interceptor", _suit_data) > 0 || string_pos("striker", _suit_data) > 0) _chassis_type = "aero";
        else _chassis_type = "biped";
    }

    // Heuristics for player prototype blueprints
    if (string_pos("vanguard", _suit_id_str) > 0) {
        _chassis_type = "biped";
        _torso_alloy = "alloy_vanguard_comp";
        _weapon_type = "ROTARY_VULCAN";
    } else if (string_pos("ghost", _suit_id_str) > 0 || string_pos("sniper", _suit_id_str) > 0) {
        _chassis_type = "hover";
        _torso_alloy = "alloy_hyperion_matrix";
        _weapon_type = "BEAM_PULSE";
    } else if (string_pos("scrapper", _suit_id_str) > 0 || string_pos("brawler", _suit_id_str) > 0) {
        _chassis_type = "tread";
        _torso_alloy = "alloy_adamantine_carbide";
        _weapon_type = "KINETIC_CANNON";
    } else if (string_pos("stratos", _suit_id_str) > 0 || string_pos("interceptor", _suit_id_str) > 0) {
        _chassis_type = "aero";
        _torso_alloy = "alloy_aerosteel_flux";
        _weapon_type = "BEAM_PULSE";
    }

    // 2. Resolve Sintered Metallurgy Alloy Colors
    var _primary_color = c_white;
    var _sig_glow = make_color_rgb(255, 140, 40);
    if (is_string(_torso_alloy)) {
        _primary_color = scr_get_alloy_procedural_color(_torso_alloy);
        if (_torso_alloy == "alloy_hyperion_matrix") _sig_glow = make_color_rgb(0, 240, 255);
        else if (_torso_alloy == "alloy_aerosteel_flux") _sig_glow = make_color_rgb(180, 255, 100);
        else if (_torso_alloy == "alloy_adamantine_carbide") _sig_glow = make_color_rgb(255, 60, 40);
        else if (_torso_alloy == "alloy_tachyon_superalloy") _sig_glow = make_color_rgb(120, 255, 255);
    }
    if (_custom_blend != c_white) _primary_color = merge_color(_primary_color, _custom_blend, 0.45);

    // 3. Resolve Sockets and Base Sprite
    var _sockets_pkg = scr_get_chassis_sockets(_chassis_type);
    var _sockets = _is_back ? _sockets_pkg.back : _sockets_pkg.front;

    var _base_spr = spr_ms_custom_biped_heavy_idle;
    if (_chassis_type == "hover") _base_spr = _is_back ? spr_ms_custom_hover_sniper_back_idle : spr_ms_custom_hover_sniper_idle;
    else if (_chassis_type == "tread") _base_spr = _is_back ? spr_ms_custom_tread_artillery_back_idle : spr_ms_custom_tread_artillery_idle;
    else if (_chassis_type == "aero") _base_spr = _is_back ? spr_ms_custom_aero_striker_back_idle : spr_ms_custom_aero_striker_idle;
    else _base_spr = _is_back ? spr_ms_custom_biped_heavy_back_idle : spr_ms_custom_biped_heavy_idle;

    // 4. Ground Ellipse Contact Shadow
    var _shadow_w = (_chassis_type == "hover" ? 62 : (_chassis_type == "tread" ? 68 : 55)) * _scale;
    var _shadow_h = 10 * _scale;
    var _hover_float = (_chassis_type == "hover") ? sin(current_time * 0.004) * 4 * _scale : 0;
    var _aero_float = (_chassis_type == "aero") ? sin(current_time * 0.005) * 5 * _scale : 0;
    var _total_float = _hover_float + _aero_float;

    draw_set_color(c_black);
    draw_set_alpha(0.40);
    draw_ellipse(_x - _shadow_w, _y - (_shadow_h * 0.8), _x + _shadow_w, _y + (_shadow_h * 1.2), false);
    draw_set_alpha(1.0);

    // 5. Kinematic Displacements (Recoil, Hit Stagger, Melee Dash)
    var _draw_x = _x;
    var _draw_y = _y - _total_float;
    var _draw_angle = 0;
    var _recoil_kick = 0;

    if (_state == "hit") {
        _draw_x += random_range(-3, 3) * _scale;
        _draw_y += random_range(-2, 2) * _scale;
        _draw_angle = -5 * _facing;
        _primary_color = merge_color(_primary_color, c_red, 0.45);
    } else if (_state == "fire") {
        _recoil_kick = 5 * _scale;
        _draw_x -= (4 * _facing) * _scale;
        _draw_angle = 2 * _facing;
    } else if (_state == "attack_ace" || _state == "_attack_ace") {
        _recoil_kick = 4 * _scale;
        _draw_x += (10 * _facing) * _scale;
        _draw_y -= 4 * _scale;
        _draw_angle = -6 * _facing;
    } else if (_state == "walk") {
        _draw_y += sin(current_time * 0.012) * 2 * _scale;
    }

    // 6. Frame Animation Sub-Image
    var _num_frames = sprite_exists(_base_spr) ? sprite_get_number(_base_spr) : 1;
    var _sub = 0;
    if (_subimg_override >= 0) {
        _sub = _subimg_override % _num_frames;
    } else {
        var _seed = abs(string_byte_at(_suit_id_str, 1) * 31 + string_byte_at(_suit_id_str, max(1, string_length(_suit_id_str))) * 19);
        if (_state == "fire") _sub = 3 % _num_frames;
        else if (_state == "walk") _sub = (floor((current_time + _seed) / 120) % 2) + 2;
        else if (_state == "hit") _sub = 1 % _num_frames;
        else _sub = floor((current_time + _seed) / 120) % _num_frames;
    }

    // 7. Pass 1: Render Base Chassis Frame with Metallurgy Alloy Tint
    if (sprite_exists(_base_spr)) {
        draw_sprite_ext(_base_spr, _sub, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, _primary_color, 1.0);
    }

    // 8. Pass 2: Modular Sockets & Component Destruction Overlays
    var _top_y = _draw_y - (145 * _scale);
    var _l_arm_intact = true;
    var _r_arm_intact = true;
    var _legs_intact = true;

    if (!is_undefined(_components) && is_struct(_components)) {
        if (variable_struct_exists(_components, "arm_left")) _l_arm_intact = _components.arm_left.intact && (_components.arm_left.cur > 0);
        if (variable_struct_exists(_components, "arm_right")) _r_arm_intact = _components.arm_right.intact && (_components.arm_right.cur > 0);
        if (variable_struct_exists(_components, "legs")) _legs_intact = _components.legs.intact && (_components.legs.cur > 0);
    }

    // Severed Left Arm Socket Overlay & Sparks
    if (!_l_arm_intact && sprite_exists(spr_ms_ironclad_hit_left_arm_off)) {
        var _so_x = _draw_x + (_sockets.l_arm.x * _facing * _scale);
        var _so_y = _top_y + (_sockets.l_arm.y * _scale);
        draw_sprite_ext(spr_ms_ironclad_hit_left_arm_off, 0, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, c_white, 0.95);
// Intentionally clean: no messy random spark circles
    }

    // Severed Right Arm Socket Overlay (Weapon stripped!)
    if (!_r_arm_intact && sprite_exists(spr_ms_ironclad_hit_right_arm_off)) {
        var _ro_x = _draw_x + (_sockets.r_arm.x * _facing * _scale);
        var _ro_y = _top_y + (_sockets.r_arm.y * _scale);
        draw_sprite_ext(spr_ms_ironclad_hit_right_arm_off, 0, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, c_white, 0.95);
// Intentionally clean: no messy random spark circles
    }

    // 9. Pass 3: Backpack Thruster Vernier Plumes
    var _glow_pulse = 0.45 + 0.35 * sin((current_time + string_byte_at(_suit_id_str, 1) * 10) / 180.0);
    var _bp_x = _draw_x + (_sockets.backpack.x * _facing * _scale);
    var _bp_y = _top_y + (_sockets.backpack.y * _scale);

    draw_set_color(_sig_glow);
    if (_is_back) {
        // Twin verniers
        draw_set_alpha(_glow_pulse * 0.9);
        draw_circle(_bp_x - (8 * _facing * _scale), _bp_y, 7 * _scale, false);
        draw_circle(_bp_x + (8 * _facing * _scale), _bp_y, 7 * _scale, false);
        draw_set_color(c_white);
        draw_set_alpha(_glow_pulse * 0.5);
        draw_circle(_bp_x - (8 * _facing * _scale), _bp_y, 3 * _scale, false);
        draw_circle(_bp_x + (8 * _facing * _scale), _bp_y, 3 * _scale, false);
        draw_set_alpha(1.0);
    } else {
        // Intentionally clean: front perspective displays crisp pixel-art without dust/glow blobs
    }

    // 10. Pass 4: Weapon Firing Recoil & Muzzle Flare (Pixel Art Geometry)
    if (_r_arm_intact && _state == "fire" && !_is_back) {
        var _muzzle_x = _draw_x + ((_sockets.r_arm.x + 36) * _facing * _scale) - (_recoil_kick * _facing);
        var _muzzle_y = _top_y + (_sockets.r_arm.y * _scale) + (14 * _scale);

        if (_weapon_type == "BEAM_PULSE" || _weapon_type == "TACHYON_BEAM") {
            draw_set_color(make_color_rgb(0, 240, 255));
            draw_line_width(_muzzle_x - 8 * _scale, _muzzle_y, _muzzle_x + 18 * _facing * _scale, _muzzle_y, 3 * _scale);
            draw_set_color(c_white);
            draw_line_width(_muzzle_x - 3 * _scale, _muzzle_y, _muzzle_x + 10 * _facing * _scale, _muzzle_y, 1.5 * _scale);
        } else if (_weapon_type == "MICRO_MISSILE") {
            draw_set_color(make_color_rgb(255, 140, 30));
            draw_triangle(_muzzle_x, _muzzle_y - 5 * _scale, _muzzle_x + 14 * _facing * _scale, _muzzle_y, _muzzle_x, _muzzle_y + 5 * _scale, false);
        } else {
            draw_set_color(make_color_rgb(255, 185, 45));
            draw_triangle(_muzzle_x, _muzzle_y - 7 * _scale, _muzzle_x + 18 * _facing * _scale, _muzzle_y, _muzzle_x, _muzzle_y + 7 * _scale, false);
            draw_set_color(make_color_rgb(255, 245, 170));
            draw_triangle(_muzzle_x, _muzzle_y - 3 * _scale, _muzzle_x + 10 * _facing * _scale, _muzzle_y, _muzzle_x, _muzzle_y + 3 * _scale, false);
        }
    }
}

/// @function scr_draw_animated_mobile_suit(_suit_id, _x, _y, _scale, _facing, _state, _subimg_override, _custom_blend, _perspective)
function scr_draw_animated_mobile_suit(_suit_id, _x, _y, _scale = 1.0, _facing = 1, _state = "idle", _subimg_override = -1, _custom_blend = c_white, _perspective = "front") {
    var _is_back = (_perspective == "back" || _perspective == "rear");
    if (is_string(_x)) _x = real(_x) ?? 0;
    if (is_string(_y)) _y = real(_y) ?? 0;
    if (!is_numeric(_scale)) _scale = 1.0;

    var _suit_id_str = "";
    var _spr = -1;
    var _action_spr = -1;
    var _tint = _custom_blend;
    var _sig_glow = make_color_rgb(255, 120, 40);
    var _is_custom = false;
    var _is_modular_socket_only = false;

    // 1. Resolve struct input or string ID
    if (is_struct(_suit_id)) {
        _suit_id_str = variable_struct_get(_suit_id, "id") ?? "";
        var _cand_spr = variable_struct_get(_suit_id, "sprite_asset");
        if (is_undefined(_cand_spr)) _cand_spr = variable_struct_get(_suit_id, "sprite_idle");
        if (!is_undefined(_cand_spr)) {
            if (is_string(_cand_spr)) {
                var _a_idx = asset_get_index(_cand_spr);
                if (_a_idx != -1 && sprite_exists(_a_idx)) _spr = _a_idx;
            } else if (is_numeric(_cand_spr) && sprite_exists(_cand_spr)) {
                _spr = _cand_spr;
            }
        }
        var _cat = variable_struct_get(_suit_id, "category") ?? "";
        _is_modular_socket_only = (_cat == "CUSTOM_MECH" && _spr == -1);
        if (_cat == "CUSTOM_MECH" || string_pos("custom_", _suit_id_str) > 0) {
            _is_custom = true;
        }
        // Faction glow tint
        var _fac = variable_struct_get(_suit_id, "faction_id") ?? "";
        if (_fac == "faction_b") _sig_glow = make_color_rgb(0, 240, 255);
        else if (_fac == "faction_c") _sig_glow = make_color_rgb(255, 140, 30);
        else if (_fac == "faction_d") _sig_glow = make_color_rgb(0, 255, 200);
        else if (_fac == "pmc_player") _sig_glow = make_color_rgb(255, 215, 80);
    } else if (is_numeric(_suit_id) && sprite_exists(_suit_id)) {
        _spr = _suit_id;
        _suit_id_str = sprite_get_name(_suit_id);
    } else if (is_string(_suit_id)) {
        _suit_id_str = _suit_id;
        if (string_pos("custom_", _suit_id) > 0) _is_custom = true;
        // Check if string is directly a sprite asset name
        var _direct_spr = asset_get_index(_suit_id);
        if (_direct_spr != -1 && sprite_exists(_direct_spr)) {
            _spr = _direct_spr;
        }
    }

    // Modular Custom Mechs routing if designated without a static sprite asset
    if (_is_modular_socket_only) {
        scr_draw_custom_mobile_suit(_suit_id, _x, _y, _scale, _facing, _state, _subimg_override, _custom_blend, _perspective);
        return;
    }

    // 2. Authoritative Central Database Sprite Resolution (Primary & Exact)
    var _db_spr = scr_ms_db_get_unit_sprite(_suit_id, _state, _perspective);
    var _from_db = false;
    if (_db_spr != -1 && sprite_exists(_db_spr)) {
        _spr = _db_spr;
        _from_db = true;
    }

    // 2b. Fallback: Resolve sprite from Game Manager or Catalog if not in DB
    if (!_from_db && _spr == -1) {
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_mobile_suit")) {
            var _cat_entry = obj_GameManager.get_mobile_suit(_suit_id_str);
            if (!is_undefined(_cat_entry) && is_struct(_cat_entry)) {
                var _c_spr = variable_struct_get(_cat_entry, "sprite_asset");
                if (!is_undefined(_c_spr)) {
                    if (is_string(_c_spr)) {
                        var _idx = asset_get_index(_c_spr);
                        if (_idx != -1 && sprite_exists(_idx)) _spr = _idx;
                    } else if (sprite_exists(_c_spr)) {
                        _spr = _c_spr;
                    }
                }
            }
        }
    }

    // 3. Fallback resolution via ID inspection (Legacy)
    if (!_from_db && _spr == -1) {
        var _lower_id = string_lower(_suit_id_str);

        // Vehicles & Infantry squads (check FIRST to avoid faction name collisions)
        if (string_copy(_lower_id, 1, 4) == "veh_" || string_copy(_lower_id, 1, 4) == "inf_") {
            var _base_spr_name = "spr_" + _lower_id;
            var _cand_idle = asset_get_index(_base_spr_name + "_idle");
            if (_cand_idle != -1 && sprite_exists(_cand_idle)) {
                _spr = _cand_idle;
            }
        }
        // Player PMC Foundry Lineages (check before generic chassis matches)
        else if (string_pos("pmc_aegis", _lower_id) > 0 || string_pos("aegis_visor", _lower_id) > 0) {
            _spr = spr_ms_pmc_aegis_visor;
        } else if (string_pos("pmc_colossus", _lower_id) > 0 || string_pos("colossus_forge", _lower_id) > 0) {
            _spr = spr_ms_pmc_colossus_forge;
        } else if (string_pos("pmc_stratos", _lower_id) > 0 || string_pos("stratos_vector", _lower_id) > 0) {
            _spr = spr_ms_pmc_stratos_vector;
        }
        // Custom modular chassis
        else if (string_pos("custom_biped", _lower_id) > 0 || string_pos("vanguard_heavy", _lower_id) > 0) {
            _spr = spr_ms_pmc_aegis_visor;
        } else if (string_pos("custom_hover", _lower_id) > 0 || string_pos("ghost_sniper", _lower_id) > 0) {
            _spr = spr_ms_custom_hover_sniper_idle;
        } else if (string_pos("custom_tread", _lower_id) > 0 || string_pos("scrapper_brawler", _lower_id) > 0) {
            _spr = spr_ms_custom_tread_artillery_idle;
        } else if (string_pos("custom_aero", _lower_id) > 0 || string_pos("stratos_interceptor", _lower_id) > 0) {
            _spr = spr_ms_custom_aero_striker_idle;
        }
        // Mobile Suits - Specific chassis matches
        else if (string_pos("ironclad", _lower_id) > 0 || string_pos("gha-07", _lower_id) > 0) {
            _spr = spr_ms_ironclad_idle;
        } else if (string_pos("ballista", _lower_id) > 0 || string_pos("howitzer", _lower_id) > 0 || string_pos("demolisher", _lower_id) > 0 || string_pos("bulwark", _lower_id) > 0) {
            _spr = spr_ms_ballista_idle;
        } else if (string_pos("centurion", _lower_id) > 0 || string_pos("warhammer", _lower_id) > 0 || string_pos("paladin", _lower_id) > 0) {
            _spr = spr_ms_centurion_idle;
        } else if (string_pos("trenchcoat", _lower_id) > 0 || string_pos("firefly", _lower_id) > 0 || string_pos("vanguard", _lower_id) > 0 || string_pos("promethean", _lower_id) > 0) {
            _spr = spr_ms_trenchcoat_idle;
        } else if (string_pos("titan", _lower_id) > 0 || string_pos("behemoth", _lower_id) > 0 || string_pos("juggernaut", _lower_id) > 0 || string_pos("goliath", _lower_id) > 0 || string_pos("harvester", _lower_id) > 0) {
            _spr = spr_ms_titan_proto;
        } else if (string_pos("siegebreaker", _lower_id) > 0) {
            _spr = spr_ms_siegebreaker_anchor;
        } else if (string_pos("zephyr", _lower_id) > 0 || string_pos("pegasus", _lower_id) > 0 || string_pos("vector", _lower_id) > 0 || string_pos("eclipse", _lower_id) > 0 || string_pos("sylph", _lower_id) > 0) {
            _spr = spr_ms_zephyr_idle;
        } else if (string_pos("kepler", _lower_id) > 0 || string_pos("helios", _lower_id) > 0 || string_pos("nebula", _lower_id) > 0 || string_pos("selene", _lower_id) > 0) {
            _spr = spr_ms_kepler_idle;
        } else if (string_pos("cassian", _lower_id) > 0) {
            _spr = spr_ms_cassian_custom_idle;
        } else if (string_pos("chronos", _lower_id) > 0) {
            _spr = spr_ms_chronos_idle;
        } else if (string_pos("marauder", _lower_id) > 0) {
            _spr = spr_ms_marauder_idle;
        } else if (string_pos("iron_reaver", _lower_id) > 0 || string_pos("reaver", _lower_id) > 0) {
            _spr = spr_ms_iron_reaver_idle;
        } else if (string_pos("takahashi", _lower_id) > 0) {
            _spr = spr_ms_takahashi_custom_idle;
        } else if (string_pos("kamaitachi", _lower_id) > 0) {
            _spr = spr_ms_kamaitachi_idle;
        } else if (string_pos("oberon", _lower_id) > 0 || string_pos("archangel", _lower_id) > 0 || string_pos("typhon", _lower_id) > 0 || string_pos("seraphim", _lower_id) > 0 || string_pos("sentry", _lower_id) > 0) {
            _spr = spr_ms_oberon_idle;
        } else if (string_pos("aether", _lower_id) > 0 || string_pos("astraea", _lower_id) > 0) {
            _spr = spr_ms_aether_idle;
        } else if (string_pos("bloodhound", _lower_id) > 0 || string_pos("ripper", _lower_id) > 0 || string_pos("jackal", _lower_id) > 0 || string_pos("scythe", _lower_id) > 0) {
            _spr = spr_ms_bloodhound_idle;
        } else if (string_pos("vandal", _lower_id) > 0 || string_pos("hellhound", _lower_id) > 0 || string_pos("chimera", _lower_id) > 0 || string_pos("partisan", _lower_id) > 0) {
            _spr = spr_ms_vandal_idle;
        } else if (string_pos("gorgon", _lower_id) > 0 || string_pos("warthog", _lower_id) > 0 || string_pos("slag", _lower_id) > 0 || string_pos("cerberus", _lower_id) > 0 || string_pos("devil", _lower_id) > 0) {
            _spr = spr_ms_gorgon_idle;
        } else if (string_pos("hyena", _lower_id) > 0 || string_pos("scrapper", _lower_id) > 0 || string_pos("cruz", _lower_id) > 0) {
            _spr = spr_ms_hyena_idle;
        } else if (string_pos("kage", _lower_id) > 0 || string_pos("shinobi", _lower_id) > 0 || string_pos("phantom", _lower_id) > 0 || string_pos("null07", _lower_id) > 0) {
            _spr = spr_ms_kage_idle;
        } else if (string_pos("ronin", _lower_id) > 0 || string_pos("oni", _lower_id) > 0 || string_pos("fudo", _lower_id) > 0 || string_pos("bushido", _lower_id) > 0) {
            _spr = spr_ms_ronin_idle;
        } else if (string_pos("tessen", _lower_id) > 0 || string_pos("shuriken", _lower_id) > 0 || string_pos("raiden", _lower_id) > 0) {
            _spr = spr_ms_tessen_idle;
        } else if (string_pos("muramasa", _lower_id) > 0 || string_pos("susanoo", _lower_id) > 0 || string_pos("yamato", _lower_id) > 0 || string_pos("kusanagi", _lower_id) > 0 || string_pos("amaterasu", _lower_id) > 0) {
            _spr = spr_ms_muramasa_idle;
        } else if (string_pos("hephaestus", _lower_id) > 0 || string_pos("prewar", _lower_id) > 0) {
            _spr = spr_ms_hephaestus_avatar;
        } else if (string_pos("seeker", _lower_id) > 0 || string_pos("martian", _lower_id) > 0) {
            _spr = spr_ms_martian_seeker_idle;
        } else {
            _spr = -1;
        }
    }

    // Explicit Diagnostic Wireframe Fallback (NEVER silently masquerade as Ironclad)
    if (!sprite_exists(_spr)) {
        draw_set_color(c_fuchsia);
        draw_rectangle(_x - 32 * _scale, _y - 96 * _scale, _x + 32 * _scale, _y, true);
        draw_line(_x - 32 * _scale, _y - 96 * _scale, _x + 32 * _scale, _y);
        draw_line(_x + 32 * _scale, _y - 96 * _scale, _x - 32 * _scale, _y);
        draw_set_color(c_yellow);
        draw_set_halign(fa_center);
        draw_set_valign(fa_bottom);
        draw_text_transformed(_x, _y - 100 * _scale, "[MISSING SPRITE]: " + string(_suit_id_str), 0.75, 0.75, 0);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        draw_set_color(c_white);
        return;
    }

    // 4. Perspective Resolution (Back View - Only needed for non-DB fallback)
    var _spr_name = sprite_get_name(_spr);
    if (!_from_db && _is_back) {
        var _back_name = "";
        if (string_pos("_idle", _spr_name) > 0) {
            _back_name = string_replace(_spr_name, "_idle", "_back_idle");
        } else {
            _back_name = _spr_name + "_back_idle";
        }
        var _b_cand = asset_get_index(_back_name);
        if (_b_cand != -1 && sprite_exists(_b_cand)) {
            _spr = _b_cand;
            _spr_name = _back_name;
        }
    }

    // 5. Action State Resolution (ALWAYS run so DB units resolve _fire / _hit_kinetic / _attack_melee strips!)
    if (_state != "idle") {
        _action_spr = -1;
        var _base_name_src = _spr_name;
        if (_from_db) {
            var _db_base_idle = scr_ms_db_get_unit_sprite(_suit_id, "idle", "front");
            if (_db_base_idle != -1 && sprite_exists(_db_base_idle)) {
                _base_name_src = sprite_get_name(_db_base_idle);
            }
        }
        var _prefix = _base_name_src;
        var _strip_sufs = [
            "_back_idle", "_idle_damaged", "_idle_critical", "_crippled_idle", "_idle", "_anchor",
            "_attack_ace", "_fire_signature",
            "_fire_chaingun", "_fire_missiles", "_fire_rifle", "_fire_beam", "_fire_plasma", "_fire_flak", "_fire",
            "_attack_melee", "_attack_saber", "_attack_blade", "_attack_claw", "_melee",
            "_hit_kinetic", "_damage_kinetic", "_hit", "_boost", "_sprint", "_walk", "_destroyed", "_defeat", "_crippled"
        ];
        for (var _si = 0; _si < array_length(_strip_sufs); _si++) {
            var _sf = _strip_sufs[_si];
            var _sl = string_length(_sf);
            if (string_length(_prefix) > _sl && string_copy(_prefix, string_length(_prefix) - _sl + 1, _sl) == _sf) {
                _prefix = string_copy(_prefix, 1, string_length(_prefix) - _sl);
                break;
            }
        }

            // Heroic Ace Signature Attack (_attack_ace / _fire_signature -> melee/fire fallback)
            if (_state == "attack_ace" || _state == "_attack_ace") {
                var _ace_chain = ["_attack_ace", "_fire_signature", "_attack_melee", "_attack_saber", "_attack_blade", "_fire", "_fire_beam", "_fire_rifle"];
                for (var _aci = 0; _aci < array_length(_ace_chain); _aci++) {
                    var _ac_cand = asset_get_index(_prefix + _ace_chain[_aci]);
                    if (_ac_cand != -1 && sprite_exists(_ac_cand)) {
                        _action_spr = _ac_cand;
                        break;
                    }
                }
            }
            // Firing actions
            else if (string_pos("fire", _state) > 0) {
                if (_state == "fire_chaingun") {
                    var _fc = asset_get_index(_prefix + "_fire_chaingun");
                    if (_fc != -1 && sprite_exists(_fc)) _action_spr = _fc;
                } else if (_state == "fire_beam") {
                    var _fb = asset_get_index(_prefix + "_fire_beam");
                    if (_fb == -1 || !sprite_exists(_fb)) _fb = asset_get_index(_prefix + "_fire_plasma");
                    if (_fb != -1 && sprite_exists(_fb)) _action_spr = _fb;
                } else if (_state == "fire_missiles") {
                    var _fm = asset_get_index(_prefix + "_fire_missiles");
                    if (_fm != -1 && sprite_exists(_fm)) _action_spr = _fm;
                } else if (_state == "fire_rifle") {
                    var _fr = asset_get_index(_prefix + "_fire_rifle");
                    if (_fr != -1 && sprite_exists(_fr)) _action_spr = _fr;
                } else if (_state == "fire_flak") {
                    var _ff = asset_get_index(_prefix + "_fire_flak");
                    if (_ff != -1 && sprite_exists(_ff)) _action_spr = _ff;
                } else if (_state == "fire_plasma") {
                    var _fp = asset_get_index(_prefix + "_fire_plasma");
                    if (_fp != -1 && sprite_exists(_fp)) _action_spr = _fp;
                }

                // Universal fire fallback chain across all weapon strip suffixes
                if (_action_spr == -1) {
                    var _fire_chain = ["_fire", "_fire_rifle", "_fire_chaingun", "_fire_beam", "_fire_plasma", "_fire_flak", "_fire_missiles"];
                    for (var _fci = 0; _fci < array_length(_fire_chain); _fci++) {
                        var _fc_cand = asset_get_index(_prefix + _fire_chain[_fci]);
                        if (_fc_cand != -1 && sprite_exists(_fc_cand)) {
                            _action_spr = _fc_cand;
                            break;
                        }
                    }
                }
            }
            // Melee actions
            else if (_state == "melee") {
                var _melee_chain = ["_attack_melee", "_attack_saber", "_attack_blade", "_attack_claw", "_melee"];
                for (var _mci = 0; _mci < array_length(_melee_chain); _mci++) {
                    var _m_cand = asset_get_index(_prefix + _melee_chain[_mci]);
                    if (_m_cand != -1 && sprite_exists(_m_cand)) {
                        _action_spr = _m_cand;
                        break;
                    }
                }
            }
            // Boost / Walk / Sprint
            else if (_state == "boost" || _state == "walk") {
                var _b_cand = asset_get_index(_prefix + "_boost");
                if (_b_cand == -1 || !sprite_exists(_b_cand)) _b_cand = asset_get_index(_prefix + "_sprint");
                if (_b_cand == -1 || !sprite_exists(_b_cand)) _b_cand = asset_get_index(_prefix + "_walk");
                if (_b_cand != -1 && sprite_exists(_b_cand)) _action_spr = _b_cand;
            }
            // Damaged / Hit (prioritize kinetic hit strips before static damaged idles!)
            else if (_state == "damaged" || _state == "hit" || _state == "hit_kinetic") {
                var _d_cand = -1;
                if (_state == "hit" || _state == "hit_kinetic") {
                    var _hit_chain = ["_hit_kinetic", "_hit", "_idle_damaged", "_damage_kinetic", "_crippled_idle", "_defeat"];
                    for (var _hci = 0; _hci < array_length(_hit_chain); _hci++) {
                        var _hc_try = asset_get_index(_prefix + _hit_chain[_hci]);
                        if (_hc_try != -1 && sprite_exists(_hc_try)) {
                            _d_cand = _hc_try;
                            break;
                        }
                    }
                } else {
                    var _dmg_chain = ["_idle_damaged", "_crippled_idle", "_hit_kinetic", "_hit", "_defeat"];
                    for (var _dci = 0; _dci < array_length(_dmg_chain); _dci++) {
                        var _dc_try = asset_get_index(_prefix + _dmg_chain[_dci]);
                        if (_dc_try != -1 && sprite_exists(_dc_try)) {
                            _d_cand = _dc_try;
                            break;
                        }
                    }
                }
                if (_d_cand != -1 && sprite_exists(_d_cand)) _action_spr = _d_cand;
            }
            // Destroyed
            else if (_state == "destroyed" || _state == "defeat") {
                var _dest_cand = asset_get_index(_prefix + "_destroyed");
                if (_dest_cand == -1 || !sprite_exists(_dest_cand)) _dest_cand = asset_get_index(_prefix + "_defeat");
                if (_dest_cand == -1 || !sprite_exists(_dest_cand)) _dest_cand = asset_get_index(_prefix + "_crippled");
                // If conventional vehicle without bespoke defeat sprite, fall back to authentic vehicle wreckage
                if (_dest_cand == -1 || !sprite_exists(_dest_cand)) {
                    if (string_pos("veh_", _prefix) > 0) {
                        if (string_pos("skyhammer", _prefix) > 0 || string_pos("sabre", _prefix) > 0 || string_pos("dart", _prefix) > 0 || string_pos("gunship", _prefix) > 0 || string_pos("chopper", _prefix) > 0 || string_pos("bomber", _prefix) > 0 || string_pos("rotor", _prefix) > 0 || string_pos("drone_jet", _prefix) > 0) {
                            _dest_cand = spr_veh_wreckage_plane;
                        } else {
                            _dest_cand = spr_veh_wreckage_tank;
                        }
                    }
                }
                // If mobile suit lacks a bespoke destroyed sprite, resolve its own _hit_kinetic / _hit before _idle
                if (_dest_cand == -1 || !sprite_exists(_dest_cand)) {
                    var _hk_cand = asset_get_index(_prefix + "_hit_kinetic");
                    if (_hk_cand == -1 || !sprite_exists(_hk_cand)) _hk_cand = asset_get_index(_prefix + "_hit");
                    if (_hk_cand != -1 && sprite_exists(_hk_cand)) _dest_cand = _hk_cand;
                }
                if (_dest_cand != -1 && sprite_exists(_dest_cand)) _action_spr = _dest_cand;
            }

            if (_action_spr != -1 && sprite_exists(_action_spr)) {
                _spr = _action_spr;
            }
        }

    var _u_alpha = (is_struct(_suit_id) && (_suit_id[$ "is_destroyed"] ?? false) && variable_struct_exists(_suit_id, "death_alpha")) ? clamp(_suit_id.death_alpha, 0.0, 1.0) : 1.0;

    // 6. Ground Ellipse Contact Shadow
    var _shadow_w = 55 * _scale;
    var _shadow_h = 10 * _scale;
    draw_set_color(c_black);
    draw_set_alpha(0.40 * _u_alpha);
    draw_ellipse(_x - _shadow_w, _y - (_shadow_h * 0.8), _x + _shadow_w, _y + (_shadow_h * 1.2), false);
    draw_set_alpha(1.0);

    // 7. Dynamic Frame Sub-Image Calculation (Smooth Multi-Frame Playback!)
    var _num_frames = sprite_exists(_spr) ? sprite_get_number(_spr) : 1;
    var _sub = 0;

    var _seed = abs(string_byte_at(_suit_id_str, 1) * 31 + string_byte_at(_suit_id_str, max(1, string_length(_suit_id_str))) * 19);
    if (_subimg_override >= 0) {
        if (_state == "idle" || _state == "boost" || _state == "walk") {
            _sub = floor(_subimg_override) % max(1, _num_frames);
        } else {
            _sub = clamp(floor(_subimg_override), 0, max(0, _num_frames - 1));
        }
    } else {
        var _frame_interval = (string_pos("fire", _state) > 0 || _state == "melee" || _state == "boost" || _state == "attack_ace" || _state == "_attack_ace") ? 90 : 130;
        _sub = floor((current_time + _seed) / _frame_interval) % _num_frames;
    }

    // 8. Dynamic Kinematic Displacements (Recoil Kickback, Stagger, Melee Lunge)
    var _orig_yo = sprite_exists(_spr) ? sprite_get_yoffset(_spr) : 145;
    var _draw_x = _x;
    var _draw_y = (_orig_yo > 0) ? _y : (_y - (145 * _scale));
    var _top_y = (_orig_yo > 0) ? (_y - (_orig_yo * _scale)) : (_y - (145 * _scale));
    var _draw_angle = 0;

    // Resolve primary weapon name for authentic doctrine action VFX
    var _wpn_name_str = "";
    if (is_struct(_suit_id)) {
        _wpn_name_str = variable_struct_get(_suit_id, "primary_weapon") ?? "";
    }
    if (_wpn_name_str == "" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_mobile_suit")) {
        var _cat_entry_w = obj_GameManager.get_mobile_suit(_suit_id_str);
        if (is_struct(_cat_entry_w)) _wpn_name_str = variable_struct_get(_cat_entry_w, "primary_weapon") ?? "";
    }
    var _lower_wpn = string_lower(_wpn_name_str);

    if (_state == "damaged" || _state == "hit") {
        _draw_x -= (6 * _facing) * _scale;
        _draw_x += random_range(-3, 3) * _scale;
        _draw_y += random_range(-2, 2) * _scale;
        _draw_angle = -5 * _facing;
        _tint = merge_color(_tint, c_red, 0.45);
    } else if (_state == "destroyed" || _state == "defeat") {
        if (_action_spr == -1) {
            // Procedural charred collapse posture for suits without dedicated destroyed frame
            _draw_angle = -20 * _facing;
            _draw_y += 12 * _scale;
            _draw_x -= (8 * _facing) * _scale;
            _tint = merge_color(_tint, make_color_rgb(45, 45, 48), 0.75);
        }
    } else if (string_pos("fire", _state) > 0) {
        // Dynamic procedural weapon recoil & raise tilt (stronger raise when using idle-frame fallback)
        var _kick = (sin((_subimg_override >= 0 ? _subimg_override : current_time * 0.015) * pi * 2.0) * 0.5 + 0.5) * 6.0 * _scale;
        _draw_x -= (_kick * _facing);
        _draw_angle = ((_action_spr == -1) ? 4.5 : 1.5) * _facing;
    } else if (_state == "attack_ace" || _state == "_attack_ace") {
        // Heroic SRW Ace Signature lunge & raised-weapon thrust transform
        var _ace_phase = (sin((_subimg_override >= 0 ? _subimg_override : current_time * 0.014) * pi * 2.0) * 0.5 + 0.5);
        var _has_bespoke_ace = (_action_spr != -1 && (string_pos("_attack_ace", string_lower(sprite_get_name(_action_spr))) > 0 || string_pos("_fire_signature", string_lower(sprite_get_name(_action_spr))) > 0));
        _draw_x += ((_has_bespoke_ace ? 6.0 : 12.0) + _ace_phase * 8.0) * _facing * _scale;
        _draw_y -= (4.0 + _ace_phase * 3.0) * _scale;
        _draw_angle = (_has_bespoke_ace ? -3.0 : -7.5) * _facing;
    } else if (_state == "melee") {
        // Forward lunge dash
        var _lunge = (sin((_subimg_override >= 0 ? _subimg_override : current_time * 0.012) * pi * 2.0) * 0.5 + 0.5) * 14.0 * _scale;
        _draw_x += (_lunge * _facing);
        _draw_angle = -4 * _facing;
    } else if (_state == "boost" || _state == "walk") {
        _draw_y += sin(current_time * 0.008) * 3 * _scale;
    }

    // 8b. Resolve Modular Weapon Overlays (Gundam Doctrine System)
    var _wpn_prim_spr = -1;
    var _wpn_sec_spr = -1;
    var _wpn_prim_str = "";
    var _wpn_sec_str = "";

    if (is_struct(_suit_id)) {
        _wpn_prim_str = variable_struct_get(_suit_id, "weapon_overlay_primary") ?? "";
        _wpn_sec_str = variable_struct_get(_suit_id, "weapon_overlay_secondary") ?? "";
    }
    if (_wpn_prim_str == "" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_mobile_suit")) {
        var _c_entry = obj_GameManager.get_mobile_suit(_suit_id_str);
        if (is_struct(_c_entry)) {
            _wpn_prim_str = variable_struct_get(_c_entry, "weapon_overlay_primary") ?? "";
            _wpn_sec_str = variable_struct_get(_c_entry, "weapon_overlay_secondary") ?? "";
        }
    }

    if (_wpn_prim_str != "") {
        var _p_idx = asset_get_index(_wpn_prim_str);
        if (_p_idx != -1 && sprite_exists(_p_idx)) _wpn_prim_spr = _p_idx;
    }
    if (_wpn_sec_str != "") {
        var _s_idx = asset_get_index(_wpn_sec_str);
        if (_s_idx != -1 && sprite_exists(_s_idx)) _wpn_sec_spr = _s_idx;
    }

    // Pass 1: Background Secondary Weapon / Shield (Only on CUSTOM_MECH to prevent double-weapons on military suits)
    if (!_is_back && _is_custom && _wpn_sec_spr != -1) {
        var _sec_sub = _sub % sprite_get_number(_wpn_sec_spr);
        var _sh_ox = 28;
        var _sh_oy = -54;
        if (is_struct(_suit_id) && variable_struct_exists(_suit_id, "overlay_shield_offset") && is_struct(_suit_id.overlay_shield_offset)) {
            _sh_ox = _suit_id.overlay_shield_offset.x;
            _sh_oy = _suit_id.overlay_shield_offset.y;
        }
        if (sprite_get_yoffset(_wpn_sec_spr) == 80) {
            draw_sprite_ext(_wpn_sec_spr, _sec_sub, _draw_x + (_sh_ox * _facing * _scale), _draw_y + (_sh_oy * _scale), 0.50 * _scale * _facing, 0.50 * _scale, _draw_angle, _tint, _u_alpha);
        } else {
            draw_sprite_ext(_wpn_sec_spr, _sec_sub, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, c_white, _u_alpha);
        }
    }

    // 9. Render Main 2D Base Chassis Frame
    if (sprite_exists(_spr)) {
        draw_sprite_ext(_spr, _sub, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, _tint, _u_alpha);
    }

    // Fallback Muzzle Flash Flare at exact barrel socket ONLY when unit lacks a bespoke firing sprite
    var _spr_name_chk = sprite_exists(_spr) ? string_lower(sprite_get_name(_spr)) : "";
    var _ends_with_fire = (string_length(_spr_name_chk) >= 5 && string_copy(_spr_name_chk, string_length(_spr_name_chk) - 4, 5) == "_fire");
    var _has_bespoke_fire_spr = (_action_spr != -1) || (string_pos("_fire_", _spr_name_chk) > 0) || _ends_with_fire || (string_pos("_attack_", _spr_name_chk) > 0);
    if (!_is_back && string_pos("fire", _state) > 0 && !_has_bespoke_fire_spr) {
        var _bsock = scr_get_mech_barrel_socket(_suit_id, _draw_x, _draw_y, _scale, _facing);
        var _fl_pulse = 0.5 + 0.5 * sin(current_time * 0.045);
        var _fl_col = (_state == "fire_beam") ? make_color_rgb(0, 240, 255) : make_color_rgb(255, 190, 60);
        draw_set_alpha((0.75 * _fl_pulse + 0.2) * _u_alpha);
        draw_set_color(_fl_col);
        draw_circle(_bsock.muzzle_x, _bsock.muzzle_y, (7 + 4 * _fl_pulse) * _scale, false);
        draw_triangle(_bsock.muzzle_x, _bsock.muzzle_y - 5 * _scale, _bsock.muzzle_x, _bsock.muzzle_y + 5 * _scale, _bsock.muzzle_x + (22 * _facing * _scale), _bsock.muzzle_y, false);
        draw_set_color(c_white);
        draw_circle(_bsock.muzzle_x, _bsock.muzzle_y, 3.5 * _scale, false);
        draw_set_alpha(1.0);
    }

    // Radiant Plasma Energy Sheen on Lance / Blade during Melee Thrust
    if (_state == "melee" && !_is_back) {
        if (string_pos("lance", _lower_wpn) > 0 || string_pos("kamaitachi", string_lower(_suit_id_str)) > 0) {
            draw_set_color(make_color_rgb(0, 240, 255));
            draw_set_alpha(0.75 + 0.25 * sin(current_time * 0.04));
            var _tip_bx = _draw_x + (44 * _facing * _scale);
            var _tip_by = _top_y + (70 * _scale);
            draw_line_width(_tip_bx - 14 * _facing * _scale, _tip_by - 6 * _scale, _tip_bx + 18 * _facing * _scale, _tip_by, 3.0 * _scale);
            draw_set_color(c_white);
            draw_line_width(_tip_bx - 8 * _facing * _scale, _tip_by - 3 * _scale, _tip_bx + 12 * _facing * _scale, _tip_by, 1.5 * _scale);
            draw_circle(_tip_bx + 16 * _facing * _scale, _tip_by, 4 * _scale, false);
            draw_set_alpha(1.0);
        }
    }

    // High-Velocity Vernier Thruster Plume during Forward Boost Dash
    if ((_state == "boost" || _state == "sprint") && !_is_back) {
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_set_alpha(0.85);
        var _v_bx = _draw_x - (26 * _facing * _scale);
        var _v_by = _top_y + (64 * _scale);
        draw_triangle(_v_bx, _v_by - 7 * _scale, _v_bx, _v_by + 7 * _scale, _v_bx - (28 + random(10)) * _facing * _scale, _v_by, false);
        draw_set_color(c_white);
        draw_triangle(_v_bx, _v_by - 3 * _scale, _v_bx, _v_by + 3 * _scale, _v_bx - (16 + random(6)) * _facing * _scale, _v_by, false);
        draw_set_alpha(1.0);
    }

    // Pass 3: Foreground Primary Weapon (Only on CUSTOM_MECH to prevent double-weapons on military suits)
    if (!_is_back && _is_custom && _wpn_prim_spr != -1) {
        var _prim_sub = _sub % sprite_get_number(_wpn_prim_spr);
        if (string_pos("fire", _state) > 0 || _state == "melee") {
            _prim_sub = 3 % sprite_get_number(_wpn_prim_spr);
        }
        var _pr_ox = -22;
        var _pr_oy = -48;
        if (is_struct(_suit_id) && variable_struct_exists(_suit_id, "overlay_primary_offset") && is_struct(_suit_id.overlay_primary_offset)) {
            _pr_ox = _suit_id.overlay_primary_offset.x;
            _pr_oy = _suit_id.overlay_primary_offset.y;
        }
        if (sprite_get_yoffset(_wpn_prim_spr) == 80) {
            draw_sprite_ext(_wpn_prim_spr, _prim_sub, _draw_x + (_pr_ox * _facing * _scale), _draw_y + (_pr_oy * _scale), 0.52 * _scale * _facing, 0.52 * _scale, _draw_angle, c_white, _u_alpha);
        } else {
            draw_sprite_ext(_wpn_prim_spr, _prim_sub, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, c_white, _u_alpha);
        }
    }

    // 10. Backpack Thruster Vernier Plumes (ONLY on REAR perspective)
    if (_is_back) {
        var _glow_pulse = 0.4 + 0.3 * sin((current_time + string_byte_at(_suit_id_str, 1) * 10) / 180.0);
        draw_set_color(_sig_glow);
        draw_set_alpha(_glow_pulse * 0.85);
        draw_circle(_draw_x - (6 * _facing * _scale), _top_y + (76 * _scale), 7 * _scale, false);
        draw_circle(_draw_x + (14 * _facing * _scale), _top_y + (76 * _scale), 7 * _scale, false);
        draw_set_color(c_white);
        draw_set_alpha(_glow_pulse * 0.5);
        draw_circle(_draw_x - (6 * _facing * _scale), _top_y + (76 * _scale), 3 * _scale, false);
        draw_circle(_draw_x + (14 * _facing * _scale), _top_y + (76 * _scale), 3 * _scale, false);
        draw_set_alpha(1.0);
    }

    // 11. UNIFIED PROCEDURAL COMBAT ACTION VFX (State Visual Effects: Damage Smoke & Destruction)
    if (!_is_back) {
        if (_state == "destroyed" || _state == "defeat") {
            // Catastrophic destruction VFX: Rising black smoke & burning reactor flame core
            var _wreck_t = current_time * 0.003;
            for (var k = 0; k < 4; k++) {
                var _smk_off = (k * 20);
                var _smk_prog = (_wreck_t * 50 + _smk_off) mod 55;
                var _smk_y = _top_y + (55 * _scale) - (_smk_prog * _scale);
                var _smk_x = _draw_x + (sin(_wreck_t * 1.5 + k) * 10 * _scale);
                var _smk_r = (6 + k * 3.5) * _scale;
                draw_set_color(make_color_rgb(25, 25, 30));
                draw_set_alpha(max(0.0, (0.65 - (_smk_prog / 65)) * _u_alpha));
                draw_circle(_smk_x, _smk_y, _smk_r, false);
            }
            // Burning reactor flame core
            var _flame_pulse = 0.6 + 0.4 * sin(current_time * 0.02);
            draw_set_color(make_color_rgb(255, 120, 20));
            draw_set_alpha(_flame_pulse * 0.85 * _u_alpha);
            draw_circle(_draw_x, _top_y + (75 * _scale), 9 * _scale, false);
            draw_set_color(make_color_rgb(255, 230, 80));
            draw_set_alpha(_flame_pulse * 0.65 * _u_alpha);
            draw_circle(_draw_x, _top_y + (75 * _scale), 4 * _scale, false);
            draw_set_alpha(1.0);
        } else if (_state == "damaged" || _state == "hit") {
            // Shorting electrical blue sparks
            if ((current_time mod 200) < 100) {
                draw_set_color(make_color_rgb(120, 220, 255));
                var _spk_x = _draw_x + random_range(-14, 14) * _scale;
                var _spk_y = _top_y + (60 + random_range(-18, 18)) * _scale;
                draw_line_width(_spk_x, _spk_y, _spk_x + random_range(-5, 5) * _scale, _spk_y + random_range(-5, 5) * _scale, 1.5 * _scale);
            }
        }
    }
}
