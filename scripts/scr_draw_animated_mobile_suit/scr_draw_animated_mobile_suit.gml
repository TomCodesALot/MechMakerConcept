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

    // Exotic Alloy SD Chassis (evaluated before generic lineage/mech_type prefixes so spr_ms_alloy_* is never shadowed)
    if (string_pos("alloy_adamantine", _sid) > 0 || string_pos("alloy_chobham", _sid) > 0 || string_pos("alloy_actinide", _sid) > 0) {
        _mx_off = 52; _my_off = -68; _ex_off = 18; _ey_off = -74;
    } else if (string_pos("alloy_hyperion", _sid) > 0 || string_pos("alloy_solar", _sid) > 0 || string_pos("alloy_tachyon", _sid) > 0) {
        _mx_off = 50; _my_off = -74; _ex_off = 16; _ey_off = -78;
    } else if (string_pos("alloy_lunar", _sid) > 0 || string_pos("alloy_damascus", _sid) > 0) {
        _mx_off = 51; _my_off = -72; _ex_off = 18; _ey_off = -76;
    // Era-0 Conventional Vehicles (measured directly on 160x160 sprites relative to origin 80,145)
    } else if (string_pos("terran_mammoth", _sid) > 0 || string_pos("mammoth", _sid) > 0) {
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
    } else if (string_pos("spr_ms_stratos_", _sid) > 0 || string_pos("stratos_", _sid) > 0) {
        _mx_off = 36; _my_off = -90; _ex_off = 18; _ey_off = -91;
        var _str_socks = [
            ["stratos_mk4_phantom_aero",   37, -11,  21, -26],
            ["stratos_mk4_sovereign",      29,  -8,  16, -24],
            ["stratos_mk4_scatter_lord",    6, -19,  -9, -33],
            ["stratos_mk4_spec_ops",       52, -22,  16, -35],
            ["stratos_mk3_storm_breacher", 10, -19,  -6, -33],
            ["stratos_mk3_tactical_ace",   17, -20,   0, -35],
            ["stratos_mk3_high_mobility", -59, -17, -46, -29],
            ["stratos_mk2_riot_enforcer",  -1, -13, -12, -31],
            ["stratos_mk2_interceptor",     2, -14,  -6, -25],
            ["stratos_mk2_assault",         2, -18, -10, -31],
            ["stratos_mk1_trench_sweeper", 12, -18,  -4, -32],
            ["stratos_commander",           2, -11,  -7, -24],
            ["stratos_orbital",            11, -19,  -8, -34],
            ["stratos_striker",           -10, -21, -17, -29],
            ["stratos_sniper",             37, -11,  26, -28],
            ["stratos_recon",              30, -11,  12, -26],
            ["stratos_ghost",              32, -16,  15, -30],
            ["stratos_aero",               -8, -18, -16, -29],
            ["stratos_volt",               34, -13,  14, -26]
        ];
        for (var _si = 0; _si < array_length(_str_socks); _si++) {
            if (string_pos(_str_socks[_si][0], _sid) > 0) {
                _mx_off = _str_socks[_si][1]; _my_off = _str_socks[_si][2];
                _ex_off = _str_socks[_si][3]; _ey_off = _str_socks[_si][4];
                break;
            }
        }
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
    } else if (string_pos("colossus_", _sid) > 0) {
        _mx_off = 39; _my_off = -44; _ex_off = 38; _ey_off = -62;
        var _col_socks = [
            ["colossus_era5_titan_singularity", -6, -16, -18, -38],
            ["colossus_mk4_hyper_siege",        45, -37,  16, -48],
            ["colossus_mk4_sovereign",          12,  -7,  -6, -34],
            ["colossus_mk4_scatter_lord",       -6, -10, -18, -36],
            ["colossus_mk4_spec_ops",            5, -15, -10, -37],
            ["colossus_mk3_siege_battery",      48, -35,  16, -46],
            ["colossus_mk3_storm_breacher",     13, -21,  -6, -42],
            ["colossus_mk3_tactical_ace",        5, -13, -10, -38],
            ["colossus_mk3_high_mobility",       1, -16, -12, -39],
            ["colossus_mk3_heavy_refit",         6, -16, -10, -40],
            ["colossus_mk2_riot_enforcer",       6, -44, -12, -52],
            ["colossus_mk2_heavy_cannon",       14, -121, -8, -112],
            ["colossus_mk2_beam_lancer",        27,  -4,   4, -28],
            ["colossus_mk2_officer",             2, -14, -10, -37],
            ["colossus_mk2_assault",             2, -13, -12, -38],
            ["colossus_mk1_trench_sweeper",     19, -16,  -2, -40],
            ["colossus_mk1_siege_cannon",       56, -116, 12, -108],
            ["colossus_mk1_ripper_claw",        56, -45,  22, -68],
            ["colossus_sniper",                 46, -20,  -2, -37],
            ["colossus_volt",                    0, -14, -14, -38],
            ["colossus_bastion",                -8, -28, -16, -44],
            ["colossus_commander",              11, -13, -12, -37],
            ["colossus_juggernaut",              0, -13, -14, -37],
            ["colossus_recon",                  -3, -11, -14, -37],
            ["colossus_ghost",                  -6, -15, -16, -38],
            ["colossus_cannon",                 -2, -120, -24, -110],
            ["colossus_orbital",                33, -30,  12, -40],
            ["colossus_striker",                27, -36,   8, -44],
            ["colossus_breacher",               18, -44,  -4, -48]
        ];
        for (var _ci = 0; _ci < array_length(_col_socks); _ci++) {
            if (string_pos(_col_socks[_ci][0], _sid) > 0) {
                _mx_off = _col_socks[_ci][1]; _my_off = _col_socks[_ci][2];
                _ex_off = _col_socks[_ci][3]; _ey_off = _col_socks[_ci][4];
                break;
            }
        }
    } else if (string_pos("colossus", _sid) > 0 || string_pos("pmc_02", _sid) > 0) {
        _mx_off = 39; _my_off = -44; _ex_off = 38; _ey_off = -62;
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

/// @function scr_resolve_alloy_accent_index(_alloy_id)
/// @description Maps canonical or procedural AL-* alloy IDs to frames 0..9 of spr_alloy_accents.
function scr_resolve_alloy_accent_index(_alloy_id) {
    var _aid = string(_alloy_id);
    switch (_aid) {
        case "alloy_vanguard_comp":      return 0;
        case "alloy_scrapper_slag":      return 1;
        case "alloy_aerosteel_flux":     return 2;
        case "alloy_hyperion_matrix":    return 3;
        case "alloy_adamantine_carbide": return 4;
        case "alloy_chobham_reactive":   return 5;
        case "alloy_carbon_nanoweave":   return 6;
        case "alloy_solar_crimson":      return 7;
        case "alloy_depleted_actinide":  return 8;
        case "alloy_tachyon_superalloy": return 9;
        case "alloy_reactive_damascus":  return 5;
        case "alloy_lunar_aerogel":      return 2;
        case "alloy_sol_ferrite":        return 4;
        case "alloy_hephaestus_apex":    return 9;
    }
    var _al_entry = undefined;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "alloy_catalog") && variable_struct_exists(obj_GameManager.alloy_catalog, _aid)) {
        _al_entry = variable_struct_get(obj_GameManager.alloy_catalog, _aid);
    }
    if (!is_struct(_al_entry)) {
        var _cdx = scr_alloy_codex_get_all();
        for (var _ci = 0; _ci < array_length(_cdx); _ci++) {
            if (is_struct(_cdx[_ci]) && (variable_struct_get(_cdx[_ci], "code") ?? "") == _aid) {
                _al_entry = _cdx[_ci];
                break;
            }
        }
    }
    if (is_struct(_al_entry)) {
        var _tr_s = string_upper(string(variable_struct_get(_al_entry, "trait_name") ?? ""));
        var _tr_arr = variable_struct_get(_al_entry, "traits");
        if (is_array(_tr_arr) && array_length(_tr_arr) > 0) _tr_s += " " + string_upper(string(_tr_arr[0]));
        if (string_pos("TACHYON", _tr_s) > 0 || (variable_struct_get(_al_entry, "superconductivity") ?? 0) >= 0.85) return 9;
        if (string_pos("BEAM", _tr_s) > 0 || string_pos("PLASMA", _tr_s) > 0 || (variable_struct_get(_al_entry, "superconductivity") ?? 0) >= 0.55) return 3;
        if (string_pos("STEALTH", _tr_s) > 0 || (variable_struct_get(_al_entry, "radar_absorb_pct") ?? 0) >= 0.25) return 6;
        if (string_pos("FEATHER", _tr_s) > 0 || string_pos("CRYO", _tr_s) > 0 || (variable_struct_get(_al_entry, "density_g_cm3") ?? 8.0) < 5.5) return 2;
        if (string_pos("THERMAL", _tr_s) > 0 || (variable_struct_get(_al_entry, "thermal_rate") ?? 0) >= 1.25) return 7;
        if (string_pos("RICOCHET", _tr_s) > 0 || string_pos("KINETIC", _tr_s) > 0) return 5;
        if ((variable_struct_get(_al_entry, "armor_hp") ?? 0) >= 520) return 8;
        if ((variable_struct_get(_al_entry, "density_g_cm3") ?? 0) >= 10.0) return 4;
    }
    if (_aid != "") {
        var _h = 0;
        for (var _i = 1; _i <= string_length(_aid); _i++) {
            _h = (_h * 31 + string_byte_at(_aid, _i)) mod 10;
        }
        return abs(_h);
    }
    return 0;
}

/// @function scr_resolve_quality_crest_index(_grade)
/// @description Maps C/B/A/S/X/ANCESTRAL quality grade string to frames 0..3 of spr_alloy_tier_crests (-1 if none).
function scr_resolve_quality_crest_index(_grade) {
    var _g = string_upper(string(_grade));
    if (_g == "C") return 0;
    if (_g == "B") return 1;
    if (_g == "A") return 2;
    if (_g == "S" || _g == "S_GRADE_MASTERWORK" || _g == "X" || _g == "X-TIER" || _g == "X_TIER" || _g == "ANCESTRAL") return 3;
    return -1;
}

