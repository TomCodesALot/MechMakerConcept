/// @description scr_research_tree_system
// Hearts of Iron IV Style R&D Tech Tree Engine: Weapons, Reactors, Shields, and Upgrades
// Independent of the mech chassis fabrication system. Provides strategic research slots,
// branch prerequisites, turn progression, and fleet-wide passive combat stat multipliers.

// =========================================================================
// 1. INITIALIZE GLOBAL RESEARCH SYSTEM
// =========================================================================
function scr_research_normalize_ui_tab(_cat_val) {
    switch (string(_cat_val)) {
        case "ARMAMENTS":
        case "ORDNANCE":
        case "CHASSIS":
        case "REACTORS_FORGE":
        case "FABRICATION":
        case "ERA5_SINGULARITY":
            return string(_cat_val);
        case "WEAPONS":   return "ARMAMENTS";
        case "SHIELDS":
        case "UPGRADES":  return "CHASSIS";
        case "REACTORS":
        case "INDUSTRY":  return "REACTORS_FORGE";
        case "SINGULARITY": return "ERA5_SINGULARITY";
    }
    return "ARMAMENTS";
}

function scr_research_init() {
    if (!instance_exists(obj_GameManager)) return;
    
    if (variable_instance_exists(obj_GameManager, "research_system") && !is_undefined(obj_GameManager.research_system)) {
        return; // Already initialized
    }

    var _sys = {
        max_slots: 1, // Single active research project for tight doctrinal specialization (docs/84)
        slots: [
            { id: 0, status: "EMPTY", tech_id: "", progress_turns: 0, total_turns: 0, alloy_id: "", alloy_cost: 0 }
        ],
        unlocked_techs: {},
        abandoned_techs: {}, // Mutually exclusive locked/abandoned doctrines
        eureka_boosts: {},   // Battlefield salvage intel discounts (e.g. 0.50 reduction)
        active_category: "ARMAMENTS", // "ARMAMENTS", "ORDNANCE", "CHASSIS", "REACTORS_FORGE", "FABRICATION", "ERA5_SINGULARITY"
        selected_tech_id: "tech_arm_ripper_claw",
        dossier_tech_id: "",
        total_techs_researched: 0,
        scroll_x: 0,
        scroll_y: 0
    };

    // Pre-unlock fundamental Era 1 starter technologies
    _sys.unlocked_techs[$ "tech_wpn_heavy_autocannon"] = true;
    _sys.unlocked_techs[$ "tech_wpn_hydra_rockets"] = true;
    _sys.unlocked_techs[$ "tech_wpn_vibro_blade"] = true;
    _sys.unlocked_techs[$ "tech_rea_gas_cooled_fission"] = true;
    _sys.unlocked_techs[$ "tech_sld_ballistic_buckler"] = true;
    _sys.unlocked_techs[$ "tech_upg_analog_hydraulics"] = true;
    _sys.unlocked_techs[$ "tech_ind_rotary_drills"] = true;
    _sys.unlocked_techs[$ "tech_ind_slag_skimming"] = true;
    _sys.total_techs_researched = 8;

    obj_GameManager.research_system = _sys;
    show_debug_message("[R&D SYSTEM] Era-column SD tech tree initialized with 1 active research slot.");
}

// Helper: Get active research system struct safely
function scr_research_get_system() {
    if (!instance_exists(obj_GameManager)) return undefined;
    if (!variable_instance_exists(obj_GameManager, "research_system") || is_undefined(obj_GameManager.research_system)) {
        scr_research_init();
    }
    var _sys = obj_GameManager.research_system;
    if (is_struct(_sys)) {
        _sys.max_slots = 1;
        if (!variable_struct_exists(_sys, "slots") || !is_array(_sys.slots) || array_length(_sys.slots) == 0) {
            _sys.slots = [{ id: 0, status: "EMPTY", tech_id: "", progress_turns: 0, total_turns: 0, alloy_id: "", alloy_cost: 0 }];
        } else if (array_length(_sys.slots) > 1) {
            var _any_extra_active = false;
            for (var _si = 1; _si < array_length(_sys.slots); _si++) {
                if (_sys.slots[_si].status == "RESEARCHING") { _any_extra_active = true; break; }
            }
            if (!_any_extra_active) {
                _sys.slots = [_sys.slots[0]];
            }
        }
        _sys.active_category = scr_research_normalize_ui_tab(variable_struct_get(_sys, "active_category") ?? "ARMAMENTS");
        var _rdb = scr_research_get_tech_db();
        var _sel_t = string(variable_struct_get(_sys, "selected_tech_id") ?? "");
        if (_sel_t == "" || !variable_struct_exists(_rdb, _sel_t)) {
            _sys.selected_tech_id = "tech_arm_ripper_claw";
        }
    }
    return _sys;
}

