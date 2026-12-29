# Document 78: 1 Starter Part Set, Alloy-Driven Part Fabrication & Stat-Based Faction Roles -- `[Machine-A]` GML Implementation Spec

**Version:** 1.1.0  
**Ticket:** `A-060` (P1, `[LANE-A]`)  
**Base HEAD:** `9dae258` (verified 2026-12-29)  
**Authored By:** `[Machine-C]` (Data, Headless Sims & Spec Lane)  
**Target Implementer:** `[Machine-A]` (GML Gameplay, UI, `.yyp` Bundling & Proton QA Lane)  
**Companion Data & Sim Files:**
- Master Data: `datafiles/parts_fabrication.json` (37 craftable parts, 6 starter parts, 1-stage CNC machining zones, 6-role classifier & 6-faction procurement profiles)
- Headless Validator: `tools/sim_parts_fabrication.py`

---

## 0. Executive Summary & Hard Invariants

`A-060` converts Hangar part progression from a 19-part pre-unlocked sandbox with manual role buttons (`BALANCED`/`HEAVY`/`INTERCEPTOR`) into an alloy-driven engineering loop:

1. **1 Starter Part Set Only:** New campaigns (and `reset_campaign_state()`) start with **1 part per slot** (`6` total parts) matching `skip_tutorial()`.
2. **Alloy-Fed 1-Stage CNC Part Fabrication:** Players unlock parts via R&D tech + Crucible Tier, then machine them from forged Crucible Alloys, Credits, and salvage via a crisp single-stage CNC timing modal (`part_machining_active`).
3. **Stat-Derived Faction Roles:** Manual Mech Builder role preset buttons (`_ql_lbls` at `obj_HQTerminal/Draw_64.gml:6725-6744`) are removed; chassis role (`HEAVY_SIEGE_WALL`, `INTERCEPTOR_SKIRMISHER`, `DEEP_VOID_VANGUARD`, `PRECISION_STRIKER`, `RAIDER_BRAWLER`, `MULTI_ROLE_MAINSTAY`) and 6-faction procurement suitability are derived live from engineered stats (`Armor`, `Speed`, `Power`, `Mass`, `Weaponry`).

### Non-Negotiable Preservation Invariants
- **Keep `craft_modular_part()` (`obj_GameManager/Create_0.gml:5378`)** with `get_scarcity_surcharge_mult()` intact (checked by `tools/test_competitor_ai_antagonist.py:323`).
- **Keep `squad_slot_roles` (`obj_HQTerminal/Create_0.gml:2507`, `Draw_64.gml:6565-6587`) untouched** -- those are tactical sortie formation tags on `factory_subtab == 0`, NOT Mech Builder presets.
- **Keep `get_trial_corporate_modifiers()` & `round(_mpc.req_armor * 5.2)` (`obj_FactionManager/Create_0.gml:2445, 2477`) intact** so `sim_economy_pacing.py` and `test_competitor_ai_antagonist.py` remain 100% green.
- **Keep `if (!weld_active && !quench_active)` outer header (`obj_HQTerminal/Step_0.gml:449`) intact** -- `test_release_readiness.py` Check 9 parses that exact `if (...)` line with regex! Check `part_machining_active` *inside* the block instead.

---

## 1. `MechMakerConcept.yyp` Bundling Registration (MANDATORY)

`datafiles/parts_fabrication.json` MUST be registered inside `HEAD:MechMakerConcept.yyp` -> `IncludedFiles[]` (`HEAD:MechMakerConcept.yyp:22-320`, right beside `narrative_events.json` at `L302-310` and `solar_mining_nodes.json` at `L311-319`) so Windows/Proton standalone builds package it into `working_directory`. Use strict multi-line `indent=2` JSON with **zero trailing commas inside objects**:

```json
    {
      "$GMIncludedFile": "",
      "%Name": "parts_fabrication.json",
      "CopyToMask": -1,
      "filePath": "datafiles",
      "name": "parts_fabrication.json",
      "resourceType": "GMIncludedFile",
      "resourceVersion": "2.0"
    },
```

*(Place before `solar_mining_nodes.json` at `HEAD:MechMakerConcept.yyp:311` with the trailing comma between array elements and NO trailing comma after `"2.0"`, or after `solar_mining_nodes.json` adding a comma to its `}` and omitting the comma on the final entry.)*

---

## 2. `objects/obj_GameManager/Create_0.gml` Changes

### 2.1 Lock `inventory.parts` (`L2734-2766`) & `reset_campaign_state()` (`L8638`) to 1 Starter Part Set

**Placement Rule:** Define `get_starter_parts_struct` **ABOVE `inventory = { ... };` (`L2712`)** (at `L2711`, right before `// 5. Active Inventory Struct`) because `Create_0.gml` executes top-to-bottom! Then assign `parts: get_starter_parts_struct(),` at `L2734-2766` AND `inventory.parts = get_starter_parts_struct();` inside `reset_campaign_state()` right after `inventory.alloys` (`L8638`, before `inventory.deployable_mechs = [];`).