/// @function scr_resolve_equipped_weapon_overlays(_suit_data, _state)
/// @description Resolves primary/melee and secondary spr_wpn_* overlay sprite indices from equipped parts/weapons/alloy.
function scr_resolve_equipped_weapon_overlays(_suit_data, _state = "idle") {
    var _res = { primary_spr: -1, secondary_spr: -1, is_player_loadout: false };
    if (!is_struct(_suit_data)) return _res;

    var _id_s = string_lower(string(variable_struct_get(_suit_data, "id") ?? ""));
    var _has_parts = variable_struct_exists(_suit_data, "part_composition") && is_struct(_suit_data.part_composition);
    var _has_raw_wpns = variable_struct_exists(_suit_data, "raw_weapons_ids") && is_array(_suit_data.raw_weapons_ids);
    var _has_wpns = variable_struct_exists(_suit_data, "weapons") && is_array(_suit_data.weapons);
    var _is_pc = (variable_struct_get(_suit_data, "is_player_custom") ?? false)
        || (variable_struct_get(_suit_data, "team") ?? "") == "ALLIED" && (_has_parts || _has_raw_wpns || variable_struct_exists(_suit_data, "alloy_id"))
        || string_pos("mech_uni_", _id_s) > 0
        || string_pos("ms_salvager", _id_s) > 0
        || (_has_parts && variable_struct_exists(_suit_data, "alloy_id"));
    _res.is_player_loadout = _is_pc;

    var _p_str = string(variable_struct_get(_suit_data, "weapon_overlay_primary") ?? "");
    var _s_str = string(variable_struct_get(_suit_data, "weapon_overlay_secondary") ?? "");

    if (_p_str != "") {
        var _pi = asset_get_index(_p_str);
        if (_pi != -1 && sprite_exists(_pi)) _res.primary_spr = _pi;
    }
    if (_s_str != "") {
        var _si = asset_get_index(_s_str);
        if (_si != -1 && sprite_exists(_si)) _res.secondary_spr = _si;
    }

    if (!_is_pc) return _res;

    var _is_melee_st = (_state == "melee" || _state == "attack_ace" || _state == "_attack_ace");
    var _prim_id = "";
    var _mel_id = "";
    if (_has_raw_wpns && array_length(_suit_data.raw_weapons_ids) > 0) {
        _prim_id = string(_suit_data.raw_weapons_ids[0]);
        if (array_length(_suit_data.raw_weapons_ids) > 1) _mel_id = string(_suit_data.raw_weapons_ids[1]);
    } else if (_has_wpns && array_length(_suit_data.weapons) > 0) {
        var _w0 = _suit_data.weapons[0];
        if (is_string(_w0)) _prim_id = _w0;
        else if (is_struct(_w0)) _prim_id = string(variable_struct_get(_w0, "id") ?? (variable_struct_get(_w0, "name") ?? ""));
        if (array_length(_suit_data.weapons) > 1) {
            var _w1 = _suit_data.weapons[1];
            if (is_string(_w1)) _mel_id = _w1;
            else if (is_struct(_w1)) _mel_id = string(variable_struct_get(_w1, "id") ?? (variable_struct_get(_w1, "name") ?? ""));
        }
    }
    if (_prim_id == "" && _has_parts && variable_struct_exists(_suit_data.part_composition, "weapon") && is_struct(_suit_data.part_composition.weapon)) {
        _prim_id = string(variable_struct_get(_suit_data.part_composition.weapon, "id") ?? "");
    }
    if (_mel_id == "") _mel_id = string(variable_struct_get(_suit_data, "melee_wpn_id") ?? "");

    var _p_part_name = "";
    if (_has_parts && variable_struct_exists(_suit_data.part_composition, "weapon") && is_struct(_suit_data.part_composition.weapon)) {
        _p_part_name = string_lower(string(variable_struct_get(_suit_data.part_composition.weapon, "name") ?? ""));
    }
    if (_has_wpns && array_length(_suit_data.weapons) > 0 && is_struct(_suit_data.weapons[0])) {
        var _w0_n = string_lower(string(variable_struct_get(_suit_data.weapons[0], "name") ?? ""));
        if (_w0_n != "") _p_part_name = (_p_part_name != "") ? (_p_part_name + " " + _w0_n) : _w0_n;
    }
    var _m_part_name = "";
    if (_has_wpns && array_length(_suit_data.weapons) > 1 && is_struct(_suit_data.weapons[1])) {
        _m_part_name = string_lower(string(variable_struct_get(_suit_data.weapons[1], "name") ?? ""));
    }

    if (_is_melee_st && _mel_id != "") {
        var _ml = string_lower(_mel_id);
        var _m_spr = -1;
        if (string_pos("beam_saber", _ml) > 0 || string_pos("katana", _ml) > 0 || string_pos("saber", _ml) > 0) _m_spr = spr_wpn_abc_tachyon_katana;
        else if (string_pos("gladius", _ml) > 0 || string_pos("lance", _ml) > 0) _m_spr = spr_wpn_ocl_beam_lance;
        else if (string_pos("cyber_mace", _ml) > 0 || string_pos("mace", _ml) > 0 || string_pos("harpoon", _ml) > 0) _m_spr = spr_wpn_rsc_harpoon_winch;
        else if (string_pos("beam", _m_part_name) > 0 || string_pos("katana", _m_part_name) > 0 || string_pos("saber", _m_part_name) > 0) _m_spr = spr_wpn_abc_tachyon_katana;
        else if (string_pos("gladius", _m_part_name) > 0 || string_pos("lance", _m_part_name) > 0) _m_spr = spr_wpn_ocl_beam_lance;
        else if (string_pos("mace", _m_part_name) > 0 || string_pos("harpoon", _m_part_name) > 0) _m_spr = spr_wpn_rsc_harpoon_winch;
        else _m_spr = spr_wpn_rsc_rock_saw;
        if (sprite_exists(_m_spr)) _res.primary_spr = _m_spr;
    } else if (_prim_id != "") {
        var _pl = string_lower(_prim_id);
        var _r_spr = -1;
        if (string_pos("beam", _pl) > 0 || string_pos("plasma", _pl) > 0 || string_pos("tachyon", _pl) > 0) _r_spr = spr_wpn_ocl_beam_spray;
        else if (string_pos("autocannon", _pl) > 0 || string_pos("cannon", _pl) > 0 || string_pos("rail", _pl) > 0) _r_spr = spr_wpn_tc_cannon_150mm;
        else if (string_pos("kinetic_rifle", _pl) > 0 || string_pos("120mm", _pl) > 0 || string_pos("flechette", _pl) > 0) _r_spr = spr_wpn_rsc_scrap_flechette;
        else if (string_pos("needle", _pl) > 0 || string_pos("pistol", _pl) > 0) _r_spr = spr_wpn_abc_needle_pistol;
        else if (string_pos("beam", _p_part_name) > 0 || string_pos("plasma", _p_part_name) > 0 || string_pos("tachyon", _p_part_name) > 0 || string_pos("laser", _p_part_name) > 0 || string_pos("particle", _p_part_name) > 0) _r_spr = spr_wpn_ocl_beam_spray;
        else if (string_pos("autocannon", _p_part_name) > 0 || string_pos("cannon", _p_part_name) > 0 || string_pos("rail", _p_part_name) > 0) _r_spr = spr_wpn_tc_cannon_150mm;
        else if (string_pos("kinetic_rifle", _p_part_name) > 0 || string_pos("120mm", _p_part_name) > 0 || string_pos("flechette", _p_part_name) > 0 || string_pos("rifle", _p_part_name) > 0) _r_spr = spr_wpn_rsc_scrap_flechette;
        else if (string_pos("needle", _p_part_name) > 0 || string_pos("pistol", _p_part_name) > 0) _r_spr = spr_wpn_abc_needle_pistol;
        else _r_spr = spr_wpn_tc_carbine_90mm;
        if (sprite_exists(_r_spr)) _res.primary_spr = _r_spr;
    }

    if (_res.secondary_spr == -1) {
        var _arm_id = (_has_parts && variable_struct_exists(_suit_data.part_composition, "arms") && is_struct(_suit_data.part_composition.arms)) ? string(_suit_data.part_composition.arms[$ "id"] ?? "") : "";
        var _bp_id  = (_has_parts && variable_struct_exists(_suit_data.part_composition, "backpack") && is_struct(_suit_data.part_composition.backpack)) ? string(_suit_data.part_composition.backpack[$ "id"] ?? "") : "";
        var _leg_id = (_has_parts && variable_struct_exists(_suit_data.part_composition, "legs") && is_struct(_suit_data.part_composition.legs)) ? string(_suit_data.part_composition.legs[$ "id"] ?? "") : "";
        var _aid_l  = string_lower(string(variable_struct_get(_suit_data, "alloy_id") ?? ""));
        var _sec_pick = spr_wpn_tc_tower_shield;
        if (_arm_id == "am_vernier_02" || _bp_id == "bp_vernier_02" || _leg_id == "lg_stratos_02"
            || string_pos("aerosteel", _aid_l) > 0 || string_pos("hyperion", _aid_l) > 0 || string_pos("aerogel", _aid_l) > 0) {
            _sec_pick = spr_wpn_ocl_deflector_wing;
        } else if (_arm_id == "am_brawler_03" || _bp_id == "bp_coolant_03"
            || string_pos("tachyon", _aid_l) > 0 || string_pos("solar_crimson", _aid_l) > 0 || string_pos("damascus", _aid_l) > 0) {
            _sec_pick = spr_wpn_abc_tessen_fan;
        }
        if (sprite_exists(_sec_pick)) _res.secondary_spr = _sec_pick;
    }
    return _res;
}

/// @function scr_resolve_refit_weapon_part(_wid)
/// @description Returns part_composition.weapon struct for Hangar refit primary weapon IDs.
function scr_resolve_refit_weapon_part(_wid) {
    var _w = string(_wid);
    if (_w == "") return undefined;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_builder_primary_weapons")) {
        var _blist = obj_GameManager.get_builder_primary_weapons();
        if (is_array(_blist)) {
            for (var _bi = 0; _bi < array_length(_blist); _bi++) {
                var _bpe = _blist[_bi];
                if (is_struct(_bpe) && string(variable_struct_get(_bpe, "id") ?? "") == _w) {
                    return {
                        id: _bpe.id,
                        name: string(variable_struct_get(_bpe, "name") ?? _w),
                        slot: "weapons",
                        armor: variable_struct_get(_bpe, "armor") ?? 60,
                        mass: variable_struct_get(_bpe, "mass") ?? 8,
                        power_draw: variable_struct_get(_bpe, "power_draw") ?? 2,
                        damage: variable_struct_get(_bpe, "damage") ?? 110,
                        bonus: string(variable_struct_get(_bpe, "bonus") ?? "Standard"),
                        cost_cr: variable_struct_get(_bpe, "cost_cr") ?? 4000
                    };
                }
            }
        }
    } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "inventory")
        && is_struct(obj_GameManager.inventory) && variable_struct_exists(obj_GameManager.inventory, "parts")
        && is_struct(obj_GameManager.inventory.parts) && variable_struct_exists(obj_GameManager.inventory.parts, "weapons")
        && is_array(obj_GameManager.inventory.parts.weapons)) {
        var _wlist = obj_GameManager.inventory.parts.weapons;
        for (var _i = 0; _i < array_length(_wlist); _i++) {
            var _pe = _wlist[_i];
            if (is_struct(_pe) && string(variable_struct_get(_pe, "id") ?? "") == _w) {
                return {
                    id: _pe.id,
                    name: string(variable_struct_get(_pe, "name") ?? _w),
                    slot: "weapons",
                    armor: variable_struct_get(_pe, "armor") ?? 60,
                    mass: variable_struct_get(_pe, "mass") ?? 8,
                    power_draw: variable_struct_get(_pe, "power_draw") ?? 2,
                    damage: variable_struct_get(_pe, "damage") ?? 110,
                    bonus: string(variable_struct_get(_pe, "bonus") ?? "Standard"),
                    cost_cr: variable_struct_get(_pe, "cost_cr") ?? 4000
                };
            }
        }
    }
    if (_w == "wp_starter_mg_90")       return { id: "wp_starter_mg_90",       name: "90mm Machine Gun",       slot: "weapons", armor: 60,  mass: 8,  power_draw: 2,  damage: 110, bonus: "Reliable Kinetic",    cost_cr: 4000 };
    if (_w == "wp_kinetic_rifle")       return { id: "wp_kinetic_rifle",       name: "120mm Battle Rifle",     slot: "weapons", armor: 80,  mass: 10, power_draw: 3,  damage: 150, bonus: "Precision Kinetic",   cost_cr: 8000 };
    if (_w == "wp_heavy_autocannon")    return { id: "wp_heavy_autocannon",    name: "Heavy Autocannon",       slot: "weapons", armor: 100, mass: 14, power_draw: 4,  damage: 195, bonus: "Sustained Fire",      cost_cr: 14000 };
    if (_w == "wp_beam_carbine")        return { id: "wp_beam_carbine",        name: "Particle Beam Carbine",  slot: "weapons", armor: 80,  mass: 9,  power_draw: 10, damage: 245, bonus: "Armor Piercing",      cost_cr: 22000 };
    if (_w == "wp_flak_shotgun")        return { id: "wp_flak_shotgun",        name: "M88 Trench Flak",        slot: "weapons", armor: 95,  mass: 13, power_draw: 4,  damage: 175, bonus: "Close Flak Blast",    cost_cr: 12000 };
    if (_w == "wp_siege_cannon")        return { id: "wp_siege_cannon",        name: "150mm Siege Howitzer",   slot: "weapons", armor: 120, mass: 18, power_draw: 5,  damage: 235, bonus: "Armor-Breaker Shell", cost_cr: 19000 };
    if (_w == "wp_swarm_missiles")      return { id: "wp_swarm_missiles",      name: "Multi-Tube Missile Pod", slot: "weapons", armor: 105, mass: 15, power_draw: 5,  damage: 215, bonus: "Saturation Salvo",    cost_cr: 21000 };
    if (_w == "wp_railgun_03" || _w == "wp_rail_03" || _w == "wp_sol_04") {
        return { id: _w, name: "200mm Hyper Railgun", slot: "weapons", armor: 110, mass: 16, power_draw: 11, damage: 280, bonus: "Hypersonic AP", cost_cr: 26000 };
    }
    if (_w == "wp_tachyon_lance" || _w == "wp_tachyon_05") {
        return { id: _w, name: "Tachyon Hyper Lance", slot: "weapons", armor: 125, mass: 11, power_draw: 13, damage: 340, bonus: "FTL Intercept", cost_cr: 42000 };
    }
    if (_w == "wp_beam_lance")          return { id: "wp_beam_lance",          name: "Plasma Beam Lance",      slot: "weapons", armor: 95,  mass: 11, power_draw: 9,  damage: 260, bonus: "Focused Beam",        cost_cr: 24000 };
    if (_w == "wp_singularity_funnels") return { id: "wp_singularity_funnels", name: "Singularity Funnel Bit", slot: "weapons", armor: 130, mass: 12, power_draw: 14, damage: 350, bonus: "All-Range Bits",      cost_cr: 44000 };
    if (_w == "wp_nova_obliterator")    return { id: "wp_nova_obliterator",    name: "Nova Obliterator Cannon", slot: "weapons", armor: 150, mass: 20, power_draw: 16, damage: 390, bonus: "Era-5 Singularity",  cost_cr: 48000 };
    return undefined;
}

