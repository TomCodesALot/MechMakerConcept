/// @description Procedural Alloy Discovery Codex & Combinatorial Metallurgy Engine
// Analyzes multi-element mineral recipes across the 118-element periodic table.
// Synthesizes dynamic physical stats, procedural nomenclature, failure thresholds, and chromatic signatures.
// Adheres to docs/02_alloy_chemistry.md and docs/14_procedural_materials_and_deep_metallurgy.md

/// @function scr_alloy_discovery_analyze(_input_struct, _opt_temp, _opt_pressure, _method_id, _purity_mult, _dopant_id)
function scr_alloy_discovery_analyze(_input_struct, _opt_temp = 2500, _opt_pressure = 1000, _method_id = "OIL_QUENCH", _purity_mult = 1.0, _dopant_id = "") {
    if (!is_struct(_input_struct)) {
        return {
            name: "Unrefined Slag Residue",
            code: "ERR-SLAG-00",
            tier: 1,
            armor_hp: 120,
            thermal_rate: 10.0,
            density_g_cm3: 3.5,
            superconductivity: 0.0,
            radar_absorb_pct: 0.05,
            process_method: _method_id,
            target_temp: _opt_temp,
            target_pressure: _opt_pressure,
            traits: [],
            primary_trait: "UNSTABLE SLAG",
            field_verdict: "Unusable foundry slag (0% Combat Rating -- re-smelt required).",
            crystal_type: "BCC",
            dopant_id: "",
            dopant_key: "",
            dopant_label: "",
            is_failure: true,
            failure_reason: "Empty or invalid hopper inputs.",
            color: make_color_rgb(65, 55, 50),
            hex: "#413732",
            formula_summary: "No components",
            raw_inputs: {}
        };
    }

    var _keys = variable_struct_get_names(_input_struct);
    var _tot_parts = 0;
    var _dominant_key = "";
    var _secondary_key = "";
    var _max_qty = 0;
    var _sec_qty = 0;

    // Element Totals & Dominance Scan
    for (var k = 0; k < array_length(_keys); k++) {
        var _kname = _keys[k];
        var _q = variable_struct_get(_input_struct, _kname);
        if (!is_numeric(_q) || _q <= 0) continue;

        _tot_parts += _q;
        if (_q > _max_qty) {
            _secondary_key = _dominant_key;
            _sec_qty = _max_qty;
            _dominant_key = _kname;
            _max_qty = _q;
        } else if (_q > _sec_qty) {
            _secondary_key = _kname;
            _sec_qty = _q;
        }
    }

    if (_tot_parts <= 0) {
        return {
            name: "Unrefined Slag Residue",
            code: "ERR-SLAG-00",
            tier: 1,
            armor_hp: 120,
            thermal_rate: 10.0,
            density_g_cm3: 3.5,
            superconductivity: 0.0,
            radar_absorb_pct: 0.05,
            process_method: _method_id,
            target_temp: _opt_temp,
            target_pressure: _opt_pressure,
            dopant_id: "",
            dopant_key: "",
            dopant_label: "",
            is_failure: true,
            failure_reason: "Hopper contains zero usable metal mass.",
            color: make_color_rgb(65, 55, 50),
            hex: "#413732",
            formula_summary: "Empty",
            raw_inputs: {}
        };
    }

    // Baseline Metallurgy Accumulators
    var _sum_tensile = 0.0;
    var _sum_melting = 0.0;
    var _sum_density = 0.0;
    var _sum_conduct = 0.0;
    var _carbon_ratio = 0.0;
    var _volatile_ratio = 0.0;
    var _flux_ratio = 0.0;

    for (var k = 0; k < array_length(_keys); k++) {
        var _kname = _keys[k];
        var _qty = variable_struct_get(_input_struct, _kname);
        if (!is_numeric(_qty) || _qty <= 0) continue;
        var _fraction = _qty / _tot_parts;

        // Attribute defaults based on material name patterns
        var _ten = 600.0;
        var _melt = 1500.0;
        var _dens = 7.8;
        var _cond = 50.0;

        if (string_pos("_w", _kname) > 0 || string_pos("tungsten", _kname) > 0) {
            _ten = 1510.0; _melt = 3422.0; _dens = 19.3; _cond = 173.0;
        } else if (string_pos("_ti", _kname) > 0 || string_pos("titanium", _kname) > 0) {
            _ten = 950.0; _melt = 1668.0; _dens = 4.5; _cond = 22.0;
        } else if (string_pos("_fe", _kname) > 0) {
            _ten = 820.0; _melt = 1538.0; _dens = 7.9; _cond = 80.0;
        } else if (string_pos("_al", _kname) > 0) {
            _ten = 680.0; _melt = 1350.0; _dens = 2.7; _cond = 115.0;
        } else if (string_pos("_mg", _kname) > 0) {
            _ten = 610.0; _melt = 1300.0; _dens = 1.8; _cond = 125.0;
        } else if (string_pos("_si", _kname) > 0 || string_pos("silica", _kname) > 0) {
            _ten = 1250.0; _melt = 2200.0; _dens = 3.1; _cond = 95.0;
            _carbon_ratio += _fraction * 0.65;
        } else if (string_pos("_c", _kname) > 0 || string_pos("carbon", _kname) > 0 || string_pos("graphene", _kname) > 0) {
            _ten = 1800.0; _melt = 3550.0; _dens = 2.3; _cond = 140.0;
            _carbon_ratio += _fraction;
        } else if (string_pos("_cr", _kname) > 0) {
            _ten = 1180.0; _melt = 2150.0; _dens = 7.2; _cond = 94.0;
        } else if (string_pos("_ni", _kname) > 0) {
            _ten = 1040.0; _melt = 2000.0; _dens = 8.9; _cond = 145.0;
        } else if (string_pos("_co", _kname) > 0) {
            _ten = 1120.0; _melt = 2100.0; _dens = 8.9; _cond = 155.0;
            _flux_ratio += _fraction * 0.40;
        } else if (string_pos("_mo", _kname) > 0) {
            _ten = 1420.0; _melt = 2623.0; _dens = 10.2; _cond = 138.0;
        } else if (string_pos("_be", _kname) > 0) {
            _ten = 900.0; _melt = 1950.0; _dens = 1.9; _cond = 160.0;
            _flux_ratio += _fraction * 0.50;
        } else if (string_pos("_v", _kname) > 0) {
            _ten = 1220.0; _melt = 2250.0; _dens = 6.1; _cond = 90.0;
        } else if (string_pos("_zr", _kname) > 0) {
            _ten = 1150.0; _melt = 2300.0; _dens = 6.5; _cond = 110.0;
        } else if (string_pos("_nb", _kname) > 0) {
            _ten = 1320.0; _melt = 2477.0; _dens = 8.6; _cond = 175.0;
            _flux_ratio += _fraction * 0.70;
        } else if (string_pos("_ta", _kname) > 0) {
            _ten = 1480.0; _melt = 3017.0; _dens = 16.6; _cond = 150.0;
        } else if (string_pos("tritium", _kname) > 0 || string_pos("_h", _kname) > 0 || string_pos("deuterium", _kname) > 0) {
            _ten = 50.0; _melt = 50.0; _dens = 0.5; _cond = 280.0;
            _volatile_ratio += _fraction;
        } else if (string_pos("flux", _kname) > 0 || string_pos("_y", _kname) > 0 || string_pos("_nd", _kname) > 0) {
            _ten = 450.0; _melt = 1520.0; _dens = 4.8; _cond = 120.0;
            _flux_ratio += _fraction;
        } else if (string_pos("_os", _kname) > 0 || string_pos("_ir", _kname) > 0) {
            _ten = 1750.0; _melt = 3033.0; _dens = 22.6; _cond = 87.0;
        }

        _sum_tensile += _ten * _fraction;
        _sum_melting += _melt * _fraction;
        _sum_density += _dens * _fraction;
        _sum_conduct += _cond * _fraction;
    }

    // Thermal, Compaction & Recipe Pressure-Band Targets
    var _tgt_win = scr_alloy_get_target_window(_input_struct);
    var _tgt_p_opt = _tgt_win.p_opt;
    var _tgt_band = (_tgt_p_opt < 1000) ? "VAC" : ((_tgt_p_opt <= 2600) ? "MID" : "HIGH");
    var _p_band = (_opt_pressure < 800) ? "VAC" : ((_opt_pressure <= 2400) ? "MID" : ((_opt_pressure > 3200) ? "HIGH" : "TRANSITION"));
    var _overpressured = ((_opt_pressure > 4000 && (_tgt_band == "VAC" || _tgt_band == "MID")) || (_opt_pressure > _tgt_win.p_max + 400));

    // Classify Dominant Metal Archetype
    var _dom_low = string_lower(_dominant_key);
    var _dom_class = "STANDARD";
    if (string_pos("tungsten", _dom_low) > 0 || string_pos("_w", _dom_low) > 0 || string_pos("_os", _dom_low) > 0 || string_pos("_ir", _dom_low) > 0 || string_pos("_mo", _dom_low) > 0 || string_pos("_ta", _dom_low) > 0) {
        _dom_class = "HEAVY";
    } else if (string_pos("_ti", _dom_low) > 0 || string_pos("titanium", _dom_low) > 0 || string_pos("_al", _dom_low) > 0 || string_pos("_mg", _dom_low) > 0 || string_pos("_be", _dom_low) > 0 || string_pos("carbon", _dom_low) > 0 || string_pos("silica", _dom_low) > 0 || string_pos("graphene", _dom_low) > 0 || string_pos("_c", _dom_low) > 0) {
        _dom_class = "LIGHT_STEALTH";
    } else if (string_pos("tritium", _dom_low) > 0 || string_pos("deuterium", _dom_low) > 0 || string_pos("flux", _dom_low) > 0 || string_pos("_y", _dom_low) > 0 || string_pos("_nd", _dom_low) > 0 || string_pos("_th", _dom_low) > 0 || string_pos("_u", _dom_low) > 0 || string_pos("_nb", _dom_low) > 0 || string_pos("_co", _dom_low) > 0) {
        _dom_class = "ENERGY_FLUX";
    }

    // Pressure factor rewards matching target band rather than blind >4000 PSI
    var _press_factor = clamp(_opt_pressure / 4500.0, 0.0, 1.15);
    var _heat_factor = clamp((_opt_temp - 1200) / 3500.0, 0.0, 1.5);

    // Failure Boundary Checks
    var _is_failure = false;
    var _failure_reason = "";

    if (_volatile_ratio > 0.35 && _flux_ratio < 0.15 && _opt_temp > 3500) {
        _is_failure = true;
        _failure_reason = "VOLATILIZATION BURNOUT: Unstabilized plasma leaked through thermal seals.";
    } else if (_carbon_ratio > 0.40 && _opt_pressure < 1500) {
        _is_failure = true;
        _failure_reason = "BRITTLE FRACTURE: Excess carbon formed needle cementite crystals under low pressure.";
    } else if (_opt_temp > _sum_melting + 1400 && _flux_ratio < 0.10) {
        _is_failure = true;
        _failure_reason = "SLAG BURNOUT: Superheated core boiled off structural crystalline matrices.";
    }

    // Final Derived Properties (Baseline before Pressure-Band + Metal + Quench specialization)
    var _armor_rating = floor((_sum_tensile * (1.0 + _press_factor * 0.25)) * (_is_failure ? 0.25 : 1.0));
    var _thermal_dissip = clamp(_sum_conduct * 0.32 * (_is_failure ? 0.3 : 1.0), 10.0, 95.0);
    var _density_mod = _sum_density;
    var _supercon = clamp((_volatile_ratio * 1.4 + _flux_ratio * 1.9) * clamp(_opt_pressure / 3200.0, 0.35, 1.15), 0.0, 2.5);
    var _radar_stealth = clamp(_carbon_ratio * 0.45, 0.0, 0.50);

    // Pressure-Band + Dominant Metal Specialization (VAC <800 vs MID 1200-2400 vs HIGH >3200)
    if (_p_band == "VAC") {
        // Vacuum sintering preserves porous nanomesh: ultra-low density & stealth, lower raw armor HP
        _density_mod = max(1.1, _density_mod * 0.76);
        _radar_stealth = clamp(_radar_stealth + 0.16, 0.0, 0.55);
        if (_dom_class == "LIGHT_STEALTH") {
            _density_mod = max(1.1, _density_mod * 0.82);
            _radar_stealth = clamp(_radar_stealth + 0.12, 0.0, 0.55);
            _armor_rating = floor(_armor_rating * 0.82);
        } else if (_dom_class == "ENERGY_FLUX") {
            _thermal_dissip = _thermal_dissip * 1.10;
            _supercon = clamp(_supercon + 0.15, 0.0, 2.5);
        } else if (_dom_class == "HEAVY") {
            _armor_rating = floor(_armor_rating * 0.90);
        }
    } else if (_p_band == "MID") {
        // Mid-pressure grain alignment: sharp Thermal/Beam Superconductor vs Tempered Composite split
        if (_dom_class == "ENERGY_FLUX") {
            _thermal_dissip = _thermal_dissip * 1.24;
            _supercon = clamp(_supercon + 0.30, 0.0, 2.5);
            _armor_rating = floor(_armor_rating * 0.92);
        } else if (_dom_class == "HEAVY") {
            _armor_rating = floor(_armor_rating * 1.12);
            _thermal_dissip = _thermal_dissip * 1.08;
            _density_mod = _density_mod * 0.96;
        } else if (_dom_class == "LIGHT_STEALTH") {
            _density_mod = max(1.2, _density_mod * 0.90);
            _radar_stealth = clamp(_radar_stealth + 0.08, 0.0, 0.55);
            _thermal_dissip = _thermal_dissip * 1.12;
        }
    } else if (_p_band == "HIGH") {
        // High-pressure compaction (>3200 PSI): Heavy Bastion Armor or High-Field Superconductor; crushes stealth
        _radar_stealth = clamp(_radar_stealth * 0.45, 0.0, 0.25);
        if (_dom_class == "HEAVY") {
            _armor_rating = floor(_armor_rating * 1.28);
            _density_mod = _density_mod * 1.22;
            _supercon = _supercon * 0.80;
        } else if (_dom_class == "ENERGY_FLUX") {
            _supercon = clamp(_supercon + 0.55, 0.0, 2.5);
            _thermal_dissip = _thermal_dissip * 1.22;
            _armor_rating = floor(_armor_rating * 0.88);
        } else if (_dom_class == "LIGHT_STEALTH") {
            _armor_rating = floor(_armor_rating * 1.15);
            _density_mod = _density_mod * 1.30;
        }
    }

    // Penalize Overpressure Lattice Collapse (prevents >4000 PSI exploit on VAC/MID recipes)
    if (_overpressured) {
        if (_tgt_band == "VAC") {
            _armor_rating = floor(_armor_rating * 0.72);
            _density_mod = _density_mod * 1.45;
            _radar_stealth = clamp(_radar_stealth * 0.35, 0.0, 0.20);
        } else {
            _armor_rating = floor(_armor_rating * 0.80);
            _thermal_dissip = _thermal_dissip * 0.82;
            _supercon = _supercon * 0.70;
        }
    }

    // Apply 4 Primary Quench Bath Modifiers (Oil / Cryo-LN2 / Plasma-Anneal / Magnetic-Pulse)
    var _trait_name = "Kinetic Hardened";
    var _m_tag = "OIL";
    if (_method_id == "MAGNETIC_PULSE" || _method_id == "VACUUM_INDUCTION") {
        _armor_rating = floor(_armor_rating * 1.12);
        _thermal_dissip = _thermal_dissip * 1.10;
        _supercon = clamp(_supercon + 0.22, 0.0, 2.5);
        _radar_stealth = clamp(_radar_stealth + ((_p_band == "VAC") ? 0.14 : 0.08), 0.0, 0.55);
        _trait_name = "Magnetic Aligned";
        _m_tag = "MAG";
    } else if (_method_id == "PLASMA_ANNEAL" || _method_id == "PLASMA_SINTERING") {
        _thermal_dissip = _thermal_dissip * 1.34;
        _supercon = clamp(_supercon + 0.32, 0.0, 2.5);
        _armor_rating = floor(_armor_rating * 0.94);
        _trait_name = "Plasma Annealed";
        _m_tag = "PLS";
    } else if (_method_id == "CRYO_LN2" || _method_id == "CRYO_QUENCH") {
        _density_mod = max(1.1, _density_mod * 0.78);
        _supercon = clamp(_supercon + 0.36, 0.0, 2.5);
        _radar_stealth = clamp(_radar_stealth + ((_p_band == "VAC") ? 0.10 : 0.06), 0.0, 0.55);
        _trait_name = "Cryo-Crystalline";
        _m_tag = "CRY";
    } else {
        // OIL_QUENCH / ARC_SMELT
        _armor_rating = floor(_armor_rating * 1.24);
        _density_mod += 0.8;
        if (_p_band == "VAC") _radar_stealth = clamp(_radar_stealth * 0.75, 0.0, 0.55);
        _trait_name = "Oil-Hardened";
        _m_tag = "OIL";
    }

    // Apply Rare Periodic Element Dopant Modifiers (Mined from Planetary Outposts / 118-Element Table!)
    var _dop_clean = string_lower(string(_dopant_id));
    var _dop_key = "";
    var _dop_label = "";
    if (_dop_clean != "") {
        _dop_key = _dop_clean;
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "normalize_raw_material_key")) {
            _dop_key = obj_GameManager.normalize_raw_material_key(_dop_clean);
        }
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_material_data")) {
            var _dop_meta = obj_GameManager.get_material_data(_dop_key);
            if (is_undefined(_dop_meta)) _dop_meta = obj_GameManager.get_material_data(_dop_clean);
            if (is_struct(_dop_meta)) {
                _dop_key = string_lower(string(variable_struct_get(_dop_meta, "id") ?? _dop_key));
                var _dm_name = string(variable_struct_get(_dop_meta, "name") ?? _dop_clean);
                var _dm_sym = string(variable_struct_get(_dop_meta, "symbol") ?? "");
                _dop_label = (_dm_sym != "") ? (_dm_name + " (" + _dm_sym + ")") : _dm_name;
            }
        }
        if (_dop_label == "") _dop_label = string_upper(_dop_clean);
    }
    var _dop_tag = "";
    if (_dop_clean != "") {
        if (string_pos("_os", _dop_clean) > 0 || string_pos("_ir", _dop_clean) > 0 || string_pos("_pt", _dop_clean) > 0) {
            _armor_rating += 320;
            _density_mod += 2.8;
            _dop_tag = "OS";
        } else if (string_pos("_he", _dop_clean) > 0 || string_pos("_ti", _dop_clean) > 0 || string_pos("_li", _dop_clean) > 0 || string_pos("_al", _dop_clean) > 0) {
            _density_mod = max(1.1, _density_mod * 0.72);
            _thermal_dissip += 10.0;
            _dop_tag = "LT";
        } else if (string_pos("_nd", _dop_clean) > 0 || string_pos("_y", _dop_clean) > 0 || string_pos("_th", _dop_clean) > 0 || string_pos("_u", _dop_clean) > 0) {
            _supercon = clamp(_supercon + 0.55, 0.0, 2.5);
            _thermal_dissip += 12.0;
            _dop_tag = "SC";
        } else if (string_pos("_co", _dop_clean) > 0 || string_pos("_mn", _dop_clean) > 0 || string_pos("_cr", _dop_clean) > 0 || string_pos("_ni", _dop_clean) > 0) {
            _thermal_dissip += 18.0;
            _armor_rating += 140;
            _dop_tag = "TH";
        } else {
            _armor_rating += 150;
            _thermal_dissip += 8.0;
            _supercon = clamp(_supercon + 0.20, 0.0, 2.5);
            _dop_tag = "DP";
        }
    }

    _purity_mult = _purity_mult + scr_research_get_bonus("crucible_purity");
    _armor_rating = floor(_armor_rating * _purity_mult);
    _thermal_dissip = round(_thermal_dissip * _purity_mult * 10) / 10;
    _density_mod = round(_density_mod * 10) / 10;
    _supercon = round(clamp(_supercon * _purity_mult, 0.0, 2.5) * 100) / 100;

    // Stat-Threshold Active Battlefield & Trial Trait Synthesizer
    var _traits = [];
    if (_armor_rating >= 1450 || _dop_tag == "OS") array_push(_traits, "KINETIC_RICOCHET");
    if (_density_mod <= 4.5 || _dop_tag == "LT") array_push(_traits, "FEATHERWEIGHT_VERNIER");
    if (_supercon >= 1.15 || _dop_tag == "SC") array_push(_traits, "BEAM_AMPLIFIER");
    if (_thermal_dissip >= 46.0 || _dop_tag == "TH") array_push(_traits, "THERMAL_SINK");
    if (_radar_stealth >= 0.22 || _m_tag == "MAG") array_push(_traits, "STEALTH_RAM");
    if (array_length(_traits) == 0 && !_is_failure) array_push(_traits, "KINETIC_HARDENED");

    var _prim_trait = (array_length(_traits) > 0) ? _traits[0] : "UNSTABLE_SLAG";
    var _f_verdict = "+10% Kinetic Armor HP & +5% Structural Durability in Combat";
    if (_is_failure) _f_verdict = "Unusable foundry slag (0% Combat Rating -- re-smelt required).";
    else if (_prim_trait == "KINETIC_RICOCHET") _f_verdict = "+25% Ballistic Ricochet Chance & +15% Kinetic Armor HP in Combat";
    else if (_prim_trait == "FEATHERWEIGHT_VERNIER") _f_verdict = "+1 Move Range & +12% Evasion in Combat";
    else if (_prim_trait == "BEAM_AMPLIFIER") _f_verdict = "+20% Beam/Energy Weapon DMG in Combat & +15 Trial Firepower";
    else if (_prim_trait == "THERMAL_SINK") _f_verdict = "+25 Max Heat Cap & +20% Faster Cooling per Turn";
    else if (_prim_trait == "STEALTH_RAM") _f_verdict = "-15% Enemy Hit Chance & +10% Ambush Evasion in Combat";

    // Crystal Lattice Geometry Type for Live Isometric Preview
    var _cryst = "BCC";
    if (_dominant_key == "mat_silica_carb" || _density_mod <= 4.5) _cryst = "HCP";
    else if (_dominant_key == "mat_tritium" || _supercon >= 1.0) _cryst = "FCC";

    // Procedural Nomenclature Engine
    var _prefix = "Vanguard";
    if (string_pos("ti", _dominant_key) > 0 || string_pos("titanium", _dominant_key) > 0) _prefix = "Aether";
    else if (string_pos("c", _dominant_key) > 0 || string_pos("carbon", _dominant_key) > 0) _prefix = "Obsidian";
    else if (string_pos("tr", _dominant_key) > 0 || string_pos("tritium", _dominant_key) > 0) _prefix = "Hyperion";
    else if (string_pos("os", _dominant_key) > 0 || string_pos("ir", _dominant_key) > 0 || _dop_tag == "OS") _prefix = "Adamantine";
    else if (string_pos("flux", _dominant_key) > 0 || string_pos("y", _dominant_key) > 0) _prefix = "Sol-Flux";
    else if (string_pos("th", _dominant_key) > 0 || string_pos("u", _dominant_key) > 0) _prefix = "Actinide";

    var _suffix = "Composite Plate";
    if (_supercon > 1.0) _suffix = "Tokamak Superconductor Matrix";
    else if (_radar_stealth > 0.25) _suffix = "Stealth Nanomesh Ceramite";
    else if (_density_mod > 14.0) _suffix = "Heavy Osmiridium Bastion Plating";
    else if (_density_mod < 4.5) _suffix = "Ultra-Light Aerosteel Vernier Laminate";

    var _alloy_name = _is_failure ? "Degraded Slag Slurry" : (_prefix + " " + _suffix + " [" + _m_tag + ((_dop_tag != "") ? ("+" + _dop_tag) : "") + "]");
    var _dom_clean = (string_copy(_dominant_key, 1, 4) == "mat_") ? string_delete(_dominant_key, 1, 4) : _dominant_key;
    var _w_n = variable_struct_get(_input_struct, "mat_tungsten") ?? 0;
    var _c_n = variable_struct_get(_input_struct, "mat_silica_carb") ?? 0;
    var _tr_n = variable_struct_get(_input_struct, "mat_tritium") ?? 0;
    var _fx_n = variable_struct_get(_input_struct, "mat_syn_flux") ?? 0;
    var _ext_sig = "";
    var _ext_keys = variable_struct_get_names(_input_struct);
    array_sort(_ext_keys, true);
    for (var _eki = 0; _eki < array_length(_ext_keys); _eki++) {
        var _ek = _ext_keys[_eki];
        if (_ek == "mat_tungsten" || _ek == "mat_silica_carb" || _ek == "mat_tritium" || _ek == "mat_syn_flux") continue;
        var _ev = variable_struct_get(_input_struct, _ek);
        if (is_numeric(_ev) && _ev > 0) {
            var _ek_short = string_replace(string_upper(_ek), "MAT_", "");
            _ext_sig += "-" + _ek_short + string(_ev);
        }
    }
    var _code = "AL-" + _m_tag + ((_dop_tag != "") ? _dop_tag : "") + "-" + string_upper(string_copy(_dom_clean, 1, 3)) + "-" + string(_w_n) + string(_c_n) + string(_tr_n) + string(_fx_n) + _ext_sig;

    // Dynamic Color Signature
    var _alloy_color = _is_failure ? make_color_rgb(70, 55, 48) : scr_get_alloy_procedural_color(_input_struct, _opt_temp, _opt_pressure);
    var _alloy_hex = _is_failure ? "#463730" : scr_alloy_get_hex(_input_struct);

    // Deep-copy raw_inputs so zeroing crucible_batch after pour never wipes [RE-COOK]!
    var _raw_copy = {};
    var _form_str = "";
    for (var sk = 0; sk < array_length(_keys); sk++) {
        var _k = _keys[sk];
        var _amt = variable_struct_get(_input_struct, _k);
        variable_struct_set(_raw_copy, _k, is_numeric(_amt) ? _amt : 0);
        if (is_numeric(_amt) && _amt > 0) {
            var _k_lbl = (string_copy(_k, 1, 4) == "mat_") ? string_delete(_k, 1, 4) : _k;
            _form_str += string(_amt) + "x " + string_upper(_k_lbl) + " ";
        }
    }
    if (_dop_clean != "") _form_str += "+ 1x " + string_upper(_dop_clean);

    // Specialization-based Tiering (rewards Heavy Armor, Featherweight/Stealth, or Beam/Thermal equally; blocks >4000 PSI exploit on VAC/MID recipes)
    var _armor_score = _armor_rating / 360.0;
    var _stealth_score = (_radar_stealth / 0.10) + max(0.0, (5.5 - _density_mod) * 0.85);
    var _energy_score = (_supercon / 0.42) + (_thermal_dissip / 22.0);
    var _best_score = max(_armor_score, _stealth_score, _energy_score);
    var _calc_tier = _is_failure ? 1 : clamp(floor(_best_score) + 1, 1, 5);
    if (_overpressured) _calc_tier = min(_calc_tier, 3);

    return {
        name: _alloy_name,
        code: _code,
        tier: _calc_tier,
        armor_hp: _armor_rating,
        thermal_rate: _thermal_dissip,
        density_g_cm3: _density_mod,
        superconductivity: _supercon,
        radar_absorb_pct: _radar_stealth,
        process_method: _method_id,
        target_temp: _opt_temp,
        target_pressure: _opt_pressure,
        trait_name: _trait_name,
        traits: _traits,
        primary_trait: _prim_trait,
        field_verdict: _f_verdict,
        crystal_type: _cryst,
        dopant_id: _dop_clean,
        dopant_key: _dop_key,
        dopant_label: _dop_label,
        patented: false,
        licensed_to: [],
        purity_pct: floor(_purity_mult * 100),
        is_failure: _is_failure,
        failure_reason: _failure_reason,
        color: _alloy_color,
        hex: _alloy_hex,
        formula_summary: _form_str,
        raw_inputs: _raw_copy
    };
}