```gml
get_starter_parts_struct = function() {
    return {
        heads: [
            { id: "hd_vanguard_01", name: "HD-01 Vanguard Target-Lock", slot: "heads", armor: 120, mass: 4, power_draw: 2, bonus: "+15% Accuracy", cost_cr: 6000, quality_grade: "B" }
        ],
        torsos: [
            { id: "tr_aegis_03", name: "TR-03 Aegis Balanced Core", slot: "torsos", armor: 420, mass: 22, power_output: 34, bonus: "Multi-Role Core", cost_cr: 16000, quality_grade: "B" }
        ],
        arms: [
            { id: "am_colossus_01", name: "AM-01 Colossus Dual Arms", slot: "arms", armor: 260, mass: 16, power_draw: 4, bonus: "+25% Recoil Control", cost_cr: 8000, quality_grade: "B" }
        ],
        legs: [
            { id: "lg_vanguard_01", name: "LG-01 Vanguard Walkers", slot: "legs", armor: 340, mass: 24, power_draw: 5, base_speed: 48, bonus: "+30% Stability", cost_cr: 10000, quality_grade: "B" }
        ],
        backpacks: [
            { id: "bp_heavy_01", name: "BP-01 Heavy Booster", slot: "backpacks", armor: 140, mass: 12, power_draw: 3, boost_bonus: 35, bonus: "High Thrust", cost_cr: 7000, quality_grade: "B" }
        ],
        weapons: [
            { id: "wp_starter_mg_90", name: "90mm Machine Gun", slot: "weapons", armor: 60, mass: 8, power_draw: 2, damage: 110, bonus: "Reliable Kinetic", cost_cr: 4000, quality_grade: "B" }
        ]
    };
};
```

*(Combined starter stats: `armor=1340`, `net_power=+18 MW`, `mass=86t`, `walk_speed=29`, `boost_speed=64 km/h`, `combat_rating=464`, `cost_cr=51000` -> classifies as `MULTI_ROLE_MAINSTAY` and matches `skip_tutorial()` `L1033-1037`.)*

### 2.2 Load `datafiles/parts_fabrication.json` (`!= -1` + `try/catch` + Embedded Fallback)

Place near `load_competitor_ai_lore()` (`L3211-3240`) and **immediately invoke `load_parts_fabrication_data();` right after its definition** (matching `load_competitor_ai_lore();` at `L3240`):

```gml
parts_fabrication_data = undefined;

load_parts_fabrication_data = function() {
    var _paths = [
        "parts_fabrication.json",
        "datafiles/parts_fabrication.json",
        working_directory + "parts_fabrication.json",
        working_directory + "datafiles/parts_fabrication.json"
    ];
    for (var _pi = 0; _pi < array_length(_paths); _pi++) {
        var _fp = _paths[_pi];
        if (!file_exists(_fp)) continue;
        var _buf_p = -1;
        try {
            _buf_p = buffer_load(_fp);
            if (_buf_p != -1) {
                var _raw_p = buffer_read(_buf_p, buffer_string);
                buffer_delete(_buf_p);
                _buf_p = -1;
                var _parsed_p = json_parse(_raw_p);
                if (is_struct(_parsed_p) && variable_struct_exists(_parsed_p, "starter_parts") && variable_struct_exists(_parsed_p, "fabrication_catalog")) {
                    parts_fabrication_data = sanitize_lore_value(_parsed_p);
                    show_debug_message("[obj_GameManager] Loaded parts_fabrication.json from " + _fp);
                    return true;
                }
            }
        } catch (_ex_p) {
            if (_buf_p != -1 && buffer_exists(_buf_p)) buffer_delete(_buf_p);
            show_debug_message("[obj_GameManager] Warning loading parts_fabrication.json: " + string(_ex_p));
        }
    }
    parts_fabrication_data = {
        starter_parts: get_starter_parts_struct(),
        fabrication_catalog: { heads: [], torsos: [], arms: [], legs: [], backpacks: [], weapons: [] }
    };
    return false;
};
load_parts_fabrication_data();
```

### 2.3 Tech OR-Gate Helper: `is_part_recipe_unlocked(_entry)`

Handles all 37 catalog entries, including the 6 mutually-exclusive fork parts (`tr_sol_05`, `bp_tachyon_05`, `am_aerogel_04`, `lg_aerogel_04`, `bp_aerogel_04`, `lg_damascus_05`) whose `recipe.req_tech_ids` lists 2 OR-linked tech IDs:

```gml
is_part_recipe_unlocked = function(_entry) {
    if (!is_struct(_entry) || !variable_struct_exists(_entry, "recipe")) return false;
    var _rec = _entry.recipe;
    var _ctier = variable_struct_exists(facilities, "crucible_tier") ? facilities.crucible_tier : 1;
    var _req_ct = variable_struct_get(_rec, "req_crucible_tier") ?? 1;
    if (_ctier < _req_ct) return false;

    var _tids = variable_struct_get(_rec, "req_tech_ids");
    if (!is_array(_tids) || array_length(_tids) == 0) return true;
    for (var _ti = 0; _ti < array_length(_tids); _ti++) {
        if (scr_research_is_unlocked(_tids[_ti])) return true;
    }
    return false;
};
```

### 2.4 Scarcity, Salvage Gate & Machining Resolution (`can_start_part_machining` + `fabricate_part_with_machining`)

Add directly below `craft_modular_part()` (`L5424`) inside `obj_GameManager/Create_0.gml`:

```gml
can_start_part_machining = function(_entry) {
    if (!is_struct(_entry) || !variable_struct_exists(_entry, "recipe")) {
        return { ok: false, reason: "Invalid part recipe", eff_cr: 0, sc_mult: 1.0 };
    }
    if (!is_part_recipe_unlocked(_entry)) {
        return { ok: false, reason: "LOCKED: Requires R&D Tech & Crucible T" + string(_entry.recipe.req_crucible_tier), eff_cr: 0, sc_mult: 1.0 };
    }
    var _rec = _entry.recipe;
    var _sc_mult = max(get_scarcity_surcharge_mult("Silica"), get_scarcity_surcharge_mult("Flux"));
    var _eff_cr = round(_rec.cost_cr * _sc_mult);
    if (funds < _eff_cr) {
        return { ok: false, reason: "NEED " + string(_eff_cr) + " Cr", eff_cr: _eff_cr, sc_mult: _sc_mult };
    }
    if (get_alloy(_rec.req_alloy) < _rec.req_alloy_qty) {
        return { ok: false, reason: "NEED " + string(_rec.req_alloy_qty) + "x " + _rec.req_alloy, eff_cr: _eff_cr, sc_mult: _sc_mult };
    }
    var _sal = variable_struct_get(_rec, "salvage_inputs") ?? [];
    for (var _si = 0; _si < array_length(_sal); _si++) {
        var _s = _sal[_si];
        var _have_s = (_s.pool == "inventory.alloys") ? get_alloy(_s.id) : get_raw_material(_s.id);
        if (_have_s < _s.qty) {
            return { ok: false, reason: "NEED " + string(_s.qty) + "x " + _s.id, eff_cr: _eff_cr, sc_mult: _sc_mult };
        }
    }
    return { ok: true, reason: "READY", eff_cr: _eff_cr, sc_mult: _sc_mult };
};

fabricate_part_with_machining = function(_entry, _cursor_val) {
    var _gate = can_start_part_machining(_entry);
    if (!_gate.ok) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_gate.reason, c_red);
        return { passed: false, grade: "F", part: undefined, setup_fee: 0, eff_cr: _gate.eff_cr, error: _gate.reason };
    }
    var _rec = _entry.recipe;
    var _eff_cr = _gate.eff_cr;
    var _c = clamp(_cursor_val, 0.0, 1.0);

    // 1. Fail zone (<0.20 or >0.80): 25% setup fee + 100% alloy & salvage refunded + +1 item_slag
    if (_c < 0.20 || _c > 0.80) {
        var _setup_fee = floor(_eff_cr * 0.25);
        spend_funds(_setup_fee);
        add_raw_material("item_slag", 1);
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("MACHINING SCRAP! -" + string(_setup_fee) + " Cr setup fee, +1 Slag (Alloy & Salvage refunded).", c_orange);
        }
        return { passed: false, grade: "F", part: undefined, setup_fee: _setup_fee, eff_cr: _eff_cr, error: "OFF_TOLERANCE" };
    }

    // 2. Pass zones: B [0.20..0.34, 0.66..0.80], A [0.34..0.44, 0.56..0.66], S [0.44..0.56]
    var _grade = "B";
    var _prim_mult = 1.00;
    var _mass_mult = 1.00;
    var _pwr_draw_delta = 0;
    var _pwr_out_delta = 0;
    if (_c >= 0.44 && _c <= 0.56) {
        _grade = "S"; _prim_mult = 1.15; _mass_mult = 0.90; _pwr_draw_delta = -1; _pwr_out_delta = 2;
    } else if ((_c >= 0.34 && _c < 0.44) || (_c > 0.56 && _c <= 0.66)) {
        _grade = "A"; _prim_mult = 1.08; _mass_mult = 0.95; _pwr_draw_delta = 0; _pwr_out_delta = 1;
    }

    // Deduct Credits, Alloy & Salvage
    spend_funds(_eff_cr);
    spend_alloy(_rec.req_alloy, _rec.req_alloy_qty);
    var _sal = variable_struct_get(_rec, "salvage_inputs") ?? [];
    for (var _si = 0; _si < array_length(_sal); _si++) {
        var _s = _sal[_si];
        if (_s.pool == "inventory.alloys") spend_alloy(_s.id, _s.qty);
        else spend_raw_material(_s.id, _s.qty);
    }

    // Build scaled part with assembly_cost_cr (prevents double-charging full recipe.cost_cr)
    var _slot = _entry.slot;
    var _asm_cr = variable_struct_get(_entry, "assembly_cost_cr") ?? clamp(floor(_rec.cost_cr * 0.25), 2000, 15000);
    var _part = {
        id: _entry.id,
        name: _entry.name + ((_grade == "A" || _grade == "S") ? (" [" + _grade + "]") : ""),
        slot: _slot,
        armor: round(_entry.armor * _prim_mult),
        mass: max(1, floor(_entry.mass * _mass_mult)),
        bonus: _entry.bonus,
        cost_cr: _asm_cr,
        quality_grade: _grade
    };
    if (_slot == "torsos") {
        _part.power_output = round(_entry.power_output * _prim_mult) + _pwr_out_delta;
    } else {
        _part.power_draw = max(1, _entry.power_draw + _pwr_draw_delta);
    }
    if (_slot == "legs") _part.base_speed = round(_entry.base_speed * _prim_mult);
    else if (_slot == "backpacks") _part.boost_bonus = round(_entry.boost_bonus * _prim_mult);
    else if (_slot == "weapons") _part.damage = round(_entry.damage * _prim_mult);

    add_part_to_inventory(_part);

    // Auto-equip newly fabricated part in obj_HQTerminal Mech Builder
    if (instance_exists(obj_HQTerminal)) {
        var _new_idx = max(0, array_length(variable_struct_get(inventory.parts, _slot)) - 1);
        if (_slot == "heads") obj_HQTerminal.assembly_head_idx = _new_idx;
        else if (_slot == "torsos") obj_HQTerminal.assembly_torso_idx = _new_idx;
        else if (_slot == "arms") obj_HQTerminal.assembly_arms_idx = _new_idx;
        else if (_slot == "legs") obj_HQTerminal.assembly_legs_idx = _new_idx;
        else if (_slot == "backpacks") obj_HQTerminal.assembly_bp_idx = _new_idx;
        else if (_slot == "weapons") obj_HQTerminal.assembly_wp_idx = _new_idx;
        obj_HQTerminal.show_toast("MACHINED [" + _grade + "]: " + _part.name + " added & equipped!", (_grade == "S") ? c_yellow : c_lime);
    }
    return { passed: true, grade: _grade, part: _part, setup_fee: 0, eff_cr: _eff_cr, error: "" };
};
```