/// @function scr_resolve_refit_melee_part(_wid)
/// @description Returns melee part metadata (mass, power_draw, damage, cost_cr) matching get_builder_melee_weapons().
function scr_resolve_refit_melee_part(_wid) {
    var _w = string(_wid);
    if (_w == "wp_heat_hawk")       return { id: "wp_heat_hawk",       name: "Heat Axe",           slot: "melee", damage: 135, mass: 7,  power_draw: 2, cost_cr: 4000 };
    if (_w == "wp_cyber_mace")      return { id: "wp_cyber_mace",      name: "Cyber Mace",         slot: "melee", damage: 155, mass: 9,  power_draw: 3, cost_cr: 8000 };
    if (_w == "wp_thermal_gladius") return { id: "wp_thermal_gladius", name: "Thermal Gladius",    slot: "melee", damage: 175, mass: 6,  power_draw: 4, cost_cr: 12000 };
    if (_w == "wp_beam_saber")      return { id: "wp_beam_saber",      name: "Beam Saber",         slot: "melee", damage: 210, mass: 5,  power_draw: 6, cost_cr: 16000 };
    if (_w == "wp_ripper_claw")     return { id: "wp_ripper_claw",     name: "Ripper Heat Claw",   slot: "melee", damage: 225, mass: 6,  power_draw: 4, cost_cr: 18000 };
    if (_w == "wp_heavy_axe")       return { id: "wp_heavy_axe",       name: "Colossus Heavy Axe", slot: "melee", damage: 245, mass: 12, power_draw: 5, cost_cr: 21000 };
    if (_w == "wp_beam_lance")      return { id: "wp_beam_lance",      name: "Plasma Beam Lance",  slot: "melee", damage: 265, mass: 8,  power_draw: 7, cost_cr: 24000 };
    return undefined;
}

/// @function scr_resolve_refit_melee_trial_bonus(_mel_id)
/// @description Returns the trial firepower bonus contributed by the equipped melee refit tier.
function scr_resolve_refit_melee_trial_bonus(_mel_id) {
    var _ml = string_lower(string(_mel_id));
    if (_ml == "wp_beam_lance")      return 38;
    if (_ml == "wp_heavy_axe")       return 36;
    if (_ml == "wp_ripper_claw")     return 34;
    if (_ml == "wp_beam_saber")      return 30;
    if (_ml == "wp_thermal_gladius") return 20;
    if (_ml == "wp_cyber_mace")      return 10;
    return 0;
}

/// @function scr_sort_weapon_structs_by_cost(_list)
/// @description Sorts weapon entry structs ascending by cost_cr, then damage, so builder/refit ladders are monotonic.
function scr_sort_weapon_structs_by_cost(_list) {
    var _n = is_array(_list) ? array_length(_list) : 0;
    for (var _i = 0; _i < _n - 1; _i++) {
        var _best = _i;
        var _c_b = is_struct(_list[_best]) ? (variable_struct_get(_list[_best], "cost_cr") ?? 4000) : 4000;
        var _d_b = is_struct(_list[_best]) ? (variable_struct_get(_list[_best], "damage") ?? 0) : 0;
        for (var _j = _i + 1; _j < _n; _j++) {
            var _c_j = is_struct(_list[_j]) ? (variable_struct_get(_list[_j], "cost_cr") ?? 4000) : 4000;
            var _d_j = is_struct(_list[_j]) ? (variable_struct_get(_list[_j], "damage") ?? 0) : 0;
            if (_c_j < _c_b || (_c_j == _c_b && _d_j < _d_b)) {
                _best = _j;
                _c_b = _c_j;
                _d_b = _d_j;
            }
        }
        if (_best != _i) {
            var _tmp = _list[_i];
            _list[_i] = _list[_best];
            _list[_best] = _tmp;
        }
    }
    return _list;
}

/// @function scr_sort_refit_ladder(_ids, _lbls, _is_melee)
/// @description Sorts parallel refit weapon ID and label arrays ascending by cost_cr, then damage.
function scr_sort_refit_ladder(_ids, _lbls, _is_melee = false) {
    var _n = (is_array(_ids) && is_array(_lbls)) ? min(array_length(_ids), array_length(_lbls)) : 0;
    for (var _i = 0; _i < _n - 1; _i++) {
        var _best = _i;
        var _p_b = _is_melee ? scr_resolve_refit_melee_part(_ids[_best]) : scr_resolve_refit_weapon_part(_ids[_best]);
        var _c_b = is_struct(_p_b) ? (variable_struct_get(_p_b, "cost_cr") ?? 4000) : 4000;
        var _d_b = is_struct(_p_b) ? (variable_struct_get(_p_b, "damage") ?? 0) : 0;
        for (var _j = _i + 1; _j < _n; _j++) {
            var _p_j = _is_melee ? scr_resolve_refit_melee_part(_ids[_j]) : scr_resolve_refit_weapon_part(_ids[_j]);
            var _c_j = is_struct(_p_j) ? (variable_struct_get(_p_j, "cost_cr") ?? 4000) : 4000;
            var _d_j = is_struct(_p_j) ? (variable_struct_get(_p_j, "damage") ?? 0) : 0;
            if (_c_j < _c_b || (_c_j == _c_b && _d_j < _d_b)) {
                _best = _j;
                _c_b = _c_j;
                _d_b = _d_j;
            }
        }
        if (_best != _i) {
            var _tmp_id = _ids[_i]; _ids[_i] = _ids[_best]; _ids[_best] = _tmp_id;
            var _tmp_lb = _lbls[_i]; _lbls[_i] = _lbls[_best]; _lbls[_best] = _tmp_lb;
        }
    }
}

/// @function scr_resolve_combat_weapon_entry(_wid, _cw_fallback, _slot_role)
/// @description Maps weapon ID (or fallback part_composition.weapon struct) to a live combat weapon struct.
function scr_resolve_combat_weapon_entry(_wid, _cw_fallback = undefined, _slot_role = "AUTO") {
    var _w = string(_wid);
    if (_w == "wp_starter_mg_90")       return { name: "90mm Machine Gun",       short_name: "90mm MG",      proj_type: "ROTARY_VULCAN",  dmg_type: "KINETIC",      type: "KINETIC", anim_state: "fire_rifle", damage: 55,  range_min: 1, range_max: 3, ap_cost: 2, heat: 10, heat_cost: 10, accuracy: 84 };
    if (_w == "wp_kinetic_rifle")       return { name: "120mm Battle Rifle",     short_name: "120mm Rifle",  proj_type: "KINETIC_CANNON", dmg_type: "KINETIC",      type: "KINETIC", anim_state: "fire_rifle", damage: 75,  range_min: 1, range_max: 4, ap_cost: 2, heat: 12, heat_cost: 12, accuracy: 86 };
    if (_w == "wp_heavy_autocannon")    return { name: "Heavy Autocannon",       short_name: "Autocannon",   proj_type: "KINETIC_CANNON", dmg_type: "KINETIC",      type: "KINETIC", anim_state: "fire_rifle", damage: 98,  range_min: 1, range_max: 4, ap_cost: 2, heat: 14, heat_cost: 14, accuracy: 86 };
    if (_w == "wp_beam_carbine")        return { name: "Beam Carbine",           short_name: "Beam Carbine", proj_type: "BEAM_PULSE",     dmg_type: "ENERGY",       type: "ENERGY",  anim_state: "fire_beam",  damage: 125, range_min: 1, range_max: 5, ap_cost: 2, heat: 15, heat_cost: 15, accuracy: 90 };
    if (_w == "wp_flak_shotgun")        return { name: "12-Gauge Flak Breacher", short_name: "Flak Shotgun", proj_type: "KINETIC_CANNON", dmg_type: "KINETIC",      type: "KINETIC", anim_state: "fire_rifle", damage: 112, range_min: 1, range_max: 2, ap_cost: 2, heat: 11, heat_cost: 11, accuracy: 92 };
    if (_w == "wp_siege_cannon")        return { name: "150mm Siege Howitzer",   short_name: "Siege Cannon", proj_type: "KINETIC_CANNON", dmg_type: "KINETIC",      type: "KINETIC", anim_state: "fire_rifle", damage: 138, range_min: 2, range_max: 5, ap_cost: 2, heat: 18, heat_cost: 18, accuracy: 84 };
    if (_w == "wp_swarm_missiles")      return { name: "Micro-Missile Swarm",    short_name: "Swarm Pods",   proj_type: "MICRO_MISSILE",  dmg_type: "EXPLOSIVE",    type: "ORDNANCE", anim_state: "fire_missiles", damage: 128, range_min: 2, range_max: 5, ap_cost: 2, heat: 16, heat_cost: 16, accuracy: 88 };
    if (_w == "wp_railgun_03" || _w == "wp_rail_03" || _w == "wp_sol_04") {
        return { name: "Hyper-Velocity Railgun", short_name: "HV Railgun", proj_type: "KINETIC_CANNON", dmg_type: "KINETIC", type: "KINETIC", anim_state: "fire_rifle", damage: 175, range_min: 2, range_max: 6, ap_cost: 2, heat: 20, heat_cost: 20, accuracy: 92 };
    }
    if (_w == "wp_tachyon_lance" || _w == "wp_tachyon_05") {
        return { name: "Tachyon Beam Cannon", short_name: "Tachyon Beam", proj_type: "TACHYON_BEAM", dmg_type: "ENERGY", type: "ENERGY", anim_state: "fire_beam", damage: 190, range_min: 1, range_max: 5, ap_cost: 2, heat: 20, heat_cost: 20, accuracy: 94 };
    }
    if (_w == "wp_singularity_funnels") return { name: "Singularity Funnels",    short_name: "Funnels",      proj_type: "BEAM_PULSE",     dmg_type: "ENERGY",       type: "ENERGY",  anim_state: "fire_beam",  damage: 220, range_min: 1, range_max: 6, ap_cost: 2, heat: 18, heat_cost: 18, accuracy: 96 };
    if (_w == "wp_nova_obliterator")    return { name: "Nova Obliterator",       short_name: "Nova Cannon",  proj_type: "TACHYON_BEAM",   dmg_type: "ENERGY",       type: "ENERGY",  anim_state: "fire_beam",  damage: 265, range_min: 1, range_max: 6, ap_cost: 2, heat: 24, heat_cost: 24, accuracy: 95 };
    if (_w == "wp_heat_hawk")           return { name: "Heat Axe",               short_name: "Heat Axe",     proj_type: "MELEE",          dmg_type: "MELEE",        type: "MELEE",   anim_state: "melee",      damage: 65,  range_min: 1, range_max: 1, ap_cost: 2, heat: 8,  heat_cost: 8,  accuracy: 90 };
    if (_w == "wp_cyber_mace")          return { name: "Cybernetic Mace",        short_name: "Cyber Mace",   proj_type: "MELEE",          dmg_type: "MELEE",        type: "MELEE",   anim_state: "melee",      damage: 85,  range_min: 1, range_max: 1, ap_cost: 2, heat: 10, heat_cost: 10, accuracy: 90 };
    if (_w == "wp_thermal_gladius")     return { name: "Thermal Gladius",        short_name: "Gladius",      proj_type: "MELEE",          dmg_type: "MELEE",        type: "MELEE",   anim_state: "melee",      damage: 108, range_min: 1, range_max: 1, ap_cost: 2, heat: 12, heat_cost: 12, accuracy: 92 };
    if (_w == "wp_heavy_axe")           return { name: "Alloy Thermal Cleaver",  short_name: "Heavy Axe",    proj_type: "MELEE",          dmg_type: "MELEE",        type: "MELEE",   anim_state: "melee",      damage: 156, range_min: 1, range_max: 1, ap_cost: 2, heat: 12, heat_cost: 12, accuracy: 92 };
    if (_w == "wp_beam_saber")          return { name: "Beam Saber",             short_name: "Beam Saber",   proj_type: "MELEE",          dmg_type: "ENERGY_MELEE", type: "MELEE",   anim_state: "melee",      damage: 135, range_min: 1, range_max: 1, ap_cost: 2, heat: 14, heat_cost: 14, accuracy: 94 };
    if (_w == "wp_ripper_claw")         return { name: "Pneumatic Ripper Claws", short_name: "Ripper Claw",  proj_type: "MELEE",          dmg_type: "MELEE",        type: "MELEE",   anim_state: "melee",      damage: 148, range_min: 1, range_max: 1, ap_cost: 2, heat: 12, heat_cost: 12, accuracy: 95 };
    if (_w == "wp_beam_lance") {
        if (_slot_role == "PRIMARY" || (_slot_role == "AUTO" && is_struct(_cw_fallback))) {
            return { name: "Plasma Beam Lance", short_name: "Beam Lance", proj_type: "BEAM_PULSE", dmg_type: "ENERGY", type: "ENERGY", anim_state: "fire_beam", damage: 155, range_min: 1, range_max: 4, ap_cost: 2, heat: 16, heat_cost: 16, accuracy: 93 };
        }
        return { name: "Thermal Beam Lance", short_name: "Beam Lance", proj_type: "MELEE", dmg_type: "ENERGY_MELEE", type: "MELEE", anim_state: "melee", damage: 162, range_min: 1, range_max: 2, ap_cost: 2, heat: 15, heat_cost: 15, accuracy: 95 };
    }
    if (string_copy(string_lower(_w), 1, 4) == "sld_") return undefined;
    if (is_struct(_cw_fallback)) {
        var _cw_name = string(variable_struct_get(_cw_fallback, "name") ?? "Custom Ace Cannon");
        var _cw_dmg = max(75, floor((variable_struct_get(_cw_fallback, "damage") ?? 120) * 0.72));
        var _cw_is_beam = (string_pos("Beam", _cw_name) > 0 || string_pos("Plasma", _cw_name) > 0 || string_pos("Laser", _cw_name) > 0);
        var _cw_short = string_length(_cw_name) > 14 ? string_copy(_cw_name, 1, 14) : _cw_name;
        return { name: _cw_name, short_name: _cw_short, proj_type: _cw_is_beam ? "BEAM_PULSE" : "KINETIC_CANNON", dmg_type: _cw_is_beam ? "ENERGY" : "KINETIC", type: _cw_is_beam ? "ENERGY" : "KINETIC", anim_state: _cw_is_beam ? "fire_beam" : "fire_rifle", damage: _cw_dmg, range_min: 1, range_max: _cw_is_beam ? 5 : 4, ap_cost: 2, heat: 14, heat_cost: 14, accuracy: 86 };
    }
    return undefined;
}