/// @function scr_alloy_codex_register_discovery(_analysis_struct)
function scr_alloy_codex_register_discovery(_analysis_struct) {
    if (!is_struct(_analysis_struct) || _analysis_struct.is_failure) return false;
    if (!instance_exists(obj_BlueprintManager)) return false;

    var _bm = obj_BlueprintManager;
    if (!variable_instance_exists(_bm, "discovered_alloy_codex")) {
        _bm.discovered_alloy_codex = [];
    }

    // Ensure full recipe persistence fields exist on Codex entry (legacy safe)
    var _ri = variable_struct_exists(_analysis_struct, "raw_inputs") && is_struct(_analysis_struct.raw_inputs) ? _analysis_struct.raw_inputs : {};
    var _ri_copy = {};
    var _ri_keys = variable_struct_get_names(_ri);
    for (var _rki = 0; _rki < array_length(_ri_keys); _rki++) {
        var _rk = _ri_keys[_rki];
        var _rv = variable_struct_get(_ri, _rk);
        if (is_numeric(_rv)) variable_struct_set(_ri_copy, _rk, _rv);
    }
    _analysis_struct.raw_inputs = _ri_copy;

    var _fb_win = scr_alloy_get_target_window(_ri_copy);
    if (!variable_struct_exists(_analysis_struct, "target_temp") || !is_numeric(_analysis_struct.target_temp)) {
        _analysis_struct.target_temp = _fb_win.t_opt;
    }
    if (!variable_struct_exists(_analysis_struct, "target_pressure") || !is_numeric(_analysis_struct.target_pressure)) {
        _analysis_struct.target_pressure = _fb_win.p_opt;
    }
    if (!variable_struct_exists(_analysis_struct, "process_method") || !is_string(_analysis_struct.process_method) || _analysis_struct.process_method == "") {
        _analysis_struct.process_method = "OIL_QUENCH";
    }
    if (!variable_struct_exists(_analysis_struct, "dopant_id")) _analysis_struct.dopant_id = "";
    if (!variable_struct_exists(_analysis_struct, "dopant_key")) {
        _analysis_struct.dopant_key = (_analysis_struct.dopant_id != "") ? string_lower(string(_analysis_struct.dopant_id)) : "";
    }
    if (!variable_struct_exists(_analysis_struct, "dopant_label")) {
        _analysis_struct.dopant_label = (_analysis_struct.dopant_id != "") ? string_upper(string(_analysis_struct.dopant_id)) : "";
    }

    // Bridge discovered custom alloy into obj_GameManager.alloy_catalog (always ensure it's registered!)
    var _code = _analysis_struct.code;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "alloy_catalog")) {
        variable_struct_set(obj_GameManager.alloy_catalog, _code, {
            id: _code,
            name: _analysis_struct.name,
            color: _analysis_struct.color,
            hex: _analysis_struct.hex,
            tier: _analysis_struct.tier,
            armor_hp: _analysis_struct.armor_hp,
            thermal_rate: _analysis_struct.thermal_rate,
            density_g_cm3: _analysis_struct.density_g_cm3,
            superconductivity: _analysis_struct.superconductivity,
            radar_absorb_pct: variable_struct_get(_analysis_struct, "radar_absorb_pct") ?? 0.05,
            process_method: _analysis_struct.process_method,
            target_temp: _analysis_struct.target_temp,
            target_pressure: _analysis_struct.target_pressure,
            dopant_id: _analysis_struct.dopant_id,
            dopant_key: _analysis_struct.dopant_key,
            dopant_label: _analysis_struct.dopant_label,
            trait_name: variable_struct_exists(_analysis_struct, "trait_name") ? _analysis_struct.trait_name : "Custom",
            traits: variable_struct_exists(_analysis_struct, "traits") ? _analysis_struct.traits : [],
            primary_trait: variable_struct_get(_analysis_struct, "primary_trait") ?? "KINETIC_HARDENED",
            field_verdict: variable_struct_get(_analysis_struct, "field_verdict") ?? "Custom sintered alloy.",
            patented: variable_struct_get(_analysis_struct, "patented") ?? false,
            is_custom: true
        });
    }

    // Check if code is already in codex (update recipe metadata if missing)
    for (var i = 0; i < array_length(_bm.discovered_alloy_codex); i++) {
        if (_bm.discovered_alloy_codex[i].code == _code) {
            return false; // Already discovered
        }
    }

    // Insert newest discovery at the TOP of the Codex so it's immediately visible without scrolling!
    array_insert(_bm.discovered_alloy_codex, 0, _analysis_struct);
    show_debug_message("[scr_alloy_discovery_codex] New Alloy Registered: " + _analysis_struct.name + " (" + _code + ")");

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("NEW ALLOY DISCOVERED: " + _analysis_struct.name + " (" + _analysis_struct.hex + ")!", c_yellow);
    }
    return true;
}