// =========================================================================
// 2. MASTER TECHNOLOGY DATABASE (Doctrinal Branches & Modular Blueprints)
// =========================================================================
function scr_research_get_tech_db() {
    static _db = undefined;
    if (!is_undefined(_db)) return _db;

    _db = {};

    // ---------------------------------------------------------------------
    // A. WEAPONS & SD ARMAMENT BRANCHES (ARMAMENTS & ORDNANCE TABS)
    // ---------------------------------------------------------------------
    _db[$ "tech_wpn_heavy_autocannon"] = {
        id: "tech_wpn_heavy_autocannon",
        name: "Heavy Kinetic Autocannons",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 0,
        turns: 2, cost_cr: 2500, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: ["wp_vulcan_01"],
        unlocked_weapons: ["wp_heavy_autocannon"],
        sd_variant_spr: "spr_ms_aegis_mk2_assault",
        sd_variant_label: "MK-I/II ASSAULT CANNON",
        bonus_stat: "kinetic_dmg", bonus_val: 0.15,
        summary: "+15% Kinetic damage across autocannons and rotary vulcans.",
        lore: "Gas-operated cyclic cannons firing 105mm armor-piercing sabots, standard on legacy Terran armored fighting vehicles."
    };

    _db[$ "tech_wpn_hyper_velocity_rifle"] = {
        id: "tech_wpn_hyper_velocity_rifle",
        name: "120mm Smoothbore Rifle",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 0,
        turns: 2, cost_cr: 6000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_wpn_heavy_autocannon"],
        mutually_exclusive_with: [],
        unlocked_parts: ["am_adamant_03", "hd_cyclops_03"],
        unlocked_weapons: ["wp_kinetic_rifle"],
        sd_variant_spr: "spr_ms_aegis_sniper",
        sd_variant_label: "SNIPER / MARKSMAN OPTIC",
        bonus_stat: "kinetic_pen", bonus_val: 0.25,
        summary: "+25% Armor penetration and +1 weapon effective range.",
        lore: "High-pressure smoothbore cannon firing depleted uranium darts at 1,750 m/s to defeat early composite armor plates."
    };

    _db[$ "tech_wpn_tungsten_sabot"] = {
        id: "tech_wpn_tungsten_sabot",
        name: "Tungsten Sabot Accelerator",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 0,
        turns: 2, cost_cr: 11000, alloy_id: "alloy_titanium_carbide", alloy_amt: 2,
        prereqs: ["tech_wpn_hyper_velocity_rifle"],
        mutually_exclusive_with: [],
        unlocked_parts: ["am_sabot_04"],
        unlocked_weapons: ["wp_kinetic_rifle"],
        sd_variant_spr: "spr_ms_aegis_sniper",
        sd_variant_label: "LONG-BARREL SABOT RIFLE",
        bonus_stat: "kinetic_pen", bonus_val: 0.35,
        summary: "+35% Kinetic armor penetration; boosts Sabot AP velocity.",
        lore: "Fin-stabilized tungsten-core penetrators engineered to punch through heavy Terran composite mantlets."
    };

    _db[$ "tech_wpn_plasma_capacitor"] = {
        id: "tech_wpn_plasma_capacitor",
        name: "E-Cap Plasma Condenser",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 1, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 1,
        turns: 2, cost_cr: 9000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_rea_compact_fusion"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: [],
        sd_variant_spr: "spr_ms_aegis_volt",
        sd_variant_label: "VOLT CAPACITOR ARRAY",
        bonus_stat: "beam_cap", bonus_val: 0.15,
        summary: "Separate Directed-Energy branch; +15% energy weapon capacitor efficiency.",
        lore: "High-density Minovsky-particle energy magazines that decouple beam weaponry from kinetic ballistics."
    };

    _db[$ "tech_wpn_beam_carbine"] = {
        id: "tech_wpn_beam_carbine",
        name: "Particle Beam Rifle",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 2, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 1,
        turns: 2, cost_cr: 14000, alloy_id: "alloy_titanium_carbide", alloy_amt: 2,
        prereqs: ["tech_wpn_plasma_capacitor"],
        mutually_exclusive_with: ["tech_wpn_anti_ship_torpedo"],
        unlocked_parts: ["wp_beam_02", "am_tachyon_05"],
        unlocked_weapons: ["wp_beam_carbine"],
        sd_variant_spr: "spr_ms_aegis_volt",
        sd_variant_label: "VOLT BEAM RIFLE",
        bonus_stat: "beam_dmg", bonus_val: 0.40,
        summary: "+40% Energy beam damage; unlocks Beam Carbine & PULSE CELL ammo.",
        lore: "Miniaturized mega-particle accelerator powered by E-Cap cartridges, vaporizing conventional armor on contact."
    };

    _db[$ "tech_wpn_electromagnetic_railgun"] = {
        id: "tech_wpn_electromagnetic_railgun",
        name: "Hyper-Velocity Railgun",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 0,
        turns: 3, cost_cr: 24000, alloy_id: "alloy_tungsten_carbide", alloy_amt: 4,
        prereqs: ["tech_wpn_tungsten_sabot"],
        mutually_exclusive_with: ["tech_wpn_tachyon_lance"],
        unlocked_parts: ["wp_rail_03", "wp_sol_04"],
        unlocked_weapons: ["wp_railgun_03"],
        sd_variant_spr: "spr_ms_aegis_mk4_spec_ops",
        sd_variant_label: "MK-IV SPEC-OPS RAILGUN",
        bonus_stat: "railgun_pierce", bonus_val: 0.65,
        summary: "+65% Railgun damage; unlocks Hyper-Velocity Railgun & DU RAIL SLUG.",
        lore: "Linear electromagnetic mass driver accelerating solid tungsten darts to Mach 8."
    };

    _db[$ "tech_wpn_beam_mg"] = {
        id: "tech_wpn_beam_mg",
        name: "Rapid-Cycle Beam MG",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 1,
        turns: 2, cost_cr: 20000, alloy_id: "alloy_hyperion_matrix", alloy_amt: 2,
        prereqs: ["tech_wpn_beam_carbine"],
        mutually_exclusive_with: ["tech_wpn_tachyon_lance"],
        unlocked_parts: ["wp_beam_mg_04"],
        unlocked_weapons: ["wp_beam_carbine"],
        sd_variant_spr: "spr_ms_aegis_mk3_tactical_ace",
        sd_variant_label: "MK-III TACTICAL BEAM ACE",
        bonus_stat: "beam_dmg", bonus_val: 0.45,
        summary: "+45% Beam MG burst damage; sustained rapid-fire plasma stream.",
        lore: "Rotary E-Cap feed manifold delivering automatic machine-gun cadence particle bolts."
    };

    _db[$ "tech_wpn_tachyon_lance"] = {
        id: "tech_wpn_tachyon_lance",
        name: "Tachyon Beam Cannon",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 1,
        turns: 3, cost_cr: 28000, alloy_id: "alloy_tachyon_superalloy", alloy_amt: 3,
        prereqs: ["tech_wpn_beam_carbine", "tech_wpn_beam_saber"],
        mutually_exclusive_with: ["tech_wpn_electromagnetic_railgun", "tech_wpn_beam_mg"],
        unlocked_parts: ["wp_tachyon_05"],
        unlocked_weapons: ["wp_tachyon_lance"],
        sd_variant_spr: "spr_ms_aegis_mk4_sovereign",
        sd_variant_label: "MK-IV SOVEREIGN TACHYON",
        bonus_stat: "beam_dmg", bonus_val: 0.60,
        summary: "+60% Energy Beam damage; unlocks Tachyon Beam Cannon.",
        lore: "Continuous mega-particle thermal beam emitter capable of slicing through capital ship hulls."
    };

    _db[$ "tech_wpn_hydra_rockets"] = {
        id: "tech_wpn_hydra_rockets",
        name: "Unguided Hydra Rockets",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 2,
        turns: 2, cost_cr: 2000, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: [],
        sd_variant_spr: "spr_ms_aegis_mk1_trench_sweeper",
        sd_variant_label: "MK-I ROCKET SALVO",
        bonus_stat: "missile_blast", bonus_val: 0.20,
        summary: "+20% Splash blast damage; unlocks Hangar HE SHRAPNEL ammo.",
        lore: "Ripple-fire rocket canisters mounted on dropships and tactical chassis for carpet bombardment."
    };

    _db[$ "tech_wpn_guided_swarm_missiles"] = {
        id: "tech_wpn_guided_swarm_missiles",
        name: "Micro-Missile Swarm Pods",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 2,
        turns: 2, cost_cr: 5500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_wpn_hydra_rockets"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_swarm_missiles"],
        sd_variant_spr: "spr_ms_aegis_mk2_heavy_cannon",
        sd_variant_label: "MK-II SWARM PODS",
        bonus_stat: "missile_dmg", bonus_val: 0.35,
        summary: "+35% Missile damage; unlocks Micro-Missile Swarm Pods & indirect fire.",
        lore: "Lidar-guided micro-munitions that disperse in a swirling pattern to bypass point-defense interceptors."
    };

    _db[$ "tech_wpn_anti_ship_torpedo"] = {
        id: "tech_wpn_anti_ship_torpedo",
        name: "Heavy Anti-Ship Torpedo",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 2,
        turns: 2, cost_cr: 14000, alloy_id: "alloy_titanium_carbide", alloy_amt: 2,
        prereqs: ["tech_wpn_guided_swarm_missiles"],
        mutually_exclusive_with: ["tech_wpn_beam_carbine"],
        unlocked_parts: [],
        unlocked_weapons: ["wp_swarm_missiles"],
        sd_variant_spr: "spr_ms_aegis_mk3_siege_battery",
        sd_variant_label: "MK-III SIEGE PODS",
        bonus_stat: "anti_ship_dmg", bonus_val: 0.50,
        summary: "+50% Salvo damage against warships, orbital cruisers, and fortified redoubts.",
        lore: "Two-stage thermonuclear torpedoes engineered to crack warship keels and deep underground citadel bunkers."
    };

    _db[$ "tech_ord_saturation_barrage"] = {
        id: "tech_ord_saturation_barrage",
        name: "Hyper-Salvo Rotary Pod",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 2,
        turns: 3, cost_cr: 24000, alloy_id: "alloy_adamantine_carbide", alloy_amt: 2,
        prereqs: ["tech_wpn_anti_ship_torpedo"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_swarm_missiles"],
        sd_variant_spr: "spr_ms_aegis_mk4_hyper_siege",
        sd_variant_label: "MK-IV HYPER SALVO",
        bonus_stat: "missile_dmg", bonus_val: 0.45,
        summary: "+45% Missile & Rotary salvo damage; saturates fortified targets.",
        lore: "Shoulder-mounted rotary missile drums delivering synchronized 32-warhead salvos."
    };

    // Artillery / Heavy Cannon Branch (Row 3 of ORDNANCE)
    _db[$ "tech_ord_howitzer_150"] = {
        id: "tech_ord_howitzer_150",
        name: "150mm Siege Howitzer",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 3,
        turns: 2, cost_cr: 4500, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_siege_cannon"],
        sd_variant_spr: "spr_ms_colossus_mk1_siege_cannon",
        sd_variant_label: "MK-I ARTILLERY CANNON",
        bonus_stat: "kinetic_dmg", bonus_val: 0.15,
        summary: "Unlocks 150mm Siege Howitzer artillery mount (+15% Kinetic DMG).",
        lore: "Twin shoulder recoil howitzers paired with rear ankle stabilizer spades for siege bombardment."
    };

    _db[$ "tech_ord_twin_cannon"] = {
        id: "tech_ord_twin_cannon",
        name: "Twin-Barrel Heavy Cannon",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 3,
        turns: 2, cost_cr: 9500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_ord_howitzer_150"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_siege_cannon"],
        sd_variant_spr: "spr_ms_aegis_mk2_heavy_cannon",
        sd_variant_label: "MK-II HEAVY CANNON",
        bonus_stat: "kinetic_pen", bonus_val: 0.20,
        summary: "+20% Heavy cannon penetration; twin-barrel ballistic stabilizer.",
        lore: "Dual-mount 180mm recoil cannons replacing single-tube artillery rigs on Mk-II frames."
    };

    _db[$ "tech_ord_siege_battery"] = {
        id: "tech_ord_siege_battery",
        name: "Long-Range Siege Battery",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 3,
        turns: 2, cost_cr: 16500, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_ord_twin_cannon"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_siege_cannon"],
        sd_variant_spr: "spr_ms_aegis_mk3_siege_battery",
        sd_variant_label: "MK-III SIEGE BATTERY",
        bonus_stat: "anti_ship_dmg", bonus_val: 0.30,
        summary: "+30% Siege & anti-fortress artillery damage across orbital batteries.",
        lore: "Stabilized shoulder rail-howitzers built for anti-cruiser fire support."
    };

    _db[$ "tech_ord_hyper_siege"] = {
        id: "tech_ord_hyper_siege",
        name: "Apex Hyper-Siege Cannon",
        category: "WEAPONS", ui_tab: "ORDNANCE",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 3,
        turns: 3, cost_cr: 26000, alloy_id: "alloy_adamantine_carbide", alloy_amt: 3,
        prereqs: ["tech_ord_siege_battery"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_siege_cannon"],
        sd_variant_spr: "spr_ms_aegis_mk4_hyper_siege",
        sd_variant_label: "MK-IV HYPER SIEGE",
        bonus_stat: "kinetic_dmg", bonus_val: 0.35,
        summary: "+35% Heavy kinetic ordnance damage; Apex siege configuration.",
        lore: "Quad-recoil dreadnought cannons delivering devastating over-the-horizon barrages."
    };

    // ---------------------------------------------------------------------
    // A2. ARMAMENTS & MELEE TAB (Claw, Beam Lance, Shotgun, Heavy Axe)
    // ---------------------------------------------------------------------
    _db[$ "tech_wpn_vibro_blade"] = {
        id: "tech_wpn_vibro_blade",
        name: "Titanium Vibro-Blade",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 0,
        turns: 2, cost_cr: 1800, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_heat_hawk"],
        sd_variant_spr: "spr_ms_aegis_breacher",
        sd_variant_label: "MK-I MELEE BREACHER",
        bonus_stat: "melee_base", bonus_val: 0.15,
        summary: "+15% Base melee damage in close-quarters skirmishes.",
        lore: "Solid titanium machete utilizing ultrasonic oscillation to shear through armor joint seals."
    };

    _db[$ "tech_arm_ripper_claw"] = {
        id: "tech_arm_ripper_claw",
        name: "Pneumatic Ripper Claws",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 0,
        turns: 2, cost_cr: 6500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_wpn_vibro_blade"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_ripper_claw"],
        sd_variant_spr: "spr_ms_colossus_mk1_ripper_claw",
        sd_variant_label: "CLAW HANDS // RIPPER",
        bonus_stat: "melee_base", bonus_val: 0.20,
        summary: "Unlocks Pneumatic Ripper Claws pure-melee gauntlet (+20% Melee DMG).",
        lore: "Hydraulic three-prong crushing claws designed to peel open armored cockpits in zero-G boarding duels."
    };

    _db[$ "tech_arm_plasma_talon"] = {
        id: "tech_arm_plasma_talon",
        name: "Thermal Plasma Talons",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 0,
        turns: 2, cost_cr: 13000, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_arm_ripper_claw"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_ripper_claw"],
        sd_variant_spr: "spr_ms_aegis_mk3_storm_breacher",
        sd_variant_label: "MK-III PLASMA CLAW",
        bonus_stat: "melee_pen", bonus_val: 0.25,
        summary: "+25% Claw & Melee armor penetration; superheated grapple edge.",
        lore: "Superheated tungsten-carbide claw tips that slice through composite bulkheads on contact."
    };

    _db[$ "tech_arm_hyper_claw"] = {
        id: "tech_arm_hyper_claw",
        name: "Hyper-Vibro Siege Claws",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 0,
        turns: 3, cost_cr: 22000, alloy_id: "alloy_adamantine_carbide", alloy_amt: 2,
        prereqs: ["tech_arm_plasma_talon"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_ripper_claw"],
        sd_variant_spr: "spr_ms_aegis_mk4_scatter_lord",
        sd_variant_label: "MK-IV APEX CLAW",
        bonus_stat: "melee_base", bonus_val: 0.35,
        summary: "+35% Close-quarters claw damage; shreds heavy bastion shields.",
        lore: "Ultrasonic dual-talon gauntlets built for relentless shock-assault duelists."
    };

    _db[$ "tech_wpn_plasma_heat_blade"] = {
        id: "tech_wpn_plasma_heat_blade",
        name: "High-Frequency Heat Hawk",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 1,
        turns: 2, cost_cr: 4500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_wpn_vibro_blade"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_heat_hawk"],
        sd_variant_spr: "spr_ms_aegis_mk2_assault",
        sd_variant_label: "MK-II HEAT HAWK",
        bonus_stat: "melee_pen", bonus_val: 0.30,
        summary: "+30% Melee strike damage; ignores 50% of the target's physical armor.",
        lore: "Superheated thermal edge reaching 3,000C, melting through enemy armor plate like warm butter."
    };

    _db[$ "tech_wpn_beam_saber"] = {
        id: "tech_wpn_beam_saber",
        name: "Mega-Particle Beam Saber",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 1,
        turns: 2, cost_cr: 13500, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_wpn_plasma_heat_blade", "tech_rea_compact_fusion"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_beam_saber"],
        sd_variant_spr: "spr_ms_colossus_mk2_beam_lancer",
        sd_variant_label: "BEAM LANCER / SABER",
        bonus_stat: "beam_melee", bonus_val: 0.50,
        summary: "+50% Close-combat damage; unlocks Beam Saber & limb severance.",
        lore: "I-field magnetically constrained plasma blade that slices through titanium composite alloy without resistance."
    };

    _db[$ "tech_arm_beam_lance"] = {
        id: "tech_arm_beam_lance",
        name: "Thermal Beam Lance Array",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 1,
        turns: 3, cost_cr: 24000, alloy_id: "alloy_hyperion_matrix", alloy_amt: 2,
        prereqs: ["tech_wpn_beam_saber"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_beam_lance"],
        sd_variant_spr: "spr_ms_colossus_mk2_beam_lancer",
        sd_variant_label: "MK-IV BEAM LANCE",
        bonus_stat: "beam_melee", bonus_val: 0.40,
        summary: "Unlocks Thermal Beam Lance (+40% Beam Melee DMG, extended spear reach).",
        lore: "Heavy knight-grade plasma jousting lance capable of skewering enemy reactors in a single thrust."
    };

    _db[$ "tech_arm_trench_shotgun"] = {
        id: "tech_arm_trench_shotgun",
        name: "12-Gauge Flak Breacher",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 2,
        turns: 2, cost_cr: 4200, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_flak_shotgun"],
        sd_variant_spr: "spr_ms_aegis_mk1_trench_sweeper",
        sd_variant_label: "MK-I TRENCH SHOTGUN",
        bonus_stat: "kinetic_dmg", bonus_val: 0.12,
        summary: "Unlocks 12-Gauge Flak Breacher shotgun (+12% Close Kinetic DMG).",
        lore: "Pump-action mobile suit scattergun firing tungsten flechette clouds through bunker trenches."
    };

    _db[$ "tech_arm_riot_breacher"] = {
        id: "tech_arm_riot_breacher",
        name: "Riot Drum Auto-Shotgun",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 2,
        turns: 2, cost_cr: 8800, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_arm_trench_shotgun"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_flak_shotgun"],
        sd_variant_spr: "spr_ms_aegis_mk2_riot_enforcer",
        sd_variant_label: "MK-II RIOT BREACHER",
        bonus_stat: "kinetic_dmg", bonus_val: 0.18,
        summary: "+18% Kinetic shotgun burst & riot shield suppression fire.",
        lore: "Drum-fed breaching shotgun paired with reinforced forearm riot plating."
    };

    _db[$ "tech_arm_storm_breacher"] = {
        id: "tech_arm_storm_breacher",
        name: "Storm Scatter Breacher",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 2,
        turns: 2, cost_cr: 15500, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_arm_riot_breacher"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_flak_shotgun"],
        sd_variant_spr: "spr_ms_aegis_mk3_storm_breacher",
        sd_variant_label: "MK-III STORM BREACHER",
        bonus_stat: "kinetic_pen", bonus_val: 0.20,
        summary: "+20% Armor penetration on close-range buckshot & flak salvos.",
        lore: "Zero-G storm breacher firing saboted depleted-tungsten canisters."
    };

    _db[$ "tech_arm_scatter_lord"] = {
        id: "tech_arm_scatter_lord",
        name: "Apex Scatter-Cannon",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 2,
        turns: 3, cost_cr: 24500, alloy_id: "alloy_adamantine_carbide", alloy_amt: 2,
        prereqs: ["tech_arm_storm_breacher"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_flak_shotgun"],
        sd_variant_spr: "spr_ms_aegis_mk4_scatter_lord",
        sd_variant_label: "MK-IV SCATTER LORD",
        bonus_stat: "kinetic_dmg", bonus_val: 0.30,
        summary: "+30% Kinetic shotgun devastation at point-blank duel range.",
        lore: "Twin-drum super-breacher engineered to overwhelm rival interceptors in close quarters."
    };

    _db[$ "tech_arm_heavy_axe"] = {
        id: "tech_arm_heavy_axe",
        name: "Alloy Thermal Cleaver",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 3,
        turns: 2, cost_cr: 4000, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_heavy_axe"],
        sd_variant_spr: "spr_ms_aegis_breacher",
        sd_variant_label: "MK-I HEAVY AXE",
        bonus_stat: "melee_base", bonus_val: 0.15,
        summary: "Unlocks Alloy Thermal Cleaver Heavy Axe (+15% Melee DMG).",
        lore: "Oversized composite heat-axe designed to crack heavy chassis shoulder joints."
    };

    _db[$ "tech_arm_zero_g_halberd"] = {
        id: "tech_arm_zero_g_halberd",
        name: "Zero-G Thruster Halberd",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 3,
        turns: 2, cost_cr: 9000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_arm_heavy_axe"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_heavy_axe"],
        sd_variant_spr: "spr_ms_aegis_orbital",
        sd_variant_label: "ORBITAL CQC HALBERD",
        bonus_stat: "evasion", bonus_val: 0.08,
        summary: "+8% Evasion and zero-G thruster-assisted melee cleaves.",
        lore: "Micro-vernier thrusters mounted on the axe spine accelerate swing velocity in vacuum."
    };

    _db[$ "tech_arm_tactical_ace_cqc"] = {
        id: "tech_arm_tactical_ace_cqc",
        name: "Ace Tactical Cleaver Kit",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 3,
        turns: 2, cost_cr: 15000, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_arm_zero_g_halberd"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_heavy_axe"],
        sd_variant_spr: "spr_ms_aegis_mk3_tactical_ace",
        sd_variant_label: "MK-III TACTICAL ACE",
        bonus_stat: "melee_pen", bonus_val: 0.25,
        summary: "+25% Heavy Axe armor penetration for Ace CQC duels.",
        lore: "Balanced officer axe frame tuned for rapid counter-cleave parries."
    };

    _db[$ "tech_arm_sovereign_glaive"] = {
        id: "tech_arm_sovereign_glaive",
        name: "Sovereign Dual-Edge Glaive",
        category: "WEAPONS", ui_tab: "ARMAMENTS",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 3,
        turns: 3, cost_cr: 25000, alloy_id: "alloy_reactive_damascus", alloy_amt: 2,
        prereqs: ["tech_arm_tactical_ace_cqc"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_heavy_axe"],
        sd_variant_spr: "spr_ms_aegis_mk4_sovereign",
        sd_variant_label: "MK-IV SOVEREIGN CQC",
        bonus_stat: "beam_melee", bonus_val: 0.35,
        summary: "+35% Apex close-combat lethality across Flagship & CQC frames.",
        lore: "Flagship dual-edge thermal glaive reserved for elite squadron commanders."
    };

    // ---------------------------------------------------------------------
    // B. REACTORS BRANCH (REACTORS & FORGE TAB)
    // ---------------------------------------------------------------------
    _db[$ "tech_rea_gas_cooled_fission"] = {
        id: "tech_rea_gas_cooled_fission",
        name: "Gas-Cooled Fission Generator",
        category: "REACTORS", ui_tab: "REACTORS_FORGE",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 0,
        turns: 2, cost_cr: 3000, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: ["tr_colossus_01"],
        sd_variant_spr: "spr_ms_pmc_colossus_forge",
        sd_variant_label: "MK-I FISSION CORE",
        bonus_stat: "ap_max", bonus_val: 1,
        summary: "Base +1 Max AP for all fielded mobile suits and heavy combat chassis.",
        lore: "Enriched uranium-235 gas-cooled core encased in lead-boron shielding. Bulky, heavy, but provides steady baseline output."
    };

    _db[$ "tech_rea_compact_fusion"] = {
        id: "tech_rea_compact_fusion",
        name: "Ultracompact He-3 Fusion",
        category: "REACTORS", ui_tab: "REACTORS_FORGE",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 0,
        turns: 2, cost_cr: 8000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_rea_gas_cooled_fission"],
        mutually_exclusive_with: [],
        unlocked_parts: ["tr_hyperion_02"],
        sd_variant_spr: "spr_ms_aegis_mk2_assault",
        sd_variant_label: "MK-II FUSION CORE",
        bonus_stat: "heat_venting", bonus_val: 0.20,
        summary: "+2 Max AP and +20% Heat Dissipation rate per combat turn.",
        lore: "Aneutronic Helium-3/Deuterium magnetic confinement bottle harvested from Lunar regolith, eliminating radiation hazards."
    };

    _db[$ "tech_rea_catalytic_prometheus"] = {
        id: "tech_rea_catalytic_prometheus",
        name: "Prometheus Catalytic Core",
        category: "REACTORS", ui_tab: "REACTORS_FORGE",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 0,
        turns: 2, cost_cr: 16000, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_rea_compact_fusion"],
        mutually_exclusive_with: [],
        unlocked_parts: ["tr_damascus_04", "bp_plasma_03"],
        sd_variant_spr: "spr_ms_aegis_mk3_tactical_ace",
        sd_variant_label: "MK-III CATALYTIC CORE",
        bonus_stat: "catalytic_boost", bonus_val: 0.35,
        summary: "+3 Max AP, +35% Heat Dissipation; enables Overboost thruster actions.",
        lore: "Breakthrough catalyst lattice achieving 400% reactor power density, capable of sustaining particle beam arrays indefinitely."
    };

    _db[$ "tech_rea_antimatter_pinch"] = {
        id: "tech_rea_antimatter_pinch",
        name: "Antimatter-Pinch Drive",
        category: "REACTORS", ui_tab: "REACTORS_FORGE",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 0,
        turns: 3, cost_cr: 32000, alloy_id: "alloy_chronos_aegis", alloy_amt: 3,
        prereqs: ["tech_rea_catalytic_prometheus"],
        mutually_exclusive_with: ["tech_rea_tachyon_cyclotron"],
        unlocked_parts: ["tr_sol_05", "bp_tachyon_05"],
        sd_variant_spr: "spr_ms_aegis_mk4_phantom_aero",
        sd_variant_label: "MK-IV ANTIMATTER PINCH",
        bonus_stat: "zero_point", bonus_val: 0.50,
        summary: "+4 Max AP, +50% Heat Dissipation; mechs generate zero heat on normal movement.",
        lore: "Positronium magnetic pinch drive harnessing microscopic antimatter annihilation pulses for near-infinite kinetic energy."
    };

    _db[$ "tech_rea_tachyon_cyclotron"] = {
        id: "tech_rea_tachyon_cyclotron",
        name: "Tachyon Cyclotron Core",
        category: "REACTORS", ui_tab: "REACTORS_FORGE",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 1,
        turns: 3, cost_cr: 32000, alloy_id: "alloy_chronos_aegis", alloy_amt: 3,
        prereqs: ["tech_rea_catalytic_prometheus"],
        mutually_exclusive_with: ["tech_rea_antimatter_pinch"],
        unlocked_parts: ["tr_sol_05", "bp_tachyon_05"],
        sd_variant_spr: "spr_ms_aegis_mk4_sovereign",
        sd_variant_label: "MK-IV CYCLOTRON FORTRESS",
        bonus_stat: "barrier_absorb", bonus_val: 0.30,
        summary: "+30% Forcefield Barrier absorption and +45 MW continuous reactor surplus.",
        lore: "Heavy magnetic cyclotron reactor that routes excess particle resonance directly into protective energy bulkheads."
    };

    _db[$ "tech_rea_superconducting_caps"] = {
        id: "tech_rea_superconducting_caps",
        name: "Superconducting Capacitors",
        category: "REACTORS", ui_tab: "REACTORS_FORGE",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 1,
        turns: 2, cost_cr: 7000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_rea_compact_fusion"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_volt",
        sd_variant_label: "ENERGY BUFFER COILS",
        bonus_stat: "energy_cap", bonus_val: 25,
        summary: "+25 Maximum Energy Buffer; prevents weapon lockout during continuous firing.",
        lore: "Cryogenic niobium-titanium magnetic coils that store immense electrical charge for instantaneous surge discharge."
    };

    // ---------------------------------------------------------------------
    // C. SHIELDS & CHASSIS EVOLUTION BRANCH (CHASSIS & MOBILITY TAB)
    // ---------------------------------------------------------------------
    _db[$ "tech_evo_mk2_refit"] = {
        id: "tech_evo_mk2_refit",
        name: "Mk-II Refit Program",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 1, tier_name: "ERA 2 // CHASSIS EVO",
        col: 1, row: 0,
        turns: 2, cost_cr: 12000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_upg_analog_hydraulics"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        is_chassis_evolution: true, evo_gen: 2,
        evo_before_spr: "spr_ms_pmc_aegis_visor",
        evo_after_spr: "spr_ms_aegis_mk2_assault",
        sd_variant_spr: "spr_ms_aegis_mk2_assault",
        sd_variant_label: "MK-II REFIT GENERATION",
        bonus_stat: "shield_armor", bonus_val: 35,
        summary: "EVOLVES frames to Mk-II SD Generation (+35 Armor & upgraded silhouettes).",
        lore: "Full block-II structural modernization replacing riveted Mk-I plates with sloped composite shrouds."
    };

    _db[$ "tech_evo_mk3_modernization"] = {
        id: "tech_evo_mk3_modernization",
        name: "Mk-III Modernization [GM III]",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 2, tier_name: "ERA 3 // CHASSIS EVO",
        col: 2, row: 0,
        turns: 2, cost_cr: 20000, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_evo_mk2_refit"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        is_chassis_evolution: true, evo_gen: 3,
        evo_before_spr: "spr_ms_aegis_mk2_assault",
        evo_after_spr: "spr_ms_aegis_mk3_heavy_refit",
        sd_variant_spr: "spr_ms_aegis_mk3_heavy_refit",
        sd_variant_label: "MK-III MODERNIZATION",
        bonus_stat: "evasion", bonus_val: 0.12,
        summary: "EVOLVES frames to Mk-III SD Generation (+12% Evasion & heavy refit frames).",
        lore: "Mid-war panoramic cockpit and shoulder-vernier overhaul lifting legacy frames to space-superiority spec."
    };

    _db[$ "tech_evo_mk4_apex"] = {
        id: "tech_evo_mk4_apex",
        name: "Mk-IV Apex Frame",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 3, tier_name: "ERA 4 // CHASSIS EVO",
        col: 3, row: 0,
        turns: 3, cost_cr: 32000, alloy_id: "alloy_adamantine_carbide", alloy_amt: 2,
        prereqs: ["tech_evo_mk3_modernization"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        is_chassis_evolution: true, evo_gen: 4,
        evo_before_spr: "spr_ms_aegis_mk3_heavy_refit",
        evo_after_spr: "spr_ms_aegis_mk4_sovereign",
        sd_variant_spr: "spr_ms_aegis_mk4_sovereign",
        sd_variant_label: "MK-IV APEX GENERATION",
        bonus_stat: "ap_max", bonus_val: 1,
        summary: "EVOLVES frames to Mk-IV Apex Generation (+1 Max AP & sovereign chassis).",
        lore: "Movable-frame inner skeleton achieving ace-tier agility and heavy reactor integration."
    };

    _db[$ "tech_evo_era5_singularity"] = {
        id: "tech_evo_era5_singularity",
        name: "Era-5 Singularity Frame",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 4, tier_name: "ERA 5 // SINGULARITY",
        col: 4, row: 0,
        turns: 3, cost_cr: 48000, alloy_id: "alloy_tachyon_superalloy", alloy_amt: 2,
        prereqs: ["tech_evo_mk4_apex"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        req_forge_tier: 4,
        is_chassis_evolution: true, evo_gen: 5,
        evo_before_spr: "spr_ms_aegis_mk4_sovereign",
        evo_after_spr: "spr_ms_aegis_era5_singularity",
        sd_variant_spr: "spr_ms_aegis_era5_singularity",
        sd_variant_label: "ERA-5 SINGULARITY FRAME",
        bonus_stat: "move_range", bonus_val: 1,
        summary: "EVOLVES frames to Era-5 Forbidden Singularity (+1 Move, requires Forge Lv.4).",
        lore: "Psycho-resonant gravity-drive monocoque transcending conventional Sol Alliance engineering."
    };

    _db[$ "tech_sld_ballistic_buckler"] = {
        id: "tech_sld_ballistic_buckler",
        name: "Reinforced Titanium Buckler",
        category: "SHIELDS", ui_tab: "CHASSIS",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 3,
        turns: 2, cost_cr: 2500, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_bastion",
        sd_variant_label: "BASTION SHIELD FRAME",
        bonus_stat: "shield_armor", bonus_val: 25,
        summary: "+25 Armor to Shield Arm; -15% kinetic projectile damage taken.",
        lore: "Curved laminated titanium-carbide shield designed to deflect incoming solid shot and artillery shrapnel."
    };

    _db[$ "tech_sld_anti_beam_coating"] = {
        id: "tech_sld_anti_beam_coating",
        name: "Ablative Anti-Beam Coating",
        category: "SHIELDS", ui_tab: "CHASSIS",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 3,
        turns: 2, cost_cr: 7000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_sld_ballistic_buckler"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk2_riot_enforcer",
        sd_variant_label: "MK-II RIOT BASTION",
        bonus_stat: "beam_resist", bonus_val: 0.30,
        summary: "+30% Energy/Beam damage resistance; initial beam hits boil off coating.",
        lore: "Micro-ceramic spray treatment applied over armored surfaces that diffuses and boils away incoming particle energy."
    };

    _db[$ "tech_sld_composite_reactive"] = {
        id: "tech_sld_composite_reactive",
        name: "Explosive Reactive Shield",
        category: "SHIELDS", ui_tab: "CHASSIS",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 3,
        turns: 2, cost_cr: 15000, alloy_id: "alloy_titanium_carbide", alloy_amt: 2,
        prereqs: ["tech_sld_anti_beam_coating"],
        mutually_exclusive_with: ["tech_sld_i_field_emitter"],
        unlocked_parts: ["hd_damascus_04", "lg_titan_03"],
        sd_variant_spr: "spr_ms_aegis_mk3_heavy_refit",
        sd_variant_label: "MK-III HEAVY BASTION",
        bonus_stat: "missile_deflect", bonus_val: 0.40,
        summary: "+45 Shield Arm Armor; reactive wafers neutralize missile warheads.",
        lore: "Layered sandwich of tungsten-ceramic plates and explosive reactive wafers that detonate outward against shaped charges."
    };

    _db[$ "tech_sld_i_field_emitter"] = {
        id: "tech_sld_i_field_emitter",
        name: "Miniaturized I-Field Emitter",
        category: "SHIELDS", ui_tab: "CHASSIS",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 4,
        turns: 2, cost_cr: 18000, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_sld_anti_beam_coating", "tech_rea_compact_fusion"],
        mutually_exclusive_with: ["tech_sld_composite_reactive"],
        unlocked_parts: ["hd_tachyon_05"],
        sd_variant_spr: "spr_ms_aegis_mk3_tactical_ace",
        sd_variant_label: "I-FIELD DEFLECTOR",
        bonus_stat: "i_field_beam", bonus_val: 0.50,
        summary: "50% Beam deflection field; curves high-energy particle beams away from torso.",
        lore: "Localized Minovsky particle field generator capable of curving particle beams harmlessly into surrounding space."
    };

    _db[$ "tech_sld_magnetic_barrier"] = {
        id: "tech_sld_magnetic_barrier",
        name: "Phase-Shift Magnetic Barrier",
        category: "SHIELDS", ui_tab: "CHASSIS",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 4,
        turns: 3, cost_cr: 28000, alloy_id: "alloy_chronos_aegis", alloy_amt: 4,
        prereqs: ["tech_sld_anti_beam_coating"],
        prereqs_any: ["tech_sld_composite_reactive", "tech_sld_i_field_emitter"],
        mutually_exclusive_with: ["tech_sld_damascus_citadel"],
        unlocked_parts: ["lg_damascus_05"],
        sd_variant_spr: "spr_ms_aegis_mk4_sovereign",
        sd_variant_label: "MK-IV PHASE BARRIER",
        bonus_stat: "barrier_absorb", bonus_val: 0.40,
        summary: "Active energy forcefield that absorbs 40% of all incoming damage before armor rolls.",
        lore: "Projected superconducting magnetic forcefield creating a high-density plasma curtain in front of the battlegroup."
    };

    _db[$ "tech_sld_damascus_citadel"] = {
        id: "tech_sld_damascus_citadel",
        name: "Damascus Fortress Bulwark",
        category: "SHIELDS", ui_tab: "CHASSIS",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 3,
        turns: 3, cost_cr: 28000, alloy_id: "alloy_reactive_damascus", alloy_amt: 4,
        prereqs: ["tech_sld_anti_beam_coating"],
        prereqs_any: ["tech_sld_composite_reactive", "tech_sld_i_field_emitter"],
        mutually_exclusive_with: ["tech_sld_magnetic_barrier"],
        unlocked_parts: ["lg_damascus_05"],
        sd_variant_spr: "spr_ms_aegis_juggernaut",
        sd_variant_label: "JUGGERNAUT FORTRESS",
        bonus_stat: "shield_armor", bonus_val: 60,
        summary: "+60 Shield Armor and -35% incoming kinetic & explosive damage.",
        lore: "Layered Damascus-adamantine composite shield capable of surviving direct nuclear ordnance detonating against its face."
    };

    // ---------------------------------------------------------------------
    // D. UPGRADES BRANCH (Mobility, Orbital, Stealth & Lab Speed)
    // ---------------------------------------------------------------------
    _db[$ "tech_upg_analog_hydraulics"] = {
        id: "tech_upg_analog_hydraulics",
        name: "Reinforced Hydraulic Actuators",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 1,
        turns: 2, cost_cr: 2000, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: ["hd_vanguard_01", "am_colossus_01", "lg_vanguard_01", "bp_heavy_01"],
        sd_variant_spr: "spr_ms_aegis_striker",
        sd_variant_label: "STRIKER ACTUATOR",
        bonus_stat: "move_range", bonus_val: 1,
        summary: "+1 Movement Range across all terrain; -10% mobility penalty on rough terrain.",
        lore: "High-pressure synthetic fluid lines and titanium-sealed cylinders replacing mechanical gear trains in limb joints."
    };

    _db[$ "tech_upg_vernier_gimbals"] = {
        id: "tech_upg_vernier_gimbals",
        name: "Omni-Directional Verniers",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 1,
        turns: 2, cost_cr: 6500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_upg_analog_hydraulics"],
        mutually_exclusive_with: [],
        unlocked_parts: ["hd_aether_02", "tr_phantom_03", "am_vernier_02", "lg_stratos_02", "bp_vernier_02"],
        sd_variant_spr: "spr_ms_aegis_mk2_interceptor",
        sd_variant_label: "MK-II INTERCEPTOR",
        bonus_stat: "evasion", bonus_val: 0.15,
        summary: "+15% Unit Evasion; +20% Thruster Dodge chance in combat cutscenes.",
        lore: "Cold-gas RCS thruster nozzles distributed across shoulders and legs for instantaneous lateral vectoring."
    };

    _db[$ "tech_mob_orbital_vernier"] = {
        id: "tech_mob_orbital_vernier",
        name: "Zero-G Orbital Mobility Kit",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 1,
        turns: 2, cost_cr: 14000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_upg_vernier_gimbals"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_orbital",
        sd_variant_label: "ORBITAL VERNIER SPEC",
        bonus_stat: "move_range", bonus_val: 1,
        summary: "+1 Movement Range & Zero-G Orbital thruster specialization.",
        lore: "High-impulse vacuum propellant tanks enabling sustained six-axis orbital dogfighting."
    };

    _db[$ "tech_mob_recon_optics"] = {
        id: "tech_mob_recon_optics",
        name: "Long-Range Recon EW Array",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 2,
        turns: 2, cost_cr: 8000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_upg_vernier_gimbals"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_recon",
        sd_variant_label: "RECON EW RADOME",
        bonus_stat: "hit_accuracy", bonus_val: 0.12,
        summary: "+12% Weapon Accuracy & Recon EW telemetry linkage.",
        lore: "Folding radome visor and passive thermal sensors tuned for deep-space scouting."
    };

    _db[$ "tech_upg_multi_sensor_radome"] = {
        id: "tech_upg_multi_sensor_radome",
        name: "Multi-Spectrum Radome",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 2,
        turns: 2, cost_cr: 12500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_mob_recon_optics"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk4_spec_ops",
        sd_variant_label: "STEALTH / SPEC-OPS EW",
        bonus_stat: "hit_accuracy", bonus_val: 0.20,
        summary: "+20% Weapon Hit Accuracy; +1 Tactical Detection range on the battlefield.",
        lore: "Phase-array microwave radar and quantum lidar housed in an aerodynamic disc radome, cutting through jamming."
    };

    _db[$ "tech_upg_nanite_cooling"] = {
        id: "tech_upg_nanite_cooling",
        name: "Nanite Stealth Coolant",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 2,
        turns: 3, cost_cr: 22000, alloy_id: "alloy_chronos_aegis", alloy_amt: 2,
        prereqs: ["tech_upg_multi_sensor_radome"],
        mutually_exclusive_with: ["tech_upg_overboost_rig"],
        unlocked_parts: ["am_aerogel_04", "lg_aerogel_04", "bp_aerogel_04"],
        sd_variant_spr: "spr_ms_aegis_ghost",
        sd_variant_label: "GHOST STEALTH SHROUD",
        bonus_stat: "heat_reduction", bonus_val: 0.30,
        summary: "-30% Heat generated per shot; stealth-masked thermal signature.",
        lore: "Micro-circulatory liquid metal cooling loop that suppresses infrared radar lock."
    };

    _db[$ "tech_upg_overboost_rig"] = {
        id: "tech_upg_overboost_rig",
        name: "High-G Vector Overboost",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 1,
        turns: 3, cost_cr: 22000, alloy_id: "alloy_chronos_aegis", alloy_amt: 2,
        prereqs: ["tech_mob_orbital_vernier"],
        mutually_exclusive_with: ["tech_upg_nanite_cooling"],
        unlocked_parts: ["am_aerogel_04", "lg_aerogel_04", "bp_aerogel_04"],
        sd_variant_spr: "spr_ms_aegis_mk4_phantom_aero",
        sd_variant_label: "MK-IV PHANTOM AERO",
        bonus_stat: "evasion", bonus_val: 0.25,
        summary: "+25% Evasion and +30 kph Overboost speed for high-G tactical dashes.",
        lore: "Liquid-fueled auxiliary thruster manifolds providing explosive burst acceleration to evade sniper fire."
    };

    _db[$ "tech_upg_research_expansion_1"] = {
        id: "tech_upg_research_expansion_1",
        name: "Automated CAD Cleanrooms",
        category: "UPGRADES", ui_tab: "FABRICATION",
        tier: 1, tier_name: "ERA 2 // LAB EFFICIENCY",
        col: 1, row: 2,
        turns: 2, cost_cr: 10000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_upg_analog_hydraulics"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk2_officer",
        sd_variant_label: "CAD FOUNDRY WING",
        bonus_stat: "research_cost_disc", bonus_val: 0.20,
        summary: "Permanently reduces all R&D project Credit costs by 20%.",
        lore: "Dedicated hangar retrofit housing precision diagnostic cleanrooms and automated CAD workstations."
    };

    _db[$ "tech_upg_research_expansion_2"] = {
        id: "tech_upg_research_expansion_2",
        name: "Quantum Simulation Cluster",
        category: "UPGRADES", ui_tab: "FABRICATION",
        tier: 2, tier_name: "ERA 3 // LAB EFFICIENCY",
        col: 2, row: 2,
        turns: 2, cost_cr: 22000, alloy_id: "alloy_hyperion_matrix", alloy_amt: 2,
        prereqs: ["tech_upg_research_expansion_1"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk3_tactical_ace",
        sd_variant_label: "QUANTUM R&D CLUSTER",
        bonus_stat: "research_turn_red", bonus_val: 1,
        summary: "Permanently cuts R&D Turn Duration by -1 Turn (min 1T).",
        lore: "Cryogenically-cooled optical lattice supercomputer simulating millions of alloy stress tests per second."
    };

    // ---------------------------------------------------------------------
    // E. INDUSTRY BRANCH (REACTORS & FORGE TAB)
    // ---------------------------------------------------------------------
    _db[$ "tech_ind_rotary_drills"] = {
        id: "tech_ind_rotary_drills",
        name: "Rotary Ore Drills",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 2,
        turns: 2, cost_cr: 2000, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_colossus_mk1_ripper_claw",
        sd_variant_label: "MINING RIG EXTRACTION",
        bonus_stat: "mining_yield", bonus_val: 0.15,
        summary: "+15% Asteroid mining ore yield across all extraction runs.",
        lore: "Carbide-tipped orbital boring heads tuned for fractured asteroid belt silicates and tungsten veins."
    };

    _db[$ "tech_ind_laser_bore"] = {
        id: "tech_ind_laser_bore",
        name: "Laser Borehole Extractors",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 2,
        turns: 2, cost_cr: 5500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_ind_rotary_drills"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_colossus_mk1_siege_cannon",
        sd_variant_label: "LASER BORE RIG",
        bonus_stat: "mining_yield", bonus_val: 0.25,
        summary: "+25% Mining yield & improved rare Flux/Tritium vein detection.",
        lore: "Pulsed industrial cutting beams that vaporize worthless slag rock without shattering rare crystal seams."
    };

    _db[$ "tech_ind_deep_harvester"] = {
        id: "tech_ind_deep_harvester",
        name: "Deep-Core Strip Harvesters",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 2,
        turns: 2, cost_cr: 12000, alloy_id: "alloy_vanguard_comp", alloy_amt: 1,
        prereqs: ["tech_ind_laser_bore"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_colossus_mk3_heavy_refit",
        sd_variant_label: "HEAVY HARVESTER",
        bonus_stat: "mining_yield", bonus_val: 0.40,
        summary: "+40% Mining & Sector Extractor output per turn.",
        lore: "Autonomous heavy-treaded orbital rigs that crack asteroid cores cleanly for mass-production foundries."
    };

    _db[$ "tech_ind_mass_driver_silo"] = {
        id: "tech_ind_mass_driver_silo",
        name: "Zero-G Mass Driver Silos",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 2,
        turns: 3, cost_cr: 24000, alloy_id: "alloy_adamantine_carbide", alloy_amt: 3,
        prereqs: ["tech_ind_deep_harvester"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk4_hyper_siege",
        sd_variant_label: "MASS DRIVER LOGISTICS",
        bonus_stat: "mining_yield", bonus_val: 0.60,
        summary: "+60% Sector ore logistics & deep-space extraction throughput.",
        lore: "Electromagnetic orbital catapults launching refined ore pods directly to the Hephaestus foundry."
    };

    _db[$ "tech_ind_slag_skimming"] = {
        id: "tech_ind_slag_skimming",
        name: "Open-Hearth Slag Skimming",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 0, tier_name: "ERA 1 // FOUNDATION",
        col: 0, row: 3,
        turns: 2, cost_cr: 2200, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_pmc_colossus_forge",
        sd_variant_label: "CRUCIBLE REFINING",
        bonus_stat: "crucible_eff", bonus_val: 0.15,
        summary: "-15% Crucible raw material waste during alloy pours.",
        lore: "Centrifugal slag separation that recovers usable tungsten and flux from industrial meltdowns."
    };

    _db[$ "tech_ind_vacuum_sinter"] = {
        id: "tech_ind_vacuum_sinter",
        name: "Vacuum Induction Sintering",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 3,
        turns: 2, cost_cr: 6500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_ind_slag_skimming"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_alloy_chobham_paladin",
        sd_variant_label: "VACUUM SINTERED ALLOY",
        bonus_stat: "crucible_purity", bonus_val: 0.15,
        summary: "+15% Crucible alloy purity score (easier A/S-Grade ingots).",
        lore: "Zero-atmosphere induction coils eliminate micro-bubbles and oxygen embrittlement in composite ingots."
    };

    _db[$ "tech_ind_ebeam_refining"] = {
        id: "tech_ind_ebeam_refining",
        name: "Electron-Beam Refining",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 3,
        turns: 2, cost_cr: 15000, alloy_id: "alloy_hyperion_matrix", alloy_amt: 2,
        prereqs: ["tech_ind_vacuum_sinter"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_alloy_hyperion_volt",
        sd_variant_label: "E-BEAM SUPERALLOY",
        bonus_stat: "crucible_purity", bonus_val: 0.25,
        summary: "+25% Crucible purity & enhanced Overclock thermal stability.",
        lore: "Jovian-grade electron beams levitate molten alloys in zero-G for mirror-perfect crystal grain alignment."
    };

    _db[$ "tech_ind_nanite_crucible"] = {
        id: "tech_ind_nanite_crucible",
        name: "Catalytic Nanite Crucible",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 3, tier_name: "ERA 4 // MK-IV APEX",
        col: 3, row: 3,
        turns: 3, cost_cr: 28000, alloy_id: "alloy_tachyon_superalloy", alloy_amt: 2,
        prereqs: ["tech_ind_ebeam_refining"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_alloy_tachyon_seraph",
        sd_variant_label: "NANITE SUPERALLOY",
        bonus_stat: "crucible_market", bonus_val: 0.25,
        summary: "+25% Arms Market alloy value & -25% Crucible material cost.",
        lore: "Self-assembling metallic nanites weave crystalline lattices at the atomic level for peerless resale value."
    };

    _db[$ "tech_ind_multi_node_array"] = {
        id: "tech_ind_multi_node_array",
        name: "Multi-Node Extraction Array",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 1, tier_name: "ERA 2 // MK-II REFIT",
        col: 1, row: 4,
        turns: 2, cost_cr: 7500, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_ind_rotary_drills"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_orbital",
        sd_variant_label: "SPHERE EXTRACTION",
        bonus_stat: "multi_node_extract", bonus_val: 1,
        summary: "Lifts the 3/day extraction cap so you can mine every node in Hephaestus's sphere daily.",
        lore: "Synchronized orbital shuttle winches and automated haul beacons clear every claim in a planetary sphere in one shift."
    };

    _db[$ "tech_ind_autonomous_drones"] = {
        id: "tech_ind_autonomous_drones",
        name: "Autonomous Drone Miners",
        category: "INDUSTRY", ui_tab: "REACTORS_FORGE",
        tier: 2, tier_name: "ERA 3 // MK-III SPACE",
        col: 2, row: 4,
        turns: 2, cost_cr: 15000, alloy_id: "alloy_vanguard_comp", alloy_amt: 1,
        prereqs: ["tech_ind_multi_node_array"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_recon",
        sd_variant_label: "REMOTE DRONE TUGS",
        bonus_stat: "autonomous_drone_miners", bonus_val: 1,
        summary: "Enables remote drone extraction from player-held nodes outside Hephaestus's sphere.",
        lore: "Self-navigating mining tugs haul sealed mineral canisters across interplanetary transfer lanes without flagship docking."
    };

    // ---------------------------------------------------------------------
    // F. CARRIER / MOTHERSHIP IMPROVEMENTS
    // ---------------------------------------------------------------------
    _db[$ "tech_ship_drop_catapults"] = {
        id: "tech_ship_drop_catapults",
        name: "Reinforced Drop-Bay Catapults",
        category: "UPGRADES", ui_tab: "CHASSIS",
        tier: 1, tier_name: "ERA 2 // MOTHERSHIP OPS",
        col: 1, row: 4,
        turns: 2, cost_cr: 7000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_upg_analog_hydraulics"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_commander",
        sd_variant_label: "CATAPULT LAUNCH OPS",
        bonus_stat: "ship_repair_disc", bonus_val: 0.20,
        summary: "-20% Hangar hull repair Credit cost across the entire PMC fleet.",
        lore: "Automated magnetic gantry rails and rapid-weld maintenance arms inside the Hephaestus drop bays."
    };

    _db[$ "tech_ship_cryo_medbay"] = {
        id: "tech_ship_cryo_medbay",
        name: "Orbital Cryo-Berths & Medbay",
        category: "UPGRADES", ui_tab: "REACTORS_FORGE",
        tier: 2, tier_name: "ERA 3 // MOTHERSHIP OPS",
        col: 2, row: 1,
        turns: 2, cost_cr: 14000, alloy_id: "", alloy_amt: 0,
        prereqs: ["tech_ship_drop_catapults"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk2_officer",
        sd_variant_label: "CRYO MEDBAY SUITE",
        bonus_stat: "ship_medbay", bonus_val: 15,
        summary: "+15 Extra pilot fatigue recovery per turn for resting pilots.",
        lore: "Hyperbaric trauma pods and zero-G sleep berths that keep mercenary aces sharp between sorties."
    };

    _db[$ "tech_ship_aegis_pd"] = {
        id: "tech_ship_aegis_pd",
        name: "Carrier Aegis Point-Defense",
        category: "UPGRADES", ui_tab: "REACTORS_FORGE",
        tier: 3, tier_name: "ERA 4 // MOTHERSHIP OPS",
        col: 3, row: 4,
        turns: 3, cost_cr: 24000, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["tech_ship_cryo_medbay"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_bastion",
        sd_variant_label: "CARRIER CIWS GUARD",
        bonus_stat: "ship_ambush_def", bonus_val: 0.15,
        summary: "-15% Nemesis drop-pod ambush risk on contested frontline sorties.",
        lore: "Hull-mounted 40mm flak CIWS turrets and early-warning orbital radar shielding the mothership."
    };

    // ---------------------------------------------------------------------
    // G. FABRICATION BRANCH (USN-X Hephaestus Bays, Throughput & Quality)
    // ---------------------------------------------------------------------
    _db[$ "fab_bay_expansion_1"] = {
        id: "fab_bay_expansion_1",
        name: "Expanded Gantry Cradles",
        category: "FABRICATION", ui_tab: "FABRICATION",
        tier: 1, tier_name: "ERA 1 // FOUNDRY OPS",
        col: 0, row: 0,
        turns: 2, cost_cr: 12000, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_pmc_aegis_visor",
        sd_variant_label: "BAY 2 GANTRY LINE",
        bonus_stat: "fab_bays_bonus", bonus_val: 1,
        summary: "+1 USN-X Hephaestus Fabrication Bay slot for concurrent faction contracts.",
        lore: "Clears derelict slag bulkheads along Bay 2 to install an independent mobile suit gantry line."
    };

    _db[$ "fab_bay_expansion_2"] = {
        id: "fab_bay_expansion_2",
        name: "Parallel Assembly Deck",
        category: "FABRICATION", ui_tab: "FABRICATION",
        tier: 2, tier_name: "ERA 2 // MASS FOUNDRY",
        col: 1, row: 0,
        turns: 2, cost_cr: 24000, alloy_id: "alloy_vanguard_comp", alloy_amt: 2,
        prereqs: ["fab_bay_expansion_1"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk2_assault",
        sd_variant_label: "PARALLEL GANTRY",
        bonus_stat: "fab_bays_bonus", bonus_val: 1,
        summary: "+1 additional Fabrication Bay slot on USN-X Hephaestus.",
        lore: "Twin-rail keel conveyors allow simultaneous multi-faction mass production without bay contention."
    };

    _db[$ "fab_automated_jigs"] = {
        id: "fab_automated_jigs",
        name: "Automated Nanite Jigs",
        category: "FABRICATION", ui_tab: "FABRICATION",
        tier: 3, tier_name: "ERA 3 // AUTOMATION",
        col: 2, row: 0,
        turns: 2, cost_cr: 36000, alloy_id: "alloy_adamantine_carbide", alloy_amt: 2,
        prereqs: ["fab_bay_expansion_2"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk3_heavy_refit",
        sd_variant_label: "AUTOMATED SERVO JIGS",
        bonus_stat: "fab_batch_rate_bonus", bonus_val: 1,
        summary: "+1 unit/turn delivery throughput on active Fabrication Bay production contracts.",
        lore: "Self-aligning servo jigs halve frame assembly turnaround across every active Hephaestus bay."
    };

    _db[$ "fab_precision_tolerances"] = {
        id: "fab_precision_tolerances",
        name: "Micro-Tolerance Frame Milling",
        category: "FABRICATION", ui_tab: "FABRICATION",
        tier: 1, tier_name: "ERA 1 // PRECISION QA",
        col: 0, row: 1,
        turns: 2, cost_cr: 14000, alloy_id: "", alloy_amt: 0,
        prereqs: [],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk2_officer",
        sd_variant_label: "PRECISION QA MILL",
        bonus_stat: "fab_quality_bonus", bonus_val: 1,
        summary: "Raises minimum fabricated quality floor (+1 tier) and +8% contract delivery bonus.",
        lore: "Laser-guided CNC calibration trims micro-fractures out of load-bearing torso actuators."
    };

    _db[$ "fab_masterwork_calibration"] = {
        id: "fab_masterwork_calibration",
        name: "Zero-G Masterwork QA",
        category: "FABRICATION", ui_tab: "FABRICATION",
        tier: 2, tier_name: "ERA 2 // MASTERWORK",
        col: 1, row: 1,
        turns: 2, cost_cr: 30000, alloy_id: "alloy_hyperion_matrix", alloy_amt: 2,
        prereqs: ["fab_precision_tolerances"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        sd_variant_spr: "spr_ms_aegis_mk3_tactical_ace",
        sd_variant_label: "ZERO-G MASTERWORK",
        bonus_stat: "fab_quality_bonus", bonus_val: 1,
        summary: "+1 additional Quality Floor tier (lifts fabricated baseline toward A/S Grade).",
        lore: "Zero-gravity interferometry certifies every production frame to prototype ace tolerances."
    };

    // ---------------------------------------------------------------------
    // H. ERA-5 SINGULARITY BRANCH (Player-Only Forbidden Future, Forge Lv.4+)
    // ---------------------------------------------------------------------
    _db[$ "tech_era5_forbidden_gateway"] = {
        id: "tech_era5_forbidden_gateway",
        name: "Forbidden Singularity Protocol",
        category: "SINGULARITY", ui_tab: "ERA5_SINGULARITY",
        tier: 4, tier_name: "ERA 4->5 // FORGE LV.4 GATE",
        col: 3, row: 1,
        turns: 3, cost_cr: 42000, alloy_id: "alloy_tachyon_superalloy", alloy_amt: 2,
        prereqs: [],
        prereqs_any: ["tech_evo_mk4_apex", "tech_rea_antimatter_pinch", "tech_rea_tachyon_cyclotron"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        req_forge_tier: 4,
        sd_variant_spr: "spr_ms_aegis_era5_singularity",
        sd_variant_label: "SINGULARITY ACCESS",
        bonus_stat: "beam_dmg", bonus_val: 0.25,
        summary: "Unlocks Era-5 Forbidden Future R&D (+25% Energy DMG, requires Forge Lv.4 + Era-4 Core/Frame).",
        lore: "Unseals classified Hephaestus pre-war singularity schematics hidden beneath Bay 0."
    };

    _db[$ "tech_era5_singularity_funnels"] = {
        id: "tech_era5_singularity_funnels",
        name: "Singularity Funnel Array",
        category: "SINGULARITY", ui_tab: "ERA5_SINGULARITY",
        tier: 4, tier_name: "ERA 5 // FORBIDDEN FUTURE",
        col: 4, row: 0,
        turns: 3, cost_cr: 55000, alloy_id: "alloy_tachyon_superalloy", alloy_amt: 2,
        prereqs: ["tech_era5_forbidden_gateway"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_singularity_funnels"],
        req_forge_tier: 4,
        sd_variant_spr: "spr_ms_aegis_era5_singularity",
        sd_variant_label: "ERA-5 FUNNEL ARRAY",
        bonus_stat: "beam_dmg", bonus_val: 0.35,
        summary: "Unlocks Singularity Funnel Array remote bit pods (+35% Beam DMG).",
        lore: "Psycho-linked remote plasma bits orbiting the chassis to crossfire targets from all angles."
    };

    _db[$ "tech_era5_nova_obliterator"] = {
        id: "tech_era5_nova_obliterator",
        name: "Nova Particle Obliterator",
        category: "SINGULARITY", ui_tab: "ERA5_SINGULARITY",
        tier: 4, tier_name: "ERA 5 // FORBIDDEN FUTURE",
        col: 4, row: 1,
        turns: 4, cost_cr: 65000, alloy_id: "alloy_tachyon_superalloy", alloy_amt: 3,
        prereqs: ["tech_era5_forbidden_gateway"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        unlocked_weapons: ["wp_nova_obliterator"],
        req_forge_tier: 4,
        sd_variant_spr: "spr_ms_aegis_era5_nova_obliterator",
        sd_variant_label: "ERA-5 NOVA OBLITERATOR",
        bonus_stat: "anti_ship_dmg", bonus_val: 0.50,
        summary: "Unlocks Nova Particle Obliterator super-weapon (+50% Boss/Capital DMG).",
        lore: "Over-channeled twin-core particle cannon capable of punching holes through orbital citadels."
    };

    _db[$ "tech_era5_tachyon_wings"] = {
        id: "tech_era5_tachyon_wings",
        name: "Tachyon Phase-Wings",
        category: "SINGULARITY", ui_tab: "ERA5_SINGULARITY",
        tier: 4, tier_name: "ERA 5 // FORBIDDEN FUTURE",
        col: 4, row: 2,
        turns: 3, cost_cr: 52000, alloy_id: "alloy_tachyon_superalloy", alloy_amt: 2,
        prereqs: ["tech_era5_forbidden_gateway"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        req_forge_tier: 4,
        sd_variant_spr: "spr_ms_aegis_era5_tachyon_mirage",
        sd_variant_label: "ERA-5 TACHYON MIRAGE",
        bonus_stat: "evasion", bonus_val: 0.20,
        summary: "+20% Evasion & tachyon afterimage phase propulsion.",
        lore: "Swept light-wing binders projecting ghostly phase-shifted vernier trails across the battlefield."
    };

    _db[$ "tech_era5_hephaestus_prime"] = {
        id: "tech_era5_hephaestus_prime",
        name: "Hephaestus Prime Gravity Drive",
        category: "SINGULARITY", ui_tab: "ERA5_SINGULARITY",
        tier: 4, tier_name: "ERA 5 // FORBIDDEN FUTURE",
        col: 4, row: 3,
        turns: 4, cost_cr: 75000, alloy_id: "alloy_tachyon_superalloy", alloy_amt: 3,
        prereqs: ["tech_era5_forbidden_gateway"],
        prereqs_any: ["tech_era5_singularity_funnels", "tech_era5_tachyon_wings"],
        mutually_exclusive_with: [],
        unlocked_parts: [],
        req_forge_tier: 4,
        sd_variant_spr: "spr_ms_aegis_era5_hephaestus_prime",
        sd_variant_label: "ERA-5 HEPHAESTUS PRIME",
        bonus_stat: "ap_max", bonus_val: 2,
        summary: "+2 Max AP across the fleet; final forbidden Hephaestus singularity core.",
        lore: "The flagship's namesake zero-point gravity drive miniaturized into a combat mobile suit frame."
    };

    return _db;
}

// =========================================================================
// 3. RESEARCH STATE & PROGRESSION QUERIES
// =========================================================================

/// @function scr_research_is_unlocked(_tech_id)
function scr_research_is_unlocked(_tech_id) {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return false;
    return variable_struct_exists(_sys.unlocked_techs, _tech_id) && _sys.unlocked_techs[$ _tech_id] == true;
}

/// @function scr_research_is_abandoned(_tech_id)
function scr_research_is_abandoned(_tech_id) {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return false;
    if (variable_struct_exists(_sys, "abandoned_techs") && !is_undefined(_sys.abandoned_techs)) {
        return variable_struct_exists(_sys.abandoned_techs, _tech_id) && _sys.abandoned_techs[$ _tech_id] == true;
    }
    return false;
}

/// @function scr_research_is_in_progress(_tech_id)
function scr_research_is_in_progress(_tech_id) {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return -1;
    for (var i = 0; i < array_length(_sys.slots); i++) {
        if (_sys.slots[i].status == "RESEARCHING" && _sys.slots[i].tech_id == _tech_id) {
            return i;
        }
    }
    return -1;
}

/// @function scr_research_can_research(_tech_id)
function scr_research_can_research(_tech_id) {
    if (scr_research_is_unlocked(_tech_id)) return false;
    if (scr_research_is_abandoned(_tech_id)) return false;
    if (scr_research_is_in_progress(_tech_id) != -1) return false;

    var _db = scr_research_get_tech_db();
    if (!variable_struct_exists(_db, _tech_id)) return false;
    var _tech = _db[$ _tech_id];

    // Forge Tier Gate (e.g., Era-5 Singularity requires Forge Lv.4+)
    var _req_ft = variable_struct_get(_tech, "req_forge_tier") ?? 0;
    if (_req_ft > 0 && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_forge_upgrade_tier")) {
        if (obj_GameManager.get_forge_upgrade_tier() < _req_ft) return false;
    }

    // Check mutually exclusive rival techs
    if (variable_struct_exists(_tech, "mutually_exclusive_with") && is_array(_tech.mutually_exclusive_with)) {
        for (var m = 0; m < array_length(_tech.mutually_exclusive_with); m++) {
            var _rival = _tech.mutually_exclusive_with[m];
            if (scr_research_is_unlocked(_rival) || scr_research_is_in_progress(_rival) != -1) {
                return false;
            }
        }
    }

    // Check all required prerequisites (AND)
    if (variable_struct_exists(_tech, "prereqs") && is_array(_tech.prereqs)) {
        for (var p = 0; p < array_length(_tech.prereqs); p++) {
            var _pre = _tech.prereqs[p];
            if (!scr_research_is_unlocked(_pre)) return false;
        }
    }

    // Check any prerequisites if defined (OR)
    if (variable_struct_exists(_tech, "prereqs_any") && is_array(_tech.prereqs_any) && array_length(_tech.prereqs_any) > 0) {
        var _any_met = false;
        for (var pa = 0; pa < array_length(_tech.prereqs_any); pa++) {
            if (scr_research_is_unlocked(_tech.prereqs_any[pa])) {
                _any_met = true;
                break;
            }
        }
        if (!_any_met) return false;
    }

    return true;
}

/// @function scr_research_get_bonus(_bonus_stat)
function scr_research_get_bonus(_bonus_stat) {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return 0.0;

    var _db = scr_research_get_tech_db();
    var _tot = 0.0;
    var _names = variable_struct_get_names(_sys.unlocked_techs);
    for (var i = 0; i < array_length(_names); i++) {
        var _tid = _names[i];
        if (_sys.unlocked_techs[$ _tid] == true && variable_struct_exists(_db, _tid)) {
            var _t = _db[$ _tid];
            if (_t.bonus_stat == _bonus_stat) {
                _tot += _t.bonus_val;
            }
        }
    }
    return _tot;
}

/// @function scr_research_resolve_node_sprite(_tech_or_spr_name, _lineage_idx)
/// @description Resolves lineage-appropriate SD variant sprite index with safe Aegis/base fallback.
function scr_research_resolve_node_sprite(_tech_or_spr_name, _lineage_idx = 0) {
    var _spr_s = "";
    if (is_struct(_tech_or_spr_name)) {
        _spr_s = string(variable_struct_get(_tech_or_spr_name, "sd_variant_spr") ?? "");
    } else if (is_string(_tech_or_spr_name)) {
        _spr_s = _tech_or_spr_name;
    }
    var _lin = clamp(_lineage_idx, 0, 2);
    var _lin_slugs = ["aegis", "colossus", "stratos"];
    var _lin_bases = [spr_ms_pmc_aegis_visor, spr_ms_pmc_colossus_forge, spr_ms_pmc_stratos_vector];
    var _slug = _lin_slugs[_lin];

    if (_spr_s != "") {
        // 0. Base PMC silhouette swap (e.g. spr_ms_pmc_aegis_visor on tech_evo_mk2_refit / fab_bay_expansion_1)
        if (_spr_s == "spr_ms_pmc_aegis_visor" && _lin != 0) {
            return _lin_bases[_lin];
        }
        // 1. Try player's chosen lineage variant first (colossus / stratos / aegis)
        if (_lin != 0 && string_pos("spr_ms_aegis_", _spr_s) == 1) {
            var _lin_cand_s = string_replace(_spr_s, "spr_ms_aegis_", "spr_ms_" + _slug + "_");
            var _lin_cand_i = asset_get_index(_lin_cand_s);
            if (_lin_cand_i != -1 && sprite_exists(_lin_cand_i)) return _lin_cand_i;
            if (_lin == 1) {
                if (string_pos("era5", _spr_s) > 0 && sprite_exists(spr_ms_colossus_era5_titan_singularity)) {
                    return spr_ms_colossus_era5_titan_singularity;
                }
                if ((string_pos("mk4", _spr_s) > 0 || string_pos("sovereign", _spr_s) > 0) && sprite_exists(spr_ms_colossus_mk4_hyper_siege)) {
                    return spr_ms_colossus_mk4_hyper_siege;
                }
                if (string_pos("cannon", _spr_s) > 0 && sprite_exists(spr_ms_colossus_mk1_siege_cannon)) {
                    return spr_ms_colossus_mk1_siege_cannon;
                }
                if (string_pos("breacher", _spr_s) > 0 && sprite_exists(spr_ms_colossus_mk1_trench_sweeper)) {
                    return spr_ms_colossus_mk1_trench_sweeper;
                }
            }
        } else if (_lin == 0 && string_pos("spr_ms_colossus_", _spr_s) == 1) {
            var _ae_cand_s = string_replace(_spr_s, "spr_ms_colossus_", "spr_ms_aegis_");
            var _ae_cand_i = asset_get_index(_ae_cand_s);
            if (_ae_cand_i != -1 && sprite_exists(_ae_cand_i)) return _ae_cand_i;
        }
        // 2. Try exact sprite name (including Aegis/Colossus/Alloy SD fallbacks)
        var _idx = asset_get_index(_spr_s);
        if (_idx != -1 && sprite_exists(_idx)) return _idx;
    }
    return _lin_bases[_lin];
}

/// @function scr_research_award_salvage_intel(_target, _discount)
function scr_research_award_salvage_intel(_target, _discount) {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return "";
    var _db = scr_research_get_tech_db();

    // 1. Check if an active slot is currently researching this tech or category
    for (var s = 0; s < array_length(_sys.slots); s++) {
        var _slot = _sys.slots[s];
        if (_slot.status == "RESEARCHING" && _slot.tech_id != "") {
            var _t = _db[$ _slot.tech_id];
            if (_slot.tech_id == _target || _t.category == _target) {
                var _saved = max(1, ceil(_slot.total_turns * _discount));
                _slot.progress_turns = min(_slot.total_turns - 1, _slot.progress_turns + _saved);
                return "BLACK BOX EUREKA: Advanced " + _t.name + " by " + string(_saved) + " Turns (" + string(floor(_discount * 100)) + "% Boost)!";
            }
        }
    }

    // 2. Otherwise store as pre-seeded Eureka boost for future project
    if (!variable_struct_exists(_sys, "eureka_boosts") || is_undefined(_sys.eureka_boosts)) {
        _sys.eureka_boosts = {};
    }
    _sys.eureka_boosts[$ _target] = _discount;
    return "BLACK BOX ARCHIVED: 50% Breakthrough boost secured for next " + string(_target) + " project!";
}

// =========================================================================
// 4. RESEARCH ACTIONS (Start Project, Cancel, Advance Turn)
// =========================================================================

/// @function scr_research_start(_tech_id, _slot_idx)
function scr_research_start(_tech_id, _slot_idx) {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return false;
    if (!instance_exists(obj_GameManager)) return false;

    if (_slot_idx < 0 || _slot_idx >= array_length(_sys.slots)) {
        add_log("[R&D ERROR] Invalid research slot index: " + string(_slot_idx));
        return false;
    }

    // Single active research slot enforcement (docs/84)
    for (var _as = 0; _as < array_length(_sys.slots); _as++) {
        if (_sys.slots[_as].status == "RESEARCHING") {
            scr_audio_play_ui("cancel");
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("RESEARCH SLOT BUSY: Complete or cancel current project first!", c_orange);
            return false;
        }
    }

    if (!scr_research_can_research(_tech_id)) {
        scr_audio_play_ui("cancel");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("CANNOT RESEARCH: Prerequisites or Forge Lv.4 gate not met!", c_orange);
        return false;
    }

    var _db = scr_research_get_tech_db();
    var _tech = _db[$ _tech_id];

    var _cost_disc = clamp(scr_research_get_bonus("research_cost_disc"), 0.0, 0.40);
    var _eff_cost = floor(_tech.cost_cr * (1.0 - _cost_disc));

    // Check Credits
    if (obj_GameManager.funds < _eff_cost) {
        scr_audio_play_ui("cancel");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: Requires " + string(_eff_cost) + " Cr!", c_red);
        return false;
    }

    // Check Alloy requirements if any
    if (_tech.alloy_id != "" && _tech.alloy_amt > 0) {
        var _has_alloy = false;
        if (variable_instance_exists(obj_GameManager, "inventory") && variable_struct_exists(obj_GameManager.inventory, "alloys")) {
            var _cur_amt = variable_struct_get(obj_GameManager.inventory.alloys, _tech.alloy_id) ?? 0;
            if (_cur_amt >= _tech.alloy_amt) _has_alloy = true;
        }
        if (!_has_alloy) {
            scr_audio_play_ui("cancel");
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("MISSING MATERIAL: Requires " + string(_tech.alloy_amt) + "x " + _tech.alloy_id + "!", c_red);
            return false;
        }
        // Deduct alloy
        obj_GameManager.inventory.alloys[$ _tech.alloy_id] -= _tech.alloy_amt;
    }

    // Deduct Funds
    obj_GameManager.funds -= _eff_cost;

    // Check for active Eureka Boost (50% turn reduction) + Quantum Simulation Cluster (-1T)
    var _boost = 0.0;
    if (variable_struct_exists(_sys, "eureka_boosts") && !is_undefined(_sys.eureka_boosts)) {
        if (variable_struct_exists(_sys.eureka_boosts, _tech_id)) {
            _boost = _sys.eureka_boosts[$ _tech_id];
            variable_struct_remove(_sys.eureka_boosts, _tech_id);
        } else if (variable_struct_exists(_sys.eureka_boosts, _tech.category)) {
            _boost = _sys.eureka_boosts[$ _tech.category];
            variable_struct_remove(_sys.eureka_boosts, _tech.category);
        }
    }
    var _turn_red = floor(scr_research_get_bonus("research_turn_red"));
    var _final_turns = max(1, ceil(_tech.turns * (1.0 - _boost)) - _turn_red);

    // Assign to slot
    var _slot = _sys.slots[_slot_idx];
    _slot.status = "RESEARCHING";
    _slot.tech_id = _tech_id;
    _slot.progress_turns = 0;
    _slot.total_turns = _final_turns;
    _slot.alloy_id = _tech.alloy_id;
    _slot.alloy_cost = _tech.alloy_amt;

    // Lock out mutually exclusive rivals permanently
    if (variable_struct_exists(_tech, "mutually_exclusive_with") && is_array(_tech.mutually_exclusive_with)) {
        if (!variable_struct_exists(_sys, "abandoned_techs") || is_undefined(_sys.abandoned_techs)) {
            _sys.abandoned_techs = {};
        }
        for (var m = 0; m < array_length(_tech.mutually_exclusive_with); m++) {
            var _rid = _tech.mutually_exclusive_with[m];
            _sys.abandoned_techs[$ _rid] = true;
        }
    }

    scr_audio_play_ui("confirm");
    var _msg = "[R&D COMMENCED] " + _tech.name + " (" + string(_final_turns) + "T)";
    if (_boost > 0) _msg += " (* EUREKA -50%)";
    if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_msg, c_lime);
    return true;
}

/// @function scr_research_cancel(_slot_idx)
function scr_research_cancel(_slot_idx) {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return false;
    if (_slot_idx < 0 || _slot_idx >= array_length(_sys.slots)) return false;

    var _slot = _sys.slots[_slot_idx];
    if (_slot.status != "RESEARCHING") return false;

    var _db = scr_research_get_tech_db();
    var _tech = _db[$ _slot.tech_id];

    // Partial refund (50% credits)
    var _refund = floor(_tech.cost_cr * 0.50);
    obj_GameManager.funds += _refund;

    _slot.status = "EMPTY";
    _slot.tech_id = "";
    _slot.progress_turns = 0;
    _slot.total_turns = 0;

    scr_audio_play_ui("click");
    if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("[R&D CANCELLED] Project halted. 50% funds refunded (" + string(_refund) + " Cr).", c_yellow);
    return true;
}

/// @function scr_research_advance_turn()
function scr_research_advance_turn() {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return;

    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "player_rd_freeze_turns") && obj_GameManager.player_rd_freeze_turns > 0) {
        if (variable_instance_exists(obj_GameManager, "last_turn_events") && is_array(obj_GameManager.last_turn_events)) {
            array_push(obj_GameManager.last_turn_events, "! R&D FREEZE ACTIVE: Corporate espionage disruption paused tech progress (" + string(obj_GameManager.player_rd_freeze_turns) + "T left).");
        }
        return;
    }

    var _db = scr_research_get_tech_db();

    for (var s = 0; s < array_length(_sys.slots); s++) {
        var _slot = _sys.slots[s];
        if (_slot.status == "RESEARCHING" && _slot.tech_id != "") {
            _slot.progress_turns++;

            if (_slot.progress_turns >= _slot.total_turns) {
                // Completed!
                var _tid = _slot.tech_id;
                var _t = _db[$ _tid];
                _sys.unlocked_techs[$ _tid] = true;
                _sys.total_techs_researched++;

                _slot.status = "EMPTY";
                _slot.tech_id = "";
                _slot.progress_turns = 0;
                _slot.total_turns = 0;

                if (_t.bonus_stat == "slot_expansion") {
                    if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("* [R&D SPEEDUP] Lab efficiency upgraded!", c_yellow);
                }

                // Audio & Notification
                scr_audio_play_sfx(snd_discovery_fanfare, 1.0, 0.0);
                if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("* [TECH RESEARCHED] " + _t.name + " UNLOCKED!", c_lime);
                if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "last_turn_events")) {
                    array_push(obj_GameManager.last_turn_events, "* [R&D MILESTONE] Completed breakthrough: " + _t.name + " (" + _t.summary + ")");
                }
            }
        }
    }
    if (array_length(_sys.slots) > 1) {
        var _any_rem = false;
        for (var _rs = 1; _rs < array_length(_sys.slots); _rs++) {
            if (_sys.slots[_rs].status == "RESEARCHING") { _any_rem = true; break; }
        }
        if (!_any_rem) {
            _sys.slots = [_sys.slots[0]];
            _sys.max_slots = 1;
        }
    }
}

// =========================================================================
// 5. ERA-COLUMN SD VARIANT TECH TREE UI RENDERING (docs/84)
// =========================================================================
function scr_draw_research_tree_hoi4(_pan_x, _pan_y, _pan_w, _pan_h, _mx, _my, _click) {
    var _sys = scr_research_get_system();
    if (is_undefined(_sys)) return;
    var _db = scr_research_get_tech_db();

    var _cur_lin = 0;
    if (instance_exists(obj_HQTerminal) && variable_instance_exists(obj_HQTerminal, "assembly_frame_idx")) {
        _cur_lin = clamp(obj_HQTerminal.assembly_frame_idx, 0, 2);
    } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "foundry_lineage")) {
        _cur_lin = clamp(obj_GameManager.foundry_lineage, 0, 2);
    }
    var _forge_lv = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_forge_upgrade_tier"))
        ? obj_GameManager.get_forge_upgrade_tier() : 1;

    // ---------------------------------------------------------------------
    // A. SINGLE ACTIVE RESEARCH PROJECT HEADER (1/1 SLOT - Tight Specialization)
    // ---------------------------------------------------------------------
    var _slot_bar_x = _pan_x + 16;
    var _slot_bar_y = _pan_y + 42;
    var _slot_bar_w = _pan_w - 32;
    var _slot_bar_h = 56;

    draw_set_color(make_color_rgb(18, 26, 38));
    draw_rectangle(_slot_bar_x, _slot_bar_y, _slot_bar_x + _slot_bar_w, _slot_bar_y + _slot_bar_h, false);
    draw_set_color(make_color_rgb(45, 65, 90));
    draw_rectangle(_slot_bar_x, _slot_bar_y, _slot_bar_x + _slot_bar_w, _slot_bar_y + _slot_bar_h, true);

    var _active_slot = _sys.slots[0];
    var _is_busy = (_active_slot.status == "RESEARCHING" && _active_slot.tech_id != "");
    var _evo_gen_now = (scr_research_is_unlocked("tech_evo_era5_singularity") || scr_research_is_unlocked("tech_era5_forbidden_gateway")) ? "ERA-5"
        : (scr_research_is_unlocked("tech_evo_mk4_apex") ? "MK-IV"
        : (scr_research_is_unlocked("tech_evo_mk3_modernization") ? "MK-III"
        : (scr_research_is_unlocked("tech_evo_mk2_refit") ? "MK-II" : "MK-I")));

    draw_set_color(make_color_rgb(255, 215, 60));
    draw_text_transformed(_slot_bar_x + 12, _slot_bar_y + 5, "HOI4 RESEARCH SLOTS // ACTIVE PROJECT [1/1]  |  CHASSIS GEN: " + _evo_gen_now + "  |  FORGE LV." + string(_forge_lv), 0.78, 0.78, 0);

    var _sl_x = _slot_bar_x + 12;
    var _sl_y = _slot_bar_y + 24;
    var _sl_w = _slot_bar_w - 24;
    var _sl_h = 26;

    if (_is_busy && variable_struct_exists(_db, _active_slot.tech_id)) {
        var _tech_item = _db[$ _active_slot.tech_id];
        var _pct = clamp(_active_slot.progress_turns / max(1, _active_slot.total_turns), 0, 1);

        draw_set_color(make_color_rgb(24, 34, 50));
        draw_rectangle(_sl_x, _sl_y, _sl_x + _sl_w, _sl_y + _sl_h, false);
        draw_set_color(make_color_rgb(255, 185, 55));
        draw_rectangle(_sl_x, _sl_y, _sl_x + _sl_w, _sl_y + _sl_h, true);

        draw_set_color(c_white);
        var _act_lbl = "RESEARCHING: " + _tech_item.name + " [" + _tech_item.tier_name + "]";
        var _act_sc = clamp(520 / max(1, string_width(_act_lbl)), 0.72, 0.78);
        draw_text_transformed(_sl_x + 8, _sl_y + 5, _act_lbl, _act_sc, _act_sc, 0);

        var _bar_x = _sl_x + 540;
        var _bar_w = _sl_w - 690;
        var _bar_y = _sl_y + 6;
        var _bar_h = 14;
        draw_set_color(make_color_rgb(10, 16, 24));
        draw_rectangle(_bar_x, _bar_y, _bar_x + _bar_w, _bar_y + _bar_h, false);
        draw_set_color(make_color_rgb(60, 220, 100));
        draw_rectangle(_bar_x, _bar_y, _bar_x + floor(_bar_w * _pct), _bar_y + _bar_h, false);
        draw_set_color(make_color_rgb(45, 75, 100));
        draw_rectangle(_bar_x, _bar_y, _bar_x + _bar_w, _bar_y + _bar_h, true);

        var _turns_left = max(1, _active_slot.total_turns - _active_slot.progress_turns);
        draw_set_color(make_color_rgb(220, 240, 255));
        draw_text_transformed(_bar_x + _bar_w + 10, _sl_y + 5, string(_turns_left) + "T LEFT", 0.74, 0.74, 0);

        var _cx = _sl_x + _sl_w - 74;
        var _cy = _sl_y + 3;
        var _chov = (_mx >= _cx && _mx <= _cx + 68 && _my >= _cy && _my <= _cy + 20);
        if (_chov && _click) {
            scr_research_cancel(0);
        }
        draw_set_color(_chov ? make_color_rgb(240, 65, 65) : make_color_rgb(165, 45, 45));
        draw_rectangle(_cx, _cy, _cx + 68, _cy + 20, false);
        draw_set_color(c_white);
        draw_text_transformed(_cx + 8, _cy + 3, "CANCEL", 0.72, 0.72, 0);
    } else {
        var _pulse = 0.5 + 0.5 * sin(current_time * 0.008);
        draw_set_color(make_color_rgb(14, 20, 30));
        draw_rectangle(_sl_x, _sl_y, _sl_x + _sl_w, _sl_y + _sl_h, false);
        draw_set_color(merge_color(make_color_rgb(45, 65, 90), make_color_rgb(64, 224, 255), _pulse));
        draw_rectangle(_sl_x, _sl_y, _sl_x + _sl_w, _sl_y + _sl_h, true);
        draw_set_color(make_color_rgb(130, 205, 245));
        draw_text_transformed(_sl_x + 10, _sl_y + 5, "[+] SLOT IDLE -- Click any available Era node below to begin 2-3 Turn R&D specialization!", 0.75, 0.75, 0);
    }

    // ---------------------------------------------------------------------
    // B. 6 CLEAN CATEGORY TABS (docs/84)
    // ---------------------------------------------------------------------
    var _cat_names = ["ARMAMENTS", "ORDNANCE", "CHASSIS", "REACTORS_FORGE", "FABRICATION", "ERA5_SINGULARITY"];
    var _cat_labels = [
        "ARMAMENTS & MELEE",
        "HEAVY & ORDNANCE",
        "CHASSIS & MOBILITY",
        "REACTORS & FORGE",
        "FABRICATION",
        "ERA-5 SINGULARITY"
    ];
    var _tab_w = floor((_slot_bar_w - 40) / 6);
    var _tab_y = _slot_bar_y + _slot_bar_h + 6;
    _sys.active_category = scr_research_normalize_ui_tab(_sys.active_category);

    for (var c = 0; c < 6; c++) {
        var _tx = _slot_bar_x + c * (_tab_w + 8);
        var _is_cat = (_sys.active_category == _cat_names[c]);
        var _thov = (_mx >= _tx && _mx <= _tx + _tab_w && _my >= _tab_y && _my <= _tab_y + 28);

        if (_thov && _click) {
            _sys.active_category = _cat_names[c];
            scr_audio_play_ui("tab");
        }

        var _is_e5_tab = (_cat_names[c] == "ERA5_SINGULARITY");
        draw_set_color(_is_cat ? (_is_e5_tab ? make_color_rgb(65, 28, 78) : make_color_rgb(34, 48, 70)) : (_thov ? make_color_rgb(22, 32, 48) : make_color_rgb(14, 20, 30)));
        draw_rectangle(_tx, _tab_y, _tx + _tab_w, _tab_y + 28, false);
        draw_set_color(_is_cat ? (_is_e5_tab ? make_color_rgb(215, 115, 255) : make_color_rgb(255, 215, 60)) : make_color_rgb(45, 65, 90));
        draw_rectangle(_tx, _tab_y, _tx + _tab_w, _tab_y + 28, true);
        draw_set_color(_is_cat ? c_white : (_is_e5_tab ? make_color_rgb(200, 150, 240) : make_color_rgb(150, 180, 210)));
        var _tl_sc = clamp((_tab_w - 12) / max(1, string_width(_cat_labels[c])), 0.72, 0.76);
        draw_text_transformed(_tx + 6, _tab_y + 7, _cat_labels[c], _tl_sc, _tl_sc, 0);
    }

    // ---------------------------------------------------------------------
    // C. ERA 1-5 COLUMN TECH TREE CANVAS (950px) & RIGHT DOSSIER (340px)
    // ---------------------------------------------------------------------
    var _canvas_x = _slot_bar_x;
    var _canvas_y = _tab_y + 34;
    var _dos_w = 340;
    var _canvas_w = _slot_bar_w - _dos_w - 12;
    var _canvas_h = _pan_h - (_canvas_y - _pan_y) - 12;

    draw_set_color(make_color_rgb(12, 16, 24));
    draw_rectangle(_canvas_x, _canvas_y, _canvas_x + _canvas_w, _canvas_y + _canvas_h, false);
    draw_set_color(make_color_rgb(35, 50, 70));
    draw_rectangle(_canvas_x, _canvas_y, _canvas_x + _canvas_w, _canvas_y + _canvas_h, true);

    var _col_w = floor(_canvas_w / 5);
    var _tier_titles = [
        "ERA 1: FOUNDATION",
        "ERA 2: MK-II REFIT",
        "ERA 3: MK-III SPACE",
        "ERA 4: MK-IV APEX",
        "ERA 5: SINGULARITY"
    ];

    for (var col = 0; col < 5; col++) {
        var _cx = _canvas_x + col * _col_w;
        if (col < 4) {
            draw_set_color(make_color_rgb(25, 36, 50));
            draw_line(_cx + _col_w, _canvas_y, _cx + _col_w, _canvas_y + _canvas_h);
        }
        draw_set_color((col == 4) ? make_color_rgb(34, 18, 44) : make_color_rgb(20, 28, 42));
        draw_rectangle(_cx + 2, _canvas_y + 2, _cx + _col_w - 2, _canvas_y + 24, false);
        draw_set_color((col == 4) ? make_color_rgb(210, 145, 255) : make_color_rgb(125, 160, 195));
        var _tt_sc = clamp((_col_w - 10) / max(1, string_width(_tier_titles[col])), 0.72, 0.74);
        draw_text_transformed(_cx + 6, _canvas_y + 5, _tier_titles[col], _tt_sc, _tt_sc, 0);
    }

    // Filter Techs for current UI tab
    var _cat_techs = [];
    var _db_keys = variable_struct_get_names(_db);
    for (var k = 0; k < array_length(_db_keys); k++) {
        var _t_item = _db[$ _db_keys[k]];
        var _t_tab = variable_struct_get(_t_item, "ui_tab") ?? scr_research_normalize_ui_tab(_t_item.category);
        if (_t_tab == _sys.active_category) {
            array_push(_cat_techs, _t_item);
        }
    }

    // Era-5 Singularity Gate Info Panel in Col 0..2 when on ERA5_SINGULARITY tab
    if (_sys.active_category == "ERA5_SINGULARITY") {
        var _g_x = _canvas_x + 12;
        var _g_y = _canvas_y + 38;
        var _g_w = _col_w * 3 - 24;
        var _g_h = 156;
        draw_set_color(make_color_rgb(22, 14, 32));
        draw_rectangle(_g_x, _g_y, _g_x + _g_w, _g_y + _g_h, false);
        draw_set_color(make_color_rgb(185, 105, 245));
        draw_rectangle(_g_x, _g_y, _g_x + _g_w, _g_y + _g_h, true);
        draw_set_color(make_color_rgb(235, 180, 255));
        draw_text_transformed(_g_x + 12, _g_y + 10, "PLAYER-ONLY FORBIDDEN SINGULARITY TREE", 0.80, 0.80, 0);
        draw_set_color(_forge_lv >= 4 ? make_color_rgb(80, 240, 140) : make_color_rgb(255, 120, 95));
        draw_text_transformed(_g_x + 12, _g_y + 36, (_forge_lv >= 4 ? "[OK] FORGE HARDWARE LV." + string(_forge_lv) + " VERIFIED" : "[LOCKED] REQUIRES FORGE LV.4+ (CURRENT: LV." + string(_forge_lv) + ")"), 0.74, 0.74, 0);
        var _era4_ok = scr_research_is_unlocked("tech_evo_mk4_apex") || scr_research_is_unlocked("tech_rea_antimatter_pinch") || scr_research_is_unlocked("tech_rea_tachyon_cyclotron");
        draw_set_color(_era4_ok ? make_color_rgb(80, 240, 140) : make_color_rgb(255, 175, 85));
        draw_text_transformed(_g_x + 12, _g_y + 58, (_era4_ok ? "[OK] ERA-4 CORE / APEX FRAME COMPLETE" : "[REQ] RESEARCH MK-IV APEX OR ERA-4 REACTOR"), 0.74, 0.74, 0);
        draw_set_color(make_color_rgb(190, 210, 235));
        draw_text_ext_transformed(_g_x + 12, _g_y + 86, "Unseals Hephaestus Bay 0 forbidden tech: Singularity Funnels, Nova Particle Obliterator, Tachyon Wings & Gravity Drive.", 18, floor((_g_w - 24) / 0.72), 0.72, 0.72, 0);
    }

    var _row_h = 92;
    var _card_w = _col_w - 16;
    var _card_h = 82;

    // --- Draw Stepped Orthogonal Dependency Lines (Behind Cards) ---
    for (var i = 0; i < array_length(_cat_techs); i++) {
        var _t = _cat_techs[i];
        var _t_card_x = _canvas_x + _t.col * _col_w + 8;
        var _t_card_y = _canvas_y + 30 + _t.row * _row_h;

        var _all_pre = [];
        if (variable_struct_exists(_t, "prereqs") && is_array(_t.prereqs)) {
            for (var p = 0; p < array_length(_t.prereqs); p++) array_push(_all_pre, _t.prereqs[p]);
        }
        if (variable_struct_exists(_t, "prereqs_any") && is_array(_t.prereqs_any)) {
            for (var pa = 0; pa < array_length(_t.prereqs_any); pa++) array_push(_all_pre, _t.prereqs_any[pa]);
        }

        for (var p = 0; p < array_length(_all_pre); p++) {
            var _pre_id = _all_pre[p];
            if (variable_struct_exists(_db, _pre_id)) {
                var _pre_t = _db[$ _pre_id];
                var _pre_tab = variable_struct_get(_pre_t, "ui_tab") ?? scr_research_normalize_ui_tab(_pre_t.category);
                if (_pre_tab == _sys.active_category) {
                    var _pre_card_x = _canvas_x + _pre_t.col * _col_w + 8;
                    var _pre_card_y = _canvas_y + 30 + _pre_t.row * _row_h;
                    var _x1 = _pre_card_x + _card_w;
                    var _y1 = _pre_card_y + floor(_card_h * 0.5);
                    var _x2 = _t_card_x;
                    var _y2 = _t_card_y + floor(_card_h * 0.5);
                    var _mid_x = floor((_x1 + _x2) * 0.5);

                    var _line_col = make_color_rgb(65, 82, 105);
                    if (scr_research_is_unlocked(_t.id)) {
                        _line_col = make_color_rgb(60, 220, 100);
                    } else if (scr_research_is_in_progress(_t.id) != -1 || scr_research_can_research(_t.id)) {
                        _line_col = make_color_rgb(255, 190, 55);
                    }
                    draw_set_color(_line_col);
                    draw_line_width(_x1, _y1, _mid_x, _y1, 2.0);
                    draw_line_width(_mid_x, _y1, _mid_x, _y2, 2.0);
                    draw_line_width(_mid_x, _y2, _x2, _y2, 2.0);
                    draw_circle(_x2, _y2, 3, false);
                }
            }
        }
    }

    // --- Draw Technology Cards ---
    for (var i = 0; i < array_length(_cat_techs); i++) {
        var _t = _cat_techs[i];
        var _tx = _canvas_x + _t.col * _col_w + 8;
        var _ty = _canvas_y + 30 + _t.row * _row_h;

        var _is_unlocked = scr_research_is_unlocked(_t.id);
        var _is_abandoned = scr_research_is_abandoned(_t.id);
        var _in_prog_slot = scr_research_is_in_progress(_t.id);
        var _can_res = scr_research_can_research(_t.id);
        var _is_sel = (_sys.selected_tech_id == _t.id);
        var _is_evo = (variable_struct_get(_t, "is_chassis_evolution") == true);
        var _card_hov = (_mx >= _tx && _mx <= _tx + _card_w && _my >= _ty && _my <= _ty + _card_h);

        if (_card_hov && _click) {
            _sys.selected_tech_id = _t.id;
            scr_audio_play_ui("click");
        }

        var _fill = make_color_rgb(18, 24, 34);
        var _border = make_color_rgb(45, 62, 85);
        var _status_text = "LOCKED";
        var _status_col = make_color_rgb(130, 150, 175);

        if (_is_unlocked) {
            _fill = make_color_rgb(18, 38, 28);
            _border = make_color_rgb(60, 220, 100);
            _status_text = "UNLOCKED";
            _status_col = make_color_rgb(70, 240, 115);
        } else if (_is_abandoned) {
            _fill = make_color_rgb(32, 14, 18);
            _border = make_color_rgb(150, 45, 55);
            _status_text = "FORK LOCKED";
            _status_col = make_color_rgb(255, 85, 85);
        } else if (_in_prog_slot != -1) {
            var _pulse = 0.5 + 0.5 * sin(current_time * 0.01);
            _fill = make_color_rgb(36, 30, 18);
            _border = merge_color(make_color_rgb(255, 140, 40), make_color_rgb(255, 220, 60), _pulse);
            _status_text = "ACTIVE " + string(_sys.slots[_in_prog_slot].progress_turns) + "/" + string(_sys.slots[_in_prog_slot].total_turns) + "T";
            _status_col = make_color_rgb(255, 215, 60);
        } else if (_can_res) {
            _fill = _card_hov ? make_color_rgb(24, 40, 60) : make_color_rgb(18, 28, 42);
            _border = _card_hov ? make_color_rgb(64, 224, 255) : (_is_evo ? make_color_rgb(255, 200, 75) : make_color_rgb(75, 145, 200));
            _status_text = "READY (" + string(_t.turns) + "T)";
            _status_col = make_color_rgb(80, 230, 255);
        }

        if (_is_sel) {
            _border = c_white;
        }

        draw_set_color(_fill);
        draw_rectangle(_tx, _ty, _tx + _card_w, _ty + _card_h, false);
        draw_set_color(_border);
        draw_rectangle(_tx, _ty, _tx + _card_w, _ty + _card_h, true);
        if (_is_sel || _is_evo) {
            draw_rectangle(_tx + 1, _ty + 1, _tx + _card_w - 1, _ty + _card_h - 1, true);
        }

        scr_draw_hoi4_tech_icon(_tx + 5, _ty + 6, 28, _t, _border);

        draw_set_color(c_white);
        var _nm_s = _t.name;
        if (string_length(_nm_s) > 15) _nm_s = string_copy(_nm_s, 1, 14) + ".";
        var _nm_sc = clamp(130 / max(1, string_width(_nm_s)), 0.72, 0.74);
        draw_text_transformed(_tx + 38, _ty + 5, _nm_s, _nm_sc, _nm_sc, 0);

        draw_set_color(_status_col);
        draw_text_transformed(_tx + 38, _ty + 22, _status_text, 0.72, 0.72, 0);

        draw_set_color(make_color_rgb(185, 208, 235));
        var _cost_k = (_t.cost_cr >= 1000) ? (string(floor(_t.cost_cr / 1000)) + "k") : string(_t.cost_cr);
        var _cost_str = _cost_k + " Cr";
        if (_t.alloy_amt > 0) _cost_str += "+" + string(_t.alloy_amt) + "Al";
        draw_text_transformed(_tx + 6, _ty + 42, _cost_str, 0.72, 0.72, 0);

        if (_is_evo) {
            draw_set_color(make_color_rgb(255, 215, 75));
            draw_text_transformed(_tx + _card_w - 42, _ty + 42, "[EVO]", 0.72, 0.72, 0);
        } else if (variable_struct_exists(_t, "mutually_exclusive_with") && is_array(_t.mutually_exclusive_with) && array_length(_t.mutually_exclusive_with) > 0) {
            draw_set_color(make_color_rgb(255, 140, 50));
            draw_text_transformed(_tx + _card_w - 48, _ty + 42, "[FORK]", 0.72, 0.72, 0);
        } else if ((variable_struct_get(_t, "req_forge_tier") ?? 0) > 0) {
            draw_set_color(make_color_rgb(210, 140, 255));
            draw_text_transformed(_tx + _card_w - 42, _ty + 42, "[LV4]", 0.72, 0.72, 0);
        }

        draw_set_color(make_color_rgb(150, 175, 200));
        var _sd_tag = string(variable_struct_get(_t, "sd_variant_label") ?? _t.summary);
        if (string_length(_sd_tag) > 20) _sd_tag = string_copy(_sd_tag, 1, 19) + ".";
        var _sd_sc = clamp((_card_w - 12) / max(1, string_width(_sd_tag)), 0.72, 0.72);
        draw_text_transformed(_tx + 6, _ty + 60, _sd_tag, _sd_sc, _sd_sc, 0);
    }

    // ---------------------------------------------------------------------
    // D. RIGHT-HAND ENGINEERING DOSSIER WITH LIVE SD SPRITE & EVO PREVIEW
    // ---------------------------------------------------------------------
    var _dos_x = _canvas_x + _canvas_w + 12;
    var _dos_y = _canvas_y;
    var _dos_h = _canvas_h;

    draw_set_color(make_color_rgb(16, 22, 32));
    draw_rectangle(_dos_x, _dos_y, _dos_x + _dos_w, _dos_y + _dos_h, false);
    draw_set_color(make_color_rgb(45, 65, 90));
    draw_rectangle(_dos_x, _dos_y, _dos_x + _dos_w, _dos_y + _dos_h, true);

    if (variable_struct_exists(_db, _sys.selected_tech_id)) {
        var _st = _db[$ _sys.selected_tech_id];

        draw_set_color(make_color_rgb(255, 215, 60));
        draw_text_transformed(_dos_x + 12, _dos_y + 8, "TECH BLUEPRINT DOSSIER", 0.76, 0.76, 0);
        draw_set_color(c_white);
        var _stn_sc = clamp((_dos_w - 24) / max(1, string_width(_st.name)), 0.72, 0.90);
        draw_text_transformed(_dos_x + 12, _dos_y + 24, _st.name, _stn_sc, _stn_sc, 0);

        draw_set_color(make_color_rgb(120, 170, 215));
        var _sub_t = _st.tier_name + " // " + _st.category;
        var _sub_sc = clamp((_dos_w - 24) / max(1, string_width(_sub_t)), 0.72, 0.74);
        draw_text_transformed(_dos_x + 12, _dos_y + 42, _sub_t, _sub_sc, _sub_sc, 0);

        // Live SD Variant / Before->After Evolution Preview Box
        var _prev_x = _dos_x + 12;
        var _prev_y = _dos_y + 60;
        var _prev_w = _dos_w - 24;
        var _prev_h = 124;
        draw_set_color(make_color_rgb(8, 12, 20));
        draw_rectangle(_prev_x, _prev_y, _prev_x + _prev_w, _prev_y + _prev_h, false);
        draw_set_color(make_color_rgb(40, 75, 115));
        draw_rectangle(_prev_x, _prev_y, _prev_x + _prev_w, _prev_y + _prev_h, true);

        var _st_is_evo = (variable_struct_get(_st, "is_chassis_evolution") == true);
        if (_st_is_evo) {
            var _bef_spr = scr_research_resolve_node_sprite(variable_struct_get(_st, "evo_before_spr") ?? "spr_ms_pmc_aegis_visor", _cur_lin);
            var _aft_spr = scr_research_resolve_node_sprite(variable_struct_get(_st, "evo_after_spr") ?? "spr_ms_aegis_mk2_assault", _cur_lin);
            draw_set_color(make_color_rgb(255, 215, 75));
            draw_text_transformed(_prev_x + 8, _prev_y + 4, "CHASSIS EVOLUTION PREVIEW (BEFORE -> AFTER)", 0.72, 0.72, 0);
            if (sprite_exists(_bef_spr)) {
                draw_sprite_ext(_bef_spr, 0, _prev_x + 74, _prev_y + 114, 0.68, 0.68, 0, c_white, 1.0);
            }
            draw_set_color(make_color_rgb(80, 230, 255));
            draw_text_transformed(_prev_x + floor(_prev_w * 0.5) - 14, _prev_y + 58, ">>", 0.95, 0.95, 0);
            if (sprite_exists(_aft_spr)) {
                draw_sprite_ext(_aft_spr, 0, _prev_x + _prev_w - 74, _prev_y + 114, 0.68, 0.68, 0, c_white, 1.0);
            }
        } else {
            var _sd_spr = scr_research_resolve_node_sprite(_st, _cur_lin);
            var _sd_lbl = string(variable_struct_get(_st, "sd_variant_label") ?? "SD VARIANT PREVIEW");
            draw_set_color(make_color_rgb(95, 220, 255));
            var _sdl_sc = clamp((_prev_w - 16) / max(1, string_width(_sd_lbl)), 0.72, 0.74);
            draw_text_transformed(_prev_x + 8, _prev_y + 4, _sd_lbl, _sdl_sc, _sdl_sc, 0);
            if (sprite_exists(_sd_spr)) {
                draw_sprite_ext(_sd_spr, 0, _prev_x + floor(_prev_w * 0.5), _prev_y + 116, 0.74, 0.74, 0, c_white, 1.0);
            }
        }

        // Effect & Unlocked Weapons/Parts Box
        var _box_y = _prev_y + _prev_h + 6;
        draw_set_color(make_color_rgb(20, 30, 44));
        draw_rectangle(_dos_x + 12, _box_y, _dos_x + _dos_w - 12, _box_y + 68, false);
        draw_set_color(make_color_rgb(60, 220, 100));
        draw_rectangle(_dos_x + 12, _box_y, _dos_x + _dos_w - 12, _box_y + 68, true);
        draw_set_color(make_color_rgb(70, 240, 125));
        draw_text_transformed(_dos_x + 18, _box_y + 4, "EFFECT & UNLOCKS:", 0.72, 0.72, 0);
        draw_set_color(c_white);
        draw_text_ext_transformed(_dos_x + 18, _box_y + 20, _st.summary, 18, floor((_dos_w - 40) / 0.72), 0.72, 0.72, 0);

        // Lore / Fork / Forge Gate / Prerequisites
        var _info_y = _box_y + 74;
        var _req_ft = variable_struct_get(_st, "req_forge_tier") ?? 0;
        if (_req_ft > 0) {
            draw_set_color(_forge_lv >= _req_ft ? make_color_rgb(80, 240, 130) : make_color_rgb(255, 105, 90));
            draw_text_transformed(_dos_x + 12, _info_y, (_forge_lv >= _req_ft ? "[OK] Forge Lv." : "[GATE] Needs Forge Lv.") + string(_req_ft) + "+", 0.72, 0.72, 0);
            _info_y += 18;
        }
        if (variable_struct_exists(_st, "mutually_exclusive_with") && is_array(_st.mutually_exclusive_with) && array_length(_st.mutually_exclusive_with) > 0) {
            var _rival_id = _st.mutually_exclusive_with[0];
            var _rival_name = variable_struct_exists(_db, _rival_id) ? _db[$ _rival_id].name : _rival_id;
            draw_set_color(make_color_rgb(255, 150, 50));
            draw_text_ext_transformed(_dos_x + 12, _info_y, "[!] FORK: Locks out " + _rival_name, 16, floor((_dos_w - 24) / 0.72), 0.72, 0.72, 0);
            _info_y += 28;
        }

        draw_set_color(make_color_rgb(160, 185, 215));
        draw_text_transformed(_dos_x + 12, _info_y, "PREREQUISITES:", 0.72, 0.72, 0);
        _info_y += 16;
        if (array_length(_st.prereqs) == 0 && (!variable_struct_exists(_st, "prereqs_any") || array_length(_st.prereqs_any) == 0)) {
            draw_set_color(make_color_rgb(60, 220, 100));
            draw_text_transformed(_dos_x + 14, _info_y, "[OK] Foundation Tech", 0.72, 0.72, 0);
        } else {
            for (var p = 0; p < min(2, array_length(_st.prereqs)); p++) {
                var _prq_id = _st.prereqs[p];
                var _is_p_done = scr_research_is_unlocked(_prq_id);
                var _p_name = variable_struct_exists(_db, _prq_id) ? _db[$ _prq_id].name : _prq_id;
                draw_set_color(_is_p_done ? make_color_rgb(60, 220, 100) : make_color_rgb(255, 90, 90));
                var _pr_txt = (_is_p_done ? "[OK] " : "[X] ") + _p_name;
                var _pr_sc = clamp((_dos_w - 28) / max(1, string_width(_pr_txt)), 0.72, 0.72);
                draw_text_transformed(_dos_x + 14, _info_y + p * 16, _pr_txt, _pr_sc, _pr_sc, 0);
            }
            if (array_length(_st.prereqs) == 0 && variable_struct_exists(_st, "prereqs_any") && array_length(_st.prereqs_any) > 0) {
                var _any_ok = false;
                for (var pa = 0; pa < array_length(_st.prereqs_any); pa++) {
                    if (scr_research_is_unlocked(_st.prereqs_any[pa])) _any_ok = true;
                }
                draw_set_color(_any_ok ? make_color_rgb(60, 220, 100) : make_color_rgb(255, 90, 90));
                draw_text_transformed(_dos_x + 14, _info_y, _any_ok ? "[OK] Era-4 Core / Apex Ready" : "[X] Any Era-4 Core / Apex", 0.72, 0.72, 0);
            }
        }

        // Investment Cost & Duration
        var _cost_y = _dos_y + _dos_h - 92;
        var _cost_disc_d = clamp(scr_research_get_bonus("research_cost_disc"), 0.0, 0.40);
        var _eff_c_d = floor(_st.cost_cr * (1.0 - _cost_disc_d));
        var _turn_red_d = floor(scr_research_get_bonus("research_turn_red"));
        var _eff_t_d = max(1, _st.turns - _turn_red_d);
        draw_set_color(make_color_rgb(255, 215, 60));
        draw_text_transformed(_dos_x + 12, _cost_y, "DURATION: " + string(_eff_t_d) + "T   |   COST: " + string(_eff_c_d) + " Cr", 0.74, 0.74, 0);
        if (_st.alloy_amt > 0) {
            draw_set_color(make_color_rgb(210, 230, 250));
            draw_text_transformed(_dos_x + 12, _cost_y + 18, "ALLOY: " + string(_st.alloy_amt) + "x " + _st.alloy_id, 0.72, 0.72, 0);
        } else {
            draw_set_color(make_color_rgb(140, 175, 210));
            draw_text_transformed(_dos_x + 12, _cost_y + 18, "ALLOY: None Required", 0.72, 0.72, 0);
        }

        // Action Button
        var _btn_x = _dos_x + 12;
        var _btn_y = _dos_y + _dos_h - 44;
        var _btn_w = _dos_w - 24;
        var _btn_h = 34;
        var _b_hov = (_mx >= _btn_x && _mx <= _btn_x + _btn_w && _my >= _btn_y && _my <= _btn_y + _btn_h);

        var _is_res_done = scr_research_is_unlocked(_st.id);
        var _is_res_aban = scr_research_is_abandoned(_st.id);
        var _slot_in_prog = scr_research_is_in_progress(_st.id);
        var _can_commence = scr_research_can_research(_st.id);

        if (_is_res_done) {
            draw_set_color(make_color_rgb(30, 60, 40));
            draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, false);
            draw_set_color(make_color_rgb(60, 220, 100));
            draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, true);
            draw_set_color(make_color_rgb(60, 240, 100));
            draw_text_transformed(_btn_x + 36, _btn_y + 8, "RESEARCH COMPLETED [OK]", 0.78, 0.78, 0);
        } else if (_is_res_aban) {
            draw_set_color(make_color_rgb(45, 18, 22));
            draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, false);
            draw_set_color(make_color_rgb(200, 60, 60));
            draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, true);
            draw_set_color(make_color_rgb(255, 90, 90));
            draw_text_transformed(_btn_x + 14, _btn_y + 8, "DOCTRINE ABANDONED // RIVAL PATH", 0.74, 0.74, 0);
        } else if (_slot_in_prog != -1) {
            draw_set_color(make_color_rgb(60, 50, 20));
            draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, false);
            draw_set_color(make_color_rgb(255, 180, 50));
            draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, true);
            draw_set_color(make_color_rgb(255, 215, 60));
            draw_text_transformed(_btn_x + 28, _btn_y + 8, "RESEARCH IN PROGRESS...", 0.78, 0.78, 0);
        } else if (_can_commence) {
            if (!_is_busy) {
                if (_b_hov && _click) {
                    scr_research_start(_st.id, 0);
                }
                draw_set_color(_b_hov ? make_color_rgb(0, 140, 255) : make_color_rgb(0, 90, 180));
                draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, false);
                draw_set_color(make_color_rgb(100, 220, 255));
                draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, true);
                draw_set_color(c_white);
                draw_text_transformed(_btn_x + 36, _btn_y + 8, "COMMENCE RESEARCH >>", 0.80, 0.80, 0);
            } else {
                draw_set_color(make_color_rgb(40, 30, 30));
                draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, false);
                draw_set_color(make_color_rgb(180, 80, 80));
                draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, true);
                draw_set_color(make_color_rgb(255, 140, 140));
                draw_text_transformed(_btn_x + 22, _btn_y + 8, "RESEARCH SLOT BUSY (1/1)", 0.78, 0.78, 0);
            }
        } else {
            draw_set_color(make_color_rgb(24, 28, 36));
            draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, false);
            draw_set_color(make_color_rgb(60, 75, 95));
            draw_rectangle(_btn_x, _btn_y, _btn_x + _btn_w, _btn_y + _btn_h, true);
            draw_set_color(make_color_rgb(120, 140, 165));
            var _lck_lbl = (_req_ft > 0 && _forge_lv < _req_ft) ? ("FORGE LV." + string(_req_ft) + " REQUIRED") : "PREREQUISITES LOCKED";
            draw_text_transformed(_btn_x + 32, _btn_y + 8, _lck_lbl, 0.76, 0.76, 0);
        }
    }
}