/// @function scr_resolve_combat_weapons_list(_raw_wpns, _cw_part, _ensure_melee)
/// @description Converts an array of weapon IDs or structs into live combat weapon structs with part_composition fallback.
function scr_resolve_combat_weapons_list(_raw_wpns, _cw_part = undefined, _ensure_melee = true) {
    var _out = [];
    if (is_array(_raw_wpns) && array_length(_raw_wpns) > 0) {
        for (var _i = 0; _i < array_length(_raw_wpns); _i++) {
            var _w = _raw_wpns[_i];
            if (is_struct(_w)) {
                array_push(_out, _w);
            } else if (is_string(_w)) {
                var _rw = scr_resolve_combat_weapon_entry(_w, (_i == 0) ? _cw_part : undefined, (_i == 0) ? "PRIMARY" : "MELEE");
                if (is_struct(_rw)) array_push(_out, _rw);
            }
        }
    }
    if (array_length(_out) == 0 && is_struct(_cw_part)) {
        var _fb = scr_resolve_combat_weapon_entry(variable_struct_get(_cw_part, "id") ?? "", _cw_part, "PRIMARY");
        if (is_struct(_fb)) array_push(_out, _fb);
    }
    if (_ensure_melee && array_length(_out) > 0) {
        var _has_mel = false;
        for (var _m = 0; _m < array_length(_out); _m++) {
            if ((variable_struct_get(_out[_m], "type") ?? "") == "MELEE") { _has_mel = true; break; }
        }
        if (!_has_mel && is_struct(_cw_part)) {
            array_push(_out, scr_resolve_combat_weapon_entry("wp_heat_hawk"));
        }
    }
    return _out;
}

/// @function scr_refit_missing_mw(_mech, _cur_wid, _nxt_wid, _is_melee)
/// @description Returns extra MW required beyond _mech.power_output to equip _nxt_wid (0 if within budget).
function scr_refit_missing_mw(_mech, _cur_wid, _nxt_wid, _is_melee = false) {
    var _cp = _is_melee ? scr_resolve_refit_melee_part(_cur_wid) : scr_resolve_refit_weapon_part(_cur_wid);
    var _np = _is_melee ? scr_resolve_refit_melee_part(_nxt_wid) : scr_resolve_refit_weapon_part(_nxt_wid);
    var _req = (is_struct(_np) ? (variable_struct_get(_np, "power_draw") ?? 0) : 0) - (is_struct(_cp) ? (variable_struct_get(_cp, "power_draw") ?? 0) : 0);
    if (_req <= 0) return 0;
    var _have = is_struct(_mech) ? (variable_struct_get(_mech, "power_output") ?? 14) : 14;
    return max(0, _req - _have);
}

/// @function scr_sync_mech_refit_fields(_mech, _prev_prim_id, _prev_mel_id)
/// @description Syncs part_composition.weapon, weapon_damage, power_output, weight_tonnes, speed, combat_rating, and weapon_overlay_* after Hangar refit.
function scr_sync_mech_refit_fields(_mech, _prev_prim_id = "", _prev_mel_id = "") {
    if (!is_struct(_mech)) return;
    if (!variable_struct_exists(_mech, "weapons") || !is_array(_mech.weapons) || array_length(_mech.weapons) < 2) return;
    var _w0 = string(_mech.weapons[0]);
    var _w1 = string(_mech.weapons[1]);

    var _old_prim_part = (_prev_prim_id != "") ? scr_resolve_refit_weapon_part(_prev_prim_id) : undefined;
    var _has_pc = (variable_struct_exists(_mech, "part_composition") && is_struct(_mech.part_composition));
    var _old_prim_dmg = is_struct(_old_prim_part)
        ? _old_prim_part.damage
        : ((_has_pc && variable_struct_exists(_mech.part_composition, "weapon") && is_struct(_mech.part_composition.weapon))
            ? (variable_struct_get(_mech.part_composition.weapon, "damage") ?? (variable_struct_get(_mech, "weapon_damage") ?? 110))
            : (variable_struct_get(_mech, "weapon_damage") ?? 110));
    var _old_pwr_draw = is_struct(_old_prim_part) ? (variable_struct_get(_old_prim_part, "power_draw") ?? 2) : 2;
    var _old_mass = is_struct(_old_prim_part) ? (variable_struct_get(_old_prim_part, "mass") ?? 8) : 8;
    var _old_mel_part = (_prev_mel_id != "") ? scr_resolve_refit_melee_part(_prev_mel_id) : undefined;
    var _old_mel_entry = (_prev_mel_id != "") ? scr_resolve_combat_weapon_entry(_prev_mel_id, undefined, "MELEE") : undefined;
    var _old_mel_dmg = is_struct(_old_mel_entry) ? _old_mel_entry.damage : 65;

    var _new_prim_part = scr_resolve_refit_weapon_part(_w0);
    var _new_mel_part  = scr_resolve_refit_melee_part(_w1);
    var _new_mel_entry = scr_resolve_combat_weapon_entry(_w1, undefined, "MELEE");
    var _new_prim_dmg = is_struct(_new_prim_part) ? _new_prim_part.damage : _old_prim_dmg;
    var _new_pwr_draw = is_struct(_new_prim_part) ? (variable_struct_get(_new_prim_part, "power_draw") ?? _old_pwr_draw) : _old_pwr_draw;
    var _new_mass = is_struct(_new_prim_part) ? (variable_struct_get(_new_prim_part, "mass") ?? _old_mass) : _old_mass;
    var _new_mel_dmg = is_struct(_new_mel_entry) ? _new_mel_entry.damage : _old_mel_dmg;
    var _mel_pwr_delta  = (is_struct(_old_mel_part) && is_struct(_new_mel_part)) ? (_old_mel_part.power_draw - _new_mel_part.power_draw) : 0;
    var _mel_mass_delta = (is_struct(_old_mel_part) && is_struct(_new_mel_part)) ? (_new_mel_part.mass - _old_mel_part.mass) : 0;

    if (is_struct(_new_prim_part)) {
        if (_has_pc) {
            _mech.part_composition.weapon = _new_prim_part;
        }
        _mech.weapon_damage = _new_prim_part.damage;
    }
    if (variable_struct_exists(_mech, "primary_wpn_id")) _mech.primary_wpn_id = _w0;
    if (variable_struct_exists(_mech, "melee_wpn_id")) _mech.melee_wpn_id = _w1;

    var _pwr_delta = (_old_pwr_draw - _new_pwr_draw) + _mel_pwr_delta;
    var _mass_delta = (_new_mass - _old_mass) + _mel_mass_delta;
    var _cur_pwr = variable_struct_get(_mech, "power_output") ?? 14;
    _mech.power_output = max(0, _cur_pwr + _pwr_delta);
    var _cur_mass = variable_struct_get(_mech, "weight_tonnes") ?? 75;
    _mech.weight_tonnes = max(20, _cur_mass + _mass_delta);
    var _cur_spd = variable_struct_get(_mech, "speed") ?? 55;
    var _new_spd = _cur_spd;
    if (_has_pc && variable_struct_exists(_mech.part_composition, "legs") && is_struct(_mech.part_composition.legs)
        && variable_struct_exists(_mech.part_composition, "backpack") && is_struct(_mech.part_composition.backpack)) {
        var _lg_b = variable_struct_get(_mech.part_composition.legs, "base_speed") ?? 65;
        var _bp_b = variable_struct_get(_mech.part_composition.backpack, "boost_bonus") ?? 12;
        _new_spd = max(20, floor(_lg_b * (1.0 - (_mech.weight_tonnes / 220.0)))) + _bp_b;
    } else if (_mass_delta != 0) {
        _new_spd = max(20, _cur_spd - round(_mass_delta * 0.4));
    }
    _mech.speed = _new_spd;
    if (variable_struct_exists(_mech, "speed_rating")) _mech.speed_rating = _new_spd;

    var _cur_cr = variable_struct_get(_mech, "combat_rating") ?? 300;
    var _cr_delta = (_new_prim_dmg - _old_prim_dmg) + floor((_new_mel_dmg - _old_mel_dmg) * 0.5) + (_pwr_delta * 3) + floor((_new_spd - _cur_spd) * 0.5);
    _mech.combat_rating = max(50, _cur_cr + _cr_delta);

    _mech.is_player_custom = true;
    _mech.weapon_overlay_primary = "";
    _mech.weapon_overlay_secondary = "";
    var _ov = scr_resolve_equipped_weapon_overlays(_mech, "idle");
    if (_ov.primary_spr != -1 && sprite_exists(_ov.primary_spr)) {
        _mech.weapon_overlay_primary = sprite_get_name(_ov.primary_spr);
    }
    if (_ov.secondary_spr != -1 && sprite_exists(_ov.secondary_spr)) {
        _mech.weapon_overlay_secondary = sprite_get_name(_ov.secondary_spr);
    }
    scr_sync_mech_sd_sprite(_mech);
}

/// @function scr_get_sd_chassis_generation(_suit_data)
/// @description Determines Chassis Generation (1..5) from Chassis Evolution Milestones, Reactor Era, and Forge Level (docs/84).
function scr_get_sd_chassis_generation(_suit_data) {
    var _gen = 1;
    var _forge_lv = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_forge_upgrade_tier"))
        ? obj_GameManager.get_forge_upgrade_tier() : 1;

    var _tr_id = "";
    var _aid = "";
    var _w0 = "";
    if (is_struct(_suit_data)) {
        _aid = string(variable_struct_get(_suit_data, "alloy_id") ?? "");
        var _pc = variable_struct_get(_suit_data, "part_composition");
        if (is_struct(_pc) && variable_struct_exists(_pc, "torso") && is_struct(_pc.torso)) {
            _tr_id = string(variable_struct_get(_pc.torso, "id") ?? "");
        }
        var _wpns = variable_struct_get(_suit_data, "weapons");
        if (is_array(_wpns) && array_length(_wpns) > 0) {
            _w0 = is_struct(_wpns[0]) ? string(variable_struct_get(_wpns[0], "id") ?? "") : string(_wpns[0]);
        } else {
            _w0 = string(variable_struct_get(_suit_data, "primary_wpn_id") ?? "");
        }
    }
    var _reac_era = 1;
    if (_tr_id == "tr_hyperion_02" || _tr_id == "tr_phantom_03") _reac_era = 2;
    else if (_tr_id == "tr_damascus_04" || _tr_id == "tr_sol_05") _reac_era = 3;

    if (scr_research_is_unlocked("tech_evo_mk2_refit") || _reac_era >= 2 || _forge_lv >= 2) _gen = max(_gen, 2);
    if (scr_research_is_unlocked("tech_evo_mk3_modernization") || (_forge_lv >= 3 && _reac_era >= 2)) _gen = max(_gen, 3);
    if (scr_research_is_unlocked("tech_evo_mk4_apex") || (_forge_lv >= 4 && _reac_era >= 3)) _gen = max(_gen, 4);
    if (scr_research_is_unlocked("tech_evo_era5_singularity") || scr_research_is_unlocked("tech_era5_forbidden_gateway")
        || _aid == "alloy_hephaestus_apex" || _w0 == "wp_nova_obliterator" || _w0 == "wp_singularity_funnels") {
        _gen = 5;
    }
    return _gen;
}