/// @function scr_alloy_codex_get_all()
function scr_alloy_codex_get_all() {
    if (instance_exists(obj_BlueprintManager) && variable_instance_exists(obj_BlueprintManager, "discovered_alloy_codex")) {
        return obj_BlueprintManager.discovered_alloy_codex;
    }
    return [];
}

/// @function scr_alloy_get_target_window(_input_struct)
/// @description Returns the true safe/optimal Temp & PSI window for ANY procedural ore mix (100% synced with scr_alloy_discovery_analyze & crucible_execute_synthesis).
function scr_alloy_get_target_window(_input_struct) {
    if (!is_struct(_input_struct)) return { t_min: 1800, t_max: 3500, p_min: 500, p_max: 4000, t_opt: 2400, p_opt: 1600 };

    // Exact canonical recipe table matching obj_HQTerminal.crucible_execute_synthesis() & pre-populated Codex entries
    var _cw  = variable_struct_get(_input_struct, "mat_tungsten") ?? 0;
    var _cc  = variable_struct_get(_input_struct, "mat_silica_carb") ?? 0;
    var _ctr = variable_struct_get(_input_struct, "mat_tritium") ?? 0;
    var _cfx = variable_struct_get(_input_struct, "mat_syn_flux") ?? 0;
    var _only_base = true;
    var _ckeys = variable_struct_get_names(_input_struct);
    for (var _ci = 0; _ci < array_length(_ckeys); _ci++) {
        var _ck = _ckeys[_ci];
        var _cv = variable_struct_get(_input_struct, _ck);
        if (is_numeric(_cv) && _cv > 0 && _ck != "mat_tungsten" && _ck != "mat_silica_carb" && _ck != "mat_tritium" && _ck != "mat_syn_flux") {
            _only_base = false;
            break;
        }
    }
    if (_only_base) {
        if (_cw == 2 && _cc == 1 && _ctr == 0 && _cfx == 0) return { t_min: 2200, t_max: 2500, p_min: 200, p_max: 1150, t_opt: 2350, p_opt: 800 };
        if (_cw == 1 && _cc == 0 && _ctr == 2 && _cfx == 1) return { t_min: 3950, t_max: 4650, p_min: 3800, p_max: 7500, t_opt: 4250, p_opt: 4200 };
        if (_cw == 0 && _cc == 1 && _ctr == 0 && _cfx == 2) return { t_min: 1800, t_max: 2350, p_min: 100, p_max: 1400, t_opt: 2100, p_opt: 900 };
        if (_cw == 3 && _cc == 1 && _ctr == 0 && _cfx == 1) return { t_min: 3000, t_max: 3650, p_min: 2800, p_max: 7500, t_opt: 3300, p_opt: 3200 };
        if (_cw == 3 && _cc == 0 && _ctr == 1 && _cfx == 2) return { t_min: 3300, t_max: 3950, p_min: 2300, p_max: 7500, t_opt: 3600, p_opt: 2800 };
        if (_cw == 1 && _cc == 0 && _ctr == 2 && _cfx == 2) return { t_min: 4400, t_max: 5000, p_min: 3800, p_max: 7500, t_opt: 4650, p_opt: 4200 };
        if (_cw == 0 && _cc == 3 && _ctr == 0 && _cfx == 2) return { t_min: 1700, t_max: 2250, p_min: 100, p_max: 1000, t_opt: 2000, p_opt: 700 };
        if (_cw == 3 && _cc == 1 && _ctr == 2 && _cfx == 0) return { t_min: 3950, t_max: 4550, p_min: 3200, p_max: 7500, t_opt: 4200, p_opt: 3600 };
        if (_cw == 0 && _cc == 1 && _ctr == 1 && _cfx == 2) return { t_min: 1850, t_max: 2450, p_min: 600, p_max: 1800, t_opt: 2100, p_opt: 1100 };
        if (_cw == 3 && _cc == 2 && _ctr == 0 && _cfx == 1) return { t_min: 2900, t_max: 3500, p_min: 2400, p_max: 4000, t_opt: 3300, p_opt: 3200 };
    }

    var _keys = _ckeys;
    var _tot = 0;
    var _sum_melt = 0.0;
    var _c_amt = 0;
    var _v_amt = 0;
    var _f_amt = 0;
    var _mtx_t0 = 0.0;
    var _mtx_t1 = 0.0;
    var _mtx_p0 = 0.0;
    var _mtx_p1 = 0.0;
    var _mtx_w = 0;

    var _csm_bm_map = undefined;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "crucible_smelting_matrix") && is_struct(obj_GameManager.crucible_smelting_matrix)) {
        var _csm = obj_GameManager.crucible_smelting_matrix;
        // Exact multi_metal_recipes match check
        if (variable_struct_exists(_csm, "multi_metal_recipes") && is_array(_csm.multi_metal_recipes)) {
            for (var _mri = 0; _mri < array_length(_csm.multi_metal_recipes); _mri++) {
                var _mr = _csm.multi_metal_recipes[_mri];
                if (!is_struct(_mr) || !is_array(variable_struct_get(_mr, "inputs"))) continue;
                var _req_map = {};
                var _mr_in = _mr.inputs;
                for (var _rii = 0; _rii < array_length(_mr_in); _rii++) {
                    var _rk_m = string(_mr_in[_rii]);
                    variable_struct_set(_req_map, _rk_m, (variable_struct_get(_req_map, _rk_m) ?? 0) + 1);
                }
                var _match_mr = true;
                var _req_names = variable_struct_get_names(_req_map);
                for (var _rni = 0; _rni < array_length(_req_names); _rni++) {
                    var _rkn = _req_names[_rni];
                    if ((variable_struct_get(_input_struct, _rkn) ?? 0) != variable_struct_get(_req_map, _rkn)) {
                        _match_mr = false;
                        break;
                    }
                }
                if (_match_mr) {
                    for (var _ki_chk = 0; _ki_chk < array_length(_keys); _ki_chk++) {
                        var _kn_chk = _keys[_ki_chk];
                        var _kv_chk = variable_struct_get(_input_struct, _kn_chk);
                        if (is_numeric(_kv_chk) && _kv_chk > 0 && !variable_struct_exists(_req_map, _kn_chk)) {
                            _match_mr = false;
                            break;
                        }
                    }
                }
                if (_match_mr) {
                    return {
                        t_min: _mr.temp_min,
                        t_max: _mr.temp_max,
                        p_min: _mr.psi_min,
                        p_max: _mr.psi_max,
                        t_opt: floor((_mr.temp_min + _mr.temp_max) * 0.5),
                        p_opt: floor((_mr.psi_min + _mr.psi_max) * 0.5)
                    };
                }
            }
        }
        if (variable_struct_exists(_csm, "base_metals") && is_array(_csm.base_metals)) {
            _csm_bm_map = {};
            for (var _bmi = 0; _bmi < array_length(_csm.base_metals); _bmi++) {
                var _bm_e = _csm.base_metals[_bmi];
                if (is_struct(_bm_e) && variable_struct_exists(_bm_e, "material_id")) {
                    variable_struct_set(_csm_bm_map, string_lower(_bm_e.material_id), _bm_e);
                }
            }
        }
    }

    for (var _ki = 0; _ki < array_length(_keys); _ki++) {
        var _k = string_lower(_keys[_ki]);
        var _q = variable_struct_get(_input_struct, _keys[_ki]);
        if (!is_numeric(_q) || _q <= 0) continue;
        _tot += _q;
        if (is_struct(_csm_bm_map) && variable_struct_exists(_csm_bm_map, _k)) {
            var _bm_row = variable_struct_get(_csm_bm_map, _k);
            _mtx_t0 += _bm_row.temp_min * _q;
            _mtx_t1 += _bm_row.temp_max * _q;
            _mtx_p0 += _bm_row.psi_min * _q;
            _mtx_p1 += _bm_row.psi_max * _q;
            _mtx_w += _q;
        }
        var _melt = 1500.0;
        if (string_pos("tungsten", _k) > 0 || string_pos("_w", _k) > 0) {
            _melt = 3422.0;
        } else if (string_pos("titanium", _k) > 0 || string_pos("_ti", _k) > 0) {
            _melt = 1668.0;
        } else if (string_pos("carbon", _k) > 0 || string_pos("silica", _k) > 0 || string_pos("graphene", _k) > 0 || string_pos("_c", _k) > 0 || string_pos("_si", _k) > 0) {
            _melt = 3550.0;
            _c_amt += _q;
        } else if (string_pos("tritium", _k) > 0 || string_pos("deuterium", _k) > 0 || string_pos("_h", _k) > 0) {
            _melt = 50.0;
            _v_amt += _q;
        } else if (string_pos("flux", _k) > 0 || string_pos("_y", _k) > 0 || string_pos("_nd", _k) > 0 || string_pos("_nb", _k) > 0) {
            _melt = 1520.0;
            _f_amt += _q;
        } else if (string_pos("_os", _k) > 0 || string_pos("_ir", _k) > 0 || string_pos("_ta", _k) > 0) {
            _melt = 3033.0;
        }
        _sum_melt += _melt * _q;
    }

    if (_tot <= 0) return { t_min: 1800, t_max: 3500, p_min: 500, p_max: 4000, t_opt: 2400, p_opt: 1600 };

    if (_mtx_w == _tot && _mtx_w > 0) {
        var _mt0 = floor(_mtx_t0 / _mtx_w);
        var _mt1 = floor(_mtx_t1 / _mtx_w);
        var _mp0 = floor(_mtx_p0 / _mtx_w);
        var _mp1 = floor(_mtx_p1 / _mtx_w);
        return {
            t_min: _mt0,
            t_max: max(_mt0 + 300, _mt1),
            p_min: _mp0,
            p_max: max(_mp0 + 400, _mp1),
            t_opt: floor((_mt0 + max(_mt0 + 300, _mt1)) * 0.5),
            p_opt: floor((_mp0 + max(_mp0 + 400, _mp1)) * 0.5)
        };
    }

    var _melt_avg = _sum_melt / _tot;
    var _c_rat = _c_amt / _tot;
    var _v_rat = _v_amt / _tot;
    var _f_rat = _f_amt / _tot;

    var _t_min = clamp(floor(_melt_avg * 0.72), 1400, 4000);
    var _t_max = clamp(floor(_melt_avg + ((_f_rat >= 0.10) ? 1600 : 1200)), _t_min + 400, 4950);
    if (_v_rat > 0.35 && _f_rat < 0.15) _t_max = min(_t_max, 3450);

    var _p_min = (_c_rat > 0.40) ? 1600 : 200;
    var _p_max = (_v_rat > 0.30) ? 7500 : 9500;
    var _t_opt = floor((_t_min + _t_max) * 0.5);
    var _p_opt = max(_p_min + 400, min(_p_max - 400, floor((_p_min + _p_max) * 0.45)));
    return { t_min: _t_min, t_max: _t_max, p_min: _p_min, p_max: _p_max, t_opt: _t_opt, p_opt: _p_opt };
}