// =========================================================================
// 4. HANGAR MUNITION & SUBSYSTEM LOADOUT BRIDGE (Research Tree -> Combat)
// =========================================================================
function scr_loadout_get_munitions() {
    static _m = [
        { id: "STD",        label: "STD ROUNDS",   tech_req: "",                               dmg_mult: 1.00, range_bonus: 0, wpn_type: "",          desc: "Baseline factory ammo" },
        { id: "HE_SWARM",   label: "HE SHRAPNEL",  tech_req: "tech_wpn_hydra_rockets",         dmg_mult: 1.10, range_bonus: 0, wpn_type: "ORDNANCE",  desc: "+10% DMG (Explosive)" },
        { id: "SABOT",      label: "SABOT AP",     tech_req: "tech_wpn_hyper_velocity_rifle",  dmg_mult: 1.15, range_bonus: 1, wpn_type: "BALLISTIC", desc: "+15% DMG, +1 Range" },
        { id: "BEAM_PULSE", label: "PULSE CELL",   tech_req: "tech_wpn_beam_carbine",          dmg_mult: 1.18, range_bonus: 0, wpn_type: "ENERGY",    desc: "+18% DMG (Energy)" },
        { id: "RAIL_SLAG",  label: "DU RAIL SLUG", tech_req: "tech_wpn_electromagnetic_railgun", dmg_mult: 1.25, range_bonus: 0, wpn_type: "BALLISTIC", desc: "+25% Kinetic Pen" }
    ];
    return _m;
}