/// @function scr_resolve_sd_variant_sprite(_suit_data, _fallback_spr)
/// @description Deterministic strict auto-match SD Gundam G Generation sprite resolver (docs/84 Sec 3).
function scr_resolve_sd_variant_sprite(_suit_data, _fallback_spr = -1) {
    if (!is_struct(_suit_data)) return _fallback_spr;

    var _uid = string_lower(string(variable_struct_get(_suit_data, "id") ?? ""));
    var _cid = string_lower(string(variable_struct_get(_suit_data, "chassis_id") ?? ""));
    if (string_copy(_uid, 1, 5) == "salv_" || _cid == "ironclad" || _cid == "centurion") {
        return _fallback_spr;
    }

    var _lin_idx = variable_struct_get(_suit_data, "lineage_idx");
    if (!is_numeric(_lin_idx)) {
        if (string_pos("colossus", _cid) > 0) _lin_idx = 1;
        else if (string_pos("stratos", _cid) > 0) _lin_idx = 2;
        else _lin_idx = 0;
    }
    _lin_idx = clamp(floor(_lin_idx), 0, 2);
    var _lin_slugs = ["aegis", "colossus", "stratos"];
    var _lin_bases = [spr_ms_pmc_aegis_visor, spr_ms_pmc_colossus_forge, spr_ms_pmc_stratos_vector];
    var _slug = _lin_slugs[_lin_idx];

    // 1. Exotic Alloy Standalone Override
    var _aid = string_lower(string(variable_struct_get(_suit_data, "alloy_id") ?? ""));
    var _ex_spr = -1;
    if (_aid == "alloy_adamantine_carbide") _ex_spr = spr_ms_alloy_adamantine_bastion;
    else if (_aid == "alloy_hyperion_matrix") _ex_spr = spr_ms_alloy_hyperion_volt;
    else if (_aid == "alloy_lunar_aerogel") _ex_spr = spr_ms_alloy_lunar_wraith;
    else if (_aid == "alloy_reactive_damascus") _ex_spr = spr_ms_alloy_damascus_ronin;
    else if (_aid == "alloy_chobham_reactive") _ex_spr = spr_ms_alloy_chobham_paladin;
    else if (_aid == "alloy_solar_crimson") _ex_spr = spr_ms_alloy_solar_valkyrie;
    else if (_aid == "alloy_depleted_actinide") _ex_spr = spr_ms_alloy_actinide_juggernaut;
    else if (_aid == "alloy_tachyon_superalloy") _ex_spr = spr_ms_alloy_tachyon_seraph;
    if (_ex_spr != -1 && sprite_exists(_ex_spr)) return _ex_spr;

    // 2. Chassis Generation (Mk-I..Mk-IV + Era-5)
    var _gen = scr_get_sd_chassis_generation(_suit_data);

    // Extract equipped primary & melee weapon IDs and part IDs
    var _prim = string_lower(string(variable_struct_get(_suit_data, "primary_wpn_id") ?? ""));
    var _mel = string_lower(string(variable_struct_get(_suit_data, "melee_wpn_id") ?? ""));
    var _wpns = variable_struct_get(_suit_data, "weapons");
    if (is_array(_wpns)) {
        if (_prim == "" && array_length(_wpns) > 0) {
            _prim = is_struct(_wpns[0]) ? string_lower(string(variable_struct_get(_wpns[0], "id") ?? "")) : string_lower(string(_wpns[0]));
        }
        if (_mel == "" && array_length(_wpns) > 1) {
            _mel = is_struct(_wpns[1]) ? string_lower(string(variable_struct_get(_wpns[1], "id") ?? "")) : string_lower(string(_wpns[1]));
        }
    }
    var _pc = variable_struct_get(_suit_data, "part_composition");
    var _hd_id = ""; var _tr_id = ""; var _lg_id = ""; var _bp_id = ""; var _am_id = "";
    if (is_struct(_pc)) {
        if (variable_struct_exists(_pc, "head") && is_struct(_pc.head)) _hd_id = string_lower(string(variable_struct_get(_pc.head, "id") ?? ""));
        if (variable_struct_exists(_pc, "torso") && is_struct(_pc.torso)) _tr_id = string_lower(string(variable_struct_get(_pc.torso, "id") ?? ""));
        if (variable_struct_exists(_pc, "legs") && is_struct(_pc.legs)) _lg_id = string_lower(string(variable_struct_get(_pc.legs, "id") ?? ""));
        if (variable_struct_exists(_pc, "backpack") && is_struct(_pc.backpack)) _bp_id = string_lower(string(variable_struct_get(_pc.backpack, "id") ?? ""));
        if (variable_struct_exists(_pc, "arms") && is_struct(_pc.arms)) _am_id = string_lower(string(variable_struct_get(_pc.arms, "id") ?? ""));
        if (_prim == "" && variable_struct_exists(_pc, "weapon") && is_struct(_pc.weapon)) _prim = string_lower(string(variable_struct_get(_pc.weapon, "id") ?? ""));
    }

    var _pick_sd = function(_lin_s, _cands) {
        for (var _i = 0; _i < array_length(_cands); _i++) {
            var _c = _cands[_i];
            var _l_idx = asset_get_index("spr_ms_" + _lin_s + "_" + _c);
            if (_l_idx != -1 && sprite_exists(_l_idx)) return _l_idx;
        }
        for (var _j = 0; _j < array_length(_cands); _j++) {
            var _ca = _cands[_j];
            var _a_idx = asset_get_index("spr_ms_aegis_" + _ca);
            if (_a_idx != -1 && sprite_exists(_a_idx)) return _a_idx;
        }
        return -1;
    };

    var _res_spr = -1;

    // 3. Specialized Weapon Wins First (docs/84 priority order)
    if (string_pos("claw", _mel) > 0 || string_pos("claw", _prim) > 0) {
        if (_lin_idx == 1 && _gen <= 2 && sprite_exists(spr_ms_colossus_mk1_ripper_claw)) {
            _res_spr = spr_ms_colossus_mk1_ripper_claw;
        } else if (_gen >= 4) {
            _res_spr = _pick_sd(_slug, ["mk4_scatter_lord", "mk3_storm_breacher", "mk1_ripper_claw"]);
        } else if (_gen == 3) {
            _res_spr = _pick_sd(_slug, ["mk3_storm_breacher", "mk1_ripper_claw"]);
        } else {
            _res_spr = _pick_sd(_slug, ["mk1_ripper_claw", "breacher"]);
        }
    } else if (string_pos("lance", _mel) > 0 || _mel == "wp_beam_lance" || _prim == "wp_beam_lance" || string_pos("beam_lance", _prim) > 0) {
        var _lsov = (_gen >= 4) ? asset_get_index("spr_ms_" + _slug + "_mk4_sovereign") : -1;
        var _llin = asset_get_index("spr_ms_" + _slug + "_mk2_beam_lancer");
        if (_lsov != -1 && sprite_exists(_lsov)) _res_spr = _lsov;
        else if (_llin != -1 && sprite_exists(_llin)) _res_spr = _llin;
        else if (sprite_exists(spr_ms_colossus_mk2_beam_lancer)) _res_spr = spr_ms_colossus_mk2_beam_lancer;
        else _res_spr = _pick_sd(_slug, (_gen >= 4) ? ["mk4_sovereign"] : ["mk3_tactical_ace"]);
    } else if (string_pos("shotgun", _prim) > 0 || string_pos("breacher", _prim) > 0) {
        var _sg_c = (_gen >= 4) ? ["mk4_scatter_lord", "mk3_storm_breacher", "mk2_riot_enforcer", "mk1_trench_sweeper"]
            : ((_gen == 3) ? ["mk3_storm_breacher", "mk2_riot_enforcer", "mk1_trench_sweeper"]
            : ((_gen == 2) ? ["mk2_riot_enforcer", "mk1_trench_sweeper"] : ["mk1_trench_sweeper", "breacher"]));
        _res_spr = _pick_sd(_slug, _sg_c);
    } else if (string_pos("siege_cannon", _prim) > 0 || string_pos("autocannon", _prim) > 0 || string_pos("howitzer", _prim) > 0 || string_pos("cannon", _prim) > 0) {
        if (_lin_idx == 1 && _gen == 1 && sprite_exists(spr_ms_colossus_mk1_siege_cannon)) {
            _res_spr = spr_ms_colossus_mk1_siege_cannon;
        } else {
            var _art_c = (_gen >= 4) ? ["mk4_hyper_siege", "mk3_siege_battery", "mk2_heavy_cannon", "cannon"]
                : ((_gen == 3) ? ["mk3_siege_battery", "mk2_heavy_cannon", "cannon"]
                : ((_gen == 2) ? ["mk2_heavy_cannon", "cannon"] : ["cannon", "mk1_siege_cannon"]));
            _res_spr = _pick_sd(_slug, _art_c);
        }
    } else if (string_pos("rail", _prim) > 0 || string_pos("sniper", _prim) > 0 || _prim == "wp_sol_04") {
        _res_spr = _pick_sd(_slug, (_gen >= 4) ? ["mk4_spec_ops", "sniper"] : ["sniper"]);
    } else if (string_pos("missile", _prim) > 0 || string_pos("swarm", _prim) > 0 || string_pos("rotary", _prim) > 0 || string_pos("vulcan", _prim) > 0 || string_pos("hydra", _prim) > 0) {
        var _mis_c = (_gen >= 4) ? ["mk4_hyper_siege", "mk3_siege_battery", "mk2_assault"]
            : ((_gen == 3) ? ["mk3_siege_battery", "mk2_assault"]
            : ((_gen == 2) ? ["mk2_assault", "mk2_heavy_cannon"] : ["mk1_trench_sweeper"]));
        _res_spr = _pick_sd(_slug, _mis_c);
    } else if (_prim == "wp_nova_obliterator") {
        _res_spr = _pick_sd(_slug, ["era5_nova_obliterator", "era5_singularity"]);
    } else if (_prim == "wp_singularity_funnels") {
        _res_spr = _pick_sd(_slug, ["era5_singularity", "era5_hephaestus_prime"]);
    } else if (string_pos("beam", _prim) > 0 || string_pos("tachyon", _prim) > 0 || string_pos("volt", _prim) > 0 || string_pos("plasma", _prim) > 0) {
        var _bm_c = (_gen >= 5) ? ["era5_singularity", "mk4_sovereign"]
            : ((_gen == 4) ? ["mk4_sovereign", "mk3_tactical_ace", "volt"]
            : ((_gen == 3) ? ["mk3_tactical_ace", "volt"] : ["volt"]));
        _res_spr = _pick_sd(_slug, _bm_c);
    } else if (_mel == "wp_heavy_axe" || string_pos("glaive", _mel) > 0 || string_pos("halberd", _mel) > 0) {
        var _ax_c = (_gen >= 4) ? ["mk4_sovereign", "mk3_tactical_ace", "breacher"]
            : ((_gen == 3) ? ["mk3_tactical_ace", "breacher"] : ["breacher"]);
        _res_spr = _pick_sd(_slug, _ax_c);
    }

    if (_res_spr != -1 && sprite_exists(_res_spr)) return _res_spr;

    // 4. Standard Rifle/MG Role Branch by Parts, Booster & Era (docs/84)
    var _armor_v = variable_struct_get(_suit_data, "armor_rating") ?? (variable_struct_get(_suit_data, "max_hp") ?? 800);
    var _speed_v = variable_struct_get(_suit_data, "boost_speed") ?? (variable_struct_get(_suit_data, "speed") ?? 55);
    var _is_cmdr = (variable_struct_get(_suit_data, "is_commander_flagship") == true) || (variable_struct_get(_suit_data, "is_custom_ace") == true);

    if (_gen >= 5) {
        if (_lin_idx == 1 && sprite_exists(spr_ms_colossus_era5_titan_singularity)) return spr_ms_colossus_era5_titan_singularity;
        var _e5_c = (_speed_v >= 95 || _lin_idx == 2) ? ["era5_tachyon_mirage", "era5_singularity"] : (_is_cmdr ? ["era5_hephaestus_prime", "era5_singularity"] : ["era5_singularity", "era5_hephaestus_prime"]);
        _res_spr = _pick_sd(_slug, _e5_c);
    } else if (_lg_id == "lg_fortress_03" || _lg_id == "lg_titan_03" || _lg_id == "lg_damascus_05" || _armor_v >= 1220) {
        var _prefer_jugg = (_lg_id == "lg_titan_03" || _armor_v >= 1220);
        var _bas_c = (_gen >= 4) ? ["mk4_hyper_siege", "mk3_heavy_refit", "juggernaut"]
            : ((_gen == 3) ? ["mk3_heavy_refit", "juggernaut", "bastion"]
            : (_prefer_jugg ? ["juggernaut", "mk2_riot_enforcer", "bastion"]
            : ((_gen == 2) ? ["mk2_riot_enforcer", "bastion"] : ["bastion", "juggernaut"])));
        _res_spr = _pick_sd(_slug, _bas_c);
    } else if (_bp_id == "bp_vernier_02" && _lg_id == "lg_stratos_02") {
        var _aer_c = (_gen >= 4) ? ["mk4_phantom_aero", "mk3_high_mobility", "aero"]
            : ((_gen == 3) ? ["mk3_high_mobility", "aero"]
            : ((_gen == 2) ? ["mk2_interceptor", "aero"] : ["aero"]));
        _res_spr = _pick_sd(_slug, _aer_c);
    } else if (_speed_v >= 88 || _lg_id == "lg_stratos_02") {
        var _str_c = (_gen >= 3) ? ["mk3_high_mobility", "striker"]
            : ((_gen == 2) ? ["mk2_interceptor", "striker"] : ["striker"]);
        _res_spr = _pick_sd(_slug, _str_c);
    } else if (_hd_id == "hd_aether_02" || _hd_id == "hd_sniper_03" || _hd_id == "hd_cyclops_03") {
        _res_spr = _pick_sd(_slug, (_gen >= 4) ? ["mk4_spec_ops", "recon"] : ["recon"]);
    } else if (_tr_id == "tr_phantom_03" || _am_id == "am_aerogel_04" || _bp_id == "bp_aerogel_04" || _aid == "alloy_carbon_nanoweave") {
        _res_spr = _pick_sd(_slug, (_gen >= 4) ? ["mk4_spec_ops", "ghost"] : ["ghost"]);
    } else if (_bp_id == "bp_coolant_03" || _bp_id == "bp_plasma_03" || _bp_id == "bp_tachyon_05") {
        _res_spr = _pick_sd(_slug, (_gen >= 3) ? ["mk3_high_mobility", "orbital"] : ["orbital"]);
    } else if (_is_cmdr) {
        var _cmd_c = (_gen >= 4) ? ["mk4_sovereign", "commander"]
            : ((_gen == 3) ? ["mk3_tactical_ace", "commander"]
            : ((_gen == 2) ? ["mk2_officer", "commander"] : ["commander"]));
        _res_spr = _pick_sd(_slug, _cmd_c);
    } else {
        if (_lin_idx == 1) {
            if (_gen >= 4 && sprite_exists(spr_ms_colossus_mk4_hyper_siege)) _res_spr = spr_ms_colossus_mk4_hyper_siege;
            else if (_gen >= 3 && sprite_exists(spr_ms_colossus_mk3_heavy_refit)) _res_spr = spr_ms_colossus_mk3_heavy_refit;
            else if (_gen == 2 && sprite_exists(spr_ms_colossus_mk2_assault)) _res_spr = spr_ms_colossus_mk2_assault;
            else _res_spr = spr_ms_pmc_colossus_forge;
        } else if (_lin_idx == 2) {
            _res_spr = _pick_sd("stratos", (_gen >= 4) ? ["mk4_phantom_aero"] : ((_gen == 3) ? ["mk3_high_mobility"] : ((_gen == 2) ? ["mk2_interceptor"] : [])));
            if (_res_spr == -1) _res_spr = spr_ms_pmc_stratos_vector;
        } else {
            if (_gen >= 4) _res_spr = spr_ms_aegis_mk4_sovereign;
            else if (_gen == 3) _res_spr = spr_ms_aegis_mk3_heavy_refit;
            else if (_gen == 2) _res_spr = spr_ms_aegis_mk2_assault;
            else _res_spr = spr_ms_pmc_aegis_visor;
        }
    }

    if (_res_spr != -1 && sprite_exists(_res_spr)) return _res_spr;
    return (_fallback_spr != -1 && sprite_exists(_fallback_spr)) ? _fallback_spr : _lin_bases[_lin_idx];
}