### 2.5 Optional `_role_intent` on `save_foundry_variant()` (`L5068, L5089`)

Change signature (`L5068`) to:
```gml
save_foundry_variant = function(_name, _alloy_id, _tier_reactor, _tier_hyd, _tier_thruster, _wpns_arr, _prop_id, _role_intent = "") {
```
And derive `role_intent` from `_st` (`L5089`):
```gml
var _derived_role = scr_classify_mech_role(_st);
// ...
role_intent: (_role_intent != "") ? _role_intent : _derived_role.id,
```

---

## 3. Shared Classification & Procurement Scoring (`scr_classify_mech_role` & `scr_score_mech_for_faction`)

Place both functions in a globally accessible script (e.g., at the bottom of `scripts/scr_research_tree_system/scr_research_tree_system.gml`, or in a new `.yyp`-registered script) so `obj_GameManager`, `obj_HQTerminal`, and `obj_FactionManager` share identical math.

### 3.1 `scr_classify_mech_role(_stats)`

```gml
function scr_classify_mech_role(_stats) {
    var _arm = variable_struct_get(_stats, "armor_rating") ?? (variable_struct_get(_stats, "armor") ?? 1340);
    var _spd = variable_struct_get(_stats, "boost_speed") ?? (variable_struct_get(_stats, "speed") ?? 64);
    var _pwr = variable_struct_get(_stats, "net_power") ?? (variable_struct_get(_stats, "power_output") ?? 18);
    var _mas = variable_struct_get(_stats, "total_mass") ?? (variable_struct_get(_stats, "weight_tonnes") ?? (variable_struct_get(_stats, "mass") ?? 86));
    var _dmg = variable_struct_get(_stats, "weapon_damage") ?? 0;
    if (_dmg <= 0 && variable_struct_exists(_stats, "part_composition") && is_struct(_stats.part_composition) && variable_struct_exists(_stats.part_composition, "weapon")) {
        _dmg = variable_struct_get(_stats.part_composition.weapon, "damage") ?? 0;
    }
    if (_dmg <= 0) _dmg = variable_struct_get(_stats, "final_dmg") ?? 110;

    if ((_arm >= 1480 && _mas >= 95) || _arm >= 1620) {
        return { id: "HEAVY_SIEGE_WALL", label: "HEAVY SIEGE WALL" };
    }
    if (_spd >= 100 && _mas <= 68 && _arm < 1180) {
        return { id: "INTERCEPTOR_SKIRMISHER", label: "INTERCEPTOR SKIRMISHER" };
    }
    if (_pwr >= 20 && _spd >= 90 && _arm >= 1100) {
        return { id: "DEEP_VOID_VANGUARD", label: "DEEP VOID VANGUARD" };
    }
    if (_dmg >= 240 && _pwr >= 12) {
        return { id: "PRECISION_STRIKER", label: "PRECISION STRIKER" };
    }
    if ((_dmg >= 150 && _spd >= 70 && _arm >= 1150) || (_arm >= 1360 && _dmg >= 150)) {
        return { id: "RAIDER_BRAWLER", label: "RAIDER BRAWLER" };
    }
    return { id: "MULTI_ROLE_MAINSTAY", label: "MULTI-ROLE MAINSTAY" };
}
```

### 3.2 `scr_score_mech_for_faction(_stats, _faction_id)` (Complete Implementation)

Returns `{ role, suit_pct, pill_tag, pill_col, mass_efficiency_delta, role_synergy_bonus, gate_passed, gate_reason }`. Uses `weights_5stat` from `datafiles/parts_fabrication.json` for `suit_pct` (`0..100`) and UI suitability pills (`"PREF"` / `"FIT"` / `"LOW"` / `"FAIL GATE"`), while `obj_FactionManager` keeps `incumbent_doctrines` 4-stat ratios + `mass_efficiency_delta` + `role_synergy_bonus`:

```gml
function scr_score_mech_for_faction(_stats, _faction_id) {
    var _role = scr_classify_mech_role(_stats);
    var _arm = variable_struct_get(_stats, "armor_rating") ?? (variable_struct_get(_stats, "armor") ?? 1340);
    var _spd = variable_struct_get(_stats, "boost_speed") ?? (variable_struct_get(_stats, "speed") ?? 64);
    var _pwr = variable_struct_get(_stats, "net_power") ?? (variable_struct_get(_stats, "power_output") ?? 18);
    var _mas = variable_struct_get(_stats, "total_mass") ?? (variable_struct_get(_stats, "weight_tonnes") ?? (variable_struct_get(_stats, "mass") ?? 86));
    var _dmg = variable_struct_get(_stats, "weapon_damage") ?? 0;
    if (_dmg <= 0 && variable_struct_exists(_stats, "part_composition") && is_struct(_stats.part_composition) && variable_struct_exists(_stats.part_composition, "weapon")) {
        _dmg = variable_struct_get(_stats.part_composition.weapon, "damage") ?? 0;
    }
    if (_dmg <= 0) _dmg = variable_struct_get(_stats, "final_dmg") ?? 110;

    // Faction profile lookup matching datafiles/parts_fabrication.json
    var _mode = "NEUTRAL";
    var _w5 = { arm: 0.22, spd: 0.22, pwr: 0.14, mas: 0.10, wpn: 0.32 };
    var _pref = ["RAIDER_BRAWLER", "MULTI_ROLE_MAINSTAY"];
    var _sec  = ["INTERCEPTOR_SKIRMISHER", "PRECISION_STRIKER"];
    var _req_arm_base = 130;

    if (_faction_id == "faction_a") {
        _mode = "HEAVY"; _w5 = { arm: 0.36, spd: 0.08, pwr: 0.14, mas: 0.12, wpn: 0.30 };
        _pref = ["HEAVY_SIEGE_WALL", "RAIDER_BRAWLER"]; _sec = ["MULTI_ROLE_MAINSTAY"]; _req_arm_base = 180;
    } else if (_faction_id == "faction_b") {
        _mode = "LIGHT"; _w5 = { arm: 0.10, spd: 0.36, pwr: 0.24, mas: 0.12, wpn: 0.18 };
        _pref = ["INTERCEPTOR_SKIRMISHER", "DEEP_VOID_VANGUARD"]; _sec = ["PRECISION_STRIKER"]; _req_arm_base = 120;
    } else if (_faction_id == "faction_d") {
        _mode = "NEUTRAL"; _w5 = { arm: 0.18, spd: 0.22, pwr: 0.22, mas: 0.10, wpn: 0.28 };
        _pref = ["PRECISION_STRIKER", "DEEP_VOID_VANGUARD"]; _sec = ["MULTI_ROLE_MAINSTAY"]; _req_arm_base = 135;
    } else if (_faction_id == "faction_e") {
        _mode = "LIGHT"; _w5 = { arm: 0.12, spd: 0.34, pwr: 0.24, mas: 0.12, wpn: 0.18 };
        _pref = ["DEEP_VOID_VANGUARD", "INTERCEPTOR_SKIRMISHER"]; _sec = ["PRECISION_STRIKER"]; _req_arm_base = 125;
    } else if (_faction_id == "faction_f") {
        _mode = "HEAVY"; _w5 = { arm: 0.28, spd: 0.10, pwr: 0.26, mas: 0.10, wpn: 0.26 };
        _pref = ["HEAVY_SIEGE_WALL", "PRECISION_STRIKER"]; _sec = ["DEEP_VOID_VANGUARD"]; _req_arm_base = 160;
    }

    var _mass_score = 100.0;
    if (_mode == "LIGHT") _mass_score = clamp(round(100.0 * (75.0 / max(40.0, _mas))), 40.0, 150.0);
    else if (_mode == "HEAVY") _mass_score = clamp(round(100.0 * (_mas / 95.0)), 60.0, 130.0);
    else _mass_score = clamp(round(100.0 * (85.0 / max(45.0, _mas))), 60.0, 125.0);

    var _mass_delta = clamp((_mass_score - 100.0) * _w5.mas, -8.0, 8.0);
    var _syn_bonus = (array_get_index(_pref, _role.id) >= 0) ? 6.0 : ((array_get_index(_sec, _role.id) >= 0) ? 3.0 : 0.0);

    var _min_arm = round(_req_arm_base * 4.5);
    var _gate_ok = (_pwr >= 0) && (_arm >= _min_arm);
    var _gate_reason = "";
    if (_pwr < 0) _gate_reason = "Net Power < 0 MW";
    else if (_arm < _min_arm) _gate_reason = "Armor < " + string(_min_arm);

    // 0..100 UI Suitability Score (weights_5stat)
    var _s_arm = clamp((_arm / 1340.0) * 75.0, 20.0, 100.0);
    var _s_spd = clamp((_spd / 70.0) * 72.0, 20.0, 100.0);
    var _s_pwr = (_pwr < 0) ? 10.0 : clamp(50.0 + (_pwr * 2.0), 20.0, 100.0);
    var _s_mas = clamp(_mass_score * 0.72, 20.0, 100.0);
    var _s_wpn = clamp((_dmg / 180.0) * 72.0, 20.0, 100.0);
    var _suit_pct = clamp(round((_s_arm * _w5.arm) + (_s_spd * _w5.spd) + (_s_pwr * _w5.pwr) + (_s_mas * _w5.mas) + (_s_wpn * _w5.wpn) + _syn_bonus), 0, 100);
    if (!_gate_ok) _suit_pct = min(_suit_pct, 39);

    var _pill_tag = "LOW";
    var _pill_col = make_color_rgb(255, 175, 85);
    if (!_gate_ok) { _pill_tag = "FAIL GATE"; _pill_col = c_red; }
    else if (_suit_pct >= 78 || _syn_bonus >= 6.0) { _pill_tag = "PREF"; _pill_col = make_color_rgb(90, 245, 145); }
    else if (_suit_pct >= 62) { _pill_tag = "FIT"; _pill_col = make_color_rgb(100, 220, 255); }

    return {
        role: _role,
        suit_pct: _suit_pct,
        pill_tag: _pill_tag,
        pill_col: _pill_col,
        mass_efficiency_delta: _mass_delta,
        role_synergy_bonus: _syn_bonus,
        gate_passed: _gate_ok,
        gate_reason: _gate_reason
    };
}
```

---

## 4. `objects/obj_FactionManager/Create_0.gml` Changes