function scr_loadout_get_subsystems() {
    static _s = [
        { id: "NONE",     label: "STD FRAME",      tech_req: "",                           hp_mult: 1.00, move_bonus: 0, acc_bonus: 0,  desc: "No aux module" },
        { id: "REACTIVE", label: "REACTIVE SKIRT", tech_req: "tech_sld_ballistic_buckler", hp_mult: 1.15, move_bonus: 0, acc_bonus: 0,  desc: "+15% Hull HP" },
        { id: "VERNIER",  label: "VERNIER GIMBAL", tech_req: "tech_upg_vernier_gimbals",   hp_mult: 1.00, move_bonus: 1, acc_bonus: 0,  desc: "+1 Move Range" },
        { id: "RADOME",   label: "SENSOR RADOME",  tech_req: "tech_upg_multi_sensor_radome", hp_mult: 1.00, move_bonus: 0, acc_bonus: 10, desc: "+10% Accuracy" }
    ];
    return _s;
}

function scr_loadout_is_unlocked(_tech_req) {
    if (_tech_req == "" || is_undefined(_tech_req)) return true;
    var _sys = scr_research_get_system();
    if (is_undefined(_sys) || !variable_struct_exists(_sys, "unlocked_techs")) return false;
    return variable_struct_exists(_sys.unlocked_techs, _tech_req) && _sys.unlocked_techs[$ _tech_req];
}