/// @function scr_alloy_codex_get_recipe_targets(_entry)
/// @description Returns complete recipe settings for a Codex entry with fallback to scr_alloy_get_target_window for legacy entries.
function scr_alloy_codex_get_recipe_targets(_entry) {
    if (!is_struct(_entry)) {
        return {
            target_temp: 2400,
            target_pressure: 1600,
            process_method: "OIL_QUENCH",
            dopant_id: "",
            dopant_key: "",
            dopant_label: "",
            raw_inputs: {}
        };
    }
    var _ri = (variable_struct_exists(_entry, "raw_inputs") && is_struct(_entry.raw_inputs)) ? _entry.raw_inputs : {};
    var _win = scr_alloy_get_target_window(_ri);
    var _tt = (variable_struct_exists(_entry, "target_temp") && is_numeric(_entry.target_temp)) ? _entry.target_temp : _win.t_opt;
    var _tp = (variable_struct_exists(_entry, "target_pressure") && is_numeric(_entry.target_pressure)) ? _entry.target_pressure : _win.p_opt;
    var _pm = (variable_struct_exists(_entry, "process_method") && is_string(_entry.process_method) && _entry.process_method != "") ? _entry.process_method : "OIL_QUENCH";
    var _did = variable_struct_exists(_entry, "dopant_id") ? string(_entry.dopant_id) : "";
    var _dkey = variable_struct_exists(_entry, "dopant_key") ? string(_entry.dopant_key) : _did;
    var _dlbl = variable_struct_exists(_entry, "dopant_label") ? string(_entry.dopant_label) : ((_did != "") ? string_upper(_did) : "");
    return {
        target_temp: _tt,
        target_pressure: _tp,
        process_method: _pm,
        dopant_id: _did,
        dopant_key: _dkey,
        dopant_label: _dlbl,
        raw_inputs: _ri
    };
}