1. **Extend `incumbent_doctrines` (`L2378-2435`):** Add explicit `faction_e` and `faction_f` entries with all fields read by `get_incumbent_specs()` and `run_procurement_trial()`:
   ```gml
    faction_e: {
        id: "AST-01",
        name: "AST-01 Chariot",
        faction_name: "The Sidereal Sovereign League",
        role: "Zero-G Deep-Void Interceptor",
        armor: 650,
        power: 16,
        speed: 112,
        mass: 62,
        combat_rating: 525,
        weights: [0.12, 0.30, 0.38, 0.20],
        doctrine_focus: "Orbital Superiority & Zero-G Precision",
        evaluator: "Premier Selene Vance-Astraea (Sidereal High Council)"
    },
    faction_f: {
        id: "MAR-01",
        name: "MAR-01 Phobos",
        faction_name: "The Tharsis Machine Consensus",
        role: "High-Output Heavy Siege & Thermal Anchor",
        armor: 832,
        power: 18,
        speed: 58,
        mass: 90,
        combat_rating: 540,
        weights: [0.32, 0.28, 0.12, 0.28],
        doctrine_focus: "Heavy Armor & High-Output Reactor Endurance",
        evaluator: "Archon Vael-0 (Tharsis Machine Consensus)"
    }
   ```
2. **Preserve `get_incumbent_specs()` (`L2437-2475`) & `get_trial_corporate_modifiers()` (`L2477-2522`):** Keep `round(_mpc.req_armor * 5.2)` (`L2445`) untouched for `sim_economy_pacing.py`.
3. **Wire Stat-Role & Mass Efficiency in `run_procurement_trial()` (`L2524`):**
   - Read `_cand_mass = variable_struct_get(_mech, "total_mass") ?? (variable_struct_get(_mech, "weight_tonnes") ?? 86);`
   - Call `var _role_eval = scr_score_mech_for_faction(_mech, _faction_id);`
   - Add `_role_eval.mass_efficiency_delta + _role_eval.role_synergy_bonus` to `_base_weighted + ...` BEFORE the OSS Pitch multiplier.
   - Gate pass on hard spec check: `var _passed = (_role_eval.gate_passed && _composite_score >= 100.0);` (if `!_role_eval.gate_passed`, append `" [" + _role_eval.gate_reason + "]"` to `_report`).
   - Return `derived_role: _role_eval.role.label`, `derived_role_id: _role_eval.role.id`, `mass_efficiency_delta: _role_eval.mass_efficiency_delta`, `role_synergy_bonus: _role_eval.role_synergy_bonus`, and `hard_gate_ok: _role_eval.gate_passed`.
4. **Wire Stat-Role & Mass Efficiency in `run_procurement_trial_phase()` (`L2714`):**
   - After applying emergency refinements to `_cand_armor`, `_cand_power`, `_cand_speed`, `_cand_combat` (`L2734-2737`), compute `_cand_mass = variable_struct_get(_mech, "total_mass") ?? (variable_struct_get(_mech, "weight_tonnes") ?? 86);`
   - Pass the **refinement-adjusted** stats struct into `scr_score_mech_for_faction`:
     ```gml
     var _adj_stats = {
         armor_rating: _cand_armor,
         power_output: _cand_power,
         speed: _cand_speed,
         total_mass: _cand_mass,
         combat_rating: _cand_combat,
         part_composition: variable_struct_get(_mech, "part_composition")
     };
     var _role_eval = scr_score_mech_for_faction(_adj_stats, _faction_id);
     ```
   - Add `_role_eval.mass_efficiency_delta + _role_eval.role_synergy_bonus` before OSS multiplier, require `_role_eval.gate_passed` for `_passed = true`, and include `derived_role`, `derived_role_id`, `mass_efficiency_delta`, `role_synergy_bonus`, and `hard_gate_ok` on the return struct.

---

## 5. `objects/obj_HQTerminal/{Create_0,Step_0,Draw_64}.gml` Changes

### 5.1 `Create_0.gml`
- Add Part Fabrication state variables alongside `weld_active` / `quench_active` (`L549-594`):
  ```gml
  part_fab_drawer_open = false;
  part_fab_slot_idx = 0;       // 0..5 (heads..weapons)
  part_fab_selected_idx = 0;   // index inside parts_fabrication_data.fabrication_catalog.<slot>
  part_machining_active = false;
  part_machining_recipe = undefined;
  part_machining_cursor = 0.0;
  part_machining_dir = 1;
  part_machining_timer = 300;
  part_machining_last_result = undefined;
  ```