function scr_loadout_get_def(_list, _id) {
    for (var i = 0; i < array_length(_list); i++) {
        if (_list[i].id == _id) return _list[i];
    }
    return _list[0];
}

function scr_loadout_cycle(_mech, _field, _list) {
    var _cur = variable_struct_exists(_mech, _field) ? variable_struct_get(_mech, _field) : _list[0].id;
    var _cur_idx = 0;
    for (var i = 0; i < array_length(_list); i++) {
        if (_list[i].id == _cur) { _cur_idx = i; break; }
    }
    var _n = array_length(_list);
    for (var step = 1; step <= _n; step++) {
        var _cand = _list[(_cur_idx + step) % _n];
        if (scr_loadout_is_unlocked(_cand.tech_req)) {
            variable_struct_set(_mech, _field, _cand.id);
            return _cand.id;
        }
    }
    return _cur;
}

function scr_draw_hoi4_tech_icon(_ix, _iy, _sz, _tech, _accent_col) {
    draw_set_color(make_color_rgb(12, 18, 28));
    draw_rectangle(_ix, _iy, _ix + _sz, _iy + _sz, false);
    draw_set_color(_accent_col);
    draw_rectangle(_ix, _iy, _ix + _sz, _iy + _sz, true);

    var _tid = _tech.id;
    var _cat = _tech.category;
    var _idx = 0;
    if (_cat == "WEAPONS") {
        if (string_pos("railgun", _tid) > 0) _idx = 1;
        else if (string_pos("rocket", _tid) > 0 || string_pos("missile", _tid) > 0 || string_pos("torpedo", _tid) > 0) _idx = 2;
        else if (string_pos("beam_carbine", _tid) > 0 || string_pos("beam_mg", _tid) > 0 || string_pos("tachyon", _tid) > 0 || string_pos("capacitor", _tid) > 0) _idx = 3;
        else if (string_pos("blade", _tid) > 0) _idx = 4;
        else if (string_pos("saber", _tid) > 0) _idx = 5;
        else _idx = 0;
    } else if (_cat == "REACTORS") {
        _idx = 6;
    } else if (_cat == "SHIELDS") {
        _idx = (string_pos("field", _tid) > 0 || string_pos("barrier", _tid) > 0) ? 8 : 7;
    } else if (_cat == "INDUSTRY") {
        _idx = (string_pos("crucible", _tid) > 0 || string_pos("sinter", _tid) > 0 || string_pos("ebeam", _tid) > 0 || string_pos("slag", _tid) > 0) ? 6 : 11;
    } else if (_cat == "FABRICATION") {
        _idx = (string_pos("precision", _tid) > 0 || string_pos("masterwork", _tid) > 0) ? 10 : 9;
    } else {
        if (string_pos("research", _tid) > 0) _idx = 11;
        else if (string_pos("radome", _tid) > 0) _idx = 10;
        else if (string_pos("ship_aegis", _tid) > 0) _idx = 7;
        else _idx = 9;
    }

    if (sprite_exists(spr_tech_icons)) {
        var _sc = (_sz - 2) / 48.0;
        draw_sprite_ext(spr_tech_icons, _idx, _ix + 1, _iy + 1, _sc, _sc, 0, c_white, 1);
    }
}