/// @function scr_sync_mech_sd_sprite(_mech)
/// @description Updates a player mech's sprite_asset and chassis_gen to its deterministic SD evolution sprite.
function scr_sync_mech_sd_sprite(_mech) {
    if (!is_struct(_mech)) return;
    var _cur_spr = variable_struct_get(_mech, "sprite_asset") ?? -1;
    var _resolved = scr_resolve_sd_variant_sprite(_mech, _cur_spr);
    if (_resolved != -1 && sprite_exists(_resolved)) {
        _mech.sprite_asset = _resolved;
    }
    _mech.chassis_gen = scr_get_sd_chassis_generation(_mech);
}

/// @function scr_draw_alloy_and_tier_overlays(_suit_data, _draw_x, _draw_y, _scale, _facing, _state, _draw_angle, _tint, _u_alpha, _is_back)
/// @description Draws spr_alloy_accents and spr_alloy_tier_crests aligned to 160x160 origin=9 (80,145).
function scr_draw_alloy_and_tier_overlays(_suit_data, _draw_x, _draw_y, _scale, _facing, _state, _draw_angle, _tint, _u_alpha = 1.0, _is_back = false) {
    // Disabled floating 160x160 sticker overlays (spr_alloy_accents / spr_alloy_tier_crests)
    // because they misalign over bespoke 1980s cel-anime silhouettes; alloy tinting handles finish cleanly.
    var _skip_sticker_ov = true;
    if (_skip_sticker_ov) return;
    if (_is_back || !is_struct(_suit_data)) return;
    if (_state == "destroyed" || _state == "defeat") return;
    var _has_alloy = variable_struct_exists(_suit_data, "alloy_id") && is_string(_suit_data.alloy_id) && _suit_data.alloy_id != "";
    var _has_grade = variable_struct_exists(_suit_data, "quality_grade") && is_string(_suit_data.quality_grade) && _suit_data.quality_grade != "";
    var _is_pc = (variable_struct_get(_suit_data, "is_player_custom") ?? false) || variable_struct_exists(_suit_data, "part_composition");
    if (!_has_alloy && !_has_grade && !_is_pc) return;

    if (_has_alloy && sprite_exists(spr_alloy_accents)) {
        var _acc_raw = _suit_data[$ "alloy_accent_idx"];
        var _acc_idx = is_numeric(_acc_raw) ? _acc_raw : scr_resolve_alloy_accent_index(_suit_data.alloy_id);
        _acc_idx = clamp(_acc_idx, 0, max(0, sprite_get_number(spr_alloy_accents) - 1));
        var _acc_blend = (_tint != c_white) ? merge_color(c_white, _tint, 0.25) : c_white;
        draw_sprite_ext(spr_alloy_accents, _acc_idx, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, _acc_blend, _u_alpha);
    }
    if (_has_grade && sprite_exists(spr_alloy_tier_crests)) {
        var _cr_raw = _suit_data[$ "tier_crest_idx"];
        var _cr_idx = is_numeric(_cr_raw) ? _cr_raw : scr_resolve_quality_crest_index(_suit_data.quality_grade);
        if (is_numeric(_cr_idx) && _cr_idx >= 0) {
            _cr_idx = clamp(_cr_idx, 0, max(0, sprite_get_number(spr_alloy_tier_crests) - 1));
            draw_sprite_ext(spr_alloy_tier_crests, _cr_idx, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, c_white, _u_alpha);
        }
    }
}

/// @function scr_draw_custom_mobile_suit(_suit_data, _x, _y, _scale, _facing, _state, _subimg_override, _custom_blend, _perspective)
/// @description Multi-pass depth-sorted composite renderer for player-forged custom mobile suits with metallurgy alloy finishes.
function scr_has_modular_paperdoll_parts(_suit_data, _base_spr) {
    // Document 79 v3.0.0: Retired 8-piece chopped paper-doll override in favor of
    // solid zero-seam GBA SRW OG2 SD base sprites (B-027) so zero Rayman gaps occur.
    return false;
}