- **CRITICAL (`final_hull` `0.55x` vs `armor_rating` & cleared `pending_unified_prototype` in `weld_complete_calibration()` at `L1150-1266`):**
  - Line `1159` clears `pending_unified_prototype = undefined;` BEFORE `L1216-1266`!
  - Capture `_pending_armor`, `_pending_mass`, and `_pending_net_pwr` **BEFORE line `1159`**:
    ```gml
    var _pending_armor = 1340;
    var _pending_mass = 86;
    var _pending_net_pwr = 18;
    if (!is_undefined(pending_unified_prototype)) {
        _pending_armor = floor((variable_struct_get(pending_unified_prototype, "armor_rating") ?? 1340) * (1.0 + _hp_pct / 100.0));
        _pending_mass = variable_struct_get(pending_unified_prototype, "total_mass") ?? 86;
        _pending_net_pwr = variable_struct_get(pending_unified_prototype, "net_power") ?? 18;
        ...
    ```
  - At `L1191-1266`, keep `_final_hull` as `0.55x * armor_rating` for combat HP display, while reading full unscaled `_final_armor_rating = variable_struct_get(_fm_last, "armor_rating") ?? _pending_armor;`, `_final_mass = variable_struct_get(_fm_last, "weight_tonnes") ?? _pending_mass;`, and `_final_net_pwr = variable_struct_get(_fm_last, "power_output") ?? _pending_net_pwr;`.
  - Compute `ter_score`/`col_score`/`zai_score` using `scr_score_mech_for_faction`:
    ```gml
    var _sum_stats = { armor_rating: _final_armor_rating, boost_speed: _final_spd, net_power: _final_net_pwr, total_mass: _final_mass, final_dmg: _final_dmg };
    var _grd_bon = (_grade == "S") ? 12 : ((_grade == "A") ? 8 : ((_grade == "B") ? 4 : 0));
    var _sum_ter = scr_score_mech_for_faction(_sum_stats, "faction_a");
    var _sum_col = scr_score_mech_for_faction(_sum_stats, "faction_b");
    var _sum_zai = scr_score_mech_for_faction(_sum_stats, "faction_d");
    var _ter_sc  = clamp(_sum_ter.suit_pct + _grd_bon, 40, 99);
    var _col_sc  = clamp(_sum_col.suit_pct + _grd_bon, 40, 99);
    var _zai_sc  = clamp(_sum_zai.suit_pct + _grd_bon, 40, 99);
    ```
  - Store `armor_rating: _final_armor_rating`, `total_mass: _final_mass`, `net_power: _final_net_pwr`, and `derived_role: _sum_ter.role.label` on `build_mg_summary`.
- **CRITICAL (`start_military_trial_showcase(_fac_id, _sm)` at `L1499-1757`):**
  - **NEVER pass `_fh` (`final_hull`, which is `0.55x * armor_rating`) as `armor_rating` into `scr_score_mech_for_faction()`!**
  - Read:
    ```gml
    var _farmor = variable_struct_get(_sm, "armor_rating") ?? round(_fh / 0.55);
    var _fmass  = variable_struct_get(_sm, "total_mass") ?? (variable_struct_get(_sm, "weight_tonnes") ?? 86);
    var _fnet   = variable_struct_get(_sm, "net_power") ?? (variable_struct_get(_sm, "power_output") ?? 18);
    var _role_eval = scr_score_mech_for_faction({
        armor_rating: _farmor,
        boost_speed: _fs,
        net_power: _fnet,
        total_mass: _fmass,
        final_dmg: _fd
    }, _fac_id);
    ```
  - Add `round(_role_eval.mass_efficiency_delta + _role_eval.role_synergy_bonus)` to `_base_tot`, and store `derived_role: _role_eval.role.label` on `trial_showcase`.

### 5.2 `Step_0.gml` (Strict Modal & QA Guard Compliance)
1. **Mutual Exclusion & CNC Cursor Tick (near `quench_active` at `L246`):**
   ```gml
   if (part_machining_active) {
       var _rec_tier = is_struct(part_machining_recipe) ? (variable_struct_get(part_machining_recipe.recipe, "req_tech_tier") ?? 0) : 0;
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
   ```
2. **Post-Prologue VN Guard (`L449`) -- CRITICAL `test_release_readiness.py` Check 9:**
   - **DO NOT** alter the outer `if (!weld_active && !quench_active)` line!
   - Add `var _mach_blk = (variable_instance_exists(id, "part_machining_active") && part_machining_active);` inside line `450` and wrap the inner `ep_foundry_calibration` / `ep_syndicate_standdown` / `pending_memorial_wake` triggers in `if (!_mach_blk) { ... }`.
3. **`_high_prio_modal` (`L477-505`), `vk_escape` (`L554-680`), & `_hq_modal_blocked` (`L685-713`):**
   - Add `(variable_instance_exists(id, "part_machining_active") && part_machining_active)` and `(variable_instance_exists(id, "part_fab_drawer_open") && part_fab_drawer_open)` to `_high_prio_modal` and `_hq_modal_blocked`.
   - Inside `if (keyboard_check_pressed(vk_escape))` BEFORE fallback branches (`L660`), handle `part_machining_active` (zero-consume abort: `part_machining_active = false; part_machining_recipe = undefined; _esc_handled = true;`) and `part_fab_drawer_open` (`part_fab_drawer_open = false; _esc_handled = true;`).

### 5.3 `Draw_64.gml`
1. **`_modal_blocking` (`L16`):** Add `(variable_instance_exists(id, "part_machining_active") && part_machining_active)` and `(variable_instance_exists(id, "part_fab_drawer_open") && part_fab_drawer_open)`.
2. **Forward `armor_rating`, `total_mass`, `net_power` at ALL 4 `start_military_trial_showcase()` Call Sites:**
   - `Draw_64.gml:6507` (Fleet card 1-click Submit to Trial: add `armor_rating: variable_struct_get(_sel_m, "armor_rating") ?? round((variable_struct_get(_sel_m, "max_hp") ?? 750) / 0.55)`, `total_mass: variable_struct_get(_sel_m, "weight_tonnes") ?? 86`, `net_power: variable_struct_get(_sel_m, "power_output") ?? 18` to `_m_sm`).
   - `Draw_64.gml:7544` (Stage 6 Rollout screen: `_sm` comes from `build_mg_summary`, already populated with `armor_rating`, `total_mass`, `net_power` in Sec 5.1).
   - `Draw_64.gml:13732` (Beat 4 Patron Trial button: add `armor_rating`, `total_mass`, `net_power` to `_p_sm` from `_fm_m` or fallback `{ armor_rating: 1340, total_mass: 86, net_power: 18 }`).
   - `Draw_64.gml:16649` (`patron_summons_modal`: add `armor_rating`, `total_mass`, `net_power` to `_p_sm` from `_fm_m` or fallback `{ armor_rating: 1340, total_mass: 86, net_power: 18 }`).