/// @function scr_research_add_eureka(_category, _boost_ratio)
/// @description Awards combat telemetry R&D Eureka bonus points after victorious sorties.
function scr_research_add_eureka(_category, _boost_ratio = 0.25) {
    if (!instance_exists(obj_GameManager)) return false;
    var _pts = max(10, floor(_boost_ratio * 120));
    if (!variable_instance_exists(obj_GameManager, "rd_points")) obj_GameManager.rd_points = 0;
    obj_GameManager.rd_points += _pts;
    if (variable_instance_exists(obj_GameManager, "last_turn_events") && is_array(obj_GameManager.last_turn_events)) {
        array_push(obj_GameManager.last_turn_events, "* COMBAT EUREKA [" + string_upper(string(_category)) + "]: +" + string(_pts) + " R&D Telemetry Points!");
    }
    return true;
}

/// @function scr_classify_mech_role(_stats)
/// @description Classifies a mech's tactical chassis role purely from engineered stats (A-060).
function scr_classify_mech_role(_stats) {
    var _arm = variable_struct_get(_stats, "armor_rating") ?? (variable_struct_get(_stats, "armor") ?? 1340);
    var _spd = variable_struct_get(_stats, "boost_speed") ?? (variable_struct_get(_stats, "speed") ?? 64);
    var _pwr = variable_struct_get(_stats, "net_power") ?? (variable_struct_get(_stats, "power_output") ?? 18);
    var _mas = variable_struct_get(_stats, "total_mass") ?? (variable_struct_get(_stats, "weight_tonnes") ?? (variable_struct_get(_stats, "mass") ?? 86));
    var _dmg = variable_struct_get(_stats, "weapon_damage") ?? 0;
    if (_dmg <= 0 && variable_struct_exists(_stats, "part_composition") && is_struct(_stats.part_composition) && variable_struct_exists(_stats.part_composition, "weapon") && is_struct(_stats.part_composition.weapon)) {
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

/// @function scr_score_mech_for_faction(_stats, _faction_id)
/// @description Evaluates stat-derived role suitability, mass efficiency, and hard gates for a faction (A-060).
function scr_score_mech_for_faction(_stats, _faction_id) {
    var _role = scr_classify_mech_role(_stats);
    var _arm = variable_struct_get(_stats, "armor_rating") ?? (variable_struct_get(_stats, "armor") ?? 1340);
    var _spd = variable_struct_get(_stats, "boost_speed") ?? (variable_struct_get(_stats, "speed") ?? 64);
    var _pwr = variable_struct_get(_stats, "net_power") ?? (variable_struct_get(_stats, "power_output") ?? 18);
    var _mas = variable_struct_get(_stats, "total_mass") ?? (variable_struct_get(_stats, "weight_tonnes") ?? (variable_struct_get(_stats, "mass") ?? 86));
    var _dmg = variable_struct_get(_stats, "weapon_damage") ?? 0;
    if (_dmg <= 0 && variable_struct_exists(_stats, "part_composition") && is_struct(_stats.part_composition) && variable_struct_exists(_stats.part_composition, "weapon") && is_struct(_stats.part_composition.weapon)) {
        _dmg = variable_struct_get(_stats.part_composition.weapon, "damage") ?? 0;
    }
    if (_dmg <= 0) _dmg = variable_struct_get(_stats, "final_dmg") ?? 110;

    var _mode = "NEUTRAL";
    var _w5 = { arm: 0.22, spd: 0.22, pwr: 0.14, mas: 0.10, wpn: 0.32 };
    var _pref = ["RAIDER_BRAWLER", "MULTI_ROLE_MAINSTAY"];
    var _sec  = ["INTERCEPTOR_SKIRMISHER", "PRECISION_STRIKER"];
    var _req_arm_base = 130;

    if (_faction_id == "faction_a") {
        _mode = "HEAVY";
        _w5 = { arm: 0.36, spd: 0.08, pwr: 0.14, mas: 0.12, wpn: 0.30 };
        _pref = ["HEAVY_SIEGE_WALL", "RAIDER_BRAWLER"];
        _sec = ["MULTI_ROLE_MAINSTAY"];
        _req_arm_base = 180;
    } else if (_faction_id == "faction_b") {
        _mode = "LIGHT";
        _w5 = { arm: 0.10, spd: 0.36, pwr: 0.24, mas: 0.12, wpn: 0.18 };
        _pref = ["INTERCEPTOR_SKIRMISHER", "DEEP_VOID_VANGUARD"];
        _sec = ["PRECISION_STRIKER"];
        _req_arm_base = 120;
    } else if (_faction_id == "faction_d") {
        _mode = "NEUTRAL";
        _w5 = { arm: 0.18, spd: 0.22, pwr: 0.22, mas: 0.10, wpn: 0.28 };
        _pref = ["PRECISION_STRIKER", "DEEP_VOID_VANGUARD"];
        _sec = ["MULTI_ROLE_MAINSTAY"];
        _req_arm_base = 135;
    } else if (_faction_id == "faction_e") {
        _mode = "LIGHT";
        _w5 = { arm: 0.12, spd: 0.34, pwr: 0.24, mas: 0.12, wpn: 0.18 };
        _pref = ["DEEP_VOID_VANGUARD", "INTERCEPTOR_SKIRMISHER"];
        _sec = ["PRECISION_STRIKER"];
        _req_arm_base = 125;
    } else if (_faction_id == "faction_f") {
        _mode = "HEAVY";
        _w5 = { arm: 0.28, spd: 0.10, pwr: 0.26, mas: 0.10, wpn: 0.26 };
        _pref = ["HEAVY_SIEGE_WALL", "PRECISION_STRIKER"];
        _sec = ["DEEP_VOID_VANGUARD"];
        _req_arm_base = 160;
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

    var _s_arm = clamp((_arm / 1340.0) * 75.0, 20.0, 100.0);
    var _s_spd = clamp((_spd / 70.0) * 72.0, 20.0, 100.0);
    var _s_pwr = (_pwr < 0) ? 10.0 : clamp(50.0 + (_pwr * 2.0), 20.0, 100.0);
    var _s_mas = clamp(_mass_score * 0.72, 20.0, 100.0);
    var _s_wpn = clamp((_dmg / 180.0) * 72.0, 20.0, 100.0);
    var _suit_pct = clamp(round((_s_arm * _w5.arm) + (_s_spd * _w5.spd) + (_s_pwr * _w5.pwr) + (_s_mas * _w5.mas) + (_s_wpn * _w5.wpn) + _syn_bonus), 0, 100);
    if (!_gate_ok) _suit_pct = min(_suit_pct, 39);

    var _pill_tag = "LOW";
    var _pill_col = make_color_rgb(255, 175, 85);
    if (!_gate_ok) {
        _pill_tag = "FAIL GATE";
        _pill_col = c_red;
    } else if (_suit_pct >= 78 || _syn_bonus >= 6.0) {
        _pill_tag = "PREF";
        _pill_col = make_color_rgb(90, 245, 145);
    } else if (_suit_pct >= 62) {
        _pill_tag = "FIT";
        _pill_col = make_color_rgb(100, 220, 255);
    }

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