function scr_draw_modular_paperdoll_mech(_suit_data, _x, _y, _scale, _facing, _state, _draw_angle, _tint, _u_alpha = 1.0, _armed_preview = false) {
    // Document 79 (A-126 + B-024): 8-Layer GBA SRW Unarmed-Idle -> Draw-Weapon-on-Attack Paper-Doll
    var _p_bp = spr_part_bp_std_01;
    var _p_ab = spr_part_am_vanguard_back;
    var _p_sl = spr_part_sld_buckler_01;
    var _p_lg = spr_part_lg_vanguard_01;
    var _p_tr = spr_part_tr_aegis_03;
    var _p_hd = spr_part_hd_vanguard_01;
    var _p_af = spr_part_am_vanguard_front;
    var _p_mg = spr_part_wpn_mg_90;
    var _p_rf = spr_part_wpn_rifle_120;

    // Soften alloy tint over neutral-grey B-024 cel plates so colors read vibrant and never murky
    var _armor_col = (_tint == c_white) ? c_white : merge_color(c_white, _tint, 0.72);
    // Giant steel mecha stand rock-solid in idle -- ZERO squishy breathing bob!
    var _bob = 0;
    var _body_ang = _draw_angle;
    var _body_ox = 0;
    var _body_oy = 0;
    var _sh_ox = 0;
    var _sh_oy = 0;
    var _sh_ang = 0;
    var _arm_ox = 0;
    var _arm_oy = 0;
    var _arm_ang = 0;
    var _show_wpn = _armed_preview;

    var _st = string_lower(string(_state));
    if (_st == "evade" || _st == "dodge" || _st == "boost" || _st == "entry_flight") {
        _body_ang += (-12 * _facing);
        _body_ox -= 4 * _facing * _scale;
        _body_oy -= 4 * _scale;
        _bob = 0;
        // Cyan vernier afterimage ghost behind evade/flight
        draw_sprite_ext(_p_tr, 0, _x - (16 * _facing * _scale), _y + _body_oy, _scale * _facing, _scale, _body_ang, make_color_rgb(90, 235, 255), 0.28 * _u_alpha);
    } else if (_st == "guard" || _st == "block") {
        _sh_ox = 14 * _facing * _scale;
        _sh_oy = -4 * _scale;
        _sh_ang = 10 * _facing;
        _arm_ox = -6 * _facing * _scale;
        _bob = 0;
    } else if (string_pos("fire", _st) > 0 || _st == "melee" || _st == "attack_ace" || _st == "_attack_ace") {
        _show_wpn = true;
        var _rec = sin(current_time * 0.05) * 3.0 * _scale;
        _arm_ox = -_rec * _facing;
        _arm_ang = (_st == "melee" || _st == "attack_ace" || _st == "_attack_ace") ? (-18 * _facing) : (4 * _facing);
        _bob = 0;
    } else if (_st == "hit" || _st == "hit_kinetic" || _st == "damaged") {
        _body_ang += (-9 * _facing);
        _body_ox -= 5 * _facing * _scale;
        _bob = 0;
    }

    // Select Layer 7 Weapon Sprite based on equipped primary weapon
    var _wpn_spr = _p_mg;
    if (is_struct(_suit_data)) {
        var _pw = string_lower(string(variable_struct_get(_suit_data, "primary_weapon") ?? ""));
        if (string_pos("rifle", _pw) > 0 || string_pos("sniper", _pw) > 0 || string_pos("rail", _pw) > 0 || string_pos("beam", _pw) > 0 || string_pos("cannon", _pw) > 0) {
            if (_p_rf != -1 && sprite_exists(_p_rf)) _wpn_spr = _p_rf;
        }
    }

    var _bx = _x + _body_ox;
    var _by = _y + _body_oy;

    // Layer 1: Booster / Backpack
    draw_sprite_ext(_p_bp, 0, _bx, _by + _bob, _scale * _facing, _scale, _body_ang, _armor_col, _u_alpha);
    // Layer 2: Back Arm (Left Arm)
    draw_sprite_ext(_p_ab, 0, _bx + _sh_ox * 0.5, _by + _bob + _sh_oy * 0.5, _scale * _facing, _scale, _body_ang + _sh_ang * 0.5, _armor_col, _u_alpha);
    // Layer 3: Shield (Buckler on Back Arm)
    if (_p_sl != -1 && sprite_exists(_p_sl)) {
        draw_sprite_ext(_p_sl, 0, _bx + _sh_ox, _by + _bob + _sh_oy, _scale * _facing, _scale, _body_ang + _sh_ang, _armor_col, _u_alpha);
    }
    // Layer 4: Legs & Pelvis (grounded at origin 80,145)
    draw_sprite_ext(_p_lg, 0, _bx, _by, _scale * _facing, _scale, _body_ang * 0.35, _armor_col, _u_alpha);
    // Layer 5: Torso / Core
    draw_sprite_ext(_p_tr, 0, _bx, _by, _scale * _facing, _scale, _body_ang, _armor_col, _u_alpha);
    // Mechanical neck collar behind head so zero Rayman gap ever appears
    draw_set_color(make_color_rgb(28, 24, 26));
    draw_set_alpha(_u_alpha);
    draw_rectangle(_bx - (6 * _scale), _by - (97 * _scale), _bx + (6 * _scale), _by - (86 * _scale), false);
    draw_set_alpha(1.0);
    // Layer 6: Head (seated +4px firmly into torso neck collar -- zero floating gap!)
    draw_sprite_ext(_p_hd, 0, _bx, _by + (4 * _scale), _scale * _facing, _scale, _body_ang, _armor_col, _u_alpha);
    // Layer 7: Equipped Weapon (Drawn ONLY on attack / armed preview -- GBA SRW Unarmed-Idle!)
    if (_show_wpn && _wpn_spr != -1 && sprite_exists(_wpn_spr)) {
        draw_sprite_ext(_wpn_spr, 0, _bx + _arm_ox, _by + _bob + _arm_oy, _scale * _facing, _scale, _body_ang + _arm_ang, c_white, _u_alpha);
    }
    // Layer 8: Front Arm (Right Shoulder + Forearm)
    draw_sprite_ext(_p_af, 0, _bx + _arm_ox, _by + _bob + _arm_oy, _scale * _facing, _scale, _body_ang + _arm_ang, _armor_col, _u_alpha);
}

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
    var _has_explicit_alloy = false;
    var _weapon_type = "KINETIC_CANNON";

    if (is_struct(_suit_data)) {
        _suit_id_str = variable_struct_get(_suit_data, "id") ?? (variable_struct_get(_suit_data, "mech_type") ?? "custom_biped");
        _chassis_type = variable_struct_get(_suit_data, "move_type") ?? (variable_struct_get(_suit_data, "chassis_type") ?? "biped");
        _components = variable_struct_get(_suit_data, "components");
        var _exp_al = variable_struct_get(_suit_data, "alloy_id");
        if (is_string(_exp_al) && _exp_al != "") {
            _torso_alloy = _exp_al;
            _has_explicit_alloy = true;
        }
        if (variable_struct_exists(_suit_data, "weapons") && is_array(_suit_data.weapons) && array_length(_suit_data.weapons) > 0) {
            var _w0_c = _suit_data.weapons[0];
            if (is_struct(_w0_c)) _weapon_type = variable_struct_get(_w0_c, "proj_type") ?? _weapon_type;
        }
    } else if (is_string(_suit_data)) {
        _suit_id_str = _suit_data;
        if (string_pos("hover", _suit_data) > 0 || string_pos("sniper", _suit_data) > 0) _chassis_type = "hover";
        else if (string_pos("tread", _suit_data) > 0 || string_pos("artillery", _suit_data) > 0 || string_pos("brawler", _suit_data) > 0) _chassis_type = "tread";
        else if (string_pos("aero", _suit_data) > 0 || string_pos("interceptor", _suit_data) > 0 || string_pos("striker", _suit_data) > 0) _chassis_type = "aero";
        else _chassis_type = "biped";
    }

    // Heuristics for player prototype blueprints (preserve explicit alloy_id if set!)
    if (!_has_explicit_alloy) {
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
    }

    // 2. Resolve Sintered Metallurgy Alloy Colors (supports canonical + AL-* procedural alloys)
    var _primary_color = c_white;
    var _sig_glow = make_color_rgb(255, 140, 40);
    if (is_string(_torso_alloy)) {
        _primary_color = scr_get_alloy_procedural_color(_torso_alloy);
        if (_torso_alloy == "alloy_hyperion_matrix") _sig_glow = make_color_rgb(0, 240, 255);
        else if (_torso_alloy == "alloy_aerosteel_flux") _sig_glow = make_color_rgb(180, 255, 100);
        else if (_torso_alloy == "alloy_adamantine_carbide") _sig_glow = make_color_rgb(255, 60, 40);
        else if (_torso_alloy == "alloy_tachyon_superalloy") _sig_glow = make_color_rgb(120, 255, 255);
    }
    if (is_struct(_suit_data) && variable_struct_exists(_suit_data, "custom_paint_color") && _suit_data.custom_paint_color != -1 && _suit_data.custom_paint_color != c_white && _custom_blend == c_white) {
        _primary_color = merge_color(_primary_color, _suit_data.custom_paint_color, 0.65);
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

    var _c_ov = scr_resolve_equipped_weapon_overlays(_suit_data, _state);
    if (!_is_back && _state != "destroyed" && _state != "defeat" && _c_ov.secondary_spr != -1) {
        var _c_sec_sub = _sub % max(1, sprite_get_number(_c_ov.secondary_spr));
        draw_sprite_ext(_c_ov.secondary_spr, _c_sec_sub, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, c_white, 1.0);
    }

    // 7. Pass 1: Render Base Chassis Frame with Metallurgy Alloy Tint (A-126 Modular Paper-Doll when available)
    if (!_is_back && _state != "destroyed" && _state != "defeat" && scr_has_modular_paperdoll_parts(_suit_data, _base_spr)) {
        scr_draw_modular_paperdoll_mech(_suit_data, _draw_x, _draw_y, _scale, _facing, _state, _draw_angle, _primary_color, 1.0, false);
    } else if (sprite_exists(_base_spr)) {
        draw_sprite_ext(_base_spr, _sub, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, _primary_color, 1.0);
    }

    // 7b. Pass 1b: Alloy Silhouette Accents, Quality Tier Crests & Equipped Weapon Overlay
    var _ov_suit = is_struct(_suit_data) ? _suit_data : { alloy_id: _torso_alloy, is_player_custom: true };
    scr_draw_alloy_and_tier_overlays(_ov_suit, _draw_x, _draw_y, _scale, _facing, _state, _draw_angle, _primary_color, 1.0, _is_back);
    var _c_base_nm = sprite_exists(_base_spr) ? string_lower(sprite_get_name(_base_spr)) : "";
    var _c_unarmed_sock = (string_pos("spr_ms_custom_", _c_base_nm) > 0);
    if (!_is_back && _c_unarmed_sock && _state != "destroyed" && _state != "defeat" && _state != "hit" && _c_ov.primary_spr != -1) {
        var _c_pr_sub = _sub % max(1, sprite_get_number(_c_ov.primary_spr));
        draw_sprite_ext(_c_ov.primary_spr, _c_pr_sub, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, c_white, 1.0);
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

/// @function scr_is_sd_variant_sprite(_spr_or_name)
/// @description Returns true for 1-pose SD Gundam G Generation variant sprites (spr_ms_{aegis,colossus,stratos,alloy}_*).
function scr_is_sd_variant_sprite(_spr_or_name) {
    var _n = "";
    if (is_string(_spr_or_name)) {
        _n = string_lower(_spr_or_name);
    } else if (is_numeric(_spr_or_name) && _spr_or_name != -1 && sprite_exists(_spr_or_name)) {
        _n = string_lower(sprite_get_name(_spr_or_name));
    }
    if (_n == "") return false;
    return (string_copy(_n, 1, 13) == "spr_ms_aegis_"
         || string_copy(_n, 1, 16) == "spr_ms_colossus_"
         || string_copy(_n, 1, 15) == "spr_ms_stratos_"
         || string_copy(_n, 1, 13) == "spr_ms_alloy_");
}

/// @function scr_is_sd_pmc_lineage_sprite(_spr_or_name)
/// @description Returns true for B-027 SD PMC starter lineage sprites (spr_ms_pmc_{aegis_visor,colossus_forge,stratos_vector}*).
function scr_is_sd_pmc_lineage_sprite(_spr_or_name) {
    var _n = "";
    if (is_string(_spr_or_name)) {
        _n = string_lower(_spr_or_name);
    } else if (is_numeric(_spr_or_name) && _spr_or_name != -1 && sprite_exists(_spr_or_name)) {
        _n = string_lower(sprite_get_name(_spr_or_name));
    }
    if (_n == "") return false;
    return (string_copy(_n, 1, 22) == "spr_ms_pmc_aegis_visor"
         || string_copy(_n, 1, 25) == "spr_ms_pmc_colossus_forge"
         || string_copy(_n, 1, 25) == "spr_ms_pmc_stratos_vector");
}

/// @function scr_get_sd_pmc_idle_base_sprite(_spr_or_name)
/// @description Returns the canonical B-027 SD idle base sprite for a PMC starter lineage sprite.
function scr_get_sd_pmc_idle_base_sprite(_spr_or_name) {
    var _n = "";
    if (is_string(_spr_or_name)) {
        _n = string_lower(_spr_or_name);
    } else if (is_numeric(_spr_or_name) && _spr_or_name != -1 && sprite_exists(_spr_or_name)) {
        _n = string_lower(sprite_get_name(_spr_or_name));
    }
    if (string_copy(_n, 1, 25) == "spr_ms_pmc_colossus_forge") return spr_ms_pmc_colossus_forge;
    if (string_copy(_n, 1, 25) == "spr_ms_pmc_stratos_vector") return spr_ms_pmc_stratos_vector;
    return spr_ms_pmc_aegis_visor;
}

/// @function scr_is_b028_unupgraded_pmc_state(_state, _is_back)
/// @description Returns true for PMC B-028 poses still on tall 5-head strips (hold SD idle + engine FX until B-028 lands).
function scr_is_b028_unupgraded_pmc_state(_state, _is_back = false) {
    if (_is_back) return true;
    var _st = string_lower(string(_state));
    return (_st == "hit_kinetic" || _st == "hit" || _st == "damaged" || _st == "crippled"
         || _st == "entry_charge" || _st == "entry_flight"
         || _st == "attack_ace" || _st == "_attack_ace" || _st == "fire_signature"
         || _st == "boost" || _st == "sprint" || _st == "walk"
         || _st == "destroyed" || _st == "defeat");
}

/// @function scr_ms_resolve_pmc_sprite_base(_suit_id, _suit_id_str, _prefix)
function scr_ms_resolve_pmc_sprite_base(_suit_id, _suit_id_str, _prefix) {
    var _mt = is_struct(_suit_id) ? string_lower(string(variable_struct_get(_suit_id, "mech_type") ?? _suit_id_str)) : string_lower(_suit_id_str);
    var _px = string_lower(_prefix);
    if (string_pos("aegis", _px) > 0 || string_pos("aegis", _mt) > 0 || _mt == "pmc_01" || _mt == "custom_biped" || _mt == "vanguard_heavy" || _mt == "bp_player_vanguard_heavy") {
        return "spr_ms_pmc_aegis_visor";
    }
    if (string_pos("colossus", _px) > 0 || string_pos("colossus", _mt) > 0 || _mt == "pmc_02" || _mt == "custom_tread" || _mt == "scrapper_brawler" || _mt == "bp_player_scrapper_brawler") {
        return "spr_ms_pmc_colossus_forge";
    }
    if (string_pos("stratos", _px) > 0 || string_pos("stratos", _mt) > 0 || _mt == "pmc_03" || _mt == "custom_aero" || _mt == "stratos_interceptor" || _mt == "bp_player_stratos_interceptor") {
        return "spr_ms_pmc_stratos_vector";
    }
    return "";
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
    var _is_player_loadout = false;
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
        var _has_pc_parts = variable_struct_exists(_suit_id, "part_composition") && is_struct(_suit_id.part_composition);
        var _has_pc_alloy = variable_struct_exists(_suit_id, "alloy_id") && is_string(_suit_id.alloy_id) && _suit_id.alloy_id != "";
        _is_player_loadout = (variable_struct_get(_suit_id, "is_player_custom") ?? false)
            || (_has_pc_parts && _has_pc_alloy)
            || string_pos("mech_uni_", _suit_id_str) > 0
            || string_pos("ms_salvager", _suit_id_str) > 0;
        var _is_factory_p = (variable_struct_get(_suit_id, "paint_id") == "paint_factory") || (variable_struct_get(_suit_id, "use_factory_paint") == true);
        if (_is_factory_p) {
            _tint = c_white;
        } else if (_tint == c_white && (_is_player_loadout || _has_pc_alloy) && !(variable_struct_get(_suit_id, "is_starter_frame") ?? false)) {
            var _sp_col = variable_struct_get(_suit_id, "custom_paint_color") ?? -1;
            if (_sp_col != -1 && _sp_col != c_white) {
                _tint = _sp_col;
            } else if (_has_pc_alloy) {
                _tint = scr_get_alloy_procedural_color(_suit_id.alloy_id);
            }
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

    var _has_explicit_sd = (_spr != -1 && sprite_exists(_spr) && scr_is_sd_variant_sprite(_spr));

    // Modular Custom Mechs routing if designated without a static sprite asset
    if (_is_modular_socket_only) {
        scr_draw_custom_mobile_suit(_suit_id, _x, _y, _scale, _facing, _state, _subimg_override, _custom_blend, _perspective);
        return;
    }

    // 2. Authoritative Central Database Sprite Resolution (Never overwrite explicit SD variants!)
    var _db_spr = _has_explicit_sd ? -1 : scr_ms_db_get_unit_sprite(_suit_id, _state, _perspective);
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
        } else if (string_pos("kage", _lower_id) > 0 || string_pos("shinobi", _lower_id) > 0 || string_pos("phantom", _lower_id) > 0 || string_pos("null07", _lower_id) > 0 || string_pos("specter", _lower_id) > 0 || string_pos("infiltrator", _lower_id) > 0 || string_pos("shadow", _lower_id) > 0 || string_pos("raven", _lower_id) > 0) {
            _spr = spr_ms_kage_idle;
        } else if (string_pos("mirage", _lower_id) > 0 || string_pos("solarion", _lower_id) > 0) {
            _spr = spr_ms_zephyr_idle;
        } else if (string_pos("hellion", _lower_id) > 0 || string_pos("leviathan", _lower_id) > 0) {
            _spr = spr_ms_iron_reaver_idle;
        } else if (string_pos("colossus", _lower_id) > 0) {
            _spr = spr_ms_pmc_colossus_forge;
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

    var _is_sd_pmc_hold = (_spr != -1 && sprite_exists(_spr) && scr_is_sd_pmc_lineage_sprite(_spr) && scr_is_b028_unupgraded_pmc_state(_state, _is_back));
    if (_is_sd_pmc_hold) {
        _spr = scr_get_sd_pmc_idle_base_sprite(_spr);
        _from_db = false;
    }

    // 4. Perspective Resolution (Back View - Only needed for non-DB fallback)
    var _spr_name = sprite_get_name(_spr);
    if (!_from_db && _is_back) {
        if (!_has_explicit_sd && !_is_sd_pmc_hold) {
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
    }

    // 5. Action State Resolution (ALWAYS run so DB units resolve _fire / _hit_kinetic / _attack_melee strips!)
    if (_state != "idle" && !_is_sd_pmc_hold) {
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
            "_entry_flight", "_entry_charge",
            "_guard", "_evade", "_hit_kinetic", "_damage_kinetic", "_hit", "_boost", "_sprint", "_walk", "_destroyed", "_defeat", "_crippled"
        ];
        for (var _si = 0; _si < array_length(_strip_sufs); _si++) {
            var _sf = _strip_sufs[_si];
            var _sl = string_length(_sf);
            if (string_length(_prefix) > _sl && string_copy(_prefix, string_length(_prefix) - _sl + 1, _sl) == _sf) {
                _prefix = string_copy(_prefix, 1, string_length(_prefix) - _sl);
                break;
            }
        }

            // Heroic Ace Signature Attack (_attack_ace / _fire_signature -> PMC lineage alias -> melee/fire fallback)
            if (_state == "attack_ace" || _state == "_attack_ace") {
                var _ace_direct = ["_attack_ace", "_fire_signature"];
                for (var _adi = 0; _adi < array_length(_ace_direct); _adi++) {
                    var _ad_cand = asset_get_index(_prefix + _ace_direct[_adi]);
                    if (_ad_cand != -1 && sprite_exists(_ad_cand)) {
                        _action_spr = _ad_cand;
                        break;
                    }
                }
                if (_action_spr == -1 && !_has_explicit_sd) {
                    var _pmc_ace_base = scr_ms_resolve_pmc_sprite_base(_suit_id, _suit_id_str, _prefix);
                    if (_pmc_ace_base != "") {
                        for (var _api = 0; _api < array_length(_ace_direct); _api++) {
                            var _pmc_ace_cand = asset_get_index(_pmc_ace_base + _ace_direct[_api]);
                            if (_pmc_ace_cand != -1 && sprite_exists(_pmc_ace_cand)) {
                                _action_spr = _pmc_ace_cand;
                                break;
                            }
                        }
                    }
                }
                if (_action_spr == -1 && !_has_explicit_sd) {
                    var _ace_chain = ["_attack_melee", "_attack_saber", "_attack_blade", "_fire", "_fire_beam", "_fire_rifle"];
                    for (var _aci = 0; _aci < array_length(_ace_chain); _aci++) {
                        var _ac_cand = asset_get_index(_prefix + _ace_chain[_aci]);
                        if (_ac_cand != -1 && sprite_exists(_ac_cand)) {
                            _action_spr = _ac_cand;
                            break;
                        }
                    }
                }
            }
            // Firing actions
            else if (string_pos("fire", _state) > 0) {
                if (_state == "fire_signature") {
                    var _fsig = asset_get_index(_prefix + "_fire_signature");
                    if ((_fsig == -1 || !sprite_exists(_fsig)) && !_has_explicit_sd) {
                        var _pmc_fsig_base = scr_ms_resolve_pmc_sprite_base(_suit_id, _suit_id_str, _prefix);
                        if (_pmc_fsig_base != "") _fsig = asset_get_index(_pmc_fsig_base + "_fire_signature");
                    }
                    if (_fsig != -1 && sprite_exists(_fsig)) _action_spr = _fsig;
                } else if (_state == "fire_chaingun") {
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
            // Guard / Block & Evade / Dodge actions (including PMC lineage alias resolution)
            else if (_state == "guard" || _state == "block" || _state == "evade" || _state == "dodge") {
                var _is_guard_s = (_state == "guard" || _state == "block");
                var _act_sufs = _is_guard_s ? ["_guard", "_hit_kinetic", "_hit"] : ["_evade", "_boost", "_sprint"];
                for (var _gei = 0; _gei < array_length(_act_sufs); _gei++) {
                    var _ge_cand = asset_get_index(_prefix + _act_sufs[_gei]);
                    if (_ge_cand != -1 && sprite_exists(_ge_cand)) {
                        _action_spr = _ge_cand;
                        break;
                    }
                }
                if (_action_spr == -1 && !_has_explicit_sd) {
                    var _pmc_ge_base = scr_ms_resolve_pmc_sprite_base(_suit_id, _suit_id_str, _prefix);
                    if (_pmc_ge_base != "") {
                        var _pmc_ge_cand = asset_get_index(_pmc_ge_base + (_is_guard_s ? "_guard" : "_evade"));
                        if (_pmc_ge_cand != -1 && sprite_exists(_pmc_ge_cand)) {
                            _action_spr = _pmc_ge_cand;
                        }
                    }
                }
            }
            // Entry Flight / Entry Charge (with PMC lineage alias + boost/walk fallback)
            else if (_state == "entry_flight" || _state == "entry_charge") {
                var _ent_sufs = (_state == "entry_flight") ? ["_entry_flight", "_boost", "_sprint", "_walk"] : ["_entry_charge", "_walk", "_boost", "_sprint"];
                for (var _eni = 0; _eni < array_length(_ent_sufs); _eni++) {
                    var _en_cand = asset_get_index(_prefix + _ent_sufs[_eni]);
                    if (_en_cand != -1 && sprite_exists(_en_cand)) {
                        _action_spr = _en_cand;
                        break;
                    }
                }
                if (_action_spr == -1 && !_has_explicit_sd) {
                    var _pmc_en_base = scr_ms_resolve_pmc_sprite_base(_suit_id, _suit_id_str, _prefix);
                    if (_pmc_en_base != "") {
                        for (var _pei = 0; _pei < array_length(_ent_sufs); _pei++) {
                            var _pmc_en_cand = asset_get_index(_pmc_en_base + _ent_sufs[_pei]);
                            if (_pmc_en_cand != -1 && sprite_exists(_pmc_en_cand)) {
                                _action_spr = _pmc_en_cand;
                                break;
                            }
                        }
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
            // Damaged / Crippled / Hit (prioritize kinetic hit strips before static damaged idles!)
            else if (_state == "crippled" || _state == "damaged" || _state == "hit" || _state == "hit_kinetic") {
                var _d_cand = -1;
                if (_state == "crippled") {
                    var _crip_chain = ["_crippled_idle", "_idle_critical", "_idle_damaged", "_crippled", "_hit_kinetic", "_hit", "_defeat"];
                    for (var _cci = 0; _cci < array_length(_crip_chain); _cci++) {
                        var _cc_try = asset_get_index(_prefix + _crip_chain[_cci]);
                        if (_cc_try != -1 && sprite_exists(_cc_try)) {
                            _d_cand = _cc_try;
                            break;
                        }
                    }
                } else if (_state == "hit" || _state == "hit_kinetic") {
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
        if (_state == "idle" || _state == "boost" || _state == "walk" || _state == "entry_flight" || _state == "entry_charge") {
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

    if (_state == "damaged" || _state == "hit" || (_state == "hit_kinetic" && _action_spr == -1)) {
        _draw_x -= (6 * _facing) * _scale;
        _draw_x += random_range(-3, 3) * _scale;
        _draw_y += random_range(-2, 2) * _scale;
        _draw_angle = -5 * _facing;
        _tint = merge_color(_tint, c_red, 0.45);
    } else if (_action_spr == -1 && (_state == "guard" || _state == "block")) {
        _draw_x -= (3 * _facing) * _scale;
        _draw_angle = 4 * _facing;
    } else if (_action_spr == -1 && (_state == "evade" || _state == "dodge" || _state == "entry_flight" || _state == "entry_charge")) {
        _draw_angle = -8 * _facing;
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

    // 8b. Resolve Modular Weapon Overlays (Gundam Doctrine System + Player Alloy/Part Loadouts)
    var _wpn_prim_spr = -1;
    var _wpn_sec_spr = -1;
    var _wpn_prim_str = "";
    var _wpn_sec_str = "";

    var _ov_pkg = scr_resolve_equipped_weapon_overlays(_suit_id, _state);
    if (_ov_pkg.is_player_loadout) _is_player_loadout = true;
    _wpn_prim_spr = _ov_pkg.primary_spr;
    _wpn_sec_spr = _ov_pkg.secondary_spr;

    if (_wpn_prim_spr == -1 && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_mobile_suit")) {
        var _c_entry = obj_GameManager.get_mobile_suit(_suit_id_str);
        if (is_struct(_c_entry)) {
            _wpn_prim_str = variable_struct_get(_c_entry, "weapon_overlay_primary") ?? "";
            _wpn_sec_str = variable_struct_get(_c_entry, "weapon_overlay_secondary") ?? "";
        }
    }

    if (_wpn_prim_spr == -1 && _wpn_prim_str != "") {
        var _p_idx = asset_get_index(_wpn_prim_str);
        if (_p_idx != -1 && sprite_exists(_p_idx)) _wpn_prim_spr = _p_idx;
    }
    if (_wpn_sec_spr == -1 && _wpn_sec_str != "") {
        var _s_idx = asset_get_index(_wpn_sec_str);
        if (_s_idx != -1 && sprite_exists(_s_idx)) _wpn_sec_spr = _s_idx;
    }

    // Pass 1: Background Secondary Weapon / Shield (strictly for unarmed spr_ms_custom_* modular frames)
    var _spr_base_nm = sprite_exists(_spr) ? string_lower(sprite_get_name(_spr)) : "";
    var _is_unarmed_socket = (string_pos("spr_ms_custom_", _spr_base_nm) > 0);
    var _has_bespoke_pose_spr = (_action_spr != -1) && (_state == "guard" || _state == "block" || _state == "evade" || _state == "dodge" || _state == "entry_flight" || _state == "entry_charge" || _state == "attack_ace" || _state == "_attack_ace");
    if (!_is_back && _is_unarmed_socket && (_is_custom || _is_player_loadout) && _state != "destroyed" && _state != "defeat" && !_has_bespoke_pose_spr && _wpn_sec_spr != -1) {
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

    // 9. Render Main 2D Base Chassis Frame (A-126 Modular Paper-Doll when available)
    var _draw_tint = _tint;
    if (_draw_tint != c_white && _state != "damaged" && _state != "hit" && _state != "destroyed" && _state != "defeat") {
        if (string_pos("spr_ms_aegis_", _spr_base_nm) == 1
            || string_pos("spr_ms_colossus_", _spr_base_nm) == 1
            || string_pos("spr_ms_stratos_", _spr_base_nm) == 1
            || string_pos("spr_ms_alloy_", _spr_base_nm) == 1
            || string_pos("spr_ms_pmc_", _spr_base_nm) == 1) {
            _draw_tint = merge_color(c_white, _tint, 0.32);
        }
    }
    var _used_paperdoll = false;
    if (!_is_back && _state != "destroyed" && _state != "defeat" && scr_has_modular_paperdoll_parts(_suit_id, _spr)) {
        scr_draw_modular_paperdoll_mech(_suit_id, _draw_x, _draw_y, _scale, _facing, _state, _draw_angle, _draw_tint, _u_alpha, false);
        _used_paperdoll = true;
    } else if (sprite_exists(_spr)) {
        draw_sprite_ext(_spr, _sub, _draw_x, _draw_y, _scale * _facing, _scale, _draw_angle, _draw_tint, _u_alpha);
    }

    // 9b. Pass 2b: Alloy-Driven Silhouette Accents & Quality Tier Crests
    scr_draw_alloy_and_tier_overlays(_suit_id, _draw_x, _draw_y, _scale, _facing, _state, _draw_angle, _tint, _u_alpha, _is_back);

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

    // Pass 3: Foreground Primary / Melee Weapon (strictly for unarmed spr_ms_custom_* modular frames)
    if (!_is_back && _is_unarmed_socket && (_is_custom || _is_player_loadout) && _state != "destroyed" && _state != "defeat" && _state != "hit" && _state != "hit_kinetic" && !_has_bespoke_pose_spr && _wpn_prim_spr != -1) {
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
        } else if (_state == "damaged" || _state == "hit" || (_state == "hit_kinetic" && _action_spr == -1)) {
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