3. **Remove Manual Role Presets (`L6725-6744`):**
   - Delete `_ql_lbls = ["BALANCED", "HEAVY", "INTERCEPTOR"];` and its 3 preset buttons.
   - Replace that top strip (`_ub_y + 34`, height `24`) with:
     - Left (`62%` width): Live Stat-Derived Role badge (`"ROLE: " + _derived_role.label + " (" + _wclass + ")"` via `scr_classify_mech_role({ armor_rating: _total_armor, boost_speed: _boost_speed, net_power: _net_power, total_mass: _total_mass, final_dmg: _wp.damage })`).
     - Right (`36%` width): `[+ FABRICATE PART]` button (sets `part_fab_drawer_open = true;` when `!weld_active && !quench_active && !part_machining_active`).
4. **Col 1 Slots (`L6746-6810`) & Col 3 Suitability (`L6980-7025`):**
   - On each of the 6 slot rows, if `_len == 1`, show a crisp `[1 STOCK - FABRICATE MORE]` hint (plus a quick per-slot `[+]` button that sets `part_fab_slot_idx = si; part_fab_drawer_open = true;`).
   - In Col 3 below `COMBAT RATING`, render 6 compact Faction Suitability pills (`TER`, `COL`, `SYN`, `ZAI`, `SID`, `MRS`) using `scr_score_mech_for_faction(_proto_spec, _fid)` (`pill_tag` + `pill_col` + `suit_pct`).
5. **Part Fabrication Catalog Drawer & 1-Stage CNC Modal:**
   - When `part_fab_drawer_open`: draw modal overlay (`_raw_click`) with 6 slot tabs (`HEADS`..`WEAPONS`), recipe list from `obj_GameManager.parts_fabrication_data.fabrication_catalog`, required alloy swatch, `salvage_inputs`, `eff_cr` (with scarcity tag if `sc_mult > 1.0`), `req_tech_ids` / `req_crucible_tier` lock state, and `[MACHINE PART]` CTA (sets `part_machining_active = true; part_machining_recipe = _entry; part_machining_cursor = 0.0; part_machining_dir = 1; part_machining_timer = 300; part_fab_drawer_open = false;` only when `can_start_part_machining(_entry).ok && !weld_active && !quench_active`).
   - When `part_machining_active`: draw centered 1-stage CNC bar (`[0.0..1.0]`) showing Red `FAIL` (`<0.20` / `>0.80`), Blue `B` (`0.20..0.34`, `0.66..0.80`), Cyan `A` (`0.34..0.44`, `0.56..0.66`), Gold `S` (`0.44..0.56`), `[SPACE / CLICK] CUT` button, and `[ESC / ABORT]` zero-consume cancel button.

---

## 6. `scripts/scr_save_system/scr_save_system.gml` Changes

Inside `scr_load_game()` immediately after `if (variable_struct_exists(_gs, "inventory")) obj_GameManager.inventory = _gs.inventory;` (`L297`), normalize `inventory.parts` so pre-`A-060` saves never crash or lose mid-campaign parts:

```gml
if (instance_exists(obj_GameManager) && is_struct(obj_GameManager.inventory)) {
    var _def_parts = obj_GameManager.get_starter_parts_struct();
    if (!variable_struct_exists(obj_GameManager.inventory, "parts") || !is_struct(obj_GameManager.inventory.parts)) {
        obj_GameManager.inventory.parts = _def_parts;
    } else {
        var _slot_keys = ["heads", "torsos", "arms", "legs", "backpacks", "weapons"];
        for (var _ski = 0; _ski < array_length(_slot_keys); _ski++) {
            var _sk = _slot_keys[_ski];
            var _arr = variable_struct_get(obj_GameManager.inventory.parts, _sk);
            if (!is_array(_arr) || array_length(_arr) == 0) {
                variable_struct_set(obj_GameManager.inventory.parts, _sk, variable_struct_get(_def_parts, _sk));
            } else {
                for (var _pi = 0; _pi < array_length(_arr); _pi++) {
                    if (is_struct(_arr[_pi])) {
                        if (!variable_struct_exists(_arr[_pi], "slot")) _arr[_pi].slot = _sk;
                        if (!variable_struct_exists(_arr[_pi], "quality_grade")) _arr[_pi].quality_grade = "B";
                    }
                }
            }
        }
    }
}
```

---

## 7. `[Machine-A]` Verification & QA Checklist

After wiring GML and registering `datafiles/parts_fabrication.json` in `MechMakerConcept.yyp`:
1. `python3 tools/validate_project.py` (0 errors)
2. `python3 tools/test_release_readiness.py` (100% pass -- verifies Check 9 & Check 11 modal guards)
3. `python3 tools/test_main_gameplay_loop.py` (0 issues)
4. `python3 tools/sim_economy_pacing.py` (0 errors -- verifies `get_incumbent_specs()` `* 5.2` and `datafiles/*.json` ASCII purity)
5. `python3 tools/sim_parts_fabrication.py` (all schema, starter, CNC, and role assertions pass)
6. `python3 tools/test_competitor_ai_antagonist.py` (0 errors -- verifies `craft_modular_part()` & `get_trial_corporate_modifiers()` intact)
7. Clean Proton compile (`Igor.exe` / `GMAssetCompiler.exe` exit `0`) + live `Runner.exe` Mech Builder (`1` starter set, `[+ FABRICATE PART]` pass/fail/abort, zero manual preset buttons, live role & faction trial).
