try {
    var _log_f = file_text_open_append("boot_log.txt");
    if (_log_f != -1) {
        file_text_write_string(_log_f, "[BOOT] obj_HQTerminal Create event started!\n");
        file_text_close(_log_f);
    }
} catch (_e_boot1) {
    show_debug_message("[BOOT] boot_log.txt start skipped: " + string(_e_boot1));
}
/// @description obj_HQTerminal Create Event
// Unified Command Deck Terminal UI State Machine & Simulation Hub
// Strictly implements docs/09_ui_ux_flow.md, docs/02_alloy_chemistry.md & docs/03_prototyping_minigames.md

show_debug_message("[obj_HQTerminal] Initializing Command Deck Terminal Controller...");

// Bootstrap persistent system managers if not present
if (!instance_exists(obj_GameManager)) instance_create_depth(0, 0, 0, obj_GameManager);
if (!instance_exists(obj_FactionManager)) instance_create_depth(0, 0, 0, obj_FactionManager);
if (!instance_exists(obj_BlueprintManager)) instance_create_depth(0, 0, 0, obj_BlueprintManager);
if (!instance_exists(obj_AudioManager)) instance_create_depth(0, 0, 0, obj_AudioManager);
if (!instance_exists(obj_DebugManager)) instance_create_depth(0, 0, -9999, obj_DebugManager);

// 1. Navigation State
display_set_gui_size(1366, 768);
last_win_w = -1;
last_win_h = -1;
active_tab = 3; // Default to Strategic War Room Centerpiece (Gihren's Greed Style)              // 0 = R&D Lab, 1 = Factory Floor, 2 = Contracts, 3 = War Map
research_subtab = 0;
show_advanced_ops = false; // Streamlined 3-Deck Core Loop vs Full 6-Deck Ops
title_has_save = (file_exists("pmc_save_slot_1.json") || file_exists("pmc_save_slot_2.json") || file_exists("pmc_save_slot_3.json") || file_exists("pmc_autosave.json"));
show_boot_continue_modal = false; // Superseded by Title Screen [CONTINUE / LOAD CAMPAIGN SLOT]
title_difficulty_idx = 1; // 0 = STORY, 1 = MERCENARY STANDARD, 2 = ACE IRONMAN
save_modal_mode = "";     // "" | "SAVE" | "LOAD"
save_slot_cache = [];
ace_board_cache_turn = -1;
ace_board_cache = [];
ace_fallen_cache = [];
open_save_modal = function(_mode) {
    save_modal_mode = _mode;
    save_slot_cache = [
        scr_save_get_slot_meta("pmc_autosave.json"),
        scr_save_get_slot_meta("pmc_save_slot_1.json"),
        scr_save_get_slot_meta("pmc_save_slot_2.json"),
        scr_save_get_slot_meta("pmc_save_slot_3.json")
    ];
    title_has_save = (save_slot_cache[0].exists || save_slot_cache[1].exists || save_slot_cache[2].exists || save_slot_cache[3].exists);
};
intro_active = false;
title_screen_active = (instance_exists(obj_GameManager) && (!variable_instance_exists(obj_GameManager, "has_dismissed_title_screen") || !obj_GameManager.has_dismissed_title_screen));
forge_lineage_intro_modal = false;
forge_lineage_intro_seen = false;
legacy_xtier_hint_seen = false;
intro_page = 0; // Legacy compatibility field
selected_commander_bg = "bg_terran_officer"; // "bg_terran_officer", "bg_colony_guerrilla", "bg_zaibatsu_defector", "bg_scavenger_veteran"
selected_commander_choice = "bg_terran_officer";
pilot_deck_subtab = 0; // 0 = Roster & Perks, 1 = Mercenary Cantina, 2 = Medical Bay, 3 = Aces & Memorial, 4 = Pilot Academy
academy_doctrine_idx = 0;
academy_pair_target_idx = 0;
academy_pilot_page = 0;
pmc_callsign_edit_active = false;
pmc_callsign_edit_buf = "";
title_pmc_callsign = "IRON_RIDGE";
title_pmc_banner_id = "COBALT_CYAN";
title_pmc_emblem_id = "SHIELD";
pmc_callsign_presets = ["IRON_RIDGE", "VANGUARD", "AEGIS_CORPS", "HEPHAESTUS", "VALKYRIE", "BLACK_LANCE", "RED_COMET", "TITAN_FORGE"];
pmc_emblem_presets = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_pmc_emblem_catalog"))
    ? obj_GameManager.get_pmc_emblem_catalog()
    : [
        { id: "SHIELD",    label: "AEGIS SHIELD",   short: "SHIELD" },
        { id: "WING",      label: "VALKYRIE WING",  short: "WING" },
        { id: "GEAR",      label: "FORGE GEAR",     short: "GEAR" },
        { id: "CROSSHAIR", label: "TARGET RETICLE", short: "TARGET" },
        { id: "BLADE",     label: "LANCE BLADE",    short: "BLADE" },
        { id: "PHOENIX",   label: "SOLAR PHOENIX",  short: "PHOENIX" }
    ];
pmc_banner_presets = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_pmc_banner_palettes"))
    ? obj_GameManager.get_pmc_banner_palettes()
    : [
        { id: "COBALT_CYAN",      label: "COBALT CYAN",      hex: "#00DCFF", color: make_color_rgb(0, 220, 255) },
        { id: "CRIMSON_VANGUARD", label: "CRIMSON VANGUARD", hex: "#EB4646", color: make_color_rgb(235, 70, 70) },
        { id: "SOLAR_GOLD",       label: "SOLAR GOLD",       hex: "#FFCD3C", color: make_color_rgb(255, 205, 60) },
        { id: "EMERALD_AEGIS",    label: "EMERALD AEGIS",    hex: "#46DC8C", color: make_color_rgb(70, 220, 140) },
        { id: "OBSIDIAN_VIOLET",  label: "OBSIDIAN VIOLET",  hex: "#AF6EFF", color: make_color_rgb(175, 110, 255) },
        { id: "RUST_AMBER",       label: "RUST AMBER",       hex: "#F58C32", color: make_color_rgb(245, 140, 50) },
        { id: "TUNGSTEN_STEEL",   label: "TUNGSTEN STEEL",   hex: "#96AFCA", color: make_color_rgb(150, 175, 202) },
        { id: "ARCTIC_FROST",     label: "ARCTIC FROST",     hex: "#DCEBFF", color: make_color_rgb(220, 235, 255) }
    ];
// Space Salvager Origin Questionnaire State (Doc 51)
q_step = 0; // 0: Scrapper Past, 1: Scavenged Rig, 2: Combat Instinct, 3: Beacon Discovery, 4: Profile Review
q_choice_past = 3; // Default: Born to the Rust
q_choice_rig = 0; // Default: Salvaged Ironclad Biped
q_choice_code = 0; // Default: Point-Blank Breach
q_choice_beacon = 0; // Default: Military Distress Ping
q_portrait_idx = 0; // 0: Male, 1: Female, 2: Cyborg, 3: Shadow
q_callsigns = ["RUST-1", "VANGUARD", "GHOST", "ANVIL", "VALKYRIE", "DEADEYE", "SCAV-PRIME"];
q_callsign_idx = 0;
selected_roster_pilot_idx = 0;
tutorial_pulse_timer = 0;
hire_pilot_page = 0;

// Full Cold Boot from Title Screen -> 3-Slide Salvager Hephaestus Discovery -> Zero-to-Hero Beats 1-5!
// (Set true only if you want to bypass Title Screen & Salvager Intro straight to War Map.)
dev_fast_boot_to_war_map = false;
salvager_intro_active = false;
salvager_intro_slide = 0; // 0: Dead Drift (Mule-09), 1: USN-X Hephaestus Forge OS, 2: Syndicate Boarders!
patron_summons_modal = false; // Fires right after winning the Beat 3 Pirate Boarding Defense!
war_ledger_open = false;      // HOI4-Style Sol Population, Manpower & War Score Ledger Modal
war_ledger_view = "LEDGER";   // "LEDGER" | "HORIZON" (3-Tier Campaign Phase & 4-Path Goal Tracker)
audience_faction_id = "";     // Pass E: Active Civ-Style Faction Leader Diplomatic Audience Room
field_guide_open = false;     // Pass I: Compact [?] Tactical & Foundry Field Guide Modal
field_guide_page = 0;         // Paginated Field Guide (0 = Core Systems, 1 = Advanced Systems)

format_display_label = function(_raw) {
    var _s = string(_raw);
    if (_s == "mat_tungsten") return "Tungsten";
    if (_s == "mat_silica_carb") return "Silica Carbide";
    if (_s == "mat_tritium") return "Tritium";
    if (_s == "mat_syn_flux") return "Synthetic Flux";
    if (_s == "mat_titanium") return "Titanium";
    if (_s == "OIL_QUENCH") return "Oil Quench";
    if (_s == "CRYO_LN2") return "Cryo LN2";
    if (_s == "PLASMA_ANNEAL") return "Plasma Anneal";
    if (_s == "MAGNETIC_PULSE") return "Magnetic Pulse";
    if (_s == "ARC_SMELT") return "Arc Smelt";
    if (_s == "VACUUM_INDUCTION") return "Vacuum Induction";
    if (_s == "PLASMA_SINTERING") return "Plasma Sintering";
    if (_s == "CRYO_QUENCH") return "Cryo Quench";
    if (_s == "KINETIC_RICOCHET") return "Kinetic Ricochet";
    if (_s == "KINETIC_HARDENED") return "Kinetic Hardened";
    if (_s == "FEATHERWEIGHT_VERNIER") return "Featherweight Vernier";
    if (_s == "BEAM_AMPLIFIER") return "Beam Amplifier";
    if (_s == "STEALTH_RAM") return "Stealth RAM";
    if (_s == "THERMAL_SUPERCONDUCTOR") return "Thermal Superconductor";
    if (_s == "ABLATIVE_ARMOR") return "Ablative Armor";
    if (_s == "CRYO_DISSIPATOR") return "Cryo Dissipator";
    if (_s == "HIGH_DENSITY_BALLISTIC") return "High-Density Ballistic";
    if (_s == "alloy_vanguard_comp") return "Vanguard Composite";
    if (_s == "alloy_hyperion_matrix") return "Hyperion Matrix";
    if (_s == "alloy_aerosteel_flux") return "AeroSteel Flux";
    if (_s == "alloy_adamantine_carbide") return "Adamantine Carbide";
    if (_s == "alloy_chobham_reactive") return "Chobham Reactive";
    if (_s == "alloy_reactive_damascus") return "Reactive Damascus";
    if (_s == "alloy_tachyon_superalloy") return "Tachyon Superalloy";
    if (_s == "alloy_lunar_aerogel") return "Lunar Aerogel";
    if (_s == "alloy_sol_ferrite") return "Sol Ferrite";
    if (_s == "alloy_scrapper_slag") return "Scrapper Slag";
    if (_s == "alloy_carbon_nanoweave") return "Carbon Nanoweave";
    if (_s == "alloy_solar_crimson") return "Solar Crimson";
    if (_s == "alloy_depleted_actinide") return "Depleted Actinide";
    if (_s == "faction_a" || _s == "FACTION_A") return "Terran";
    if (_s == "faction_b" || _s == "FACTION_B") return "Colonies";
    if (_s == "faction_c" || _s == "FACTION_C") return "Syndicate";
    if (_s == "faction_d" || _s == "FACTION_D") return "Zaibatsu";
    if (_s == "faction_e" || _s == "FACTION_E") return "Sidereal";
    if (_s == "faction_f" || _s == "FACTION_F") return "Tharsis";
    if (_s == "pmc" || _s == "PMC") return "PMC";
    if (_s == "SHELL_SHOCK") return "Shell Shock";
    if (_s == "HYPER_VIGILANCE") return "Hyper-Vigilance";
    if (_s == "PHANTOM_PAIN") return "Phantom Pain";
    if (_s == "CYBER_REFLEX_SPLICE") return "Cyber Reflex Splice";
    return string_replace_all(_s, "_", " ");
};

get_war_node_pos = function(_t, _rad_x, _rad_y, _rad_w, _rad_h, _is_global_earth) {
    var _gx_scale = (_rad_w - 24) / 1376.0;
    var _gy_scale = (_rad_h - 38) / 768.0;
    var _raw_x = (_is_global_earth && variable_struct_exists(_t, "global_map_x")) ? (_rad_x + 12 + floor(_t.global_map_x * _gx_scale)) : (_rad_x + 40 + floor(_t.map_x * 1.34));
    var _raw_y = (_is_global_earth && variable_struct_exists(_t, "global_map_y")) ? (_rad_y + 26 + floor(_t.global_map_y * _gy_scale)) : (_rad_y + 48 + floor(_t.map_y * 1.48));
    return {
        x: clamp(_raw_x, _rad_x + 56, _rad_x + _rad_w - 56),
        y: clamp(_raw_y, _rad_y + 52, _rad_y + _rad_h - 38)
    };
};
if (dev_fast_boot_to_war_map && instance_exists(obj_GameManager)) {
    obj_GameManager.has_dismissed_title_screen = true;
    obj_GameManager.has_completed_intro = true;
    obj_GameManager.has_completed_dossier = true;
    obj_GameManager.has_completed_prologue = true;
    obj_GameManager.has_calibrated_foundry = true;
    obj_GameManager.has_seen_ep01 = true;
    obj_GameManager.has_seen_cabin_intro = true;
    obj_GameManager.has_seen_syndicate_standdown = true;
    title_screen_active = false;
    intro_active = false;
    show_boot_continue_modal = false;
    forge_lineage_intro_modal = false;
}

// Initialize Visual Novel Narrative Engine (Doc 51)
scr_vn_init();
var _has_post_battle_modal = (instance_exists(obj_GameManager) && ((variable_instance_exists(obj_GameManager, "last_battle_report") && !is_undefined(obj_GameManager.last_battle_report)) || (variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over) || (variable_instance_exists(obj_GameManager, "pending_victory_modal") && obj_GameManager.pending_victory_modal) || (variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && (variable_struct_get(obj_GameManager.flagship, "under_siege") ?? false))));
if (!title_screen_active && !_has_post_battle_modal) {
    if (instance_exists(obj_GameManager) && obj_GameManager.has_completed_prologue && (!variable_instance_exists(obj_GameManager, "has_seen_ep01") || !obj_GameManager.has_seen_ep01)) {
        obj_GameManager.has_seen_ep01 = true;
        scr_vn_start_episode("ep_01_inauguration");
    } else if (instance_exists(obj_GameManager) && !obj_GameManager.has_completed_dossier && (!variable_instance_exists(obj_GameManager, "has_seen_cabin_intro") || !obj_GameManager.has_seen_cabin_intro)) {
        obj_GameManager.has_seen_cabin_intro = true;
        scr_vn_start_episode("ep_00_cabin_discovery");
    }
}

// Start Terminal Background Audio Atmosphere
scr_audio_play_ui("boot");
scr_audio_play_location_bgm((active_tab == 0) ? "prototyping" : "hq");
rd_subtab = 0;               // 0 = Crucible Synthesis (Doc 02), 1 = Prototyping Minigames (Doc 03), 2 = Blueprint Specs
war_subtab = 0;              // 0 = Sector War Map & Mining, 1 = Faction Dossiers, 2 = Faction Diplomacy Matrix (Doc 21), 3 = Decade Mecha Timeline, 4 = PMC Expedition (Doc 12)
territory_sphere_tab = 0;    // 0 = Earth Sphere (Default Strategic World Map), 1 = Space & Colonies, 2 = Mars Sphere
selected_territory_id = "earth_granite_redoubt";
war_map_mode = 0;            // 0 = Cartographic Territory Map & Conquest, 1 = Mining Concessions (16 Nodes)              // 0 = Sector War Map & Mining, 1 = Faction Dossiers, 2 = Faction Diplomacy Matrix (Doc 21), 3 = Decade Mecha Timeline, 4 = PMC Expedition (Doc 12)
selected_diplo_pair = "terran_colony"; // Selected pair in Diplomacy Matrix (Doc 21)
flagship_subtab = 0;                   // 0 = Warship & Upgrades, 1 = Celestial Navigation, 2 = Rival Corporate Competitors (Doc 23)
selected_rival_corp = "corp_vhi";      // Selected rival corporate manufacturer
hq_strike_modal_corp_id = "";          // Modal target corp ID for Corporate HQ Strike Briefing (A-032)
corp_intel_ticker_idx = 0;             // Index for corporate intel wire cycling (A-033)
flagship_division_category = 0;        // 0 = Production & Harvest, 1 = Defense & Weapons, 2 = Drives & Pilots, 3 = SIGINT & Command (Doc 24)
diplo_cables_scroll_offset = 0;        // Paging offset for diplomatic cables log
selected_faction_dossier = "faction_terran"; // "faction_terran", "faction_colony", "faction_syndicate", "faction_zaibatsu"
selected_timeline_era = 0;   // 0 = All Eras, 1 = Y205 Prototype, 2 = Y208 Early Mass, 3 = Y211 Mainstay, 4 = Y213 Variant, 5 = Y215 Next-Gen
selected_timeline_mech_idx = 0; // Selected mobile suit index in timeline array
timeline_page = 0;           // Current page index in mobile suit registry
timeline_filter_faction = 0; // 0 = All Factions, 1 = Terran, 2 = Colony, 3 = Syndicate, 4 = Zaibatsu
contracts_subtab = 0;        // 0 = Procurement Orders (Doc 04), 1 = Mass-Production Replacement Doctrine (Doc 12)
selected_pitch_faction = "faction_a";
selected_pitch_bp = "bp_player_vanguard_aegis";
selected_strike_faction = "faction_c";
selected_strike_mech = 0;
selected_strike_pilot = 0;
showing_retire_modal = false;
showing_victory_modal = false;
assembly_autotune_enabled = false;
espionage_brig_view_mode = false;
brig_exec_confirm_id = "";
launch_crisis_boss_sortie = function() {
    if (instance_exists(obj_GameManager)) {
        obj_GameManager.launch_crisis_boss_sortie = true;
        obj_GameManager.active_crisis_boss_sortie = true;
    }
    if (room_exists(rm_combat)) {
        scr_audio_play_ui("confirm");
        room_goto(rm_combat);
    }
};
factory_subtab = 0; // Default to clean 2-step Mech Builder & Pilot Roster (UI Redesign Pass 5)
forge_selected_slot = 0;     // 0=Heads, 1=Torsos, 2=Arms, 3=Legs, 4=Backpacks, 5=Weapons
assembly_head_idx = 0;
assembly_torso_idx = 0;
assembly_arms_idx = 0;
assembly_legs_idx = 0;
assembly_bp_idx = 0;
assembly_wp_idx = 0;
assembly_custom_name = "Vanguard Chimera Spec-X";
assembly_selected_slot = 0;      // 0=Heads, 1=Torsos, 2=Arms, 3=Legs, 4=Backpacks, 5=Weapons
assembly_frame_idx = 0;          // 0=Aegis Visor, 1=Colossus Forge, 2=Stratos Vector, 3=Ironclad, 4=Centurion
assembly_paint_idx = 0;          // 0..7 Custom Paint Schemes
assembly_alloy_idx = 0;          // 0..9 Sintered Alloy selector in Unified Mech Builder
assembly_melee_idx = 0;          // 0..3 Melee weapon selector in Unified Mech Builder
pending_unified_prototype = undefined; // Spec waiting for First-Time 5-Stage Prototype Minigame
mech_name_edit_active = false;   // Live keyboard typing for Custom Mech Name
mech_name_edit_target = "assembly"; // "assembly" or "fleet"

mech_paint_schemes = [
    { id: "paint_alloy",    name: "Alloy Raw",     color: -1 },
    { id: "paint_factory",  name: "Factory Paint", color: c_white },
    { id: "paint_crimson",  name: "Crimson Comet", color: make_color_rgb(235, 75, 70) },
    { id: "paint_midnight", name: "Midnight Ops",  color: make_color_rgb(85, 105, 145) },
    { id: "paint_fedwhite", name: "Fed White",     color: make_color_rgb(235, 240, 250) },
    { id: "paint_emerald",  name: "Colony Green",  color: make_color_rgb(100, 215, 130) },
    { id: "paint_desert",   name: "Desert Sand",   color: make_color_rgb(225, 195, 125) },
    { id: "paint_cobalt",   name: "Royal Cobalt",  color: make_color_rgb(90, 155, 255) },
    { id: "paint_gold",     name: "Gold Ace",      color: make_color_rgb(255, 215, 85) }
];

assembly_frame_catalog = [
    { id: "aegis",     name: "Aegis Visor",    spr: spr_ms_pmc_aegis_visor },
    { id: "colossus",  name: "Colossus Forge", spr: spr_ms_pmc_colossus_forge },
    { id: "stratos",   name: "Stratos Vector", spr: spr_ms_pmc_stratos_vector },
    { id: "ironclad",  name: "GHA-07 Ironclad", spr: spr_ms_ironclad_idle },
    { id: "centurion", name: "TH-C02 Centurion", spr: spr_ms_centurion_idle }
];

save_custom_blueprint = function() {
    if (!instance_exists(obj_GameManager) || !instance_exists(obj_BlueprintManager)) return false;
    var _gm = obj_GameManager;
    var _pts = _gm.inventory.parts;
    if (assembly_head_idx < 0 || assembly_head_idx >= array_length(_pts.heads)) return false;
    if (assembly_torso_idx < 0 || assembly_torso_idx >= array_length(_pts.torsos)) return false;
    if (assembly_arms_idx < 0 || assembly_arms_idx >= array_length(_pts.arms)) return false;
    if (assembly_legs_idx < 0 || assembly_legs_idx >= array_length(_pts.legs)) return false;
    if (assembly_bp_idx < 0 || assembly_bp_idx >= array_length(_pts.backpacks)) return false;
    if (assembly_wp_idx < 0 || assembly_wp_idx >= array_length(_pts.weapons)) return false;

    var _hd = _pts.heads[assembly_head_idx];
    var _tr = _pts.torsos[assembly_torso_idx];
    var _am = _pts.arms[assembly_arms_idx];
    var _lg = _pts.legs[assembly_legs_idx];
    var _bp = _pts.backpacks[assembly_bp_idx];
    var _wp = _pts.weapons[assembly_wp_idx];

    var _draw = _hd.power_draw + _am.power_draw + _lg.power_draw + _bp.power_draw + _wp.power_draw;
    var _net = _tr.power_output - _draw;
    if (_net < 0) {
        show_toast("CANNOT ARCHIVE: Reactor Overload! Fix power draw first.", c_red);
        return false;
    }

    var _tot_armor = _hd.armor + _tr.armor + _am.armor + _lg.armor + _bp.armor + _wp.armor;
    var _tot_mass = _hd.mass + _tr.mass + _am.mass + _lg.mass + _bp.mass + _wp.mass;
    var _walk = max(20, floor(_lg.base_speed * (1.0 - (_tot_mass / 220.0))));
    var _boost = _walk + _bp.boost_bonus;
    var _code = "PMC-" + string_upper(string_copy(assembly_custom_name, 1, 6)) + "-" + string(irandom_range(10, 99));

    var _weight_class = "MEDIUM MAINSTAY";
    if (_tot_mass < 55) _weight_class = "LIGHT SKIRMISHER";
    else if (_tot_mass >= 55 && _tot_mass < 85) _weight_class = "MEDIUM MAINSTAY";
    else if (_tot_mass >= 85 && _tot_mass < 110) _weight_class = "HEAVY ASSAULT";
    else _weight_class = "SUPERHEAVY SIEGEBREAKER";

    var _bp_id = "bp_custom_" + string_lower(string_replace_all(assembly_custom_name, " ", "_")) + "_" + string(irandom(9999));
    var _new_bp = {
        id: _bp_id,
        blueprint_id: _bp_id,
        model_code: _code,
        name: assembly_custom_name,
        faction_id: "player",
        class: _weight_class,
        role: "Modular PMC Canonical Design (" + _wp.bonus + ")",
        tier: (_tot_armor > 1400 || _wp.damage > 350) ? 3 : 2,
        armor_rating: _tot_armor,
        structure_hp: floor(_tot_armor * 2.2),
        power_output_mw: _tr.power_output * 50,
        heat_dispersion_rate: 35.0,
        walk_speed_kph: _walk,
        boost_speed_kph: _boost,
        height_meters: 18.0,
        empty_weight_tonnes: floor(_tot_mass * 0.7),
        combat_weight_tonnes: _tot_mass,
        reactor_type: _tr.name,
        metal_type: _tr.req_alloy ?? "Custom Sintered Alloy Matrix",
        alloy_cost: { tungsten: 25, silica: 15, flux: 10, tritium: 5 },
        armament: [_wp.name, _hd.bonus, _bp.bonus],
        variants: [assembly_custom_name + " Mk.I Standard", assembly_custom_name + " Ace Custom"],
        associated_sprite: spr_ms_ironclad_idle,
        schematic_sprite: spr_mech_schematic,
        fabrication_cost_cr: floor((_tot_armor * 180) + (_wp.damage * 400)),
        manufacturing_lore: "Custom modular chassis engineered in the PMC Assembly Bay combining " + _hd.name + ", " + _tr.name + ", and " + _wp.name + ".",
        battlefield_reputation: "Bespoke PMC combat frame with high synergy tuning."
    };

    obj_BlueprintManager.register_custom_blueprint(_new_bp);
    show_toast("ARCHIVED TO CANONICAL BLUEPRINTS: " + assembly_custom_name + " (" + _code + ")!", c_lime);
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 3) {
        obj_GameManager.advance_tutorial_step(4);
        show_toast("* STEP 3 COMPLETE: PROTOTYPE BUILT! SUBMIT TO FACTION TRIAL [4] *", make_color_rgb(60, 240, 140));
    }
    return true;
};

// 6. Fly-Off Procurement Trials & Interstellar Commodity Trade State (docs/15)
trial_selected_faction = "faction_a";
trial_selected_mech_idx = 0;
trial_last_result = undefined;
trial_phase = 0;              // 0 = Hangar Selection, 1 = Static Audit, 2 = Stress Gauntlet, 3 = Combat Fly-Off, 4 = Final Board Ratification
trial_refinements = [];       // Array of emergency field refinements applied during active trial
trial_phase_results = undefined; // Phase result struct
trial_view_adoption_panel = false; // Toggle to view adopted fleet management vs new trial
trade_selected_faction = "faction_a";
trade_selected_cat = 0;
trade_scroll_offset = 0;

// 2. UI Toast Notifications
toast_message = "HEPHAESTUS OS ONLINE // ALL SYSTEMS NOMINAL";
toast_color = make_color_rgb(100, 220, 255);
toast_timer = 180;           // 3.0 seconds

show_toast = function(_msg, _col = c_white) {
    toast_message = _msg;
    toast_color = _col;
    toast_timer = 200;
};
scr_show_toast = show_toast;

// 3. Alert Ticker Feed (docs/09_ui_ux_flow.md & A-012 Galactic Intel Wire Ingestion)
var _sanitize_wire_ascii = function(_raw_s) {
    var _s = string(_raw_s);
    var _out = "";
    var _n = string_length(_s);
    for (var _si = 1; _si <= _n; _si++) {
        var _ch = string_char_at(_s, _si);
        var _o = ord(_ch);
        if (_o == 8212 || _o == 8211) {
            _out += "--";
        } else if (_o >= 32 && _o <= 126) {
            _out += _ch;
        } else {
            _out += " ";
        }
    }
    _out = string_replace_all(_out, "/" + "/", "-");
    return string_trim(_out);
};

sync_corp_intel_to_alerts_feed = function() {
    if (!instance_exists(obj_GameManager)) return;
    if (!is_array(alerts_feed)) alerts_feed = [];
    if (variable_instance_exists(obj_GameManager, "pending_corp_intel_feed") && is_array(obj_GameManager.pending_corp_intel_feed)) {
        while (array_length(obj_GameManager.pending_corp_intel_feed) > 0) {
            var _raw_ci = array_pop(obj_GameManager.pending_corp_intel_feed);
            var _clean_ci = variable_instance_exists(obj_GameManager, "sanitize_ascii_text")
                ? obj_GameManager.sanitize_ascii_text(string(_raw_ci))
                : string(_raw_ci);
            if (_clean_ci != "") {
                var _dup_ci = false;
                for (var _di = 0; _di < array_length(alerts_feed); _di++) {
                    if (alerts_feed[_di] == _clean_ci) { _dup_ci = true; break; }
                }
                if (!_dup_ci) {
                    array_insert(alerts_feed, 0, _clean_ci);
                    while (array_length(alerts_feed) > 12) array_pop(alerts_feed);
                }
            }
        }
    }
    while (array_length(alerts_feed) > 12) array_pop(alerts_feed);
};

alerts_feed = [];
if (instance_exists(obj_GameManager)) {
    if (variable_instance_exists(obj_GameManager, "galactic_intel_wire") && is_array(obj_GameManager.galactic_intel_wire)) {
        for (var _wi = 0; _wi < array_length(obj_GameManager.galactic_intel_wire); _wi++) {
            var _witem = obj_GameManager.galactic_intel_wire[_wi];
            var _wh = is_struct(_witem) ? string(variable_struct_get(_witem, "headline") ?? "") : string(_witem);
            _wh = _sanitize_wire_ascii(_wh);
            if (_wh != "") array_push(alerts_feed, _wh);
        }
    }
    if (variable_instance_exists(obj_GameManager, "narrative_events_list") && is_array(obj_GameManager.narrative_events_list)) {
        var _ev_added = 0;
        for (var _ei = 0; _ei < array_length(obj_GameManager.narrative_events_list) && _ev_added < 2; _ei++) {
            var _ev_it = obj_GameManager.narrative_events_list[_ei];
            if (!is_struct(_ev_it)) continue;
            var _et = _sanitize_wire_ascii(string(variable_struct_get(_ev_it, "title") ?? ""));
            var _es = _sanitize_wire_ascii(string(variable_struct_get(_ev_it, "sender") ?? ""));
            if (_et != "") {
                var _eh = (_es != "") ? (_es + ": " + _et) : _et;
                if (string_length(_eh) > 118) _eh = string_copy(_eh, 1, 115) + "...";
                array_push(alerts_feed, _eh);
                _ev_added++;
            }
        }
    }
    if (variable_instance_exists(obj_GameManager, "competitor_ai_lore") && is_struct(obj_GameManager.competitor_ai_lore) && variable_struct_exists(obj_GameManager.competitor_ai_lore, "stance_comms_barks")) {
        var _sb_init = variable_struct_get(obj_GameManager.competitor_ai_lore, "stance_comms_barks");
        if (is_struct(_sb_init) && variable_struct_exists(_sb_init, "corp_vhi") && variable_struct_exists(_sb_init.corp_vhi, "CLAIM_NODE")) {
            var _bk_arr = _sb_init.corp_vhi.CLAIM_NODE;
            if (is_array(_bk_arr) && array_length(_bk_arr) > 0) {
                var _bk_s = _sanitize_wire_ascii(string(_bk_arr[0]));
                if (_bk_s != "") array_push(alerts_feed, _bk_s);
            }
        }
    }
    sync_corp_intel_to_alerts_feed();
}
if (array_length(alerts_feed) == 0) {
    alerts_feed = [
        "SOL WIRE: Superpowers competing to modernize frontline forces with Mobile Suit contracts.",
        "USN-X HEPHAESTUS: Smelt custom alloys in the Crucible and deploy prototypes from Hangar Bay."
    ];
}
while (array_length(alerts_feed) > 12) array_pop(alerts_feed);
alert_index = 0;
alert_timer = 0;

// 4. Modal Dialogs & In-Engine Tutorial Manual State
active_tutorial_modal = "";        // "" = None, "PMC_MANUAL", "CRUCIBLE", "REACTOR", "HYDRAULIC", "THRUSTER"
show_turn_briefing_modal = false; // Modal displaying last strategic turn's transaction ledger
extraction_result_modal = undefined; // Modal displaying mined ore icons & quantities after Extract

// 4b. Settings Modal & Tactical Audio State
show_settings_modal = false;
settings_active_tab = 0; // 0: AUDIO MIXER, 1: CRT DISPLAY & SHORTCUTS
settings_crt_scanlines = true;
settings_screen_shake = true;

// 4c. Lineage-Locked HQ Foundry Variant Builder State (Slice A)
foundry_alloy_idx = 0;
foundry_wpn_idx = 0;
foundry_melee_idx = 0;
foundry_shield_idx = 0;
foundry_prop_idx = 0;
foundry_tier_reactor = 1;
foundry_tier_hyd = 1;
foundry_tier_thruster = 1;
foundry_selected_variant_idx = 0;

// 5. Turn-Based Alloy Crucible Synthesis (docs/02_alloy_chemistry.md)
crucible_temp_c = 25.0;            // Ambient room temperature
crucible_pressure_psi = 14.7;      // Standard atmospheric pressure
volatility_meter = 0.0;            // 0.0 to 100.0%
crucible_volatility_cause = "NOMINAL";
crucible_shake = 0.0;              // Camera / UI shake
chamber_glow_alpha = 0.0;
crucible_batch = {
    mat_tungsten: 0,
    mat_silica_carb: 0,
    mat_syn_flux: 0,
    mat_tritium: 0
};
pt_owned_only = false;
pt_dopant_tray_scroll = 0;
crucible_rack_cat_idx = 0; // 0: Base Metals, 1: Refractory, 2: Rare Dopants, 3: Exotic
crucible_rack_page = 0;

crucible_get_batch_total = function() {
    var _tot = 0;
    var _keys = variable_struct_get_names(crucible_batch);
    for (var _bi = 0; _bi < array_length(_keys); _bi++) {
        var _bv = variable_struct_get(crucible_batch, _keys[_bi]);
        if (is_numeric(_bv) && _bv > 0) _tot += _bv;
    }
    return _tot;
};

crucible_has_only_legacy_ores = function() {
    var _keys = variable_struct_get_names(crucible_batch);
    for (var _bi = 0; _bi < array_length(_keys); _bi++) {
        var _k = _keys[_bi];
        if (_k == "mat_tungsten" || _k == "mat_silica_carb" || _k == "mat_tritium" || _k == "mat_syn_flux") continue;
        var _bv = variable_struct_get(crucible_batch, _k);
        if (is_numeric(_bv) && _bv > 0) return false;
    }
    return true;
};

crucible_clear_batch = function() {
    var _keys = variable_struct_get_names(crucible_batch);
    for (var _bi = 0; _bi < array_length(_keys); _bi++) {
        variable_struct_set(crucible_batch, _keys[_bi], 0);
    }
    crucible_batch.mat_tungsten = 0;
    crucible_batch.mat_silica_carb = 0;
    crucible_batch.mat_tritium = 0;
    crucible_batch.mat_syn_flux = 0;
};

crucible_match_smelting_matrix_recipe = function() {
    if (!instance_exists(obj_GameManager) || !variable_instance_exists(obj_GameManager, "crucible_smelting_matrix")) return undefined;
    var _csm = obj_GameManager.crucible_smelting_matrix;
    if (!is_struct(_csm) || !variable_struct_exists(_csm, "multi_metal_recipes") || !is_array(_csm.multi_metal_recipes)) return undefined;
    var _bkeys = variable_struct_get_names(crucible_batch);
    for (var _mri = 0; _mri < array_length(_csm.multi_metal_recipes); _mri++) {
        var _mr = _csm.multi_metal_recipes[_mri];
        if (!is_struct(_mr) || !is_array(variable_struct_get(_mr, "inputs"))) continue;
        var _req = {};
        for (var _ii = 0; _ii < array_length(_mr.inputs); _ii++) {
            var _ik = string(_mr.inputs[_ii]);
            variable_struct_set(_req, _ik, (variable_struct_get(_req, _ik) ?? 0) + 1);
        }
        var _ok = true;
        var _rnames = variable_struct_get_names(_req);
        for (var _ri = 0; _ri < array_length(_rnames); _ri++) {
            if ((variable_struct_get(crucible_batch, _rnames[_ri]) ?? 0) != variable_struct_get(_req, _rnames[_ri])) {
                _ok = false;
                break;
            }
        }
        if (_ok) {
            for (var _bi = 0; _bi < array_length(_bkeys); _bi++) {
                var _bk = _bkeys[_bi];
                var _bv = variable_struct_get(crucible_batch, _bk);
                if (is_numeric(_bv) && _bv > 0 && !variable_struct_exists(_req, _bk)) {
                    _ok = false;
                    break;
                }
            }
        }
        if (_ok) return _mr;
    }
    return undefined;
};

crucible_get_owned_metals_by_category = function(_cat_idx) {
    var _out = [];
    if (!instance_exists(obj_GameManager) || !is_struct(obj_GameManager.inventory.raw_materials)) return _out;
    var _cat_codes = ["BASE_STRUCTURAL", "REFRACTORY_ARMOR", "RARE_DOPANT", "EXOTIC_CORE"];
    var _target_cat = _cat_codes[clamp(_cat_idx, 0, 3)];
    var _seen = {};

    // Legacy 4 core stockpiles mapped into the 4 rack categories
    var _legacy_defs = [
        { id: "mat_silica_carb", sym: "C",  name: "Silica Carbide", cat: "BASE_STRUCTURAL",  tag: "Carbide armor & stealth weave" },
        { id: "mat_tungsten",    sym: "W",  name: "Tungsten (W)",   cat: "REFRACTORY_ARMOR", tag: "Heavy kinetic ricochet density" },
        { id: "mat_syn_flux",    sym: "Fx", name: "Syn-Flux (Fx)",  cat: "RARE_DOPANT",      tag: "Stabilizer & beam superconductor" },
        { id: "mat_tritium",     sym: "Tr", name: "Tritium (Tr)",   cat: "EXOTIC_CORE",      tag: "High-energy overdrive plasma" }
    ];
    for (var _li = 0; _li < array_length(_legacy_defs); _li++) {
        var _ld = _legacy_defs[_li];
        if (_ld.cat != _target_cat) continue;
        var _lown = obj_GameManager.get_raw_material(_ld.id);
        if (_lown > 0) {
            variable_struct_set(_seen, _ld.id, true);
            array_push(_out, {
                id: _ld.id,
                symbol: _ld.sym,
                name: _ld.name,
                owned: _lown,
                loaded: variable_struct_get(crucible_batch, _ld.id) ?? 0,
                stat_tag: _ld.tag
            });
        }
    }

    // 18 Crucible Smelting Matrix metals (C-015)
    if (variable_instance_exists(obj_GameManager, "crucible_smelting_matrix") && is_struct(obj_GameManager.crucible_smelting_matrix)) {
        var _csm = obj_GameManager.crucible_smelting_matrix;
        if (variable_struct_exists(_csm, "base_metals") && is_array(_csm.base_metals)) {
            for (var _mi = 0; _mi < array_length(_csm.base_metals); _mi++) {
                var _bm = _csm.base_metals[_mi];
                if (!is_struct(_bm) || (_bm.rack_category ?? "") != _target_cat) continue;
                var _mid = string_lower(string(_bm.material_id));
                if (variable_struct_exists(_seen, _mid)) continue;
                var _mown = obj_GameManager.get_raw_material(_mid);
                if (_mown > 0) {
                    variable_struct_set(_seen, _mid, true);
                    array_push(_out, {
                        id: _mid,
                        symbol: string(_bm.symbol ?? ""),
                        name: string(_bm.name ?? _mid),
                        owned: _mown,
                        loaded: variable_struct_get(crucible_batch, _mid) ?? 0,
                        stat_tag: string(_bm.trait_synergy ?? "")
                    });
                }
            }
        }
    }

    // Any additional owned 118-element periodic materials in warehouse (category-matched)
    var _plist = obj_GameManager.get_all_materials();
    for (var _pi = 0; _pi < array_length(_plist); _pi++) {
        var _el = _plist[_pi];
        if (!is_struct(_el)) continue;
        var _pid = variable_struct_exists(_el, "id")
            ? string_lower(string(_el.id))
            : ("mat_" + string_replace_all(string_format(_el.atomic_number, 3, 0), " ", "0") + "_" + string_lower(_el.symbol));
        if (variable_struct_exists(_seen, _pid)) continue;
        var _pown = obj_GameManager.get_raw_material(_pid);
        if (_pown <= 0) continue;
        var _el_cat = string_upper(string(variable_struct_get(_el, "category") ?? ""));
        var _mapped_cat = "RARE_DOPANT";
        if (_el.atomic_number <= 20) _mapped_cat = "BASE_STRUCTURAL";
        else if (string_pos("REFRACTORY", _el_cat) > 0 || string_pos("TRANSITION", _el_cat) > 0) _mapped_cat = "REFRACTORY_ARMOR";
        else if (string_pos("ACTINIDE", _el_cat) > 0 || string_pos("NOBLE", _el_cat) > 0 || _el.atomic_number >= 75) _mapped_cat = "EXOTIC_CORE";
        if (_mapped_cat != _target_cat) continue;
        variable_struct_set(_seen, _pid, true);
        array_push(_out, {
            id: _pid,
            symbol: string(_el.symbol),
            name: string(_el.name),
            owned: _pown,
            loaded: variable_struct_get(crucible_batch, _pid) ?? 0,
            stat_tag: get_dopant_effect_preview(_pid)
        });
    }
    return _out;
};

// Schedule 1-Style Refinery, 4 Quench Baths, Furnace Mode, Dopant Slot & Thermal Quench Minigame State
crucible_process_method = "OIL_QUENCH"; // OIL_QUENCH, CRYO_LN2, PLASMA_ANNEAL, MAGNETIC_PULSE
crucible_furnace_mode = "ARC_SMELT";    // ARC_SMELT, VACUUM_INDUCTION, PLASMA_SINTERING, CRYO_QUENCH
crucible_dopant_id = "";
crucible_dopant_label = "";
crucible_dopant_col = make_color_rgb(100, 225, 255);
quench_fx_timer = 0;
quench_fx_mode = "OIL_QUENCH";
quench_flash_grade = "";
quench_flash_col = c_lime;
discovered_master_alloys = {}; // Pure Discovery Puzzle: unlocks Master Cards only after cracked by hand!
alloy_spec_modal = undefined;  // Breakthrough / S-Grade Metallurgical Spec Card modal
pending_alloy_spec_modal = undefined; // Deferred spec card while crucible_repeat_queue > 0
alloy_rename_active = false;
alloy_rename_buf = "";
refinery_method_idx = 0;               // 0: Jaw Crusher (1.0x), 1: Acid Leach (1.12x), 2: Centrifuge Purity (1.25x)
refinery_purity_mult = 1.0;
crucible_vent_count = 0;

crucible_reset_batch_purity = function() {
    var _rm_idx = variable_instance_exists(id, "refinery_method_idx") ? refinery_method_idx : 0;
    refinery_purity_mult = (_rm_idx == 2) ? 1.25 : ((_rm_idx == 1) ? 1.12 : 1.0);
    crucible_vent_count = 0;
};

crucible_load_dopant = function(_mat_id, _lbl, _col, _silent = false) {
    if (!instance_exists(obj_GameManager)) return false;
    var _nk = variable_instance_exists(obj_GameManager, "normalize_raw_material_key") ? obj_GameManager.normalize_raw_material_key(_mat_id) : string_lower(string(_mat_id));
    var _have = obj_GameManager.get_raw_material(_nk);
    if (_have <= 0) {
        if (!_silent) {
            show_toast("NO STOCK: Mine or unearth " + _lbl + " before loading as Dopant!", c_orange);
            scr_audio_play_ui("cancel");
        }
        return false;
    }
    if (crucible_dopant_id != "") {
        obj_GameManager.add_raw_material(crucible_dopant_id, 1);
    }
    obj_GameManager.spend_raw_material(_nk, 1);
    starter_precharged_forge = false;
    crucible_dopant_id = _nk;
    crucible_dopant_label = _lbl;
    crucible_dopant_col = _col;
    if (!_silent) {
        scr_audio_play_ui("confirm");
        show_toast("DOPANT LOADED: " + _lbl + " injected into Crucible Catalyst Socket!", c_aqua);
    }
    return true;
};

crucible_eject_dopant = function() {
    if (crucible_dopant_id != "" && instance_exists(obj_GameManager)) {
        obj_GameManager.add_raw_material(crucible_dopant_id, 1);
        show_toast("DOPANT EJECTED: " + crucible_dopant_label + " returned to warehouse.", c_yellow);
    }
    crucible_dopant_id = "";
    crucible_dopant_label = "";
    scr_audio_play_ui("select");
};

get_dopant_effect_preview = function(_mat_id) {
    var _dc = string_lower(string(_mat_id));
    if (string_pos("_os", _dc) > 0 || string_pos("_ir", _dc) > 0 || string_pos("_pt", _dc) > 0) return "+320 Arm, +2.8 Dens [Ricochet]";
    if (string_pos("_he", _dc) > 0 || string_pos("_ti", _dc) > 0 || string_pos("_li", _dc) > 0 || string_pos("_al", _dc) > 0) return "-28% Dens, +10 Vent [Vernier]";
    if (string_pos("_nd", _dc) > 0 || string_pos("_y", _dc) > 0 || string_pos("_th", _dc) > 0 || string_pos("_u", _dc) > 0) return "+0.55 Super, +12 Vent [Beam]";
    if (string_pos("_co", _dc) > 0 || string_pos("_mn", _dc) > 0 || string_pos("_cr", _dc) > 0 || string_pos("_ni", _dc) > 0) return "+18 Vent, +140 Arm [Thermal]";
    return "+150 Arm, +8 Vent, +0.20 Super";
};

get_owned_periodic_elements = function() {
    var _out = [];
    if (!instance_exists(obj_GameManager)) return _out;
    var _plist = obj_GameManager.get_all_materials();
    for (var _pi = 0; _pi < array_length(_plist); _pi++) {
        var _el = _plist[_pi];
        if (!is_struct(_el)) continue;
        var _mid = variable_struct_exists(_el, "id")
            ? string_lower(string(_el.id))
            : ("mat_" + string_replace_all(string_format(_el.atomic_number, 3, 0), " ", "0") + "_" + string_lower(_el.symbol));
        var _own = obj_GameManager.get_raw_material(_mid);
        if (_own > 0) {
            array_push(_out, {
                id: _mid,
                symbol: string(_el.symbol),
                name: string(_el.name),
                atomic_number: _el.atomic_number,
                category: string(_el.category),
                owned: _own,
                effect: get_dopant_effect_preview(_mid),
                hex: string(variable_struct_get(_el, "base_color_hex") ?? "#64D8FF")
            });
        }
    }
    return _out;
};

/// @function sync_trial_adopted_mpc_fields(_fid, _ts_src, _fallback_lbl)
/// @description Copies full sprite, alloy, tier, and weapon/part metadata onto an adopting faction's contract entry.
sync_trial_adopted_mpc_fields = function(_fid, _ts_src, _fallback_lbl = "") {
    var _lbl = _fallback_lbl;
    if (!instance_exists(obj_FactionManager) || !variable_instance_exists(obj_FactionManager, "mass_production_contracts")) return _lbl;
    if (!variable_struct_exists(obj_FactionManager.mass_production_contracts, _fid)) return _lbl;
    var _mpc = variable_struct_get(obj_FactionManager.mass_production_contracts, _fid);
    if (!is_struct(_mpc)) return _lbl;
    _mpc.sprite_asset = _ts_src.mech_spr;
    _mpc.exported_sprite_asset = _ts_src.mech_spr;
    _mpc.replacement_sprite_asset = _ts_src.mech_spr;
    var _aid = string(variable_struct_get(_ts_src, "alloy_id") ?? "alloy_vanguard_comp");
    var _grd = string(variable_struct_get(_ts_src, "mech_grade") ?? (variable_struct_get(_ts_src, "quality_grade") ?? "C"));
    var _wpn = variable_struct_get(_ts_src, "weapons") ?? [];
    var _pcp = variable_struct_get(_ts_src, "part_composition");
    _mpc.alloy_id = _aid;
    _mpc.exported_alloy_id = _aid;
    _mpc.quality_grade = _grd;
    _mpc.exported_quality_grade = _grd;
    _mpc.weapons = _wpn;
    _mpc.exported_weapons = _wpn;
    _mpc.part_composition = _pcp;
    _mpc.exported_part_composition = _pcp;
    _mpc.is_player_custom = true;
    var _wov_p = string(variable_struct_get(_ts_src, "weapon_overlay_primary") ?? "");
    var _wov_s = string(variable_struct_get(_ts_src, "weapon_overlay_secondary") ?? "");
    var _acc_raw = variable_struct_get(_ts_src, "alloy_accent_idx");
    var _cr_raw  = variable_struct_get(_ts_src, "tier_crest_idx");
    _mpc.weapon_overlay_primary = _wov_p;
    _mpc.weapon_overlay_secondary = _wov_s;
    _mpc.alloy_accent_idx = is_numeric(_acc_raw) ? _acc_raw : scr_resolve_alloy_accent_index(_aid);
    _mpc.tier_crest_idx = is_numeric(_cr_raw) ? _cr_raw : scr_resolve_quality_crest_index(_grd);
    var _rname = string(variable_struct_get(_mpc, "replacement_name") ?? "");
    if (_rname != "") _lbl = _rname;
    return _lbl;
};
quench_active = false;
quench_mode = "QUENCH"; // "QUENCH", "DRILL", "CENTRIFUGE"
quench_cursor = 0.0;
quench_dir = 1;
quench_last_grade = "B";
quench_bonus_mult = 1.0;
quench_bonus_yield = 0;

// 5-Stage Fantasy Life Mech Assembly Minigame + Rollout Results Screen
weld_active = false;
part_fab_drawer_open = false;
part_fab_slot_idx = 0;
part_fab_selected_idx = 0;
part_machining_active = false;
part_machining_recipe = undefined;
part_machining_cursor = 0.0;
part_machining_dir = 1;
part_machining_timer = 300;
part_machining_last_result = undefined;
weld_points = [false, false, false, false];
weld_timer = 0;
weld_variant_idx = 0;
build_mg_stage = 0; // 0:Alloy Arc Weld, 1:Leg Gyro Balance, 2:Optic Lock+Decoy, 3:Reactor Surge, 4:3-Shot Bore Zero, 5:Results Screen
build_mg_results = [0, 0, 0, 0, 0]; // 0=GOOD, 1=GREAT, 2=EXCELLENT
build_mg_cursor = 0.0;
build_mg_dir = 1;
build_mg_eye_phase = 0.0;
build_mg_weld_idx = 0;
build_mg_weld_ring_r = 44.0;
build_mg_weld_score = 0;
build_mg_weld_flash = 0;
build_mg_weld_cooldown = 0;
build_mg_leg_charge = 0.0;
build_mg_last_leg = -1;
build_mg_gyro_hold = 0;
build_mg_grid_c = 2;
build_mg_grid_r = 1;
build_mg_tgt_c = 4;
build_mg_tgt_r = 0;
build_mg_decoy_c = 0;
build_mg_decoy_r = 3;
build_mg_tgt_ttl = 170;
build_mg_locks = 0;
build_mg_react_val = 0.0;
build_mg_react_charging = false;
build_mg_bore_phase = 0.0;
build_mg_bore_shots = 0;
build_mg_bore_score = 0;
build_mg_bore_last_txt = "";
build_mg_bore_marks = [];
build_mg_seq = [1, 3, 2, 4];
build_mg_seq_step = 0;
build_mg_seq_show_timer = 90;
build_mg_summary = undefined;
build_mg_fb_timer = 0;
build_mg_fb_text = "";
build_mg_fb_col = c_lime;
build_mg_fb_x = 0;
build_mg_fb_y = 0;
build_mg_pop_scale = 0.0;

build_mg_trigger_feedback = function(_txt, _col, _fx, _fy, _pop = 1.0) {
    build_mg_fb_timer = 26;
    build_mg_fb_text = _txt;
    build_mg_fb_col = _col;
    build_mg_fb_x = _fx;
    build_mg_fb_y = _fy;
    build_mg_pop_scale = clamp(_pop, 0.0, 1.4);
};
foundry_munition_id = "STD";
foundry_subsystem_id = "NONE";
crucible_last_result = undefined; // Persistent Last Forge Result card (ok, alloy_id, name, qty, grade, msg)

crucible_record_result = function(_ok, _aid, _name, _qty, _grade, _msg) {
    var _owned = (_ok && _aid != "" && instance_exists(obj_GameManager)) ? obj_GameManager.get_alloy(_aid) : 0;
    crucible_last_result = {
        ok: _ok,
        alloy_id: _aid,
        name: _name,
        qty: _qty,
        owned: _owned,
        grade: _grade,
        msg: _msg
    };
};

crucible_recompute_volatility_cause = function() {
    var _over_p = (crucible_pressure_psi > 4000.0);
    var _over_t = (crucible_temp_c > 3500.0);
    var _tri_fx = (crucible_batch.mat_tritium > 0 && crucible_batch.mat_syn_flux > 0);
    if (_over_p && _over_t) {
        crucible_volatility_cause = "OVERPRESSURE (>4000 PSI) + THERMAL RUNAWAY (>3500 C)";
    } else if (_over_p) {
        crucible_volatility_cause = "OVERPRESSURE (>4000 PSI)";
    } else if (_over_t) {
        crucible_volatility_cause = "THERMAL RUNAWAY (>3500 C)";
    } else if (_tri_fx) {
        crucible_volatility_cause = "TRITIUM+FLUX REACTION";
    } else {
        crucible_volatility_cause = "NOMINAL";
    }
};

// Discrete Thermal & Pressure Methods (Turn-Based / Step-Based - Clean independent Temp & PSI!)
crucible_heat = function(_delta) {
    crucible_temp_c = clamp(crucible_temp_c + _delta, 25.0, 5000.0);
    scr_audio_play_sfx(snd_plasma_weld, 0.6, 0.08);
    chamber_glow_alpha = clamp(crucible_temp_c / 4500.0, 0.0, 1.0);
    var _ft = instance_exists(obj_GameManager) ? obj_GameManager.get_forge_upgrade_tier() : 0;
    var _v_mult = (_ft >= 5) ? 0.25 : ((_ft >= 2) ? 0.70 : 1.0);
    var _step_vol = 0.0;
    if (crucible_temp_c > 3500.0) {
        var _t_excess = (crucible_temp_c - 3500.0) / 1500.0;
        _step_vol += lerp(8.0, 18.0, clamp(_t_excess, 0.0, 1.0)) * _v_mult;
    }
    if (crucible_batch.mat_tritium > 0 && crucible_batch.mat_syn_flux > 0) {
        _step_vol += clamp((_delta / 400.0) * 2.5, 0.5, 6.0) * _v_mult;
    }
    if (_step_vol > 0.0) {
        volatility_meter = clamp(volatility_meter + _step_vol, 0.0, 100.0);
    }
    crucible_recompute_volatility_cause();
};

crucible_cool = function(_delta) {
    crucible_temp_c = clamp(crucible_temp_c - _delta, 25.0, 5000.0);
    scr_audio_play_sfx(snd_mech_boost, 0.5, 0.08);
    chamber_glow_alpha = clamp(crucible_temp_c / 4500.0, 0.0, 1.0);
    if (crucible_temp_c <= 3500.0 && crucible_pressure_psi <= 4000.0) {
        volatility_meter = max(0.0, volatility_meter - 12.0);
    } else if (crucible_temp_c <= 3500.0) {
        volatility_meter = max(0.0, volatility_meter - 6.0);
    }
    crucible_recompute_volatility_cause();
};

crucible_compress = function(_delta) {
    crucible_pressure_psi = clamp(crucible_pressure_psi + _delta, 14.7, 10000.0);
    scr_audio_play_sfx(snd_hydraulic_press, 0.7, 0.05);
    var _ft2 = instance_exists(obj_GameManager) ? obj_GameManager.get_forge_upgrade_tier() : 0;
    var _v_mult2 = (_ft2 >= 5) ? 0.25 : ((_ft2 >= 2) ? 0.70 : 1.0);
    var _step_vol2 = 0.0;
    if (crucible_pressure_psi > 4000.0) {
        var _p_excess = (crucible_pressure_psi - 4000.0) / 6000.0;
        _step_vol2 += lerp(8.0, 18.0, clamp(_p_excess, 0.0, 1.0)) * _v_mult2;
    }
    if (crucible_batch.mat_tritium > 0 && crucible_batch.mat_syn_flux > 0) {
        _step_vol2 += clamp((_delta / 800.0) * 2.5, 0.5, 6.0) * _v_mult2;
    }
    if (_step_vol2 > 0.0) {
        volatility_meter = clamp(volatility_meter + _step_vol2, 0.0, 100.0);
    }
    crucible_recompute_volatility_cause();
};

crucible_vent = function(_heat_drop = 300.0) {
    crucible_pressure_psi = max(14.7, crucible_pressure_psi - 800.0);
    crucible_temp_c = max(25.0, crucible_temp_c - max(0.0, _heat_drop));
    chamber_glow_alpha = clamp(crucible_temp_c / 4500.0, 0.0, 1.0);
    volatility_meter = max(0.0, volatility_meter - 45.0);
    if (!variable_instance_exists(id, "crucible_vent_count")) crucible_vent_count = 0;
    crucible_vent_count += 1;
    refinery_purity_mult = max(0.50, refinery_purity_mult - 0.08);
    crucible_recompute_volatility_cause();
    scr_audio_play_sfx(snd_mech_boost, 0.75, 0.12);
    crucible_shake = 6.0;
    show_toast("VENTED: -800 PSI, -" + string(floor(_heat_drop)) + "C, -45% VOL | -8% PURITY (" + string(round(refinery_purity_mult * 100)) + "%, Cause: " + crucible_volatility_cause + ")", c_aqua);
};

crucible_is_known_codex_batch = function() {
    var _tot = crucible_get_batch_total();
    if (_tot <= 0) return false;
    var _w  = crucible_batch.mat_tungsten;
    var _c  = crucible_batch.mat_silica_carb;
    var _tr = crucible_batch.mat_tritium;
    var _fx = crucible_batch.mat_syn_flux;
    var _only_leg = crucible_has_only_legacy_ores();

    var _dop_cur = "";
    if (crucible_dopant_id != "" && instance_exists(obj_GameManager)) {
        _dop_cur = obj_GameManager.normalize_raw_material_key(crucible_dopant_id);
    }

    if (_only_leg && _dop_cur == "" && variable_instance_exists(id, "discovered_master_alloys") && is_struct(discovered_master_alloys)) {
        var _masters = [
            { id: "alloy_vanguard_comp",    w: 2, c: 1, tr: 0, fx: 0 },
            { id: "alloy_hephaestus_apex",  w: 3, c: 2, tr: 1, fx: 1 },
            { id: "alloy_hyperion_matrix",  w: 1, c: 0, tr: 2, fx: 1 },
            { id: "alloy_aerosteel_flux",   w: 0, c: 1, tr: 0, fx: 2 },
            { id: "alloy_adamantine_carbide", w: 3, c: 1, tr: 0, fx: 1 },
            { id: "alloy_reactive_damascus", w: 3, c: 0, tr: 1, fx: 2 },
            { id: "alloy_tachyon_superalloy", w: 1, c: 0, tr: 2, fx: 2 },
            { id: "alloy_lunar_aerogel",    w: 0, c: 3, tr: 0, fx: 2 },
            { id: "alloy_sol_ferrite",      w: 3, c: 1, tr: 2, fx: 0 }
        ];
        for (var _mi = 0; _mi < array_length(_masters); _mi++) {
            var _md = _masters[_mi];
            if (variable_struct_exists(discovered_master_alloys, _md.id) &&
                _w == _md.w && _c == _md.c && _tr == _md.tr && _fx == _md.fx) {
                return true;
            }
        }
    }

    var _codex = scr_alloy_codex_get_all();
    var _bkeys = variable_struct_get_names(crucible_batch);
    for (var _ci = 0; _ci < array_length(_codex); _ci++) {
        var _ce = _codex[_ci];
        if (!is_struct(_ce) || (variable_struct_get(_ce, "is_failure") ?? false)) continue;
        var _ri = variable_struct_get(_ce, "raw_inputs");
        if (!is_struct(_ri)) continue;
        var _match = true;
        var _ri_keys = variable_struct_get_names(_ri);
        for (var _rki = 0; _rki < array_length(_ri_keys); _rki++) {
            var _rk = _ri_keys[_rki];
            if ((variable_struct_get(crucible_batch, _rk) ?? 0) != (variable_struct_get(_ri, _rk) ?? 0)) {
                _match = false;
                break;
            }
        }
        if (_match) {
            for (var _bki = 0; _bki < array_length(_bkeys); _bki++) {
                var _bk = _bkeys[_bki];
                var _bv = variable_struct_get(crucible_batch, _bk) ?? 0;
                if (_bv > 0 && (variable_struct_get(_ri, _bk) ?? 0) != _bv) {
                    _match = false;
                    break;
                }
            }
        }
        if (_match) {
            var _cdop = string(variable_struct_get(_ce, "dopant_key") ?? (variable_struct_get(_ce, "dopant_id") ?? ""));
            if (_cdop != "" && instance_exists(obj_GameManager)) {
                _cdop = obj_GameManager.normalize_raw_material_key(_cdop);
            }
            if (_cdop == _dop_cur) return true;
        }
    }
    return false;
};

crucible_load_mat = function(_mat_id, _from_codex = false) {
    if (!instance_exists(obj_GameManager)) return;
    var _cur_tot = crucible_get_batch_total();
    if (_cur_tot >= 8) {
        scr_audio_play_ui("cancel");
        show_toast("HOPPER FULL (8/8 MAX): Cook or Purge before adding more ore!", c_orange);
        return;
    }
    var _load_k = string(_mat_id);
    var _available = obj_GameManager.get_raw_material(_load_k);
    if (_available > 0) {
        obj_GameManager.spend_raw_material(_load_k, 1);
        starter_precharged_forge = false;
        variable_struct_set(crucible_batch, _load_k, (variable_struct_get(crucible_batch, _load_k) ?? 0) + 1);
        var _new_tot = _cur_tot + 1;
        scr_audio_play_ui("click");
        var _known_safe = _from_codex || crucible_is_known_codex_batch();
        if (!_known_safe) {
            if (crucible_batch.mat_tritium > 0 && crucible_batch.mat_syn_flux > 0) {
                volatility_meter = min(85.0, volatility_meter + 6.0);
            }
            if (_new_tot == 7) {
                volatility_meter = max(volatility_meter, min(85.0, volatility_meter + 12.0));
            } else if (_new_tot >= 8) {
                volatility_meter = max(volatility_meter, 84.0);
            }
        }
        crucible_recompute_volatility_cause();
        var _mat_disp = format_display_label(_load_k);
        if (!_from_codex) {
            if (_new_tot >= 8 && !_known_safe) {
                show_toast("CRITICALITY WARNING (8/8 MAX): Vent instability before cooking!", c_red);
            } else if (_new_tot >= 8 && _known_safe) {
                show_toast("HOPPER LOADED (" + string(_new_tot) + "/8): +1 " + _mat_disp + " [CODEX SAFE]", c_lime);
            } else {
                show_toast("HOPPER LOADED (" + string(_new_tot) + "/8): +1 " + _mat_disp, c_lime);
            }
        }
    } else {
        var _mat_disp_miss = format_display_label(_load_k);
        show_toast("INVENTORY DEPLETED: No " + _mat_disp_miss + " in warehouse!", c_red);
    }
};

crucible_purge_hopper = function() {
    if (!instance_exists(obj_GameManager)) return;
    var _had_precharged = (variable_instance_exists(id, "starter_precharged_forge") && starter_precharged_forge);
    var _refund_tot = 0;
    var _pre_cleared_tot = 0;
    var _keys = variable_struct_get_names(crucible_batch);
    for (var i = 0; i < array_length(_keys); i++) {
        var _k = _keys[i];
        var _amt = variable_struct_get(crucible_batch, _k);
        var _pre_amt = (variable_instance_exists(id, "starter_precharged_batch") && is_struct(starter_precharged_batch) && variable_struct_exists(starter_precharged_batch, _k))
            ? (variable_struct_get(starter_precharged_batch, _k) ?? 0)
            : 0;
        var _refund = max(0, _amt - _pre_amt);
        if (_amt > 0) {
            _pre_cleared_tot += min(_amt, _pre_amt);
            if (_refund > 0) {
                obj_GameManager.add_raw_material(_k, _refund);
                _refund_tot += _refund;
            }
            variable_struct_set(crucible_batch, _k, 0);
        }
        if (variable_instance_exists(id, "starter_precharged_batch") && is_struct(starter_precharged_batch)) {
            variable_struct_set(starter_precharged_batch, _k, 0);
        }
    }
    starter_precharged_forge = false;
    var _had_dop = false;
    if (crucible_dopant_id != "") {
        obj_GameManager.add_raw_material(crucible_dopant_id, 1);
        crucible_dopant_id = "";
        crucible_dopant_label = "";
        _had_dop = true;
    }
    volatility_meter = 0.0;
    crucible_recompute_volatility_cause();
    crucible_reset_batch_purity();
    if ((_had_precharged || _pre_cleared_tot > 0) && _refund_tot == 0 && !_had_dop) {
        show_toast("PRE-CHARGED HOPPER PURGED: Starter batch cleared (no warehouse ore refunded).", c_yellow);
    } else {
        show_toast("HOPPER PURGED: Materials & dopant returned to storage.", c_yellow);
    }
};

crucible_load_codex_recipe = function(_entry) {
    if (!instance_exists(obj_GameManager) || !is_struct(_entry)) return false;
    var _tgt = scr_alloy_codex_get_recipe_targets(_entry);
    var _ri = _tgt.raw_inputs;
    var _rkeys = variable_struct_get_names(_ri);
    if (array_length(_rkeys) == 0) _rkeys = ["mat_tungsten", "mat_silica_carb", "mat_syn_flux", "mat_tritium"];
    var _missing = [];
    for (var _rk_i = 0; _rk_i < array_length(_rkeys); _rk_i++) {
        var _rkey = _rkeys[_rk_i];
        var _req = variable_struct_exists(_ri, _rkey) ? (variable_struct_get(_ri, _rkey) ?? 0) : 0;
        if (_req > 0) {
            var _in_hop = variable_struct_get(crucible_batch, _rkey) ?? 0;
            var _avail = obj_GameManager.get_raw_material(_rkey) + _in_hop;
            if (_avail < _req) {
                array_push(_missing, string(_req - _avail) + "x " + format_display_label(_rkey));
            }
        }
    }
    var _dkey = string(_tgt.dopant_key ?? "");
    if (_dkey != "") {
        var _d_norm = obj_GameManager.normalize_raw_material_key(_dkey);
        var _d_cur = (crucible_dopant_id != "") ? obj_GameManager.normalize_raw_material_key(crucible_dopant_id) : "";
        var _d_avail = obj_GameManager.get_raw_material(_d_norm) + ((_d_cur == _d_norm) ? 1 : 0);
        if (_d_avail < 1) {
            var _dlbl_m = (_tgt.dopant_label != "") ? _tgt.dopant_label : _d_norm;
            array_push(_missing, "1x " + _dlbl_m);
        }
    }
    if (array_length(_missing) > 0) {
        var _mstr = "";
        for (var _mi = 0; _mi < array_length(_missing); _mi++) {
            if (_mi > 0) _mstr += ", ";
            _mstr += _missing[_mi];
        }
        scr_audio_play_ui("cancel");
        show_toast("MISSING MATERIALS TO RE-COOK: " + _mstr, c_red);
        return false;
    }
    crucible_purge_hopper();
    for (var _lk_i = 0; _lk_i < array_length(_rkeys); _lk_i++) {
        var _lkey = _rkeys[_lk_i];
        var _lreq = variable_struct_exists(_ri, _lkey) ? (variable_struct_get(_ri, _lkey) ?? 0) : 0;
        for (var _lj = 0; _lj < _lreq; _lj++) {
            crucible_load_mat(_lkey, true);
        }
    }
    if (_dkey != "") {
        var _d_lbl = (_tgt.dopant_label != "") ? _tgt.dopant_label : _dkey;
        crucible_load_dopant(_dkey, _d_lbl, make_color_rgb(100, 235, 255));
    }
    crucible_temp_c = clamp(_tgt.target_temp, 25.0, 5000.0);
    crucible_pressure_psi = clamp(_tgt.target_pressure, 14.7, 10000.0);
    volatility_meter = 0.0;
    chamber_glow_alpha = clamp(crucible_temp_c / 4500.0, 0.0, 1.0);
    var _pm_cdx = string(_tgt.process_method ?? "OIL_QUENCH");
    if (_pm_cdx == "ARC_SMELT" || _pm_cdx == "VACUUM_INDUCTION" || _pm_cdx == "PLASMA_SINTERING" || _pm_cdx == "CRYO_QUENCH") {
        crucible_furnace_mode = _pm_cdx;
    } else {
        crucible_process_method = _pm_cdx;
    }
    crucible_recompute_volatility_cause();
    crucible_subview = 0;
    scr_audio_play_ui("confirm");
    show_toast("LOADED FORMULA: " + string(_entry.name) + " (" + string(floor(crucible_temp_c)) + "C / " + string(floor(crucible_pressure_psi)) + " PSI) -> Ready to Cook!", c_aqua);
    return true;
};

queue_pending_alloy_spec_modal = function(_spec_card) {
    if (!is_struct(_spec_card)) return;
    var _cur_p = variable_instance_exists(id, "pending_alloy_spec_modal") ? pending_alloy_spec_modal : undefined;
    var _new_x = ((_spec_card[$ "grade"] ?? "") == "X");
    var _new_first = (_spec_card[$ "is_new"] ?? false);
    var _old_x = (is_struct(_cur_p) && ((_cur_p[$ "grade"] ?? "") == "X"));
    var _old_first = (is_struct(_cur_p) && (_cur_p[$ "is_new"] ?? false));
    if (!is_struct(_cur_p) || _new_x || (_new_first && !_old_x) || (!_old_x && !_old_first)) {
        pending_alloy_spec_modal = _spec_card;
    }
};

promote_pending_alloy_spec_modal = function() {
    if (!is_struct(alloy_spec_modal) && variable_instance_exists(id, "pending_alloy_spec_modal") && is_struct(pending_alloy_spec_modal)) {
        alloy_spec_modal = pending_alloy_spec_modal;
        pending_alloy_spec_modal = undefined;
        alloy_rename_active = false;
        alloy_rename_buf = alloy_spec_modal[$ "name"] ?? "";
        return true;
    }
    return false;
};

crucible_execute_synthesis = function() {
    if (!instance_exists(obj_GameManager)) return false;

    // Check Volatility / Max-Capacity Criticality Failure (known Codex recipes exempt; unvented 8/8 experimental risk)
    var _synth_tot = crucible_get_batch_total();
    var _only_leg_syn = crucible_has_only_legacy_ores();
    var _is_known_safe = crucible_is_known_codex_batch();
    var _max_crit_breach = (!_is_known_safe && _synth_tot >= 8 && volatility_meter >= 65.0 && random(1.0) < 0.75);
    if (volatility_meter >= 90.0 || _max_crit_breach) {
        var _br_cause = _max_crit_breach ? "8/8 MAX-LOAD CRITICALITY" : crucible_volatility_cause;
        crucible_shake = 26.0;
        crucible_clear_batch();
        starter_precharged_forge = false;
        starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
        crucible_dopant_id = "";
        crucible_dopant_label = "";
        volatility_meter = 0.0;
        crucible_recompute_volatility_cause();
        crucible_reset_batch_purity();
        obj_GameManager.add_raw_material("item_slag", 1);
        crucible_record_result(false, "", "CRITICALITY BREACH", 0, "F", "Criticality at " + _br_cause + "! All hopper items lost.");
        show_toast("CRITICALITY BREACH (" + _br_cause + ")! All hopper items lost!", c_red);
        scr_audio_play_sfx(snd_explosion_large, 1.0, 0.05);
        return false;
    }

    var _fmode = variable_instance_exists(id, "crucible_furnace_mode") ? crucible_furnace_mode : "ARC_SMELT";
    var _furnace_mult = 1.0;
    if (_fmode == "VACUUM_INDUCTION") {
        _furnace_mult = 1.08;
        volatility_meter = max(0.0, volatility_meter - 15.0);
    } else if (_fmode == "PLASMA_SINTERING") {
        _furnace_mult = 1.12;
    } else if (_fmode == "CRYO_QUENCH") {
        _furnace_mult = 1.06;
    }

    var _q_grd = (is_string(quench_last_grade) && quench_last_grade != "") ? quench_last_grade : "A";
    if (_fmode == "CRYO_QUENCH" && (_q_grd == "B" || _q_grd == "C")) {
        _q_grd = "A";
    }
    var _q_yield = 1 + max(0, quench_bonus_yield) + ((_fmode == "PLASMA_SINTERING" && _q_grd == "S") ? 1 : 0);
    var _is_tut_forge = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 2);

    // Secret 50-Year Apex X-TIER Formula (3W + 2C + 1Tr + 1Fx | 3800-3950 C | 4200-4450 PSI | Green Quench)
    if (_only_leg_syn && crucible_dopant_id == "" && crucible_batch.mat_tungsten == 3 && crucible_batch.mat_silica_carb == 2 &&
        crucible_batch.mat_tritium == 1 && crucible_batch.mat_syn_flux == 1 &&
        crucible_temp_c >= 3800.0 && crucible_temp_c <= 3950.0 &&
        crucible_pressure_psi >= 4200.0 && crucible_pressure_psi <= 4450.0 && _q_grd == "X") {
        var _is_precharged_pour = (variable_instance_exists(id, "starter_precharged_forge") && starter_precharged_forge);
        crucible_clear_batch();
        starter_precharged_forge = false;
        starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
        crucible_temp_c = 25.0;
        crucible_pressure_psi = 14.7;
        volatility_meter = 0.0;
        crucible_recompute_volatility_cause();
        crucible_reset_batch_purity();
        chamber_glow_alpha = 0.0;
        var _was_new_x = false;
        var _x_yield = 1;
        if (!_is_precharged_pour) {
            _was_new_x = !variable_struct_exists(discovered_master_alloys, "alloy_hephaestus_apex");
            variable_struct_set(discovered_master_alloys, "alloy_hephaestus_apex", true);
            _x_yield = max(3, _q_yield);
        }
        quench_fx_timer = 40;
        quench_fx_mode = crucible_process_method;
        quench_flash_grade = "X";
        quench_flash_col = make_color_rgb(255, 222, 115);
        obj_GameManager.add_alloy("alloy_hephaestus_apex", _x_yield);
        var _x_verdict = _is_precharged_pour
            ? "50-Year Apex X-Tier (1.50x): Exact 1-of-1 Flagship Ingot (Codex formula remains locked until rediscovered!)"
            : "50-Year Apex X-Tier (1.50x): +50% Armor, +25% DMG, +1 AP & +1 Move!";
        crucible_record_result(true, "alloy_hephaestus_apex", "Hephaestus Genesis-X", _x_yield, "X", _x_verdict);
        var _x_spec_card = {
            alloy_id: "alloy_hephaestus_apex", name: "Hephaestus Genesis-X", grade: "X", qty: _x_yield,
            armor_hp: 1650, thermal_rate: 68, density_g_cm3: 5.4, superconductivity: 1.65,
            radar_absorb_pct: 0.35,
            primary_trait: "APEX_GENESIS", field_verdict: _x_verdict,
            color: make_color_rgb(255, 222, 115), is_new: _was_new_x, is_custom: false, patented: false
        };
        if (crucible_repeat_queue > 0 || is_struct(pending_alloy_spec_modal)) {
            queue_pending_alloy_spec_modal(_x_spec_card);
        } else {
            alloy_spec_modal = _x_spec_card;
            pending_alloy_spec_modal = undefined;
            alloy_rename_active = false;
            alloy_rename_buf = _x_spec_card.name;
        }
        quench_bonus_yield = 0;
        quench_bonus_mult = 1.0;
        crucible_shake = 16.0;
        scr_audio_play_crucible_quench(crucible_process_method, "S", true);
        if (_is_tut_forge) {
            obj_GameManager.has_calibrated_foundry = true;
            obj_GameManager.advance_tutorial_step(3);
        }
        show_toast("* APEX X-TIER BREAKTHROUGH! +" + string(_x_yield) + "x Hephaestus Genesis-X (1.50x Grade)! *", make_color_rgb(255, 222, 115));
        return true;
    }

    // Recipe 1: Vanguard Composite Plating (only when no Rare Element Dopant is injected!)
    // 2 Tungsten, 1 Silica-Carbon | Temp 2200C - 2500C | Pressure < 1200 PSI
    if (_only_leg_syn && crucible_dopant_id == "" && crucible_batch.mat_tungsten == 2 && crucible_batch.mat_silica_carb == 1 &&
        crucible_batch.mat_syn_flux == 0 && crucible_batch.mat_tritium == 0) {

        if (crucible_temp_c < 2200.0) {
            crucible_record_result(false, "", "UNDERHEATED", 0, "F", "Vanguard Composite needs 2200-2500C.");
            show_toast("SYNTHESIS FAILED: Underheated! Requires at least 2200C.", c_red);
            return false;
        }
        if (crucible_temp_c > 2550.0) {
            crucible_clear_batch();
            starter_precharged_forge = false;
            starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
            volatility_meter = 0.0;
            crucible_recompute_volatility_cause();
            crucible_reset_batch_purity();
            obj_GameManager.add_raw_material("item_slag", 1);
            crucible_record_result(false, "", "OVERHEATED TO SLAG", 0, "F", "Exceeded 2550C -- carbon burned off!");
            show_toast("OVERHEAT FAILURE: Carbon burned off -> Contaminated into Slag!", c_red);
            return false;
        }
        if (crucible_pressure_psi > 1200.0) {
            crucible_record_result(false, "", "PRESSURE OVERLOAD", 0, "F", "Vanguard Composite requires <1200 PSI (Vent chamber).");
            show_toast("PRESSURE OVERLOAD: Exceeds 1200 PSI! Vent chamber before cooking.", c_red);
            return false;
        }

        // Success! Reset chamber Temp/PSI/Volatility cleanly after pour
        crucible_clear_batch();
        starter_precharged_forge = false;
        starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
        crucible_temp_c = 25.0;
        crucible_pressure_psi = 14.7;
        volatility_meter = 0.0;
        crucible_recompute_volatility_cause();
        crucible_reset_batch_purity();
        chamber_glow_alpha = 0.0;
        var _was_new_m1 = !variable_struct_exists(discovered_master_alloys, "alloy_vanguard_comp");
        variable_struct_set(discovered_master_alloys, "alloy_vanguard_comp", true);
        quench_fx_timer = 34;
        quench_fx_mode = crucible_process_method;
        quench_flash_grade = _q_grd;
        quench_flash_col = (_q_grd == "S") ? make_color_rgb(255, 215, 65) : ((_q_grd == "A") ? c_aqua : ((_q_grd == "B") ? c_lime : c_orange));
        obj_GameManager.add_alloy("alloy_vanguard_comp", _q_yield);
        crucible_record_result(true, "alloy_vanguard_comp", "Vanguard Composite", _q_yield, _q_grd, "+30% Kinetic Armor Plating");
        if (_was_new_m1 || _q_grd == "S" || _is_tut_forge) {
            var _m1_spec_card = {
                alloy_id: "alloy_vanguard_comp", name: "Vanguard Composite", grade: _q_grd, qty: _q_yield,
                armor_hp: 950, thermal_rate: 35, density_g_cm3: 9.2, superconductivity: 0.25,
                primary_trait: "KINETIC_HARDENED", field_verdict: "+30% Kinetic Armor Plating -- proven frontline chassis steel!",
                color: make_color_rgb(130, 145, 165), is_new: _was_new_m1, is_custom: false, patented: false
            };
            if (crucible_repeat_queue > 0 || is_struct(pending_alloy_spec_modal)) {
                queue_pending_alloy_spec_modal(_m1_spec_card);
            } else {
                alloy_spec_modal = _m1_spec_card;
                pending_alloy_spec_modal = undefined;
                alloy_rename_active = false;
                alloy_rename_buf = _m1_spec_card.name;
            }
        }
        quench_bonus_yield = 0;
        quench_bonus_mult = 1.0;
        crucible_shake = 10.0;
        scr_audio_play_crucible_quench(crucible_process_method, _q_grd, _was_new_m1);
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 2) {
            obj_GameManager.has_calibrated_foundry = true;
            obj_GameManager.advance_tutorial_step(3);
        }
        show_toast("FORGED [" + _q_grd + "-GRADE] +" + string(_q_yield) + "x Vanguard Composite!", c_lime);
        return true;
    }

    // Quick-Match Canonical Master Recipes 2-8 (Aligned 100% with Live Plaque + Chamber Reset after pour!)
    var _canon_defs = [
        { id: "alloy_hyperion_matrix",    name: "Hyperion Matrix",    w: 1, c: 0, tr: 2, fx: 1, t0: 3950, t1: 4650, p0: 3800, p1: 7500, msg: "Tokamak Core (+15% Beam DMG)" },
        { id: "alloy_aerosteel_flux",     name: "Aerosteel Flux",     w: 0, c: 1, tr: 0, fx: 2, t0: 1800, t1: 2350, p0: 100,  p1: 1400, msg: "Lightweight High-G (+1 Move)" },
        { id: "alloy_adamantine_carbide", name: "Adamantine Carbide", w: 3, c: 1, tr: 0, fx: 1, t0: 3000, t1: 3650, p0: 2800, p1: 7500, msg: "Superheavy AP Armor (-20% Ballistic)" },
        { id: "alloy_reactive_damascus",  name: "Reactive Damascus",  w: 3, c: 0, tr: 1, fx: 2, t0: 3300, t1: 3950, p0: 2300, p1: 7500, msg: "+35% Kinetic Deflection" },
        { id: "alloy_tachyon_superalloy", name: "Tachyon Matrix",     w: 1, c: 0, tr: 2, fx: 2, t0: 4400, t1: 5000, p0: 3800, p1: 7500, msg: "+1 AP Overdrive & +15% Energy" },
        { id: "alloy_lunar_aerogel",      name: "Lunar Aerogel",      w: 0, c: 3, tr: 0, fx: 2, t0: 1700, t1: 2250, p0: 100,  p1: 1000, msg: "-40% Mass / Rapid Venting" },
        { id: "alloy_sol_ferrite",        name: "Sol Ferrite",        w: 3, c: 1, tr: 2, fx: 0, t0: 3950, t1: 4550, p0: 3200, p1: 7500, msg: "+45% Railgun Penetration" }
    ];
    for (var _ci = 0; _ci < array_length(_canon_defs); _ci++) {
        var _cd = _canon_defs[_ci];
        if (_only_leg_syn && crucible_dopant_id == "" && crucible_batch.mat_tungsten == _cd.w && crucible_batch.mat_silica_carb == _cd.c && crucible_batch.mat_tritium == _cd.tr && crucible_batch.mat_syn_flux == _cd.fx) {
            if (crucible_temp_c < _cd.t0 || crucible_temp_c > _cd.t1) {
                crucible_record_result(false, "", "TEMP MISALIGNED", 0, "F", _cd.name + " requires " + string(_cd.t0) + "-" + string(_cd.t1) + "C.");
                show_toast("TEMP MISALIGNED: " + _cd.name + " needs " + string(_cd.t0) + "-" + string(_cd.t1) + "C!", c_red);
                return false;
            }
            if (crucible_pressure_psi < _cd.p0 || crucible_pressure_psi > _cd.p1) {
                crucible_record_result(false, "", "PRESSURE MISALIGNED", 0, "F", _cd.name + " requires " + string(_cd.p0) + "-" + string(_cd.p1) + " PSI.");
                show_toast("PRESSURE MISALIGNED: " + _cd.name + " needs " + string(_cd.p0) + "-" + string(_cd.p1) + " PSI!", c_red);
                return false;
            }
            crucible_clear_batch();
            starter_precharged_forge = false;
            starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
            crucible_temp_c = 25.0;
            crucible_pressure_psi = 14.7;
            volatility_meter = 0.0;
            crucible_recompute_volatility_cause();
            crucible_reset_batch_purity();
            chamber_glow_alpha = 0.0;
            var _was_new_mc = !variable_struct_exists(discovered_master_alloys, _cd.id);
            variable_struct_set(discovered_master_alloys, _cd.id, true);
            quench_fx_timer = 34;
            quench_fx_mode = crucible_process_method;
            quench_flash_grade = _q_grd;
            quench_flash_col = (_q_grd == "S") ? make_color_rgb(255, 215, 65) : ((_q_grd == "A") ? c_aqua : ((_q_grd == "B") ? c_lime : c_orange));
            obj_GameManager.add_alloy(_cd.id, _q_yield);
            crucible_record_result(true, _cd.id, _cd.name, _q_yield, _q_grd, _cd.msg);
            if (_was_new_mc || _q_grd == "S" || _is_tut_forge) {
                var _mc_spec_card = {
                    alloy_id: _cd.id, name: _cd.name, grade: _q_grd, qty: _q_yield,
                    armor_hp: 1150, thermal_rate: 44, density_g_cm3: 6.4, superconductivity: 0.95,
                    primary_trait: string_upper(_cd.name), field_verdict: _cd.msg,
                    color: make_color_rgb(110, 215, 255), is_new: _was_new_mc, is_custom: false, patented: false
                };
                if (crucible_repeat_queue > 0 || is_struct(pending_alloy_spec_modal)) {
                    queue_pending_alloy_spec_modal(_mc_spec_card);
                } else {
                    alloy_spec_modal = _mc_spec_card;
                    pending_alloy_spec_modal = undefined;
                    alloy_rename_active = false;
                    alloy_rename_buf = _mc_spec_card.name;
                }
            }
            quench_bonus_yield = 0;
            quench_bonus_mult = 1.0;
            crucible_shake = 14.0;
            scr_audio_play_crucible_quench(crucible_process_method, _q_grd, _was_new_mc);
            if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 2) {
                obj_GameManager.has_calibrated_foundry = true;
                obj_GameManager.advance_tutorial_step(3);
            }
            show_toast("FORGED [" + _q_grd + "-GRADE] +" + string(_q_yield) + "x " + _cd.name + "!", c_lime);
            return true;
        }
    }

    // 4b. C-015 Extended Multi-Metal Matrix Recipe Match (18-metal Periodic Rack)
    var _mtx_hit = crucible_match_smelting_matrix_recipe();
    if (is_struct(_mtx_hit) && crucible_dopant_id == "") {
        if (crucible_temp_c < _mtx_hit.temp_min || crucible_temp_c > _mtx_hit.temp_max) {
            var _mx_nm = format_display_label(_mtx_hit.alloy_id);
            crucible_record_result(false, "", "TEMP MISALIGNED", 0, "F", _mx_nm + " requires " + string(_mtx_hit.temp_min) + "-" + string(_mtx_hit.temp_max) + "C.");
            show_toast("TEMP MISALIGNED: " + _mx_nm + " needs " + string(_mtx_hit.temp_min) + "-" + string(_mtx_hit.temp_max) + "C!", c_red);
            return false;
        }
        if (crucible_pressure_psi < _mtx_hit.psi_min || crucible_pressure_psi > _mtx_hit.psi_max) {
            var _mx_nm2 = format_display_label(_mtx_hit.alloy_id);
            crucible_record_result(false, "", "PRESSURE MISALIGNED", 0, "F", _mx_nm2 + " requires " + string(_mtx_hit.psi_min) + "-" + string(_mtx_hit.psi_max) + " PSI.");
            show_toast("PRESSURE MISALIGNED: " + _mx_nm2 + " needs " + string(_mtx_hit.psi_min) + "-" + string(_mtx_hit.psi_max) + " PSI!", c_red);
            return false;
        }
        var _mx_aid = string(_mtx_hit.alloy_id);
        var _mx_cat = (variable_instance_exists(obj_GameManager, "alloy_catalog") && variable_struct_exists(obj_GameManager.alloy_catalog, _mx_aid))
            ? variable_struct_get(obj_GameManager.alloy_catalog, _mx_aid)
            : undefined;
        var _mx_title = is_struct(_mx_cat) ? string(_mx_cat.name) : format_display_label(_mx_aid);
        var _mx_col = is_struct(_mx_cat) ? _mx_cat.color : scr_get_alloy_procedural_color(_mx_aid);
        crucible_clear_batch();
        starter_precharged_forge = false;
        starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
        crucible_temp_c = 25.0;
        crucible_pressure_psi = 14.7;
        volatility_meter = 0.0;
        crucible_recompute_volatility_cause();
        crucible_reset_batch_purity();
        chamber_glow_alpha = 0.0;
        var _was_new_mx = !variable_struct_exists(discovered_master_alloys, _mx_aid);
        variable_struct_set(discovered_master_alloys, _mx_aid, true);
        quench_fx_timer = 34;
        quench_fx_mode = crucible_process_method;
        quench_flash_grade = _q_grd;
        quench_flash_col = (_q_grd == "S") ? make_color_rgb(255, 215, 65) : ((_q_grd == "A") ? c_aqua : ((_q_grd == "B") ? c_lime : c_orange));
        obj_GameManager.add_alloy(_mx_aid, _q_yield);
        crucible_record_result(true, _mx_aid, _mx_title, _q_yield, _q_grd, string(_mtx_hit.alloy_trait_summary ?? "Matrix Alloy"));
        if (_was_new_mx || _q_grd == "S" || _is_tut_forge) {
            var _mx_spec_card = {
                alloy_id: _mx_aid, name: _mx_title, grade: _q_grd, qty: _q_yield,
                armor_hp: is_struct(_mx_cat) ? (_mx_cat.armor_hp ?? 1000) : 1000,
                thermal_rate: is_struct(_mx_cat) ? (_mx_cat.thermal_rate ?? 40) : 40,
                density_g_cm3: is_struct(_mx_cat) ? (_mx_cat.density_g_cm3 ?? 7.0) : 7.0,
                superconductivity: is_struct(_mx_cat) ? (_mx_cat.superconductivity ?? 0.6) : 0.6,
                primary_trait: is_struct(_mx_cat) ? (_mx_cat.trait_name ?? "MATRIX_ALLOY") : "MATRIX_ALLOY",
                field_verdict: string(_mtx_hit.alloy_trait_summary ?? "Matrix Alloy"),
                color: _mx_col, is_new: _was_new_mx, is_custom: false, patented: false
            };
            if (crucible_repeat_queue > 0 || is_struct(pending_alloy_spec_modal)) {
                queue_pending_alloy_spec_modal(_mx_spec_card);
            } else {
                alloy_spec_modal = _mx_spec_card;
                pending_alloy_spec_modal = undefined;
                alloy_rename_active = false;
                alloy_rename_buf = _mx_spec_card.name;
            }
        }
        quench_bonus_yield = 0;
        quench_bonus_mult = 1.0;
        crucible_shake = 12.0;
        scr_audio_play_crucible_quench(crucible_process_method, _q_grd, _was_new_mx);
        if (_is_tut_forge) {
            obj_GameManager.has_calibrated_foundry = true;
            obj_GameManager.advance_tutorial_step(3);
        }
        show_toast("FORGED [" + _q_grd + "-GRADE] +" + string(_q_yield) + "x " + _mx_title + "!", c_lime);
        return true;
    }

    // 5. Procedural Combinatorial Metallurgy Engine (Quench Baths + Furnace Mode + Rare Element Dopants + 5-Tier Forge Upgrades!)
    var _ft_syn = instance_exists(obj_GameManager) ? obj_GameManager.get_forge_upgrade_tier() : 0;
    var _dop_boost = (_ft_syn >= 3 && crucible_dopant_id != "") ? 1.25 : 1.0;
    var _lv5_boost = (_ft_syn >= 5) ? 1.15 : 1.0;
    var _pmult = refinery_purity_mult * quench_bonus_mult * _dop_boost * _lv5_boost * _furnace_mult;
    var _discovery = scr_alloy_discovery_analyze(crucible_batch, crucible_temp_c, crucible_pressure_psi, crucible_process_method, _pmult, crucible_dopant_id);
    if (_discovery.is_failure) {
        crucible_shake = 18.0;
        crucible_clear_batch();
        starter_precharged_forge = false;
        starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
        crucible_dopant_id = "";
        crucible_dopant_label = "";
        volatility_meter = 0.0;
        crucible_recompute_volatility_cause();
        crucible_reset_batch_purity();
        obj_GameManager.add_raw_material("item_slag", 2);
        crucible_record_result(false, "", _discovery.name, 0, "F", _discovery.failure_reason);
        scr_audio_play_sfx(snd_ui_cancel, 0.90, 0.05, 0.85);
        show_toast("SYNTHESIS FAILED (" + _discovery.name + "): " + _discovery.failure_reason, c_red);
        return false;
    } else {
        crucible_shake = 12.0;
        quench_fx_timer = 34;
        quench_fx_mode = crucible_process_method;
        quench_flash_grade = _q_grd;
        quench_flash_col = (_q_grd == "S") ? make_color_rgb(255, 215, 65) : ((_q_grd == "A") ? c_aqua : ((_q_grd == "B") ? c_lime : c_orange));
        var _is_brand_new = scr_alloy_codex_register_discovery(_discovery);
        scr_audio_play_crucible_quench(crucible_process_method, _q_grd, _is_brand_new);
        var _yield_qty = _q_yield;
        obj_GameManager.add_alloy(_discovery.code, _yield_qty);
        // Consume loaded raw materials & dopant, then reset chamber Temp/PSI cleanly after pour
        crucible_clear_batch();
        starter_precharged_forge = false;
        starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
        crucible_dopant_id = "";
        crucible_dopant_label = "";
        crucible_temp_c = 25.0;
        crucible_pressure_psi = 14.7;
        volatility_meter = 0.0;
        crucible_recompute_volatility_cause();
        crucible_reset_batch_purity();
        chamber_glow_alpha = 0.0;
        crucible_record_result(true, _discovery.code, _discovery.name, _yield_qty, _q_grd, _discovery.primary_trait + " | " + _discovery.field_verdict);
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 2) {
            obj_GameManager.has_calibrated_foundry = true;
            obj_GameManager.advance_tutorial_step(3);
        }
        if (_is_brand_new || _q_grd == "S" || _is_tut_forge) {
            var _cust_spec_card = {
                alloy_id: _discovery.code, name: _discovery.name, grade: _q_grd, qty: _yield_qty,
                armor_hp: _discovery.armor_hp, thermal_rate: _discovery.thermal_rate,
                density_g_cm3: _discovery.density_g_cm3, superconductivity: _discovery.superconductivity,
                primary_trait: _discovery.primary_trait, field_verdict: _discovery.field_verdict,
                color: _discovery.color, is_new: _is_brand_new, is_custom: true, patented: false
            };
            if (crucible_repeat_queue > 0 || is_struct(pending_alloy_spec_modal)) {
                queue_pending_alloy_spec_modal(_cust_spec_card);
            } else {
                alloy_spec_modal = _cust_spec_card;
                pending_alloy_spec_modal = undefined;
                alloy_rename_active = false;
                alloy_rename_buf = _discovery.name;
            }
        }
        show_toast("FORGED [" + _q_grd + "-GRADE] +" + string(_yield_qty) + "x " + _discovery.name + " (" + _discovery.primary_trait + ")", c_lime);
        quench_bonus_mult = 1.0;
        quench_bonus_yield = 0;
        return true;
    }
};

starter_precharged_forge = false;
starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };

crucible_preload_starter_xtier = function() {
    // 50-year adrift furnace already holds the stabilized Apex X-TIER starter batch (zero extra ore clicks needed!)
    crucible_batch.mat_tungsten = 3;
    crucible_batch.mat_silica_carb = 2;
    crucible_batch.mat_tritium = 1;
    crucible_batch.mat_syn_flux = 1;
    starter_precharged_batch = { mat_tungsten: 3, mat_silica_carb: 2, mat_tritium: 1, mat_syn_flux: 1 };
    crucible_dopant_id = "";
    crucible_dopant_label = "";
    crucible_temp_c = 3875.0;
    crucible_pressure_psi = 4325.0;
    volatility_meter = 12.0;
    chamber_glow_alpha = 0.85;
    crucible_recompute_volatility_cause();
    starter_precharged_forge = true;
};

crucible_start_quench_cook = function() {
    var _tot = crucible_get_batch_total();
    if (_tot <= 0) {
        show_toast("LOAD MATERIALS INTO HOPPER FIRST!", c_orange);
        return;
    }
    // Starter Mech Onboarding: 50-year pre-charged X-TIER batch immediately completes on Forge click (exact 1 ingot, 0 leftover)!
    if (variable_instance_exists(id, "starter_precharged_forge") && starter_precharged_forge) {
        quench_active = false;
        quench_last_grade = "X";
        quench_bonus_yield = 0;
        crucible_execute_synthesis();
        return;
    }
    quench_active = true;
    quench_mode = "QUENCH";
    quench_cursor = 0.0;
    quench_dir = 1;
    scr_audio_play_ui("select");
};

drill_start_extraction = function() {
    if (!instance_exists(obj_GameManager)) return;
    // A-211: Hard 3/turn drill cap (mining nodes stay the primary ore source)
    var _dr_used = variable_instance_exists(obj_GameManager, "daily_drills_used") ? obj_GameManager.daily_drills_used : 0;
    var _dr_max = variable_instance_exists(obj_GameManager, "daily_drills_max") ? obj_GameManager.daily_drills_max : 3;
    if (_dr_used >= _dr_max) {
        show_toast("DRILL RIG OVERHEATED: " + string(_dr_used) + "/" + string(_dr_max) + " pulses used today. End Day or mine Solar Nodes!", c_orange);
        return;
    }
    if (!obj_GameManager.spend_funds(250)) {
        show_toast("DRILL RIG FUEL: Requires 250 Cr per survey pulse!", c_orange);
        return;
    }
    quench_active = true;
    quench_mode = "DRILL";
    obj_GameManager.daily_drills_used = _dr_used + 1;
    quench_cursor = 0.0;
    quench_dir = 1;
    scr_audio_play_ui("select");
};

centrifuge_start_purge = function() {
    if (!instance_exists(obj_GameManager)) return;
    // A-211: Purify run costs 1,500 Cr (blocks free 1-Silica fracture -> slag -> rare Flux alchemy loop)
    if (!obj_GameManager.spend_funds(1500)) {
        show_toast("CENTRIFUGE POWER: Requires 1,500 Cr per purify cycle!", c_orange);
        return;
    }
    quench_active = true;
    quench_mode = "CENTRIFUGE";
    quench_cursor = 0.0;
    quench_dir = 1;
    scr_audio_play_ui("select");
};

crucible_resolve_quench = function() {
    if (!quench_active) return;
    quench_active = false;
    var _g_lo = (crucible_process_method == "OIL_QUENCH") ? 0.38 : ((crucible_process_method == "CRYO_LN2") ? 0.45 : 0.42);
    var _g_hi = (crucible_process_method == "OIL_QUENCH") ? 0.62 : ((crucible_process_method == "CRYO_LN2") ? 0.55 : 0.58);
    var _ft_q = instance_exists(obj_GameManager) ? obj_GameManager.get_forge_upgrade_tier() : 0;
    var _g_lo_adj = (_ft_q >= 2) ? 0.38 : _g_lo;
    var _g_hi_adj = (_ft_q >= 2) ? 0.62 : _g_hi;
    var _in_green = (quench_cursor >= _g_lo_adj && quench_cursor <= _g_hi_adj);
    var _in_yellow = (quench_cursor >= 0.28 && quench_cursor <= 0.72);

    if (quench_mode == "DRILL") {
        if (!instance_exists(obj_GameManager)) return;
        obj_GameManager.ensure_flagship_nav_fields();
        var _dock_sec = scr_territory_get(obj_GameManager.flagship.current_sector_id);
        var _is_rich_orbit = (!is_undefined(_dock_sec) && (_dock_sec.region != "EARTH" || _dock_sec.controlling_faction == "faction_c"));
        var _mine_mult = 1.0 + scr_research_get_bonus("mining_yield") + (_is_rich_orbit ? 0.25 : 0.0);
        var _dop_chance = _is_rich_orbit ? 45 : 20;
        var _rare_dop_msg = "";
        // Local Sector Bonus + Rare Periodic Element Dopant Drop (45% in Space/Mars/Hostile Orbit, 20% in Earth)
        if ((_in_green || _in_yellow) && irandom(99) < _dop_chance) {
            var _dop_pool = [
                { id: "mat_027_co", lbl: "Cobalt (Co)" },
                { id: "mat_022_ti", lbl: "Titanium (Ti)" },
                { id: "mat_060_nd", lbl: "Neodymium (Nd)" },
                { id: "mat_039_y",  lbl: "Yttrium (Y)" },
                { id: "mat_076_os", lbl: "Osmium (Os)" },
                { id: "mat_002_he", lbl: "Helium-3 (He)" }
            ];
            var _dpk = _dop_pool[irandom(array_length(_dop_pool) - 1)];
            obj_GameManager.add_raw_material(_dpk.id, 1);
            _rare_dop_msg = " + RARE DOPANT: 1x " + _dpk.lbl + "!";
        }
        var _local_bonus_msg = "";
        if (_in_green && !is_undefined(_dock_sec) && variable_struct_exists(_dock_sec, "material_type")) {
            obj_GameManager.add_raw_material(_dock_sec.material_type, 1);
            _local_bonus_msg = " (+1 Local " + _dock_sec.name + ")";
        }
        if (_in_green) {
            var _t_amt = round(2 * _mine_mult);
            var _s_amt = round(2 * _mine_mult);
            obj_GameManager.add_raw_material("mat_tungsten", _t_amt);
            obj_GameManager.add_raw_material("mat_silica_carb", _s_amt);
            var _rare = (irandom(1) == 0) ? "mat_tritium" : "mat_syn_flux";
            obj_GameManager.add_raw_material(_rare, 1);
            scr_audio_play_ui("confirm");
            show_toast("RESONANCE JACKPOT! +" + string(_t_amt) + "W, +" + string(_s_amt) + "C, +1 Rare" + _local_bonus_msg + _rare_dop_msg, c_lime);
            if (variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 1) {
                obj_GameManager.advance_tutorial_step(2);
            }
        } else if (_in_yellow) {
            var _t_amt2 = max(1, round(1 * _mine_mult));
            var _s_amt2 = max(1, round(1 * _mine_mult));
            obj_GameManager.add_raw_material("mat_tungsten", _t_amt2);
            obj_GameManager.add_raw_material("mat_silica_carb", _s_amt2);
            scr_audio_play_ui("select");
            show_toast("GOOD VEIN: +" + string(_t_amt2) + "W, +" + string(_s_amt2) + "C" + _rare_dop_msg, c_aqua);
            if (variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 1) {
                obj_GameManager.advance_tutorial_step(2);
            }
        } else {
            obj_GameManager.add_raw_material("item_slag", 1);
            show_toast("OFF-RESONANCE: +1 Slag recovered (refine at bench).", c_orange);
        }
        return;
    }

    if (quench_mode == "CENTRIFUGE") {
        if (_in_green) {
            refinery_purity_mult = max(refinery_purity_mult, 1.30);
            var _slag_recycled = false;
            if (instance_exists(obj_GameManager) && obj_GameManager.get_raw_material("item_slag") >= 2) {
                obj_GameManager.add_raw_material("item_slag", -2);
                obj_GameManager.add_raw_material("mat_tungsten", 1);
                _slag_recycled = true;
            }
            scr_audio_play_ui("confirm");
            show_toast(_slag_recycled ? "CENTRIFUGE ULTRA-PURE! Next cook 1.30x Purity (+2 Slag -> 1 Tungsten)!" : "CENTRIFUGE ULTRA-PURE! Next cook 1.30x Purity!", c_lime);
        } else if (_in_yellow) {
            refinery_purity_mult = max(refinery_purity_mult, 1.15);
            scr_audio_play_ui("select");
            show_toast("PURIFIED: Next cook 1.15x Purity!", c_aqua);
        } else {
            crucible_reset_batch_purity();
            show_toast("CENTRIFUGE IMBALANCE: Baseline " + string_format(refinery_purity_mult, 1, 2) + "x Purity.", c_orange);
        }
        return;
    }

    var _is_x_cand = (crucible_dopant_id == "" && crucible_batch.mat_tungsten == 3 && crucible_batch.mat_silica_carb == 2 &&
        crucible_batch.mat_tritium == 1 && crucible_batch.mat_syn_flux == 1 &&
        crucible_temp_c >= 3800.0 && crucible_temp_c <= 3950.0 &&
        crucible_pressure_psi >= 4200.0 && crucible_pressure_psi <= 4450.0);
    var _pw_q = scr_alloy_get_target_window(crucible_batch);
    var _q_t_ok = (crucible_temp_c >= _pw_q.t_min && crucible_temp_c <= _pw_q.t_max);
    var _q_p_ok = (crucible_pressure_psi >= _pw_q.p_min && crucible_pressure_psi <= _pw_q.p_max);
    var _q_high_vol = (volatility_meter >= 75);

    if (_is_x_cand && _in_green && !_q_high_vol) {
        quench_last_grade = "X";
        quench_bonus_mult = 1.50;
        quench_bonus_yield = 2;
        scr_audio_play_ui("confirm");
    } else if (_in_green || (crucible_overclock_enabled && (quench_mode == "ALLOY" || quench_mode == "QUENCH") && quench_cursor >= 0.36 && quench_cursor <= 0.64)) {
        quench_last_grade = "S";
        quench_bonus_mult = crucible_overclock_enabled ? 1.35 : 1.20;
        quench_bonus_yield = (crucible_overclock_enabled ? 2 : 1) + ((_ft_q >= 3) ? 1 : 0);
        if (crucible_overclock_enabled) crucible_shake = max(crucible_shake, 6);
        scr_audio_play_ui("confirm");
    } else if (_in_yellow) {
        quench_last_grade = "A";
        quench_bonus_mult = 1.10;
        quench_bonus_yield = 0;
        scr_audio_play_ui("select");
    } else {
        quench_last_grade = crucible_overclock_enabled ? "C" : "B";
        quench_bonus_mult = crucible_overclock_enabled ? 0.90 : 1.0;
        quench_bonus_yield = 0;
    }
    if (quench_last_grade != "X" && variable_instance_exists(id, "crucible_furnace_mode") && crucible_furnace_mode == "CRYO_QUENCH" && (quench_last_grade == "B" || quench_last_grade == "C")) {
        quench_last_grade = "A";
        quench_bonus_mult = max(quench_bonus_mult, 1.10);
    }
    // Enforce Temp/PSI & Volatility gates: off-band Temp/PSI caps grade at B (or C if both off); >=75% volatility degrades 1 tier!
    if (quench_last_grade != "X") {
        if (!_q_t_ok && !_q_p_ok) {
            quench_last_grade = "C";
            quench_bonus_mult = min(quench_bonus_mult, 0.92);
            quench_bonus_yield = 0;
        } else if (!_q_t_ok || !_q_p_ok) {
            if (quench_last_grade == "S" || quench_last_grade == "A") {
                quench_last_grade = "B";
                quench_bonus_mult = min(quench_bonus_mult, 1.0);
                quench_bonus_yield = 0;
            }
        }
        if (_q_high_vol) {
            if (quench_last_grade == "S") { quench_last_grade = "A"; quench_bonus_mult = min(quench_bonus_mult, 1.10); }
            else if (quench_last_grade == "A") { quench_last_grade = "B"; quench_bonus_mult = min(quench_bonus_mult, 1.0); }
            else if (quench_last_grade == "B") { quench_last_grade = "C"; quench_bonus_mult = min(quench_bonus_mult, 0.90); }
            quench_bonus_yield = 0;
        }
    }
    if ((quench_last_grade == "A" || quench_last_grade == "S" || quench_last_grade == "X") && audio_exists(snd_ui_stamp)) {
        scr_audio_play_sfx(snd_ui_stamp, 0.80, 0.04, 1.0);
    }
    var _prev_batch = {};
    var _bkeys_snap = variable_struct_get_names(crucible_batch);
    for (var _sbi = 0; _sbi < array_length(_bkeys_snap); _sbi++) {
        var _sbk = _bkeys_snap[_sbi];
        var _sbv = variable_struct_get(crucible_batch, _sbk);
        if (is_numeric(_sbv) && _sbv > 0) variable_struct_set(_prev_batch, _sbk, _sbv);
    }
    var _prev_temp_c = crucible_temp_c;
    var _prev_psi = crucible_pressure_psi;
    var _prev_dopant_id = crucible_dopant_id;
    var _prev_dopant_lbl = crucible_dopant_label;
    var _prev_dopant_col = crucible_dopant_col;
    var _synth_ok = crucible_execute_synthesis();
    if (!_synth_ok) {
        crucible_repeat_queue = 0;
    } else if (crucible_repeat_queue > 0 && instance_exists(obj_GameManager)) {
        var _can_next = true;
        var _rkeys = variable_struct_get_names(_prev_batch);
        for (var rk = 0; rk < array_length(_rkeys); rk++) {
            var _rn = variable_struct_get(_prev_batch, _rkeys[rk]);
            if (_rn > 0 && obj_GameManager.get_raw_material(_rkeys[rk]) < _rn) _can_next = false;
        }
        if (_prev_dopant_id != "" && obj_GameManager.get_raw_material(_prev_dopant_id) < 1) {
            _can_next = false;
        }
        if (_can_next) {
            // Cycle 1 succeeded and registered the recipe; reload cleanly without per-ore toast/volatility spikes
            for (var rk2 = 0; rk2 < array_length(_rkeys); rk2++) {
                var _rn2 = variable_struct_get(_prev_batch, _rkeys[rk2]);
                for (var rj = 0; rj < _rn2; rj++) crucible_load_mat(_rkeys[rk2], true);
            }
            if (_prev_dopant_id != "") {
                crucible_load_dopant(_prev_dopant_id, _prev_dopant_lbl, _prev_dopant_col, true);
            }
            crucible_temp_c = clamp(_prev_temp_c, 25.0, 5000.0);
            crucible_pressure_psi = clamp(_prev_psi, 14.7, 10000.0);
            chamber_glow_alpha = clamp(crucible_temp_c / 4500.0, 0.0, 1.0);
            crucible_recompute_volatility_cause();
            crucible_repeat_queue--;
            crucible_start_quench_cook();
        } else {
            crucible_repeat_queue = 0;
            show_toast("CRUCIBLE AUTO-REPEAT STOPPED: Out of raw materials.", c_orange);
        }
    }
    if (crucible_repeat_queue <= 0 && !quench_active && !is_struct(alloy_spec_modal) && variable_instance_exists(id, "pending_alloy_spec_modal") && is_struct(pending_alloy_spec_modal)) {
        promote_pending_alloy_spec_modal();
    }
};

weld_start_calibration = function(_vidx) {
    weld_active = true;
    weld_points = [false, false, false, false];
    weld_timer = 420;
    weld_variant_idx = _vidx;
    build_mg_stage = 0;
    build_mg_results = [0, 0, 0, 0, 0];
    // Starter Mech Onboarding: Skip the 5 calibration minigames ONLY for the player's very first mech!
    if (instance_exists(obj_GameManager) && array_length(obj_GameManager.inventory.deployable_mechs) == 0) {
        build_mg_results = [2, 2, 2, 2, 2];
        weld_complete_calibration(true);
        return;
    }
    build_mg_cursor = 0.0;
    build_mg_dir = 1;
    build_mg_eye_phase = 0.0;
    // Stage 1: Contracting Arc-Weld Ring (4 chassis seams)
    build_mg_weld_idx = 0;
    build_mg_weld_ring_r = 44.0;
    build_mg_weld_score = 0;
    build_mg_weld_flash = 0;
    build_mg_weld_cooldown = 0;
    // Stage 2: Hydraulic Gyro Balance
    build_mg_leg_charge = 25.0;
    build_mg_last_leg = -1;
    build_mg_gyro_hold = 0;
    // Stage 3: Optic Target Lock + Decoy Ghost
    build_mg_grid_c = 2;
    build_mg_grid_r = 1;
    build_mg_tgt_c = 4;
    build_mg_tgt_r = 0;
    build_mg_decoy_c = 0;
    build_mg_decoy_r = 3;
    build_mg_tgt_ttl = 170;
    build_mg_locks = 0;
    // Stage 4: Reactor Thermal Surge
    build_mg_react_val = 0.0;
    build_mg_react_charging = false;
    // Stage 5: 3-Shot Moving Crosshair Bore Zeroing
    build_mg_bore_phase = 0.0;
    build_mg_bore_shots = 0;
    build_mg_bore_score = 0;
    build_mg_bore_last_txt = "";
    build_mg_bore_marks = [];
    build_mg_seq = [1, 2, 3, 4];
    build_mg_seq_step = 0;
    build_mg_seq_show_timer = 0;
    build_mg_summary = undefined;
    build_mg_fb_timer = 0;
    build_mg_fb_text = "";
    build_mg_fb_col = c_lime;
    build_mg_fb_x = 0;
    build_mg_fb_y = 0;
    build_mg_pop_scale = 0.0;
    scr_audio_play_ui("select");
};

weld_advance_stage = function(_rating) {
    build_mg_results[build_mg_stage] = clamp(_rating, 0, 2);
    if (_rating == 2) scr_audio_play_ui("confirm");
    else scr_audio_play_ui("select");

    if (build_mg_stage < 4) {
        build_mg_stage++;
        weld_timer = (build_mg_stage == 2) ? 540 : ((build_mg_stage == 1) ? 480 : 420);
        build_mg_weld_cooldown = 0;
        build_mg_leg_charge = 25.0;
        build_mg_last_leg = -1;
        build_mg_gyro_hold = 0;
        build_mg_grid_c = 2;
        build_mg_grid_r = 1;
        build_mg_tgt_c = 0;
        build_mg_tgt_r = 0;
        build_mg_decoy_c = 4;
        build_mg_decoy_r = 3;
        build_mg_tgt_ttl = 170;
        build_mg_locks = 0;
        build_mg_react_val = 0.0;
        build_mg_react_charging = false;
        build_mg_bore_phase = 0.0;
        build_mg_bore_shots = 0;
        build_mg_bore_score = 0;
        build_mg_bore_last_txt = "";
        build_mg_bore_marks = [];
    } else {
        var _tot = build_mg_results[0] + build_mg_results[1] + build_mg_results[2] + build_mg_results[3] + build_mg_results[4];
        weld_complete_calibration(_tot >= 7);
    }
};

weld_complete_calibration = function(_perfect) {
    build_mg_stage = 5; // Show Full Results Screen!
    if (!instance_exists(obj_GameManager)) return;
    var _hp_pct = (build_mg_results[0] + 1) * 4;
    var _mv_b = (build_mg_results[1] >= 2) ? 1 : 0;
    var _acc_b = build_mg_results[2] * 5;
    var _ap_b = (build_mg_results[3] >= 2) ? 1 : 0;
    var _dmg_pct = build_mg_results[4] * 7;
    var _tot_sc = build_mg_results[0] + build_mg_results[1] + build_mg_results[2] + build_mg_results[3] + build_mg_results[4];
    var _grade = (_tot_sc >= 8) ? "S" : ((_tot_sc >= 5) ? "A" : ((_tot_sc >= 3) ? "B" : "C"));
    var _built_name = "Prototype MS";

    var _pending_spr = -1;
    var _pending_col = -1;
    var _pending_aid = "alloy_vanguard_comp";
    var _pending_wpns = [];
    var _pending_parts = undefined;
    var _pending_armor = 1340;
    var _pending_mass = 86;
    var _pending_net_pwr = 18;
    var _commissioned_ok = false;
    var _from_unified_proto = false;
    var _proto_base_name = _built_name;

    if (!is_undefined(pending_unified_prototype)) {
        _from_unified_proto = true;
        _proto_base_name = string(variable_struct_get(pending_unified_prototype, "name") ?? "Prototype MS");
        _pending_spr = variable_struct_get(pending_unified_prototype, "sprite_asset") ?? -1;
        _pending_col = variable_struct_get(pending_unified_prototype, "custom_paint_color") ?? -1;
        _pending_aid = variable_struct_get(pending_unified_prototype, "alloy_id") ?? _pending_aid;
        _pending_wpns = [variable_struct_get(pending_unified_prototype, "primary_wpn_id") ?? "", variable_struct_get(pending_unified_prototype, "melee_wpn_id") ?? ""];
        _pending_parts = variable_struct_get(pending_unified_prototype, "part_composition");
        _pending_armor = floor((variable_struct_get(pending_unified_prototype, "armor_rating") ?? 1340) * (1.0 + _hp_pct / 100.0));
        _pending_mass = variable_struct_get(pending_unified_prototype, "total_mass") ?? 86;
        _pending_net_pwr = variable_struct_get(pending_unified_prototype, "net_power") ?? 18;
        // Unified Mech Builder: First-Time Prototype Minigame locks Grade (C/B/A/S/X) & saves Certified Blueprint!
        var _bon_struct = { hp_pct: _hp_pct, move_bonus: _mv_b, acc_bonus: _acc_b, ap_bonus: _ap_b, dmg_pct: _dmg_pct };
        _commissioned_ok = obj_GameManager.commission_unified_prototype(pending_unified_prototype, _grade, (_grade == "S"), _bon_struct);
        if (_commissioned_ok) {
            _built_name = _proto_base_name + " [" + _grade + "]";
        }
        pending_unified_prototype = undefined;
    } else if (obj_GameManager.fabricate_foundry_variant(weld_variant_idx, 1)) {
        _commissioned_ok = true;
        if (array_length(obj_GameManager.inventory.deployable_mechs) > 0) {
            var _last_m = obj_GameManager.inventory.deployable_mechs[array_length(obj_GameManager.inventory.deployable_mechs) - 1];
            if (is_struct(_last_m)) {
                _last_m.munition_id = foundry_munition_id;
                _last_m.subsystem_id = foundry_subsystem_id;
                _last_m.max_hp = floor((_last_m.max_hp ?? 800) * (1.0 + _hp_pct / 100.0));
                _last_m.hp = _last_m.max_hp;
                if (_mv_b > 0) _last_m.move_bonus = _mv_b;
                if (_acc_b > 0) _last_m.sensor_acc_bonus = _acc_b;
                if (_ap_b > 0) _last_m.reactor_ap_bonus = _ap_b;
                if (_dmg_pct > 0) _last_m.wpn_dmg_bonus = _dmg_pct / 100.0;
                if (_perfect) {
                    _last_m.is_masterwork = true;
                    _last_m.name = _last_m.name + " [" + _grade + "]";
                }
                _built_name = _last_m.name;
            }
        }
    }
    // Capture REAL final combat stats & Live Military Buyer Appraisals for Rollout Spec Sheet!
    var _final_hull = 800;
    var _final_spd  = 60;
    var _final_dmg  = 110;
    var _final_ap   = 8 + _ap_b;
    var _final_mv   = 4 + _mv_b;
    var _final_acc  = 84 + _acc_b;
    var _al_name    = "Vanguard Composite";
    var _al_trait   = "Standard Alloy";
    var _m_spr      = (_pending_spr != -1 && sprite_exists(_pending_spr)) ? _pending_spr : spr_ms_pmc_aegis_visor;
    var _m_col      = (_pending_col != -1) ? _pending_col : c_white;
    var _fm_id      = "";
    var _fm_bp_id   = "";
    var _fm_starter = false;
    var _fm_power   = 14;
    var _fm_cost    = 160000;
    var _fm_ov_p    = undefined;
    var _fm_ov_s    = undefined;
    var _final_armor_rating = _pending_armor;
    var _final_mass         = _pending_mass;
    var _final_net_pwr      = _pending_net_pwr;
    if (_commissioned_ok && array_length(obj_GameManager.inventory.deployable_mechs) > 0) {
        var _fm_last = obj_GameManager.inventory.deployable_mechs[array_length(obj_GameManager.inventory.deployable_mechs) - 1];
        if (is_struct(_fm_last)) {
            var _fm_grade = string(variable_struct_get(_fm_last, "quality_grade") ?? _grade);
            if (_fm_grade != "") {
                _grade = _fm_grade;
                if (_from_unified_proto) {
                    _built_name = _proto_base_name + " [" + _grade + "]";
                }
            }
            _ap_b = variable_struct_get(_fm_last, "reactor_ap_bonus") ?? _ap_b;
            _mv_b = variable_struct_get(_fm_last, "move_bonus") ?? _mv_b;
            _acc_b = variable_struct_get(_fm_last, "sensor_acc_bonus") ?? _acc_b;
            _final_ap = 8 + _ap_b;
            _final_mv = 4 + _mv_b;
            _final_acc = 84 + _acc_b;
            if (variable_struct_exists(_fm_last, "wpn_dmg_bonus") && is_numeric(_fm_last.wpn_dmg_bonus)) {
                _dmg_pct = round(_fm_last.wpn_dmg_bonus * 100.0);
            }
            _fm_id      = string(variable_struct_get(_fm_last, "id") ?? "");
            _fm_bp_id   = string(variable_struct_get(_fm_last, "blueprint_id") ?? "");
            _fm_starter = (variable_struct_get(_fm_last, "is_starter_frame") == true);
            _fm_power   = variable_struct_get(_fm_last, "power_output") ?? 14;
            _fm_cost    = variable_struct_get(_fm_last, "cost_cr") ?? 160000;
            _fm_ov_p    = variable_struct_get(_fm_last, "overlay_primary_offset");
            _fm_ov_s    = variable_struct_get(_fm_last, "overlay_shield_offset");
            var _fm_max_hp = variable_struct_get(_fm_last, "max_hp");
            _final_hull = max(450, is_numeric(_fm_max_hp) ? _fm_max_hp : (variable_struct_get(_fm_last, "armor_rating") ?? 900));
            _final_armor_rating = variable_struct_get(_fm_last, "armor_rating") ?? _final_hull;
            _final_mass         = variable_struct_get(_fm_last, "weight_tonnes") ?? _pending_mass;
            _final_net_pwr      = _fm_power;
            _final_spd  = variable_struct_get(_fm_last, "speed") ?? 60;
            var _cand_s = variable_struct_get(_fm_last, "sprite_asset") ?? -1;
            if (_cand_s != -1 && sprite_exists(_cand_s)) _m_spr = _cand_s;
            var _cand_pid = string(variable_struct_get(_fm_last, "paint_id") ?? "");
            var _cand_c = variable_struct_get(_fm_last, "custom_paint_color") ?? -1;
            if (_cand_pid == "paint_factory" || (variable_struct_get(_fm_last, "use_factory_paint") == true)) {
                _m_col = c_white;
            } else if (_cand_c != -1) {
                _m_col = _cand_c;
            }
            if (variable_struct_exists(_fm_last, "part_composition") && is_struct(_fm_last.part_composition) && variable_struct_exists(_fm_last.part_composition, "weapon")) {
                _final_dmg = floor((variable_struct_get(_fm_last.part_composition.weapon, "damage") ?? 120) * (1.0 + _dmg_pct / 100.0));
            }
            var _faid = variable_struct_get(_fm_last, "alloy_id") ?? _pending_aid;
            _pending_aid = _faid;
            if (variable_struct_exists(_fm_last, "weapons") && is_array(_fm_last.weapons)) _pending_wpns = _fm_last.weapons;
            if (variable_struct_exists(_fm_last, "part_composition") && is_struct(_fm_last.part_composition)) _pending_parts = _fm_last.part_composition;
            if (variable_instance_exists(obj_GameManager, "alloy_catalog") && variable_struct_exists(obj_GameManager.alloy_catalog, _faid)) {
                var _acat = variable_struct_get(obj_GameManager.alloy_catalog, _faid);
                _al_name = variable_struct_get(_acat, "name") ?? _faid;
                _al_trait = variable_struct_get(_acat, "trait_name") ?? "Custom Sintered";
                if (_cand_c == -1 && _pending_col == -1 && variable_struct_exists(_acat, "color")) _m_col = _acat.color;
            }
            if ((_cand_pid != "paint_factory" && (variable_struct_get(_fm_last, "use_factory_paint") != true)) && ((_cand_c == -1 && _pending_col == -1) || _m_col == c_white)) {
                _m_col = scr_get_alloy_procedural_color(_faid);
            }
        }
    }
    var _grd_bon = (_grade == "X") ? 24 : ((_grade == "S") ? 18 : ((_grade == "A") ? 12 : ((_grade == "B") ? 6 : 0)));
    var _sum_stats = { armor_rating: _final_armor_rating, boost_speed: _final_spd, net_power: _final_net_pwr, total_mass: _final_mass, final_dmg: _final_dmg };
    var _sum_ter = scr_score_mech_for_faction(_sum_stats, "faction_a");
    var _sum_col = scr_score_mech_for_faction(_sum_stats, "faction_b");
    var _sum_zai = scr_score_mech_for_faction(_sum_stats, "faction_d");
    var _ter_sc  = clamp(_sum_ter.suit_pct + _grd_bon, 40, 99);
    var _col_sc  = clamp(_sum_col.suit_pct + _grd_bon, 40, 99);
    var _zai_sc  = clamp(_sum_zai.suit_pct + _grd_bon, 40, 99);

    var _mg_acc_idx = scr_resolve_alloy_accent_index(_pending_aid);
    var _mg_crest_idx = scr_resolve_quality_crest_index(_grade);
    var _mg_ov = scr_resolve_equipped_weapon_overlays({
        alloy_id: _pending_aid,
        quality_grade: _grade,
        weapons: _pending_wpns,
        part_composition: _pending_parts,
        is_player_custom: true
    }, "idle");

    build_mg_summary = {
        mech_name: _built_name,
        grade: _grade,
        quality_grade: _grade,
        alloy_id: _pending_aid,
        alloy_accent_idx: _mg_acc_idx,
        tier_crest_idx: _mg_crest_idx,
        weapon_overlay_primary: (_mg_ov.primary_spr != -1 && sprite_exists(_mg_ov.primary_spr)) ? sprite_get_name(_mg_ov.primary_spr) : "",
        weapon_overlay_secondary: (_mg_ov.secondary_spr != -1 && sprite_exists(_mg_ov.secondary_spr)) ? sprite_get_name(_mg_ov.secondary_spr) : "",
        weapons: _pending_wpns,
        part_composition: _pending_parts,
        is_player_custom: true,
        source_mech_id: _fm_id,
        source_blueprint_id: _fm_bp_id,
        is_starter_frame: _fm_starter,
        power_output: _fm_power,
        armor_rating: _final_armor_rating,
        total_mass: _final_mass,
        net_power: _final_net_pwr,
        derived_role: _sum_ter.role.label,
        cost_cr: _fm_cost,
        overlay_primary_offset: _fm_ov_p,
        overlay_shield_offset: _fm_ov_s,
        hp_pct: _hp_pct,
        move_bonus: _mv_b,
        acc_bonus: _acc_b,
        ap_bonus: _ap_b,
        dmg_pct: _dmg_pct,
        final_hull: _final_hull,
        final_spd: _final_spd,
        final_dmg: _final_dmg,
        final_ap: _final_ap,
        final_mv: _final_mv,
        final_acc: _final_acc,
        alloy_name: _al_name,
        alloy_trait: _al_trait,
        mech_spr: _m_spr,
        mech_col: _m_col,
        ter_score: _ter_sc,
        col_score: _col_sc,
        zai_score: _zai_sc
    };
    if (_commissioned_ok && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 3 && (obj_GameManager.has_completed_prologue || !(variable_instance_exists(obj_GameManager, "boarding_defense_pending") && obj_GameManager.boarding_defense_pending))) {
        obj_GameManager.advance_tutorial_step(4);
    }
    scr_audio_play_ui("confirm");
};

// =========================================================================
// ANIMATED MILITARY ADOPTION TRIAL SHOWCASE (Show, Don't Tell! 4 Live Stages)
// Submitted to ONE specific superpower: Armor -> Speed -> Durability -> Live-Fire -> Verdict!
// =========================================================================
trial_faction_theater = {
    faction_a: {
        desig_prefix: "TC-01",
        retiring_unit: "GHA-07 IRONCLAD",
        venue_title: "FORTRESS GRANITE - BALLISTIC RANGE 04",
        range_tag: "LUNA-SOUTH 120MM SABOT CORRIDOR",
        officer_name: "MAJ. VANCE [ORDNANCE]",
        tank_label: "T-720 MAMMOTH BATTERY",
        air_label: "SKYHAMMER ASSAULT WING",
        drone_label: "GHA-07 ARMORED HULK",
        rival_id: "faction_b",
        rival_sender: "The Outer Colonies",
        s0_obs_hit: [
            "First 120mm sabot away. Let's see how this PMC plate handles real steel.",
            "Wait--zero penetration on impact two?! Vance, verify the propellant charge!",
            "Three direct Mammoth rounds deflected! Our entire armored corps is obsolete!"
        ],
        s0_off_hit: [
            "VANCE: Impact confirmed on chest plate -- telemetry reads ZERO spalling!",
            "VANCE: General, the tungsten penetrator shattered cleanly on contact!",
            "VANCE: Hull sensors flatline at 100%! It didn't even scratch the primer!"
        ],
        s0_obs_dent: [
            "Round one bit into the skirt armor. Standard metallurgical stress.",
            "Plate is buckling slightly -- staying upright under sustained tank fire.",
            "It survived the battery, though our workshops will want thicker ERA blocks."
        ],
        s1_beats: [
            "Stage 2: Vernier Sprint! Outrun a Skyhammer wing or stay a garrison brick.",
            "Look at that thruster wash -- it's closing the gap on full afterburner!",
            "INCREDIBLE! It just blew past our assault gunships at ground level!"
        ],
        s1_off: "VANCE: Doppler radar lost track at Mach-burst! Ground crews are cheering!",
        s2_beats: [
            "Stage 3: 650-Ton Hydraulic Crusher & Thermal-Cryo Stress! Brace the chassis!",
            "Look at those knee actuators -- zero buckle under 650 tons and cryo-flash shock!",
            "Unbelievable! Not a single micro-fracture under full hydraulic crush & cryo shock!"
        ],
        s2_off: "VANCE: Structural strain 0.0% across +850C to -180C thermal-cryo cycling!",
        s3_beats: [
            "Stage 4: Live-Fire! Engage the decommissioned GHA-07 target hull!",
            "Tight grouping! Look at the muzzle stabilization on that burst!",
            "TARGET VAPORIZED! One salvo punched clean through a heavy Ironclad!"
        ],
        s3_off: "VANCE: Range clear -- nothing left of the target hulk except molten slag!",
        verdict_s: "Sign the paper NOW before Colony scouts get wind of this alloy.",
        verdict_a: "Solid battlefield iron. Put our crest on the pauldron and ship them.",
        verdict_b: "Passable for garrison duty. We'll authorize a limited field batch."
    },
    faction_b: {
        desig_prefix: "OCL-01",
        retiring_unit: "AET-01 AETHER",
        venue_title: "L4 ZERO-G TETHER TRACK - PHOBOS DOCK",
        range_tag: "MICRO-G ORBITAL INTERCEPT LANE",
        officer_name: "LT. LIN [TELEMETRY]",
        tank_label: "STILETTO RAIL-TANK",
        air_label: "COLONIAL VANGUARD GUNSHIP",
        drone_label: "AET-01 TARGET DRONE",
        rival_id: "faction_a",
        rival_sender: "The Terran Coalition",
        s0_obs_hit: [
            "Rail-battery, fire! Our pilots die in paper cans -- show me real protection!",
            "By the Belt... that round ricocheted straight back into the void!",
            "Three hyper-velocity slugs and it hasn't shifted a millimeter! Give us that hull!"
        ],
        s0_off_hit: [
            "LIN: Hyper-velocity impact -- armor integrity holding at 100%!",
            "LIN: Admiral! The sabot bounced off the torso slope completely intact!",
            "LIN: If our Phobos squadrons had this alloy, the blockade would break tonight!"
        ],
        s0_obs_dent: [
            "Clean hit -- plating dented, but the cockpit pod stayed sealed.",
            "Holding pressure in vacuum conditions. Better than standard Aether foil.",
            "Took the barrage upright. Needs more mass-reduction for orbital drops."
        ],
        s1_beats: [
            "Stage 2: Zero-G Vernier Sprint! Keep pace with our fastest intercept wing!",
            "Those attitude thrusters -- it's carving vectors our Aethers can't pull!",
            "IT JUST LAPPED THE GUNSHIP! That pilot must be pulling 9Gs in there!"
        ],
        s1_off: "LIN: Telemetry spiked off the chart! Vernier burn efficiency is unreal!",
        s2_beats: [
            "Stage 3: Hydraulic Clamp & Cryo-Thermal Cycling! Test vacuum bulkhead seals!",
            "From +850C plasma superheat straight to -180C liquid nitrogen -- zero hull crack!",
            "The seals held 100% under 650-ton compression! Dockyard crews need these specs!"
        ],
        s2_off: "LIN: Zero micro-fractures across cryo-thermal quench and hydraulic crush!",
        s3_beats: [
            "Stage 4: Live-Fire! Clear the orbital drone screen!",
            "Tracking lock acquired in 0.2 seconds -- firing!",
            "DIRECT KILL! One volley turned a frontline drone into orbital confetti!"
        ],
        s3_off: "LIN: Target signal terminated! Debris cleared the tether lane!",
        verdict_s: "This machine wins our independence. Name your price.",
        verdict_a: "Faster and tougher than anything Terran Command fields. Approved.",
        verdict_b: "Workable stopgap for outer-rim patrols. We'll take a test wing."
    },
    faction_d: {
        desig_prefix: "AZ-X1",
        retiring_unit: "ZAI-03 MURAMASA",
        venue_title: "SHINSEI NEON TEST DOME - SECTOR-9",
        range_tag: "LASER-GRIDDED TELEMETRY CAGE",
        officer_name: "AUDITOR SATO [R&D]",
        tank_label: "KUROGANE SIEGE BATTERY",
        air_label: "APEX ROTOR-INTERCEPTOR",
        drone_label: "ZAI-03 TEST CHASSIS",
        rival_id: "faction_a",
        rival_sender: "The Terran Coalition",
        s0_obs_hit: [
            "Commence kinetic audit. Let us measure the exact yield point of this alloy.",
            "Interesting. The shockwave dissipated across the lattice without cracking.",
            "Zero structural degradation across three salvos. Our metallurgists will weep."
        ],
        s0_off_hit: [
            "SATO: Impact 01 -- surface shear within 0.02mm tolerance. Remarkable.",
            "SATO: Director, the projectile deflected at a 42-degree clean ricochet!",
            "SATO: Patent-grade molecular density! This outperforms our lab composites!"
        ],
        s0_obs_dent: [
            "Acceptable denting. Material fatigue remains within warranty margins.",
            "Deformation logged. Still superior to third-party syndicate scrap.",
            "Frame survived, though our Board prefers zero cosmetic blemishes."
        ],
        s1_beats: [
            "Stage 2: Actuator velocity benchmark. Engage full-burn telemetry.",
            "Fascinating servo response -- zero latency between thruster and hip gyros.",
            "Superior! It outpaced our rotor-interceptors before exiting grid Alpha!"
        ],
        s1_off: "SATO: Speed curve exceeds ZAI-03 Muramasa baseline by 34%!",
        s2_beats: [
            "Stage 3: Hydraulic Press & Cryo-Thermal Endurance Audit. Apply 650-ton load.",
            "Shock-cycling +850C to -180C complete. Actuator hysteresis remains near zero.",
            "Immaculate structural rigidity. The ROI on mass-licensing this frame is astronomical."
        ],
        s2_off: "SATO: Hydraulic & thermal-cryo yield test passed -- 99.4% frame integrity!",
        s3_beats: [
            "Stage 4: Live-Fire lethality audit. Terminate the target unit.",
            "Clean ballistic solution. Zero wasted motion.",
            "Clinical annihilation. That output justifies an immediate acquisition contract."
        ],
        s3_off: "SATO: Target neutralized in 1.4 seconds. Recording telemetry for the Board.",
        verdict_s: "An apex asset. Apex Zaibatsu demands exclusive production rights.",
        verdict_a: "Favorable cost-to-lethality ratio. The Board ratifies acquisition.",
        verdict_b: "Viable mid-tier deterrent. Approved for subsidiary security forces."
    }
};

resolve_trial_mech_sprite = function(_base_spr, _candidates) {
    if (!sprite_exists(_base_spr)) return _base_spr;
    var _is_sd_pmc = scr_is_sd_pmc_lineage_sprite(_base_spr);
    if (_is_sd_pmc) {
        _base_spr = scr_get_sd_pmc_idle_base_sprite(_base_spr);
    }
    var _bn = sprite_get_name(_base_spr);
    if (string_copy(_bn, max(1, string_length(_bn) - 4), 5) == "_idle") {
        _bn = string_copy(_bn, 1, string_length(_bn) - 5);
    }
    for (var i = 0; i < array_length(_candidates); i++) {
        var _cand_suf = _candidates[i];
        // A-218: Hold B-027 SD PMC base idle for un-upgraded B-028 poses (_boost, _walk, _hit_kinetic, _hit)
        if (_is_sd_pmc && (_cand_suf == "_boost" || _cand_suf == "_walk" || _cand_suf == "_hit_kinetic" || _cand_suf == "_hit")) {
            continue;
        }
        var _idx = asset_get_index(_bn + _cand_suf);
        if (_idx != -1 && sprite_exists(_idx)) return _idx;
    }
    return _base_spr;
};

trial_showcase = {
    active: false,
    stage: 0, // 0=Armor Ballistic, 1=Speed Sprint, 2=Durability Stress, 3=Auto-Combat Live Fire, 4=Final Verdict
    timer: 0,
    stage_len: 175,
    hitstop: 0,
    hit_flash: 0,
    tank_fire_timer: 0,
    mech_fire_timer: 0,
    faction_id: "faction_a",
    faction_name: "TERRAN COALITION",
    venue_title: "FORTRESS GRANITE - BALLISTIC RANGE 04",
    range_tag: "LUNA-SOUTH 120MM SABOT CORRIDOR",
    desig_prefix: "TC-01",
    retiring_unit: "GHA-07 IRONCLAD",
    observer_name: "GEN. GREGORY BRIGGS",
    observer_spr: spr_portrait_briggs,
    officer_name: "MAJ. VANCE [ORDNANCE]",
    accent_col: make_color_rgb(110, 185, 255),
    opfor_tank_spr: spr_veh_terran_mammoth_idle,
    opfor_tank_fire_spr: spr_veh_terran_mammoth_fire,
    opfor_air_spr: spr_veh_terran_skyhammer_idle,
    tank_label: "T-720 MAMMOTH BATTERY",
    air_label: "SKYHAMMER ASSAULT WING",
    drone_label: "GHA-07 ARMORED HULK",
    mech_name: "Prototype MS",
    mech_grade: "A",
    mech_spr: spr_ms_pmc_aegis_visor,
    mech_boost_spr: spr_ms_pmc_aegis_visor,
    mech_fire_spr: spr_ms_pmc_aegis_visor,
    mech_hit_spr: spr_ms_pmc_aegis_visor,
    mech_col: c_white,
    rival_col: c_white,
    alloy_name: "Vanguard Composite",
    final_hull: 850,
    final_spd: 62,
    final_dmg: 140,
    final_ap: 8,
    final_acc: 90,
    score_armor: 85,
    score_speed: 82,
    score_durab: 88,
    score_combat: 90,
    final_score: 86,
    rival_name: "GHA-07 IRONCLAD",
    rival_corp: "Vanguard Heavy Ind.",
    rival_spr: spr_veh_terran_mammoth_idle,
    rival_alloy_id: "",
    rival_quality_grade: "",
    rival_weapons: [],
    rival_part_composition: undefined,
    rival_is_player_custom: false,
    rival_is_conv: true,
    rival_trash_talk: "A walking tin can will never replace 80 tons of Mammoth steel!",
    rival_score: 78,
    rival_s_arm: 82,
    rival_s_spd: 62,
    rival_s_dur: 80,
    rival_s_cmb: 76,
    won_flyoff: true,
    is_block_upgrade: false,
    pedigree_bonus: 0,
    is_starter_frame: false,
    exclusive_faction_id: "",
    exclusivity_turns_left: 0,
    source_mech_id: "",
    source_blueprint_id: "",
    alloy_id: "alloy_vanguard_comp",
    power_output: 14,
    alloy_accent_idx: 0,
    tier_crest_idx: 1,
    weapon_overlay_primary: "",
    weapon_overlay_secondary: "",
    trial_result: undefined,
    intended_role: "MASS PRODUCTION CONTRACT",
    order_mode: "MASS_PROD",
    order_qty: 12,
    units_per_turn: 3,
    bay_slots_needed: 1,
    schedule_label: "3/turn (12 units, 4T)",
    upfront_cr: 120000,
    per_unit_cr: 42000,
    license_lump_sum_cr: 185000,
    reaction_message: "Competitive evaluation complete.",
    test_pilot_idx: 0,
    test_pilot_name: "Player",
    test_pilot_rank: "REGULAR",
    test_pilot_bonus: 2,
    test_pilot_callsign: "IRON-01",
    pilot_xp_awarded: false,
    blowout_active: false,
    corp_mod_id: "",
    corp_player_edge: 0,
    corp_rival_edge: 0,
    corp_board_veto: 0,
    spy_fac_id: "faction_b",
    spy_fac_name: "OUTER COLONY LEAGUE",
    spy_name: "ADM. HELMUT ZHAO",
    spy_spr: spr_portrait_zhao,
    spy_offer_pay: 150000,
    spy_offer_royalty: 16800,
    doctrine_tag: "ARMOR & SIEGE WEIGHTED",
    offer_pay: 120000,
    offer_royalty: 14000,
    open_pay: 78000,
    open_royalty: 9800,
    observer_bark: "",
    range_bark: "",
    deflection_pct: 100,
    live_spd: 0,
    shake: 0,
    flash: 0,
    shells: [],
    sparks: [],
    popups: [],
    rings: [],
    explosions: [],
    spark_fx: [],
    target_dead: false,
    crusher_press_frac: 0.0,
    crusher_shattered: false,
    thermal_cycle_temp: 25,
    verdict_timer: 0
};

start_military_trial_showcase = function(_fac_id, _sm) {
    if (!is_struct(_sm)) return false;
    var _sm_mech_id = string(variable_struct_get(_sm, "source_mech_id") ?? (variable_struct_get(_sm, "id") ?? ""));
    var _sm_bp_id = string(variable_struct_get(_sm, "source_blueprint_id") ?? (variable_struct_get(_sm, "blueprint_id") ?? ""));
    if ((variable_struct_get(_sm, "is_starter_frame") ?? false) || _sm_mech_id == "ms_salvager_starter_01") {
        show_toast("Starter frame excluded from Faction Trials - forge a new bespoke suit.", c_red);
        scr_audio_play_ui("cancel");
        return false;
    }
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "is_suit_locked_for_faction") && obj_GameManager.is_suit_locked_for_faction(_sm, _fac_id)) {
        var _lk_f = string_upper(string(variable_struct_get(_sm, "exclusive_faction_id") ?? ""));
        var _lk_t = variable_struct_get(_sm, "exclusivity_turns_left") ?? 0;
        show_toast("LOCKED: " + _lk_f + " EXCLUSIVITY (" + string(_lk_t) + " TURNS LEFT)", c_red);
        scr_audio_play_ui("cancel");
        return false;
    }
    var _fn = "TERRAN COALITION";
    var _on = "GEN. GREGORY BRIGGS";
    var _os = spr_portrait_briggs;
    var _ac = make_color_rgb(110, 185, 255);
    var _tk = spr_veh_terran_mammoth_idle;
    var _tkf = spr_veh_terran_mammoth_fire;
    var _ar = spr_veh_terran_skyhammer_idle;
    if (_fac_id == "faction_b") {
        _fn = "OUTER COLONY LEAGUE"; _on = "ADM. HELMUT ZHAO"; _os = spr_portrait_zhao;
        _ac = make_color_rgb(100, 235, 195); _tk = spr_veh_colony_stiletto_idle; _tkf = spr_veh_colony_stiletto_fire; _ar = spr_veh_colony_gunship_idle;
    } else if (_fac_id == "faction_c") {
        _fn = "IRON SYNDICATE"; _on = "WARLORD JAX VEX"; _os = spr_portrait_jackal;
        _ac = make_color_rgb(255, 175, 65);
    } else if (_fac_id == "faction_d") {
        _fn = "APEX ZAIBATSU"; _on = "DIR. KURODA"; _os = spr_portrait_kuroda;
        _ac = make_color_rgb(205, 155, 255); _tk = spr_veh_zaibatsu_kurogane_idle; _tkf = spr_veh_zaibatsu_kurogane_fire; _ar = spr_veh_zaibatsu_rotor_idle;
    } else if (_fac_id == "faction_e") {
        _fn = "SIDEREAL SOVEREIGN LEAGUE"; _on = "ARCHON SOREN KAELEN"; _os = spr_portrait_sorren;
        _ac = make_color_rgb(130, 150, 255);
    } else if (_fac_id == "faction_f") {
        _fn = "RED MARS / THARSIS"; _on = "CONSENSUS NODE 0"; _os = spr_portrait_node0;
        _ac = make_color_rgb(255, 95, 85);
    }
    var _ft = variable_struct_exists(trial_faction_theater, _fac_id) ? variable_struct_get(trial_faction_theater, _fac_id) : trial_faction_theater.faction_a;

    var _fh = variable_struct_get(_sm, "final_hull") ?? 800;
    var _fs = variable_struct_get(_sm, "final_spd") ?? 60;
    var _fd = variable_struct_get(_sm, "final_dmg") ?? 120;
    var _fa = variable_struct_get(_sm, "final_ap") ?? 8;
    var _facc = variable_struct_get(_sm, "final_acc") ?? 88;
    var _ped_pts = clamp(variable_struct_get(_sm, "pedigree_bonus") ?? 0, 0, 10);
    var _gr = string(variable_struct_get(_sm, "grade") ?? "A");
    var _gb = (_gr == "S") ? 12 : ((_gr == "A") ? 7 : ((_gr == "B") ? 2 : -4));

    // Realistic per-category scores (no automatic 100/100 sweep on starter gear!)
    var _s_arm = clamp(28 + floor(_fh / 16.5) + _gb, 25, 100);
    var _s_spd = clamp(24 + floor(_fs * 0.92) + _gb, 25, 100);
    var _s_dur = clamp(30 + floor(_fh / 21.0) + (_fa * 2) + _gb, 25, 100);
    var _s_cmb = clamp(26 + floor(_fd * 0.36) + floor((_facc - 80) * 0.6) + _gb, 25, 100);

    // Custom Synthesized Alloy Traits directly boost Military Adoption Trial performance!
    var _sm_aid = string(variable_struct_get(_sm, "alloy_id") ?? "");
    if (_sm_aid != "" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "alloy_catalog") && variable_struct_exists(obj_GameManager.alloy_catalog, _sm_aid)) {
        var _t_ac = variable_struct_get(obj_GameManager.alloy_catalog, _sm_aid);
        var _t_tr = (variable_struct_exists(_t_ac, "traits") && is_array(_t_ac.traits)) ? _t_ac.traits : [];
        for (var _tti = 0; _tti < array_length(_t_tr); _tti++) {
            if (_t_tr[_tti] == "KINETIC_RICOCHET") _s_arm = clamp(_s_arm + 10, 25, 100);
            else if (_t_tr[_tti] == "FEATHERWEIGHT_VERNIER") _s_spd = clamp(_s_spd + 10, 25, 100);
            else if (_t_tr[_tti] == "BEAM_AMPLIFIER") _s_cmb = clamp(_s_cmb + 10, 25, 100);
            else if (_t_tr[_tti] == "THERMAL_SINK") _s_dur = clamp(_s_dur + 10, 25, 100);
            else if (_t_tr[_tti] == "STEALTH_RAM") { _s_spd = clamp(_s_spd + 6, 25, 100); _s_dur = clamp(_s_dur + 6, 25, 100); }
        }
    }

    // Era-Accurate Competitor Platform Progression:
    // Conventional War Machines ONLY until the faction unlocks Mobile Suits (Era >= 2, RE >= 100, or deployed)!
    var _cur_era = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "timeline_era")) ? obj_GameManager.timeline_era : 0;
    var _fac_re_prog = 0;
    var _fac_mp_dep = false;
    if (instance_exists(obj_FactionManager)) {
        if (variable_instance_exists(obj_FactionManager, "reverse_eng_progress") && variable_struct_exists(obj_FactionManager.reverse_eng_progress, _fac_id)) {
            _fac_re_prog = variable_struct_get(obj_FactionManager.reverse_eng_progress, _fac_id);
        }
        if (variable_instance_exists(obj_FactionManager, "mass_production_contracts") && variable_struct_exists(obj_FactionManager.mass_production_contracts, _fac_id)) {
            var _f_mpc = variable_struct_get(obj_FactionManager.mass_production_contracts, _fac_id);
            _fac_mp_dep = (is_struct(_f_mpc) && (variable_struct_get(_f_mpc, "replaced") == true));
        }
    }
    var _ms_race_live = (_cur_era >= 2 || _fac_re_prog >= 100 || _fac_mp_dep);

    // Soft-Weighted Faction Procurement Doctrines & Head-to-Head Competitor Platform
    var _w_arm = 0.40; var _w_spd = 0.10; var _w_dur = 0.20; var _w_cmb = 0.30;
    var _doc_tag = "TERRAN DOCTRINE: ARMOR (40%) + FIREPOWER (30%)";
    var _riv_name = "T-720 MAMMOTH TANK"; var _riv_corp = "Vanguard Heavy Ind.";
    var _riv_spr = spr_veh_terran_mammoth_idle;
    var _riv_conv = !_ms_race_live;
    var _riv_trash = "\"A bipedal walking coffin will never replace 80 tons of Mammoth tank steel!\"";
    var _rs_arm = 76; var _rs_spd = 42; var _rs_dur = 72; var _rs_cmb = 68;
    if (_ms_race_live) {
        _riv_name = (_cur_era >= 2) ? "TH-C02 CENTURION MS" : "GHA-07 IRONCLAD MS";
        _riv_spr  = (_cur_era >= 2) ? spr_ms_centurion_idle : spr_ms_ironclad_idle;
        _riv_trash = (_cur_era >= 2) ? "\"Our Centurion already crushed your old blueprints -- let's settle this!\"" : "\"We reverse-engineered your bipedal trick. Our Ironclad beats it on price AND armor!\"";
        _rs_arm = (_cur_era >= 2) ? 88 : 82; _rs_spd = (_cur_era >= 2) ? 68 : 62; _rs_dur = (_cur_era >= 2) ? 85 : 80; _rs_cmb = (_cur_era >= 2) ? 82 : 76;
    }

    if (_fac_id == "faction_b") {
        _w_arm = 0.15; _w_spd = 0.40; _w_dur = 0.25; _w_cmb = 0.20;
        _doc_tag = "COLONY DOCTRINE: VERNIER SPEED (40%) + ENDURANCE (25%)";
        _riv_corp = "Aether Orbital Dynamics";
        if (!_ms_race_live) {
            _riv_name = "V-88 VALKYRIE GUNSHIP"; _riv_spr = spr_veh_colony_gunship_idle;
            _riv_trash = "\"Legs in zero-G? Ridiculous! Our Valkyrie gunship will fly circles around that scrap!\"";
            _rs_arm = 54; _rs_spd = 78; _rs_dur = 64; _rs_cmb = 68;
        } else {
            _riv_name = (_cur_era >= 2) ? "AET-02 AETHER CUSTOM" : "AET-01 AETHER MS";
            _riv_spr  = spr_ms_aether_idle;
            _riv_trash = "\"Aether Orbital Dynamics owns zero-G mobility. Watch our thruster arrays humiliate you!\"";
            _rs_arm = (_cur_era >= 2) ? 70 : 64; _rs_spd = (_cur_era >= 2) ? 88 : 84; _rs_dur = (_cur_era >= 2) ? 82 : 76; _rs_cmb = (_cur_era >= 2) ? 80 : 74;
        }
    } else if (_fac_id == "faction_c") {
        _w_arm = 0.25; _w_spd = 0.25; _w_dur = 0.15; _w_cmb = 0.35;
        _doc_tag = "SYNDICATE DOCTRINE: FIREPOWER (35%) + ARMOR (25%)";
        _riv_corp = "Rust Belt Cartel Works";
        if (!_ms_race_live) {
            _riv_name = "SCRAP STRIKE BOMBER"; _riv_spr = spr_veh_syndicate_bomber_idle;
            _riv_trash = "\"Our strike bombers burn mercenaries out of orbit for half the price!\"";
            _rs_arm = 59; _rs_spd = 58; _rs_dur = 62; _rs_cmb = 66;
        } else {
            _riv_name = (_cur_era >= 2) ? "RS-G04 GORGON BREACHER" : "SCR-12 HYENA MS";
            _riv_spr  = (_cur_era >= 2) ? spr_ms_gorgon_idle : spr_ms_hyena_idle;
            _riv_trash = "\"Syndicate frames hit hard and bleed cheap. Beat this!\"";
            _rs_arm = (_cur_era >= 2) ? 80 : 72; _rs_spd = (_cur_era >= 2) ? 74 : 66; _rs_dur = (_cur_era >= 2) ? 76 : 68; _rs_cmb = (_cur_era >= 2) ? 84 : 76;
        }
    } else if (_fac_id == "faction_e") {
        _w_arm = 0.10; _w_spd = 0.40; _w_dur = 0.30; _w_cmb = 0.20;
        _doc_tag = "SIDEREAL DOCTRINE: INTERCEPT SPEED (40%) + ENDURANCE (30%)";
        _riv_corp = "Sidereal Aerospace Consortium";
        if (!_ms_race_live) {
            _riv_name = "SIDEREAL INTERCEPTOR WING"; _riv_spr = spr_veh_colony_dart_idle;
            _riv_trash = "\"Mach-12 orbital interceptors leave heavy bipedal armor in the dust!\"";
            _rs_arm = 56; _rs_spd = 82; _rs_dur = 68; _rs_cmb = 70;
        } else {
            _riv_name = "AST-01 CHARIOT MS"; _riv_spr = spr_ms_aether_idle;
            _riv_trash = "\"Sidereal sovereign doctrine demands precision zero-G superiority!\"";
            _rs_arm = 74; _rs_spd = 88; _rs_dur = 80; _rs_cmb = 82;
        }
    } else if (_fac_id == "faction_d") {
        _w_arm = 0.16; _w_spd = 0.24; _w_dur = 0.22; _w_cmb = 0.38;
        _doc_tag = "ZAIBATSU DOCTRINE: PRECISION FIREPOWER (38%) + SPEED (24%)";
        _riv_corp = "Hatsune Heavy Tech";
        if (!_ms_race_live) {
            _riv_name = "KUROGANE CYBER-TANK"; _riv_spr = spr_veh_zaibatsu_kurogane_idle;
            _riv_trash = "\"Autonomous treads outperform fragile bipedal actuators by 41.2%. Save your credits.\"";
            _rs_arm = 72; _rs_spd = 56; _rs_dur = 70; _rs_cmb = 74;
        } else {
            _riv_name = (_cur_era >= 2) ? "ZAI-05 MURAMASA KAI" : "ZAI-03 MURAMASA MS";
            _riv_spr  = spr_ms_muramasa_idle;
            _riv_trash = "\"Hatsune Heavy Tech perfected your concept. Our Muramasa will slice your bid in half.\"";
            _rs_arm = (_cur_era >= 2) ? 78 : 72; _rs_spd = (_cur_era >= 2) ? 86 : 80; _rs_dur = (_cur_era >= 2) ? 82 : 76; _rs_cmb = (_cur_era >= 2) ? 89 : 84;
        }
    }

    // Block II / Block III Modernization Scaling only in Era 1+ (Era 0 keeps conventional incumbents!)
    var _is_blk_upg = false;
    var _blk_bump = 0;
    var _riv_col = c_white;
    var _riv_alloy = "";
    var _riv_qgrade = "";
    var _riv_wpns = [];
    var _riv_pcomp = undefined;
    var _riv_is_pc = false;
    var _riv_wov_p = "";
    var _riv_wov_s = "";
    var _riv_acc_i = undefined;
    var _riv_cr_i  = undefined;
    if (_cur_era >= 1 && instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "mass_production_contracts") && variable_struct_exists(obj_FactionManager.mass_production_contracts, _fac_id)) {
        var _cur_mpc = variable_struct_get(obj_FactionManager.mass_production_contracts, _fac_id);
        if (_cur_mpc.replaced) {
            _is_blk_upg = true;
            var _cur_blk = variable_struct_get(_cur_mpc, "block_level") ?? 1;
            _blk_bump = 5 * _cur_blk;
            _riv_name = string(_cur_mpc.replacement_name) + " (BLK-" + string(_cur_blk) + ")";
            _riv_corp = string(_fn) + " Arsenal Line";
            _riv_conv = false;
            var _inc_spr = variable_struct_get(_cur_mpc, "exported_sprite_asset") ?? (variable_struct_get(_cur_mpc, "replacement_sprite_asset") ?? (variable_struct_get(_cur_mpc, "sprite_asset") ?? -1));
            if (_inc_spr != -1 && sprite_exists(_inc_spr)) _riv_spr = _inc_spr;
            _riv_col = variable_struct_get(_cur_mpc, "exported_livery_col") ?? scr_faction_get_livery_color(_fac_id);
            _riv_alloy = string(variable_struct_get(_cur_mpc, "exported_alloy_id") ?? (variable_struct_get(_cur_mpc, "alloy_id") ?? ""));
            _riv_qgrade = string(variable_struct_get(_cur_mpc, "exported_quality_grade") ?? (variable_struct_get(_cur_mpc, "exported_grade") ?? ""));
            _riv_wpns = variable_struct_get(_cur_mpc, "exported_weapons") ?? (variable_struct_get(_cur_mpc, "weapons") ?? []);
            _riv_pcomp = variable_struct_get(_cur_mpc, "exported_part_composition") ?? variable_struct_get(_cur_mpc, "part_composition");
            _riv_is_pc = ((variable_struct_get(_cur_mpc, "is_player_custom") == true) || (_riv_alloy != "") || is_struct(_riv_pcomp));
            _riv_wov_p = string(variable_struct_get(_cur_mpc, "weapon_overlay_primary") ?? "");
            _riv_wov_s = string(variable_struct_get(_cur_mpc, "weapon_overlay_secondary") ?? "");
            _riv_acc_i = variable_struct_get(_cur_mpc, "alloy_accent_idx");
            _riv_cr_i  = variable_struct_get(_cur_mpc, "tier_crest_idx");
            _riv_trash = "\"Show us this Block-" + string(_cur_blk + 1) + " upgrade actually beats our current " + string(_cur_mpc.replacement_name) + "!\"";
        }
    }

    // Auto-select highest-ranked active PMC Test Pilot for Showmanship Bonus
    var _best_pidx = 0; var _best_pbonus = 0; var _best_pname = "PMC Test Pilot"; var _best_prank = "REGULAR"; var _best_pcs = "TEST-01";
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
        var _rp_list = obj_GameManager.facilities.roster_pilots;
        for (var _pi = 0; _pi < array_length(_rp_list); _pi++) {
            var _pp = _rp_list[_pi];
            if ((variable_struct_get(_pp, "status") ?? "ACTIVE") != "ACTIVE") continue;
            var _rk = string_upper(string(variable_struct_get(_pp, "rank") ?? "REGULAR"));
            var _pb = (_rk == "ACE") ? 8 : ((_rk == "ELITE") ? 6 : ((_rk == "VETERAN") ? 4 : ((_rk == "REGULAR") ? 2 : 0)));
            if (_pb >= _best_pbonus || _pi == 0) {
                _best_pidx = _pi; _best_pbonus = _pb;
                _best_pname = string(variable_struct_get(_pp, "name") ?? "PMC Pilot");
                _best_prank = _rk;
                _best_pcs = string(variable_struct_get(_pp, "callsign") ?? "IRON-01");
            }
        }
    }

    var _corp_tmods = { corp_id: "", player_edge_pts: 0.0, rival_edge_pts: 0.0, board_veto_pts: 0.0, corp_eliminated: false };
    if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "get_trial_corporate_modifiers")) {
        _corp_tmods = obj_FactionManager.get_trial_corporate_modifiers(_fac_id);
    }
    var _farmor = variable_struct_get(_sm, "armor_rating") ?? _fh;
    var _fmass  = variable_struct_get(_sm, "total_mass") ?? (variable_struct_get(_sm, "weight_tonnes") ?? 86);
    var _fnet   = variable_struct_get(_sm, "net_power") ?? (variable_struct_get(_sm, "power_output") ?? 18);
    var _role_eval = scr_score_mech_for_faction({
        armor_rating: _farmor,
        boost_speed: _fs,
        net_power: _fnet,
        total_mass: _fmass,
        final_dmg: _fd
    }, _fac_id);
    var _riv_tot = clamp(round(_rs_arm * _w_arm + _rs_spd * _w_spd + _rs_dur * _w_dur + _rs_cmb * _w_cmb) + _blk_bump + round(_corp_tmods.rival_edge_pts - _corp_tmods.board_veto_pts), 35, 98);
    var _base_tot = clamp(round(_s_arm * _w_arm + _s_spd * _w_spd + _s_dur * _w_dur + _s_cmb * _w_cmb) + _ped_pts + round(_corp_tmods.player_edge_pts) + round(_role_eval.mass_efficiency_delta + _role_eval.role_synergy_bonus), 25, 100);
    var _tot_s = clamp(_base_tot + _best_pbonus, 25, 100);
    var _won_fly = (_tot_s >= _riv_tot);

    // Blowout Bidding War Spy Setup (if player crushes competitor by >= +15 pts!)
    var _spy_fid = (_fac_id == "faction_a") ? "faction_b" : "faction_a";
    var _spy_fname = (_spy_fid == "faction_b") ? "OUTER COLONY LEAGUE" : "TERRAN COALITION";
    var _spy_nm = (_spy_fid == "faction_b") ? "ADM. HELMUT ZHAO" : "GEN. GREGORY BRIGGS";
    var _spy_sp = (_spy_fid == "faction_b") ? spr_portrait_zhao : spr_portrait_briggs;

    var _base_spr = variable_struct_get(_sm, "mech_spr") ?? spr_ms_pmc_aegis_visor;
    var _m_name = string(variable_struct_get(_sm, "mech_name") ?? "Prototype MS");
    // Strip trailing [S]/[A]/[B]/[C] if already baked into mech_name to prevent "[S] [S-TIER]" duplication
    if (string_length(_m_name) > 4 && string_char_at(_m_name, string_length(_m_name)) == "]" && string_char_at(_m_name, string_length(_m_name) - 2) == "[") {
        _m_name = string_trim(string_copy(_m_name, 1, string_length(_m_name) - 3));
    }

    trial_showcase.active = true;
    trial_showcase.stage = -1; // Start on Pre-Trial VS Lineup & Test Pilot Picker Card!
    trial_showcase.timer = 0;
    trial_showcase.hitstop = 0;
    trial_showcase.hit_flash = 0;
    trial_showcase.tank_fire_timer = 0;
    trial_showcase.mech_fire_timer = 0;
    trial_showcase.faction_id = _fac_id;
    trial_showcase.faction_name = _fn;
    trial_showcase.venue_title = _ft.venue_title;
    trial_showcase.range_tag = _ft.range_tag;
    trial_showcase.desig_prefix = _ft.desig_prefix;
    trial_showcase.retiring_unit = _ft.retiring_unit;
    trial_showcase.observer_name = _on;
    trial_showcase.observer_spr = _os;
    trial_showcase.officer_name = _ft.officer_name;
    trial_showcase.accent_col = _ac;
    trial_showcase.opfor_tank_spr = _tk;
    trial_showcase.opfor_tank_fire_spr = _tkf;
    trial_showcase.opfor_air_spr = _ar;
    trial_showcase.tank_label = _ft.tank_label;
    trial_showcase.air_label = _ft.air_label;
    trial_showcase.drone_label = _ft.drone_label;
    trial_showcase.mech_name = _m_name;
    trial_showcase.mech_grade = _gr;
    trial_showcase.mech_spr = _base_spr;
    trial_showcase.mech_boost_spr = resolve_trial_mech_sprite(_base_spr, ["_boost", "_walk"]);
    trial_showcase.mech_fire_spr  = resolve_trial_mech_sprite(_base_spr, ["_fire_rifle", "_fire_beam", "_fire_cannon", "_fire"]);
    trial_showcase.mech_hit_spr   = resolve_trial_mech_sprite(_base_spr, ["_hit_kinetic", "_hit"]);
    var _ts_mcol = variable_struct_get(_sm, "mech_col") ?? -1;
    if (_ts_mcol == -1 || _ts_mcol == c_white) _ts_mcol = scr_get_alloy_procedural_color((_sm_aid != "") ? _sm_aid : "alloy_vanguard_comp");
    trial_showcase.mech_col = _ts_mcol;
    trial_showcase.alloy_id = (_sm_aid != "") ? _sm_aid : "alloy_vanguard_comp";
    trial_showcase.quality_grade = _gr;
    trial_showcase.weapons = variable_struct_get(_sm, "weapons") ?? [];
    trial_showcase.part_composition = variable_struct_get(_sm, "part_composition");
    trial_showcase.weapon_overlay_primary = string(variable_struct_get(_sm, "weapon_overlay_primary") ?? "");
    trial_showcase.weapon_overlay_secondary = string(variable_struct_get(_sm, "weapon_overlay_secondary") ?? "");
    var _sm_acc_raw = variable_struct_get(_sm, "alloy_accent_idx");
    var _sm_cr_raw  = variable_struct_get(_sm, "tier_crest_idx");
    trial_showcase.alloy_accent_idx = is_numeric(_sm_acc_raw) ? _sm_acc_raw : scr_resolve_alloy_accent_index(trial_showcase.alloy_id);
    trial_showcase.tier_crest_idx = is_numeric(_sm_cr_raw) ? _sm_cr_raw : scr_resolve_quality_crest_index(_gr);
    trial_showcase.overlay_primary_offset = variable_struct_get(_sm, "overlay_primary_offset");
    trial_showcase.overlay_shield_offset = variable_struct_get(_sm, "overlay_shield_offset");
    trial_showcase.is_player_custom = true;
    trial_showcase.power_output = variable_struct_get(_sm, "power_output") ?? 14;
    trial_showcase.alloy_name = string(variable_struct_get(_sm, "alloy_name") ?? "Custom Alloy");
    trial_showcase.final_hull = _fh;
    trial_showcase.final_spd = _fs;
    trial_showcase.final_dmg = _fd;
    trial_showcase.final_ap = _fa;
    trial_showcase.final_acc = _facc;
    trial_showcase.score_armor = _s_arm;
    trial_showcase.score_speed = _s_spd;
    trial_showcase.score_durab = _s_dur;
    trial_showcase.score_combat = _s_cmb;
    trial_showcase.final_score = _tot_s;
    trial_showcase.rival_name = _riv_name;
    trial_showcase.rival_corp = _riv_corp;
    trial_showcase.rival_spr = _riv_spr;
    trial_showcase.rival_col = _riv_col;
    trial_showcase.rival_alloy_id = _riv_alloy;
    trial_showcase.rival_quality_grade = _riv_qgrade;
    trial_showcase.rival_weapons = _riv_wpns;
    trial_showcase.rival_part_composition = _riv_pcomp;
    trial_showcase.rival_is_player_custom = _riv_is_pc;
    trial_showcase.rival_weapon_overlay_primary = _riv_wov_p;
    trial_showcase.rival_weapon_overlay_secondary = _riv_wov_s;
    trial_showcase.rival_alloy_accent_idx = is_numeric(_riv_acc_i) ? _riv_acc_i : ((_riv_alloy != "") ? scr_resolve_alloy_accent_index(_riv_alloy) : undefined);
    trial_showcase.rival_tier_crest_idx = is_numeric(_riv_cr_i) ? _riv_cr_i : ((_riv_qgrade != "") ? scr_resolve_quality_crest_index(_riv_qgrade) : undefined);
    trial_showcase.rival_is_conv = _riv_conv;
    trial_showcase.rival_trash_talk = _riv_trash;
    trial_showcase.rival_score = _riv_tot;
    trial_showcase.rival_s_arm = clamp(_rs_arm + _blk_bump, 40, 96);
    trial_showcase.rival_s_spd = clamp(_rs_spd + _blk_bump, 40, 96);
    trial_showcase.rival_s_dur = clamp(_rs_dur + _blk_bump, 40, 96);
    trial_showcase.rival_s_cmb = clamp(_rs_cmb + _blk_bump, 40, 96);
    trial_showcase.won_flyoff = _won_fly;
    trial_showcase.is_block_upgrade = _is_blk_upg;
    trial_showcase.pedigree_bonus = _ped_pts;
    trial_showcase.base_score_no_pilot = _base_tot;
    trial_showcase.derived_role = _role_eval.role.label;
    var _cand_for_fm = {
        id: _sm_mech_id,
        blueprint_id: (_sm_bp_id != "") ? _sm_bp_id : ("bp_trial_" + string_lower(string_replace_all(_m_name, " ", "_"))),
        name: _m_name,
        alloy_id: (_sm_aid != "") ? _sm_aid : "alloy_vanguard_comp",
        armor_rating: _farmor,
        power_output: _fnet,
        total_mass: _fmass,
        speed: _fs,
        combat_rating: max(220, _tot_s * 6),
        quality_grade: _gr,
        locked_grade: _gr,
        cost_cr: variable_struct_get(_sm, "cost_cr") ?? 160000,
        is_starter_frame: false,
        exclusive_faction_id: string(variable_struct_get(_sm, "exclusive_faction_id") ?? ""),
        exclusivity_turns_left: variable_struct_get(_sm, "exclusivity_turns_left") ?? 0
    };
    var _fm_tr = (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "run_procurement_trial"))
        ? obj_FactionManager.run_procurement_trial(_fac_id, _cand_for_fm)
        : undefined;

    trial_showcase.is_starter_frame = false;
    trial_showcase.exclusive_faction_id = string(variable_struct_get(_sm, "exclusive_faction_id") ?? "");
    trial_showcase.exclusivity_turns_left = variable_struct_get(_sm, "exclusivity_turns_left") ?? 0;
    trial_showcase.source_mech_id = _sm_mech_id;
    trial_showcase.source_blueprint_id = _cand_for_fm.blueprint_id;
    trial_showcase.alloy_id = _cand_for_fm.alloy_id;
    trial_showcase.trial_result = _fm_tr;
    trial_showcase.intended_role = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "intended_role") ?? "MASS PRODUCTION CONTRACT") : "MASS PRODUCTION CONTRACT";
    trial_showcase.order_mode = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "order_mode") ?? "MASS_PROD") : "MASS_PROD";
    trial_showcase.order_qty = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "order_qty") ?? 12) : 12;
    trial_showcase.units_per_turn = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "units_per_turn") ?? 3) : 3;
    trial_showcase.bay_slots_needed = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "bay_slots_needed") ?? 1) : 1;
    trial_showcase.schedule_label = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "schedule_label") ?? "3/turn (12 units, 4T)") : "3/turn (12 units, 4T)";
    trial_showcase.upfront_cr = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "upfront_cr") ?? (65000 + _tot_s * 1150)) : (65000 + _tot_s * 1150);
    trial_showcase.per_unit_cr = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "per_unit_cr") ?? 42000) : 42000;
    trial_showcase.license_lump_sum_cr = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "license_lump_sum_cr") ?? floor(trial_showcase.upfront_cr * 1.45)) : floor((65000 + _tot_s * 1150) * 1.45);
    trial_showcase.reaction_message = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "reaction_message") ?? "Procurement board evaluation complete.") : "Procurement board evaluation complete.";

    trial_showcase.test_pilot_idx = _best_pidx;
    trial_showcase.test_pilot_name = _best_pname;
    trial_showcase.test_pilot_rank = _best_prank;
    trial_showcase.test_pilot_bonus = _best_pbonus;
    trial_showcase.test_pilot_callsign = _best_pcs;
    trial_showcase.pilot_xp_awarded = false;
    trial_showcase.doctrine_tag = _doc_tag;
    trial_showcase.offer_pay = trial_showcase.upfront_cr;
    trial_showcase.offer_royalty = is_struct(_fm_tr) ? (variable_struct_get(_fm_tr, "royalty_per_turn") ?? (6500 + _tot_s * 120)) : (6500 + _tot_s * 120);
    trial_showcase.open_pay = trial_showcase.license_lump_sum_cr;
    trial_showcase.open_royalty = floor(trial_showcase.offer_royalty * 0.70);
    trial_showcase.blowout_active = (_won_fly && (_tot_s >= _riv_tot + 15));
    trial_showcase.corp_mod_id = _corp_tmods.corp_id;
    trial_showcase.corp_player_edge = round(_corp_tmods.player_edge_pts);
    trial_showcase.corp_rival_edge = round(_corp_tmods.rival_edge_pts);
    trial_showcase.corp_board_veto = round(_corp_tmods.board_veto_pts);
    trial_showcase.spy_fac_id = _spy_fid;
    trial_showcase.spy_fac_name = _spy_fname;
    trial_showcase.spy_name = _spy_nm;
    trial_showcase.spy_spr = _spy_sp;
    trial_showcase.spy_offer_pay = floor(trial_showcase.offer_pay * 1.25);
    trial_showcase.spy_offer_royalty = floor(trial_showcase.offer_royalty * 1.20);
    trial_showcase.observer_bark = _ft.s0_obs_hit[0];
    trial_showcase.range_bark = _ft.officer_name + ": Range hot! Live 120mm sabot loaded on target!";
    trial_showcase.deflection_pct = 100;
    trial_showcase.live_spd = 0;
    trial_showcase.shake = 0;
    trial_showcase.flash = 0;
    trial_showcase.shells = [];
    trial_showcase.sparks = [];
    trial_showcase.popups = [];
    trial_showcase.rings = [];
    trial_showcase.explosions = [];
    trial_showcase.spark_fx = [];
    trial_showcase.target_dead = false;
    trial_showcase.crusher_press_frac = 0.0;
    trial_showcase.crusher_shattered = false;
    trial_showcase.thermal_cycle_temp = 25;
    trial_showcase.verdict_timer = 0;
    scr_audio_play_sfx(snd_mech_servo, 0.9, 0.05);
    scr_audio_play_location_bgm("trial");
    return true;
};

update_military_trial_showcase = function() {
    if (!trial_showcase.active) return;
    var _ts = trial_showcase;
    var _ft = variable_struct_exists(trial_faction_theater, _ts.faction_id) ? variable_struct_get(trial_faction_theater, _ts.faction_id) : trial_faction_theater.faction_a;

    _ts.shake = max(0, _ts.shake - 0.65);
    _ts.flash = max(0, _ts.flash - 0.05);
    if (_ts.hit_flash > 0) _ts.hit_flash--;
    if (_ts.tank_fire_timer > 0) _ts.tank_fire_timer--;
    if (_ts.mech_fire_timer > 0) _ts.mech_fire_timer--;

    // 4-frame impact hitstop (freezes stage motion briefly for visceral punch!)
    if (_ts.hitstop > 0) {
        _ts.hitstop--;
        return;
    }

    // Update flying sparks, popups, shells, rings, animated spark_fx & chain explosions
    for (var i = array_length(_ts.sparks) - 1; i >= 0; i--) {
        var _p = _ts.sparks[i];
        _p.x += _p.vx; _p.y += _p.vy; _p.vy += 0.25; _p.life--;
        if (_p.life <= 0) array_delete(_ts.sparks, i, 1);
    }
    for (var i = array_length(_ts.popups) - 1; i >= 0; i--) {
        var _pp = _ts.popups[i];
        _pp.y -= 0.7; _pp.life--;
        if (_pp.life <= 0) array_delete(_ts.popups, i, 1);
    }
    for (var i = array_length(_ts.shells) - 1; i >= 0; i--) {
        var _sh = _ts.shells[i];
        _sh.x += _sh.vx; _sh.y += _sh.vy;
        if (_sh.ricochet) {
            _sh.vy += 0.35;
            _sh.ang += _sh.vang;
        }
        _sh.life--;
        if (_sh.life <= 0) array_delete(_ts.shells, i, 1);
    }
    for (var i = array_length(_ts.rings) - 1; i >= 0; i--) {
        var _rg = _ts.rings[i];
        _rg.r += _rg.vr;
        _rg.alpha -= 0.04;
        if (_rg.alpha <= 0) array_delete(_ts.rings, i, 1);
    }
    for (var i = array_length(_ts.explosions) - 1; i >= 0; i--) {
        var _ex = _ts.explosions[i];
        _ex.age++;
        if (_ex.age >= 36) array_delete(_ts.explosions, i, 1);
    }
    for (var i = array_length(_ts.spark_fx) - 1; i >= 0; i--) {
        var _sf = _ts.spark_fx[i];
        _sf.age++;
        if (_sf.age >= 20) array_delete(_ts.spark_fx, i, 1);
    }

    if (_ts.stage < 0) return; // Stage -1: Pre-Trial VS Lineup Card waits for [LAUNCH LIVE TRIAL]!
    if (_ts.stage >= 4) {
        _ts.verdict_timer++;
        // Award +40 Pilot XP once on entering Verdict (zero fatigue!)
        if (!_ts.pilot_xp_awarded) {
            _ts.pilot_xp_awarded = true;
            if (instance_exists(obj_GameManager)) {
                if (variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                    var _rpl = obj_GameManager.facilities.roster_pilots;
                    if (_ts.test_pilot_idx >= 0 && _ts.test_pilot_idx < array_length(_rpl)) {
                        var _tp = _rpl[_ts.test_pilot_idx];
                        _tp.xp = (variable_struct_get(_tp, "xp") ?? 0) + 40;
                    }
                }
                // Step 4 Completion: Completing first Faction Adoption Trial finishes the 4-step guide
                if (variable_instance_exists(obj_GameManager, "tutorial_step") && obj_GameManager.tutorial_step == 4) {
                    obj_GameManager.has_completed_prologue = true;
                    obj_GameManager.advance_tutorial_step(5);
                }
            }
        }
        return;
    }

    // [SPACE] / [ENTER] fast-forwards to next showcase stage (only when top-most modal)
    if (!title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active() && (keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_enter))) {
        _ts.stage++;
        _ts.timer = 0;
        _ts.verdict_timer = 0;
        _ts.shells = [];
        _ts.explosions = [];
        _ts.rings = [];
        _ts.target_dead = false;
        _ts.crusher_press_frac = 0.0;
        _ts.crusher_shattered = false;
        _ts.thermal_cycle_temp = 25;
        scr_audio_play_ui("tab");
        if (_ts.stage == 4) {
            scr_audio_play_sfx(snd_discovery_fanfare, 0.95, 0.0);
            scr_audio_play_sfx(snd_ui_stamp, 0.9, 0.02);
        }
        return;
    }

    _ts.timer++;
    var _t = _ts.timer;
    var _can_ricochet = (_ts.final_hull >= 650 || _ts.mech_grade == "S" || _ts.mech_grade == "A");

    // STAGE 0: ARMOR BALLISTIC TRIAL (3 live 120mm tank shells -> 3-beat escalation!)
    if (_ts.stage == 0) {
        if (_t == 20 || _t == 68 || _t == 116) {
            _ts.tank_fire_timer = 18;
            scr_audio_play_sfx(snd_weapon_cannon_120mm, 0.95, 0.06);
            array_push(_ts.shells, { x: 830, y: 315, vx: -22, vy: 0, ricochet: false, ang: 0, vang: 0, col: make_color_rgb(255, 215, 70), life: 22 });
        }
        if (_t == 39 || _t == 87 || _t == 135) {
            var _bidx = (_t == 39) ? 0 : ((_t == 87) ? 1 : 2);
            _ts.hitstop = 4;
            _ts.hit_flash = 8;
            _ts.shake = _can_ricochet ? 8 : 14;
            _ts.flash = 0.24;
            scr_audio_play_sfx(_can_ricochet ? snd_impact_armor : snd_impact_penetrate, 1.0, 0.08);
            array_push(_ts.spark_fx, { x: 445, y: 315, age: 0, sc: 1.35 });
            if (_can_ricochet) {
                _ts.deflection_pct = 100;
                array_push(_ts.shells, { x: 445, y: 315, vx: random_range(9, 15), vy: random_range(-14, -9), ricochet: true, ang: 30, vang: 28, col: make_color_rgb(100, 245, 255), life: 34 });
                array_push(_ts.rings, { x: 445, y: 315, r: 10, vr: 6.5, alpha: 0.85, col: make_color_rgb(100, 245, 255), oval: 1.0 });
                array_push(_ts.popups, { txt: "* RICOCHET! 0 DMG! *", x: 430, y: 265, col: make_color_rgb(100, 245, 255), life: 48 });
                _ts.observer_bark = _ft.s0_obs_hit[_bidx];
                _ts.range_bark = _ft.s0_off_hit[_bidx];
            } else {
                _ts.deflection_pct = max(25, _ts.deflection_pct - 22);
                array_push(_ts.popups, { txt: "ARMOR DENT! -45", x: 430, y: 265, col: make_color_rgb(255, 130, 80), life: 48 });
                _ts.observer_bark = _ft.s0_obs_dent[_bidx];
                _ts.range_bark = _ft.officer_name + ": Structural dent logged -- cockpit pod intact.";
            }
            for (var s = 0; s < 12; s++) {
                array_push(_ts.sparks, { x: 445, y: 315, vx: random_range(-4, 10), vy: random_range(-9, 2), col: make_color_rgb(255, 235, 120), life: irandom_range(16, 28) });
            }
        }
    }
    // STAGE 1: HIGH-SPEED VERNIER SPRINT (Climbing Speedometer + Sonic Boom Overtake!)
    else if (_ts.stage == 1) {
        _ts.live_spd = floor(lerp(0, _ts.final_spd, clamp(_t / 85.0, 0, 1)));
        if (_t == 1) {
            scr_audio_play_sfx(snd_mech_boost, 1.0, 0.05);
            _ts.observer_bark = _ft.s1_beats[0];
            _ts.range_bark = _ft.officer_name + ": Vernier telemetry live -- clocking full-burn acceleration!";
        }
        if (_t == 42) {
            _ts.observer_bark = _ft.s1_beats[1];
            scr_audio_play_sfx(snd_mech_servo, 0.85, 0.10);
        }
        // Continuous vernier plasma/dust wake particles
        if (_t mod 4 == 0) {
            var _prog_s = clamp(_t / max(1, _ts.stage_len), 0, 1);
            var _fm_s = (_ts.final_spd >= 55) ? 1.38 : 0.96;
            var _mx_s = 178 + 110 + clamp(_prog_s * 660 * _fm_s, 0, 740);
            array_push(_ts.sparks, { x: _mx_s - 35, y: 328 + random_range(-16, 10), vx: random_range(-9, -4), vy: random_range(-1.5, 1.5), col: make_color_rgb(80, 235, 255), life: 16 });
        }
        if (_t == 78) {
            _ts.shake = 9;
            _ts.flash = 0.22;
            scr_audio_play_sfx(snd_mech_boost, 1.0, 0.14);
            var _fast_win = (_ts.final_spd >= 55);
            var _prog_o = clamp(_t / max(1, _ts.stage_len), 0, 1);
            var _mx_o = 178 + 110 + clamp(_prog_o * 660 * (_fast_win ? 1.38 : 0.96), 0, 740);
            if (_fast_win) {
                array_push(_ts.rings, { x: _mx_o, y: 350, r: 14, vr: 9.5, alpha: 0.95, col: make_color_rgb(90, 240, 255), oval: 0.55 });
            }
            array_push(_ts.popups, { txt: _fast_win ? ("* SONIC OVERDRIVE: " + string(_ts.final_spd) + " km/h! *") : ("CRUISE SPEED: " + string(_ts.final_spd) + " km/h"), x: 620, y: 245, col: make_color_rgb(80, 240, 255), life: 65 });
            _ts.observer_bark = _fast_win ? _ft.s1_beats[2] : "Solid heavy-armor ground pace -- steady maneuverability under load.";
            _ts.range_bark = _ft.s1_off;
        }
    }
    // STAGE 2: STRUCTURAL DURABILITY (650T Hydraulic Crusher & +850C/-180C Thermal-Cryo Stress Test!)
    else if (_ts.stage == 2) {
        var _is_sx_dur = (_ts.mech_grade == "S" || _ts.mech_grade == "X");
        if (_t == 1) {
            _ts.crusher_press_frac = 0.0;
            _ts.crusher_shattered = false;
            _ts.thermal_cycle_temp = 25;
            _ts.observer_bark = _ft.s2_beats[0];
            _ts.range_bark = _ft.officer_name + ": Engaging 650-ton Hydraulic Crusher & +850C/-180C Cryo-Thermal rig!";
            scr_audio_play_sfx(snd_mech_servo, 0.9, 0.05);
        }
        if (_t <= 48) {
            _ts.crusher_press_frac = clamp(_t / 46.0, 0, 1);
            _ts.thermal_cycle_temp = floor(lerp(25, 850, clamp(_t / 46.0, 0, 1)));
        }
        if (_t == 46) {
            _ts.shake = 10;
            _ts.hit_flash = 5;
            scr_audio_play_sfx(snd_impact_armor, 0.95, 0.06);
            array_push(_ts.spark_fx, { x: 448, y: 270, age: 0, sc: 1.15 });
            for (var s2a = 0; s2a < 8; s2a++) {
                array_push(_ts.sparks, { x: 448 + irandom_range(-24, 24), y: 270, vx: random_range(-7, 7), vy: random_range(-6, 2), col: make_color_rgb(255, 200, 80), life: 22 });
            }
        }
        if (_t == 54) {
            if (_is_sx_dur) {
                _ts.crusher_shattered = true;
                _ts.hitstop = 4;
                _ts.hit_flash = 8;
                _ts.shake = 16;
                _ts.flash = 0.28;
                scr_audio_play_sfx(snd_explosion_small, 0.95, 0.05);
                array_push(_ts.spark_fx, { x: 448, y: 266, age: 0, sc: 1.5 });
                array_push(_ts.rings, { x: 448, y: 266, r: 12, vr: 8.5, alpha: 0.90, col: make_color_rgb(255, 220, 75), oval: 1.2 });
                array_push(_ts.popups, { txt: "* 650T HYDRAULIC PISTON SHATTERED! *", x: 460, y: 296, col: make_color_rgb(255, 225, 75), life: 68 });
                for (var s2b = 0; s2b < 14; s2b++) {
                    array_push(_ts.sparks, { x: 448 + irandom_range(-32, 32), y: 266, vx: random_range(-10, 10), vy: random_range(-10, 2), col: (s2b mod 2 == 0) ? make_color_rgb(255, 225, 85) : make_color_rgb(100, 245, 255), life: irandom_range(18, 30) });
                }
            } else {
                _ts.shake = 8;
                _ts.hit_flash = 4;
                scr_audio_play_sfx(snd_impact_armor, 0.90, 0.08);
                array_push(_ts.spark_fx, { x: 448, y: 272, age: 0, sc: 1.0 });
                array_push(_ts.popups, { txt: "650T LOAD HELD! 0% BUCKLE", x: 460, y: 296, col: make_color_rgb(100, 245, 255), life: 56 });
            }
        }
        if (_t >= 64 && _t <= 104) {
            if (!_ts.crusher_shattered) {
                _ts.crusher_press_frac = max(0.0, 1.0 - ((_t - 64) / 36.0));
            }
            _ts.thermal_cycle_temp = floor(lerp(850, -180, clamp((_t - 64) / 32.0, 0, 1)));
        }
        if (_t == 68) {
            _ts.observer_bark = _ft.s2_beats[1];
            scr_audio_play_sfx(snd_mech_boost, 0.85, 0.14);
            array_push(_ts.popups, { txt: "CRYO FLASH SHOCK: -180C!", x: 460, y: 318, col: make_color_rgb(120, 235, 255), life: 52 });
        }
        if (_t == 116) {
            array_push(_ts.popups, { txt: "FRAME INTEGRITY: " + string(_ts.score_durab) + "% | CRYO-THERMAL PASS", x: 460, y: 306, col: c_lime, life: 65 });
            _ts.observer_bark = _ft.s2_beats[2];
            _ts.range_bark = _ft.s2_off;
        }
    }
    // STAGE 3: AUTOMATED LIVE-FIRE COMBAT SHOWCASE (Lock-on reticle + salvo + chain explosion!)
    else if (_ts.stage == 3) {
        if (_t == 1) {
            _ts.observer_bark = _ft.s3_beats[0];
            _ts.range_bark = _ft.officer_name + ": Acquiring live-fire telemetry lock on target drone...";
        }
        if (_t == 10 || _t == 20 || _t == 28) {
            scr_audio_play_ui("hover");
        }
        if (_t == 36 || _t == 54 || _t == 72) {
            _ts.mech_fire_timer = 14;
            scr_audio_play_weapon("rifle");
            array_push(_ts.shells, { x: 485, y: 305, vx: 26, vy: 0, ricochet: false, ang: 0, vang: 0, col: make_color_rgb(80, 240, 255), life: 16 });
            if (_t == 54) _ts.observer_bark = _ft.s3_beats[1];
        }
        if (_t == 86) {
            _ts.target_dead = true;
            _ts.hitstop = 4;
            _ts.shake = 18;
            _ts.flash = 0.45;
            scr_audio_duck_bgm(0.35, 35);
            scr_audio_play_sfx(snd_explosion_large, 1.0, 0.05);
            array_push(_ts.explosions, { x: 860, y: 315, age: 0, sc: 2.3 });
            array_push(_ts.rings, { x: 860, y: 315, r: 18, vr: 10.5, alpha: 0.95, col: make_color_rgb(255, 200, 75), oval: 1.0 });
            array_push(_ts.popups, { txt: "-" + string(_ts.final_dmg) + " DMG | TARGET VAPORIZED!", x: 850, y: 248, col: make_color_rgb(255, 220, 70), life: 75 });
            for (var s3 = 0; s3 < 20; s3++) array_push(_ts.sparks, { x: 860, y: 315, vx: random_range(-10, 10), vy: random_range(-11, 4), col: make_color_rgb(255, 160, 50), life: irandom_range(20, 38) });
            _ts.observer_bark = _ft.s3_beats[2];
            _ts.range_bark = _ft.s3_off;
        }
        if (_t == 94 || _t == 102) {
            _ts.shake = 10;
            scr_audio_play_sfx(snd_explosion_small, 0.9, 0.10);
            array_push(_ts.explosions, { x: 860 + irandom_range(-42, 42), y: 315 + irandom_range(-35, 25), age: 0, sc: 1.65 });
        }
    }

    if (_ts.timer >= _ts.stage_len) {
        _ts.stage++;
        _ts.timer = 0;
        _ts.verdict_timer = 0;
        _ts.shells = [];
        _ts.explosions = [];
        _ts.rings = [];
        _ts.crusher_press_frac = 0.0;
        _ts.crusher_shattered = false;
        _ts.thermal_cycle_temp = 25;
        if (_ts.stage == 4) {
            scr_audio_play_sfx(snd_discovery_fanfare, 0.95, 0.0);
            scr_audio_play_sfx(snd_ui_stamp, 0.9, 0.02);
        }
    }
};

refinery_refine_slag = function() {
    if (!instance_exists(obj_GameManager)) return;
    var _slag = obj_GameManager.get_raw_material("item_slag");
    if (_slag < 2) {
        show_toast("REFINERY: Need 2x Slag to recover +1 Tungsten.", c_orange);
        return;
    }
    obj_GameManager.add_raw_material("item_slag", -2);
    var _rec_qty = (refinery_method_idx >= 2) ? 2 : 1;
    obj_GameManager.add_raw_material("mat_tungsten", _rec_qty);
    scr_audio_play_ui("confirm");
    show_toast("REFINERY RECOVERY: 2x Slag -> +" + string(_rec_qty) + "x Tungsten!", c_lime);
};

// 6. Prototyping Minigames State (docs/03_prototyping_minigames.md)
active_minigame = 0; // 0 = Reactor Wave Tuning, 1 = Limb Stress Alignment, 2 = Thruster Calibration

// --- MINIGAME 0: Reactor Conduit Wave Tuning (Turn-Based) ---
wave_target_freq = 2.4;
wave_target_amp = 48.0;
wave_target_phase = 72.0;

slider_freq = 1.0;     // 0.5 to 4.0
slider_amp = 30.0;     // 15.0 to 75.0
slider_phase = 0.0;    // 0.0 to 360.0
dragging_slider = -1;  // 0: freq, 1: amp, 2: phase

reactor_alignment_pct = 0.0;
reactor_complete = false;
reactor_last_score = 0.0;
reactor_last_grade = "UNTESTED";

test_reactor_pulse = function() {
    reactor_alignment_pct = clamp(100.0 - (abs(slider_freq - wave_target_freq) * 32.0 + abs(slider_amp - wave_target_amp) * 1.1 + abs(slider_phase - wave_target_phase) * 0.32), 0.0, 100.0);
    reactor_last_score = reactor_alignment_pct;

    if (reactor_last_score >= 95.0) reactor_last_grade = "S";
    else if (reactor_last_score >= 85.0) reactor_last_grade = "A";
    else if (reactor_last_score >= 70.0) reactor_last_grade = "B";
    else if (reactor_last_score >= 50.0) reactor_last_grade = "C";
    else reactor_last_grade = "D";

    if (instance_exists(obj_BlueprintManager)) {
        var _r = obj_BlueprintManager.active_prototype_tuning.reactor;
        _r.score = reactor_last_score;
        _r.grade = reactor_last_grade;
        if (reactor_last_grade == "S") {
            _r.output_mult = 1.25; _r.heat_diss_mult = 1.35; _r.energy_dmg_mult = 1.20; _r.en_cap_mult = 1.30;
        } else if (reactor_last_grade == "A") {
            _r.output_mult = 1.15; _r.heat_diss_mult = 1.20; _r.energy_dmg_mult = 1.10; _r.en_cap_mult = 1.15;
        } else if (reactor_last_grade == "B") {
            _r.output_mult = 1.05; _r.heat_diss_mult = 1.10; _r.energy_dmg_mult = 1.05; _r.en_cap_mult = 1.05;
        } else if (reactor_last_grade == "C") {
            _r.output_mult = 1.00; _r.heat_diss_mult = 1.00; _r.energy_dmg_mult = 1.00; _r.en_cap_mult = 1.00;
        } else {
            _r.output_mult = 0.85; _r.heat_diss_mult = 0.75; _r.energy_dmg_mult = 0.90; _r.en_cap_mult = 0.85;
        }
    }

    if (reactor_last_grade == "S" || reactor_last_grade == "A") {
        reactor_complete = true;
        if (instance_exists(obj_BlueprintManager)) {
            obj_BlueprintManager.add_masterwork({
                id: "mw_core_hyperion_" + string(current_time),
                name: (reactor_last_grade == "S" ? "S-Rank Flawless Tokamak Core (+25% MW)" : "Masterwork Hyperion Tokamak Core (+15% MW)"),
                slot: "REACTOR",
                bonus: (reactor_last_grade == "S" ? "+25% Net Surplus & +35% Cooling" : "+15% Net Power Surplus"),
                grade: reactor_last_grade
            });
        }
        show_toast("HARMONIC LOCK [" + reactor_last_grade + "-RANK]: " + string_format(reactor_alignment_pct, 1, 1) + "%! Power Output +" + string(floor((obj_BlueprintManager.active_prototype_tuning.reactor.output_mult - 1.0) * 100)) + "%!", c_lime);
    } else if (reactor_last_grade == "B") {
        show_toast("STABLE HARMONICS [B-RANK]: " + string_format(reactor_alignment_pct, 1, 1) + "% (+5% Power, +10% Cooling). Fine-tune for S-Rank!", c_yellow);
    } else if (reactor_last_grade == "C") {
        show_toast("STANDARD LINE HARMONICS [C-RANK]: " + string_format(reactor_alignment_pct, 1, 1) + "%. Baseline specs.", c_orange);
    } else {
        show_toast("CONTAINMENT INSTABILITY [D-RANK]: " + string_format(reactor_alignment_pct, 1, 1) + "%. Power output penalized by -15%!", c_red);
    }
};

// --- MINIGAME 1: Limb Hydraulic Stress Alignment (Action-Based Budget) ---
limb_actions_budget = 8;
selected_limb_joint = 0;
limb_complete = false;
limb_last_score = 0.0;
limb_last_grade = "UNTESTED";

limb_joints = [
    { name: "Hip Actuator", rel_x: 120, rel_y: 90, stress: 62.0, locked: false },
    { name: "Knee Hydraulic", rel_x: 110, rel_y: 190, stress: 18.0, locked: false },
    { name: "Ankle Gyro", rel_x: 125, rel_y: 280, stress: 70.0, locked: false },
    { name: "Foot Stabilizer", rel_x: 100, rel_y: 340, stress: 24.0, locked: false }
];

reset_limb_sim = function() {
    limb_actions_budget = 8;
    limb_complete = false;
    limb_joints[0].stress = 62.0; limb_joints[0].locked = false;
    limb_joints[1].stress = 18.0; limb_joints[1].locked = false;
    limb_joints[2].stress = 70.0; limb_joints[2].locked = false;
    limb_joints[3].stress = 24.0; limb_joints[3].locked = false;
    show_toast("HYDRAULIC BENCH RESET: 8 Pulses Allocated.", c_white);
};

limb_relieve_joint = function(_idx) {
    if (limb_actions_budget <= 0) { show_toast("PULSE BUDGET DEPLETED! Reset bench to try again.", c_red); return; }
    if (limb_joints[_idx].locked) { show_toast("JOINT LOCKED: Already spot-welded into place!", c_orange); return; }
    limb_actions_budget--;
    limb_joints[_idx].stress = max(5.0, limb_joints[_idx].stress - 16.0);
    // Neighboring joints take slight backpressure
    if (_idx > 0 && !limb_joints[_idx - 1].locked) limb_joints[_idx - 1].stress = min(100.0, limb_joints[_idx - 1].stress + 4.0);
    if (_idx < 3 && !limb_joints[_idx + 1].locked) limb_joints[_idx + 1].stress = min(100.0, limb_joints[_idx + 1].stress + 4.0);
    show_toast("RELIEVED PRESSURE: " + limb_joints[_idx].name + " (-16% Stress)", c_aqua);
};

limb_tighten_joint = function(_idx) {
    if (limb_actions_budget <= 0) { show_toast("PULSE BUDGET DEPLETED! Reset bench to try again.", c_red); return; }
    if (limb_joints[_idx].locked) { show_toast("JOINT LOCKED: Already spot-welded into place!", c_orange); return; }
    limb_actions_budget--;
    limb_joints[_idx].stress = min(100.0, limb_joints[_idx].stress + 14.0);
    if (_idx > 0 && !limb_joints[_idx - 1].locked) limb_joints[_idx - 1].stress = max(5.0, limb_joints[_idx - 1].stress - 3.0);
    if (_idx < 3 && !limb_joints[_idx + 1].locked) limb_joints[_idx + 1].stress = max(5.0, limb_joints[_idx + 1].stress - 3.0);
    show_toast("TIGHTENED CYLINDER: " + limb_joints[_idx].name + " (+14% Stress)", c_yellow);
};

limb_weld_joint = function(_idx) {
    if (limb_actions_budget <= 0) { show_toast("PULSE BUDGET DEPLETED! Reset bench to try again.", c_red); return; }
    var _cur = limb_joints[_idx].stress;
    if (_cur >= 25.0 && _cur <= 45.0) {
        limb_actions_budget--;
        limb_joints[_idx].locked = true;
        show_toast("SPOT-WELD LOCKED: " + limb_joints[_idx].name + " balanced inside safe tolerance!", c_lime);

        // Check if all 4 locked
        var _all_locked = true;
        var _locked_cnt = 0;
        for (var j = 0; j < 4; j++) {
            if (limb_joints[j].locked) _locked_cnt++;
            else _all_locked = false;
        }

        if (_all_locked || limb_actions_budget == 0) {
            limb_complete = _all_locked;
            limb_last_score = clamp((_locked_cnt / 4.0) * 70.0 + (limb_actions_budget / 8.0) * 30.0, 0.0, 100.0);
            if (!_all_locked) limb_last_score = max(20.0, limb_last_score - 20.0);

            if (limb_last_score >= 95.0) limb_last_grade = "S";
            else if (limb_last_score >= 85.0) limb_last_grade = "A";
            else if (limb_last_score >= 70.0) limb_last_grade = "B";
            else if (limb_last_score >= 50.0) limb_last_grade = "C";
            else limb_last_grade = "D";

            if (instance_exists(obj_BlueprintManager)) {
                var _h = obj_BlueprintManager.active_prototype_tuning.hydraulics;
                _h.score = limb_last_score;
                _h.grade = limb_last_grade;
                if (limb_last_grade == "S") {
                    _h.pilot_limit_pct = 200; _h.recoil_mult = 1.30; _h.ap_bonus = 1; _h.leg_armor_mult = 1.25;
                } else if (limb_last_grade == "A") {
                    _h.pilot_limit_pct = 175; _h.recoil_mult = 1.20; _h.ap_bonus = 0; _h.leg_armor_mult = 1.15;
                } else if (limb_last_grade == "B") {
                    _h.pilot_limit_pct = 145; _h.recoil_mult = 1.10; _h.ap_bonus = 0; _h.leg_armor_mult = 1.05;
                } else if (limb_last_grade == "C") {
                    _h.pilot_limit_pct = 115; _h.recoil_mult = 1.00; _h.ap_bonus = 0; _h.leg_armor_mult = 1.00;
                } else {
                    _h.pilot_limit_pct = 90; _h.recoil_mult = 0.85; _h.ap_bonus = -1; _h.leg_armor_mult = 0.85;
                }

                if (_all_locked) {
                    obj_BlueprintManager.add_masterwork({
                        id: "mw_legs_colossus_" + string(current_time),
                        name: (limb_last_grade == "S" ? "S-Rank Prototype Colossus Walkers (Limit 200%)" : "Masterwork Colossus Walkers (Limit 175%)"),
                        slot: "LEGS",
                        bonus: (limb_last_grade == "S" ? "+30% Recoil, Limit 200%, +1 AP" : "+20% Recoil, Limit 175%"),
                        grade: limb_last_grade
                    });
                }
            }
            show_toast("HYDRAULIC BENCH [" + limb_last_grade + "-RANK]: " + string(floor(limb_last_score)) + "%! Pilot Limit (Genkai) set to " + string(obj_BlueprintManager.active_prototype_tuning.hydraulics.pilot_limit_pct) + "%!", c_lime);
        }
    } else {
        show_toast("CANNOT WELD: Stress (" + string(floor(_cur)) + "%) is outside optimal 25%-45% band!", c_red);
    }
};

// --- MINIGAME 2: Thruster Plasma Flow Calibration (Multi-Stage Resonance) ---
thruster_stage = 0; // 0 to 3
thruster_fuel = 50.0;
thruster_mag = 50.0;
thruster_complete = false;
thruster_last_score = 0.0;
thruster_last_grade = "UNTESTED";
thruster_stage_scores = [0.0, 0.0, 0.0, 0.0];

thruster_stages_info = [
    { title: "STAGE 1: IGNITION PRE-CHAMBER", target_fuel: 35.0, target_mag: 40.0, desc: "Ignite deuterium-tritium pilot flare under gentle magnetic confinement." },
    { title: "STAGE 2: MAGNETIC CHOKE CONSTRICTION", target_fuel: 55.0, target_mag: 65.0, desc: "Constrict plasma stream using high-gauss superconducting choke rings." },
    { title: "STAGE 3: VERNIER ACCELERATION RING", target_fuel: 75.0, target_mag: 60.0, desc: "Induce high-velocity magnetic acceleration into vector manifold." },
    { title: "STAGE 4: FULL VECTOR PLASMA DISCHARGE", target_fuel: 90.0, target_mag: 85.0, desc: "Achieve stoichiometric vector burn for maximum vacuum thrust." }
];

reset_thruster_sim = function() {
    thruster_stage = 0;
    thruster_fuel = 50.0;
    thruster_mag = 50.0;
    thruster_complete = false;
    show_toast("THRUSTER TEST BENCH RESET: Stage 1 initialized.", c_white);
};

commit_thruster_pulse = function() {
    if (thruster_stage >= 4) { show_toast("CALIBRATION COMPLETE: Vernier Thruster already finalized!", c_lime); return; }
    var _st = thruster_stages_info[thruster_stage];
    var _res = clamp(100.0 - abs(thruster_fuel - _st.target_fuel) * 1.5 - abs(thruster_mag - _st.target_mag) * 1.5, 0.0, 100.0);

    thruster_stage_scores[thruster_stage] = _res;

    if (_res >= 80.0) {
        thruster_stage++;
        if (thruster_stage >= 4) {
            thruster_complete = true;
            thruster_last_score = (thruster_stage_scores[0] + thruster_stage_scores[1] + thruster_stage_scores[2] + thruster_stage_scores[3]) / 4.0;
            if (thruster_last_score >= 95.0) thruster_last_grade = "S";
            else if (thruster_last_score >= 85.0) thruster_last_grade = "A";
            else if (thruster_last_score >= 70.0) thruster_last_grade = "B";
            else if (thruster_last_score >= 50.0) thruster_last_grade = "C";
            else thruster_last_grade = "D";

            if (instance_exists(obj_BlueprintManager)) {
                var _t = obj_BlueprintManager.active_prototype_tuning.thrusters;
                _t.score = thruster_last_score;
                _t.grade = thruster_last_grade;
                if (thruster_last_grade == "S") {
                    _t.thrust_mult = 1.35; _t.evasion_bonus = 25; _t.space_terrain = "S"; _t.fuel_eff_mult = 1.35;
                } else if (thruster_last_grade == "A") {
                    _t.thrust_mult = 1.20; _t.evasion_bonus = 15; _t.space_terrain = "A"; _t.fuel_eff_mult = 1.20;
                } else if (thruster_last_grade == "B") {
                    _t.thrust_mult = 1.10; _t.evasion_bonus = 8; _t.space_terrain = "A"; _t.fuel_eff_mult = 1.10;
                } else if (thruster_last_grade == "C") {
                    _t.thrust_mult = 1.00; _t.evasion_bonus = 0; _t.space_terrain = "B"; _t.fuel_eff_mult = 1.00;
                } else {
                    _t.thrust_mult = 0.85; _t.evasion_bonus = -10; _t.space_terrain = "C"; _t.fuel_eff_mult = 0.75;
                }

                obj_BlueprintManager.add_masterwork({
                    id: "mw_thruster_vernier_" + string(current_time),
                    name: (thruster_last_grade == "S" ? "S-Rank Dual-Vector Vernier (+35% Thrust, S-Space)" : "Masterwork Dual-Vector Vernier (+20% Thrust)"),
                    slot: "BACKPACK",
                    bonus: (thruster_last_grade == "S" ? "+35% Thrust, +25% Eva, Space: S" : "+20% Thrust, +15% Eva"),
                    grade: thruster_last_grade
                });
            }
            show_toast("THRUSTER RESONANCE [" + thruster_last_grade + "-RANK]: " + string(floor(thruster_last_score)) + "%! Thrust +" + string(floor((obj_BlueprintManager.active_prototype_tuning.thrusters.thrust_mult - 1.0) * 100)) + "%, Evasion +" + string(obj_BlueprintManager.active_prototype_tuning.thrusters.evasion_bonus) + "%!", c_lime);
        } else {
            show_toast("STAGE CLEARED (" + string(floor(_res)) + "% Resonance)! Advanced to " + thruster_stages_info[thruster_stage].title, c_lime);
        }
    } else {
        show_toast("FLAMEOUT / DESYNC (" + string(floor(_res)) + "%): Adjust Fuel Injection and Magnetic Coil flux!", c_red);
    }
};

// UI Spark Particles
spark_particles = [];

// 7. Modular Component Specifications Database (docs/01, 09)
spec_view_mode = 0;       // 0 = Full Mech Blueprint, 1 = Modular Component Inspector

// 7b. Mobile Suit Blueprint Archive & Inventory Schematics Browser (Docs 01, 12, 13)
bp_archive_source = 0;             // 0 = Active Fleet Inventory, 1 = Canonical Blueprint Database
bp_archive_faction_filter = "all"; // "all", "faction_terran", "faction_colony", "faction_syndicate", "faction_zaibatsu", "player"
bp_archive_selected_idx = 0;       // Index in currently filtered list
bp_archive_view_mode = 0;          // 0 = Tactical Sprite & Alloy Tint, 1 = Technical Schematics, 2 = Modular Components, 3 = Production Variants
bp_archive_scroll = 0;             // Scroll offset for left list
bp_archive_dossier_tab = 0;        // 0 = Specs & Armament, 1 = Global Stats & Attrition, 2 = Historical & Dynamic Lore
bp_archive_chronicle_scroll = 0;   // Scroll offset for dynamic chronicle entries

// 7c. Metallurgy Codex, Periodic Table & Solar Mining UI State (Docs 02, 06, 14)
crucible_subview = 0;              // 0 = Furnace & Batch Preview, 1 = Discovered Alloy Codex, 2 = 118-Element Periodic Table
pt_view_category = "all";          // Category filter for 118 elements
pt_selected_idx = 0;               // Selected element index in periodic table
pt_scroll_offset = 0;              // Scroll offset for periodic table
codex_selected_idx = 0;            // Selected discovered alloy in codex
codex_scroll_offset = 0;           // Scroll offset for codex
mining_sphere_filter = "all";      // Solar sphere filter for mining nodes
mining_scroll_offset = 0;          // Scroll offset for solar mining nodes


comp_specs_data = [
    {
        name: "Hyperion Tokamak Fusion Core",
        slot: "REACTOR CORE",
        sprite: spr_comp_reactor,
        power_output: "1,200 MW (+160 MW Surplus)",
        dry_mass: "18.5 Tonnes",
        heat_dissipation: "35 C / sec",
        alloys: "2x Vanguard Composite, 8x Refined Tungsten",
        desc: "High-density magnetic plasma containment chamber with cryogenic tritium injection. Powers high-drain solid kinetic and energy loadouts."
    },
    {
        name: "Colossus Hydraulic Bipedal Walkers",
        slot: "REVERSE-JOINT LEGS",
        sprite: spr_comp_legs,
        power_output: "Drain: 180 MW",
        dry_mass: "32.0 Tonnes (Load Limit: 110t)",
        heat_dissipation: "Shock Dampening: +45%",
        alloys: "4x Vanguard Composite, 15x Tungsten",
        desc: "Dual-chamber high-pressure hydraulic cylinders with heavy foot pads. Designed for massive recoil absorption and rough trench traversal."
    },
    {
        name: "Type-77 120mm Solid-Slug Autocannon",
        slot: "PRIMARY ARMAMENT",
        sprite: spr_comp_weapon,
        power_output: "Drain: 120 MW / AP Cost: 3",
        dry_mass: "14.2 Tonnes",
        heat_dissipation: "Heat Per Shot: 15C",
        alloys: "2x Vanguard Composite, 12x Tungsten",
        desc: "Heavy drum-fed kinetic rotary cannon firing depleted-uranium/tungsten AP shells. Devastating kinetic punch against enemy torso plating."
    },
    {
        name: "Ares-IV Armored Mono-Eye Sensor Array",
        slot: "TARGETING HEAD",
        sprite: spr_comp_head,
        power_output: "Drain: 65 MW",
        dry_mass: "6.8 Tonnes",
        heat_dissipation: "Sensor Range: 950m (19 Grid Cells)",
        alloys: "1x Vanguard Composite, 4x Synthetic Flux",
        desc: "Visored mono-eye tracking optics with thermal and radar telemetry antennae. Provides +25% hit accuracy and battlefield target lock."
    },
    {
        name: "Heavy Armored Torso Chassis",
        slot: "CENTRAL CHASSIS",
        sprite: spr_comp_torso,
        power_output: "Structural Integrity: 650 HP",
        dry_mass: "28.0 Tonnes",
        heat_dissipation: "Twin Cowling Exhaust Heat Sinks",
        alloys: "6x Vanguard Composite, 20x Tungsten",
        desc: "Multi-layered composite ballistic chest block protecting cockpit and reactor core. Features armored louvers for thermal heat dispersion."
    },
    {
        name: "Dual-Vector Plasma Vernier Backpack",
        slot: "THRUSTER BACKPACK",
        sprite: spr_comp_thruster,
        power_output: "Thrust: 42,000 kN / AP Cost: 2",
        dry_mass: "12.5 Tonnes",
        heat_dissipation: "Thermal Dissipation Fins",
        alloys: "2x Vanguard Composite, 6x Tritium",
        desc: "Gimballed dual vector plasma nozzles with acceleration rings. Enables high-G tactical dashes and substantial evasion boost."
    }
];

show_debug_message("[obj_HQTerminal] Initialization Complete. Ready for command input.");

// 5b. Modular Part Fabrication Catalog (docs/13)
modular_crafting_catalog = [
    // Heads (Slot 0)
    [
        { id: "hd_vanguard_01", name: "HD-01 Vanguard Target-Lock", slot: "heads", armor: 120, mass: 4, power_draw: 2, bonus: "+15% Accuracy", req_alloy: "alloy_vanguard_comp", req_alloy_amount: 1, cost_cr: 15000, req_tech_id: "tech_upg_analog_hydraulics" },
        { id: "hd_aether_02", name: "HD-02 Aether EW-Dome", slot: "heads", armor: 90, mass: 2, power_draw: 4, bonus: "+18% Evasion", req_alloy: "alloy_aerosteel_flux", req_alloy_amount: 1, cost_cr: 25000, req_tech_id: "tech_upg_vernier_gimbals" },
        { id: "hd_cyclops_03", name: "HD-03 Cyclops Siege Optic", slot: "heads", armor: 160, mass: 6, power_draw: 3, bonus: "+20% Critical Hit", req_alloy: "alloy_adamantine_carbide", req_alloy_amount: 1, cost_cr: 35000, req_tech_id: "tech_wpn_hyper_velocity_rifle" },
        { id: "hd_damascus_04", name: "HD-04 Damascus Reactive Visor", slot: "heads", armor: 195, mass: 5, power_draw: 3, bonus: "+25% Kinetic Res & Target Lock", req_alloy: "alloy_reactive_damascus", req_alloy_amount: 1, cost_cr: 48000, req_tech_id: "tech_sld_composite_reactive" },
        { id: "hd_tachyon_05", name: "HD-05 Tachyon Spectral Dome", slot: "heads", armor: 110, mass: 3, power_draw: 5, bonus: "+30% Beam Crit & Deep Radar", req_alloy: "alloy_tachyon_superalloy", req_alloy_amount: 1, cost_cr: 62000, req_tech_id: "tech_sld_i_field_emitter" }
    ],
    // Torsos (Slot 1)
    [
        { id: "tr_colossus_01", name: "TR-01 Colossus Heavy Torso", slot: "torsos", armor: 480, mass: 26, power_output: 28, bonus: "Reinforced Reactor Core", req_alloy: "alloy_vanguard_comp", req_alloy_amount: 3, cost_cr: 65000, req_tech_id: "tech_rea_gas_cooled_fission" },
        { id: "tr_hyperion_02", name: "TR-02 Hyperion Tokamak Torso", slot: "torsos", armor: 360, mass: 20, power_output: 42, bonus: "High-Spec Fusion Core", req_alloy: "alloy_hyperion_matrix", req_alloy_amount: 2, cost_cr: 95000, req_tech_id: "tech_rea_compact_fusion" },
        { id: "tr_phantom_03", name: "TR-03 Phantom Striker Torso", slot: "torsos", armor: 300, mass: 14, power_output: 32, bonus: "Lightweight Agility Core", req_alloy: "alloy_aerosteel_flux", req_alloy_amount: 2, cost_cr: 75000, req_tech_id: "tech_upg_vernier_gimbals" },
        { id: "tr_damascus_04", name: "TR-04 Damascus Reactive Citadel", slot: "torsos", armor: 560, mass: 28, power_output: 36, bonus: "Ablative Blast Deflection Core", req_alloy: "alloy_reactive_damascus", req_alloy_amount: 2, cost_cr: 115000, req_tech_id: "tech_rea_catalytic_prometheus" },
        { id: "tr_sol_05", name: "TR-05 Sol Ferrite Super-Tokamak", slot: "torsos", armor: 440, mass: 22, power_output: 54, bonus: "Apex Tokamak Core (+54 MW Output)", req_alloy: "alloy_sol_ferrite", req_alloy_amount: 2, cost_cr: 135000, req_tech_id: ["tech_rea_antimatter_pinch", "tech_rea_tachyon_cyclotron"] }
    ],
    // Arms (Slot 2)
    [
        { id: "am_colossus_01", name: "AM-01 Colossus Dual Arms", slot: "arms", armor: 260, mass: 16, power_draw: 4, bonus: "+25% Recoil Control", req_alloy: "alloy_vanguard_comp", req_alloy_amount: 2, cost_cr: 40000, req_tech_id: "tech_upg_analog_hydraulics" },
        { id: "am_vernier_02", name: "AM-02 Vernier Fast-Actuators", slot: "arms", armor: 190, mass: 10, power_draw: 5, bonus: "+20% Weapon Handling", req_alloy: "alloy_aerosteel_flux", req_alloy_amount: 2, cost_cr: 50000, req_tech_id: "tech_upg_vernier_gimbals" },
        { id: "am_adamant_03", name: "AM-03 Adamantine Heavy Brackets", slot: "arms", armor: 320, mass: 22, power_draw: 6, bonus: "+20% Ballistic Damage", req_alloy: "alloy_adamantine_carbide", req_alloy_amount: 2, cost_cr: 60000, req_tech_id: "tech_wpn_hyper_velocity_rifle" },
        { id: "am_aerogel_04", name: "AM-04 Lunar Aerogel Manipulators", slot: "arms", armor: 210, mass: 7, power_draw: 3, bonus: "-55% Arm Mass & +25% Melee Speed", req_alloy: "alloy_lunar_aerogel", req_alloy_amount: 2, cost_cr: 72000, req_tech_id: ["tech_upg_nanite_cooling", "tech_upg_overboost_rig"] },
        { id: "am_tachyon_05", name: "AM-05 Tachyon Conduit Arms", slot: "arms", armor: 240, mass: 12, power_draw: 7, bonus: "+35% Energy Weapon Output", req_alloy: "alloy_tachyon_superalloy", req_alloy_amount: 2, cost_cr: 88000, req_tech_id: "tech_wpn_beam_carbine" }
    ],
    // Legs (Slot 3)
    [
        { id: "lg_vanguard_01", name: "LG-01 Vanguard Heavy Walkers", slot: "legs", armor: 340, mass: 24, power_draw: 5, base_speed: 44, bonus: "+30% Stability", req_alloy: "alloy_vanguard_comp", req_alloy_amount: 3, cost_cr: 55000, req_tech_id: "tech_upg_analog_hydraulics" },
        { id: "lg_stratos_02", name: "LG-02 Stratos Vernier Skaters", slot: "legs", armor: 220, mass: 15, power_draw: 7, base_speed: 86, bonus: "+25% Agility", req_alloy: "alloy_aerosteel_flux", req_alloy_amount: 2, cost_cr: 70000, req_tech_id: "tech_upg_vernier_gimbals" },
        { id: "lg_titan_03", name: "LG-03 Titan Quad-Leg Platform", slot: "legs", armor: 440, mass: 34, power_draw: 8, base_speed: 34, bonus: "+50% Recoil Absorb", req_alloy: "alloy_adamantine_carbide", req_alloy_amount: 3, cost_cr: 80000, req_tech_id: "tech_sld_composite_reactive" },
        { id: "lg_aerogel_04", name: "LG-04 Lunar Aerogel Hover Struts", slot: "legs", armor: 260, mass: 11, power_draw: 6, base_speed: 105, bonus: "High-G Hover Dash & Terrain Master", req_alloy: "alloy_lunar_aerogel", req_alloy_amount: 2, cost_cr: 92000, req_tech_id: ["tech_upg_nanite_cooling", "tech_upg_overboost_rig"] },
        { id: "lg_damascus_05", name: "LG-05 Damascus Armored Treads", slot: "legs", armor: 520, mass: 32, power_draw: 7, base_speed: 48, bonus: "Impenetrable Trench Fortress", req_alloy: "alloy_reactive_damascus", req_alloy_amount: 3, cost_cr: 105000, req_tech_id: ["tech_sld_magnetic_barrier", "tech_sld_damascus_citadel"] }
    ],
    // Backpacks (Slot 4)
    [
        { id: "bp_heavy_01", name: "BP-01 Heavy Booster Pack", slot: "backpacks", armor: 140, mass: 12, power_draw: 3, boost_bonus: 35, bonus: "High Thrust", req_alloy: "alloy_vanguard_comp", req_alloy_amount: 1, cost_cr: 25000, req_tech_id: "tech_upg_analog_hydraulics" },
        { id: "bp_vernier_02", name: "BP-02 Dual-Vector Vernier Rig", slot: "backpacks", armor: 100, mass: 8, power_draw: 6, boost_bonus: 65, bonus: "+15% Evade", req_alloy: "alloy_aerosteel_flux", req_alloy_amount: 2, cost_cr: 45000, req_tech_id: "tech_upg_vernier_gimbals" },
        { id: "bp_plasma_03", name: "BP-03 Plasma Overcharge Booster", slot: "backpacks", armor: 120, mass: 10, power_draw: 9, boost_bonus: 80, bonus: "+1 Dash AP", req_alloy: "alloy_hyperion_matrix", req_alloy_amount: 2, cost_cr: 65000, req_tech_id: "tech_rea_catalytic_prometheus" },
        { id: "bp_aerogel_04", name: "BP-04 Lunar Aerogel Siphon Rig", slot: "backpacks", armor: 95, mass: 4, power_draw: 4, boost_bonus: 55, bonus: "+60% Heat Venting & Featherweight", req_alloy: "alloy_lunar_aerogel", req_alloy_amount: 2, cost_cr: 78000, req_tech_id: ["tech_upg_nanite_cooling", "tech_upg_overboost_rig"] },
        { id: "bp_tachyon_05", name: "BP-05 Tachyon Fold Warp Booster", slot: "backpacks", armor: 130, mass: 11, power_draw: 12, boost_bonus: 115, bonus: "+2 Sortie AP & Micro-Warp Dash", req_alloy: "alloy_tachyon_superalloy", req_alloy_amount: 2, cost_cr: 110000, req_tech_id: ["tech_rea_antimatter_pinch", "tech_rea_tachyon_cyclotron"] }
    ],
    // Weapons (Slot 5)
    [
        { id: "wp_vulcan_01", name: "WP-01 Rotary Vulcan (120mm)", slot: "weapons", armor: 100, mass: 12, power_draw: 3, damage: 180, bonus: "Sustained Fire", req_alloy: "alloy_adamantine_carbide", req_alloy_amount: 2, cost_cr: 45000, req_tech_id: "tech_wpn_heavy_autocannon" },
        { id: "wp_beam_02", name: "WP-02 Particle Beam Pulse Rifle", slot: "weapons", armor: 80, mass: 8, power_draw: 10, damage: 240, bonus: "Armor Piercing", req_alloy: "alloy_hyperion_matrix", req_alloy_amount: 2, cost_cr: 60000, req_tech_id: "tech_wpn_beam_carbine" },
        { id: "wp_rail_03", name: "WP-03 Heavy Siege Rail Cannon", slot: "weapons", armor: 130, mass: 20, power_draw: 8, damage: 380, bonus: "Long Range Siege", req_alloy: "alloy_adamantine_carbide", req_alloy_amount: 2, cost_cr: 85000, req_tech_id: "tech_wpn_electromagnetic_railgun" },
        { id: "wp_sol_04", name: "WP-04 Sol Ferrite Hyper-Railgun", slot: "weapons", armor: 150, mass: 22, power_draw: 11, damage: 460, bonus: "+45% Shield Pierce & Line Punch", req_alloy: "alloy_sol_ferrite", req_alloy_amount: 2, cost_cr: 125000, req_tech_id: "tech_wpn_electromagnetic_railgun" },
        { id: "wp_tachyon_05", name: "WP-05 Tachyon Beam Lance", slot: "weapons", armor: 90, mass: 9, power_draw: 14, damage: 420, bonus: "+40% Energy Armor Melt & Overheat Arc", req_alloy: "alloy_tachyon_superalloy", req_alloy_amount: 2, cost_cr: 140000, req_tech_id: "tech_wpn_tachyon_lance" }
    ]
];

// 27. Mobile Suit Universe Encyclopedia & Mass-Production Candidate Dossier (docs/29 & docs/30)
catalog_view_mode = 0; // 0 = Standard Dossier, 1 = 100-Suit Encyclopedia Browser
catalog_selected_suit_id = "ms_terran_ironclad_07";
catalog_selected_idx = 0;
catalog_filter_faction = "ALL"; // "ALL", "faction_a", "faction_b", "faction_c", "faction_d"
catalog_filter_era = 0; // 0 = All, 1, 2, 3, 4
catalog_anim_state = "idle"; // "idle", "walk", "fire", "hit"
catalog_facing = 1; // 1 = Right, -1 = Left
catalog_perspective = "front"; // "front", "back"
catalog_scroll_offset = 0;
trial_candidate_dossier_idx = 0; // 0..3 for inspecting the 4 mass production candidates
trial_view_candidates_mode = false; // Toggle between flyoff arena and candidate pool comparison

try {
    var _log_f2 = file_text_open_append("boot_log.txt");
    if (_log_f2 != -1) {
        file_text_write_string(_log_f2, "[BOOT] obj_HQTerminal Create event finished successfully!\n");
        file_text_close(_log_f2);
    }
} catch (_e_boot2) {
    show_debug_message("[BOOT] boot_log.txt finish skipped: " + string(_e_boot2));
}

// =========================================================================
// TACTICAL ORDER DISPATCH & UNIT TRANSIT ENGINE (Shin Gihren's Greed System)
// =========================================================================
order_dispatch_mode = false;
order_origin_id = "";
order_target_id = "";
order_modal_active = false;
order_unit_type = "spr_mini_ms_ironclad";
order_stack_size = 4;
order_operation_type = "REDEPLOY";
active_transits = [];
combat_modal_active = false;
combat_report = {
    title: "",
    origin_name: "",
    target_name: "",
    target_faction: "",
    player_power: 0,
    enemy_power: 0,
    result_text: "",
    is_victory: false,
    rounds: []
};

// =========================================================================
// 2-TIER MAP HIERARCHY (Gihren's Greed Macro / Micro Stronghold System)
// =========================================================================
earth_view_mode = "GLOBAL";         // "GLOBAL" (World Map) or "STRONGHOLD" (Dedicated Base Map)
active_stronghold_id = "earth_granite_redoubt";
selected_subnode_id = "granite_core";

// =========================================================================
// SHIN GIHREN'S GREED 16x10 HEX TACTICAL GRID ENGINE
// =========================================================================
hex_grid_enabled = true;
hex_tactical_turn = 1;
hex_tactical_phase = "PLAYER";      // "PLAYER" or "OPFOR"
selected_hex_unit_id = "";
reachable_hexes = {};               // struct of key "c_r" -> cost
hovered_hex_c = -1;
hovered_hex_r = -1;
stronghold_terrain_grid = undefined;
stronghold_hex_units = [];
stronghold_combat_log = ["TACTICAL DEPLOYMENT ACTIVE. SELECT SQUADRON TO COMMENCE MANEUVERS."];
fog_of_war_enabled = true;
stronghold_fog_grid = undefined;

// Stronghold Victory & Grand Campaign Hegemony State (Phase 5)
stronghold_victory_modal_open = false;
stronghold_victory_acknowledged = false;
stronghold_victory_claimed = false;
stronghold_victory_data = undefined;

// Stronghold Defeat & Evacuation State
stronghold_defeat_modal_open = false;
stronghold_defeat_acknowledged = false;
stronghold_defeat_data = undefined;

// Phase E1: Post-Battle Salvage & Yield Debrief Card
debrief_modal_open = false;
debrief_report = undefined;
campaign_victory_shown = false;
campaign_endless_mode = false;
if (instance_exists(obj_GameManager)) {
    if (variable_instance_exists(obj_GameManager, "campaign_victory_shown")) {
        campaign_victory_shown = obj_GameManager.campaign_victory_shown;
    }
    if (variable_instance_exists(obj_GameManager, "campaign_endless_mode")) {
        campaign_endless_mode = obj_GameManager.campaign_endless_mode;
    }
    if (variable_instance_exists(obj_GameManager, "pending_victory_modal") && obj_GameManager.pending_victory_modal) {
        showing_victory_modal = true;
    }
}

// Phase E2: Cosmetic Squadron Formation Role Tags (No combat stat modifiers)
squad_slot_roles = ["VANGUARD", "ASSAULT", "ASSAULT", "SUPPORT"];

/// @function sync_hq_state_cache()
/// @description Mirrors HQ Crucible, Squad Role, and Victory/Intro flags onto obj_GameManager for room transitions & in-battle saves (A-077).
sync_hq_state_cache = function() {
    if (!instance_exists(obj_GameManager)) return;
    obj_GameManager.hq_state_cache = {
        refinery_method_idx: refinery_method_idx,
        refinery_purity_mult: refinery_purity_mult,
        crucible_vent_count: (variable_instance_exists(id, "crucible_vent_count") ? max(0, crucible_vent_count) : 0),
        crucible_process_method: crucible_process_method,
        discovered_master_alloys: (variable_instance_exists(id, "discovered_master_alloys") && is_struct(discovered_master_alloys)) ? discovered_master_alloys : {},
        squad_slot_roles: (variable_instance_exists(id, "squad_slot_roles") && is_array(squad_slot_roles) && array_length(squad_slot_roles) == 4) ? squad_slot_roles : ["VANGUARD", "ASSAULT", "ASSAULT", "SUPPORT"],
        campaign_victory_shown: campaign_victory_shown,
        campaign_endless_mode: campaign_endless_mode,
        patron_summons_modal: (variable_instance_exists(id, "patron_summons_modal") ? bool(patron_summons_modal) : false),
        salvager_intro_active: (variable_instance_exists(id, "salvager_intro_active") ? bool(salvager_intro_active) : false)
    };
};

/// @function restore_from_hq_state_cache()
/// @description Restores mirrored HQ state from obj_GameManager.hq_state_cache after returning from rm_combat or loading in-battle (A-077).
restore_from_hq_state_cache = function() {
    if (!instance_exists(obj_GameManager) || !variable_instance_exists(obj_GameManager, "hq_state_cache") || !is_struct(obj_GameManager.hq_state_cache)) return;
    var _hc = obj_GameManager.hq_state_cache;
    if (variable_struct_exists(_hc, "refinery_method_idx") && is_numeric(_hc.refinery_method_idx)) refinery_method_idx = _hc.refinery_method_idx;
    if (variable_struct_exists(_hc, "refinery_purity_mult") && is_numeric(_hc.refinery_purity_mult)) refinery_purity_mult = _hc.refinery_purity_mult;
    if (variable_struct_exists(_hc, "crucible_vent_count") && is_numeric(_hc.crucible_vent_count)) crucible_vent_count = max(0, _hc.crucible_vent_count);
    if (variable_struct_exists(_hc, "crucible_process_method") && is_string(_hc.crucible_process_method) && _hc.crucible_process_method != "") crucible_process_method = _hc.crucible_process_method;
    if (variable_struct_exists(_hc, "discovered_master_alloys") && is_struct(_hc.discovered_master_alloys)) discovered_master_alloys = _hc.discovered_master_alloys;
    if (variable_struct_exists(_hc, "squad_slot_roles") && is_array(_hc.squad_slot_roles) && array_length(_hc.squad_slot_roles) == 4) squad_slot_roles = _hc.squad_slot_roles;
    if (variable_struct_exists(_hc, "campaign_victory_shown")) campaign_victory_shown = bool(_hc.campaign_victory_shown);
    if (variable_struct_exists(_hc, "campaign_endless_mode")) campaign_endless_mode = bool(_hc.campaign_endless_mode);
    if (variable_struct_exists(_hc, "patron_summons_modal")) patron_summons_modal = bool(_hc.patron_summons_modal);
    if (variable_struct_exists(_hc, "salvager_intro_active")) salvager_intro_active = bool(_hc.salvager_intro_active);
};
restore_from_hq_state_cache();

// Phase G2: Crucible Catalyst Overclock & Advanced Drawer Toggles (UI Redesign Pass 2-3)
crucible_overclock_enabled = false;
crucible_advanced_open = false;
warmap_ops_open = false;
hangar_advanced_open = false;

// Phase H2: Hangar Fleet Quick-Sort Filter & Selection
hangar_fleet_filter = "ALL"; // "ALL", "READY", "DAMAGED", "SORTIE"
hangar_fleet_selected_idx = 0;
trial_picker_mech_idx = -1;

build_trial_showcase_payload = function(_sel_m) {
    if (!is_struct(_sel_m)) return undefined;
    var _m_ped_s = variable_struct_get(_sel_m, "combat_pedigree");
    var _m_kills = is_struct(_m_ped_s) ? (variable_struct_get(_m_ped_s, "confirmed_kills") ?? 0) : (variable_struct_get(_sel_m, "kills") ?? 0);
    var _m_sorties = is_struct(_m_ped_s) ? (variable_struct_get(_m_ped_s, "sorties_survived") ?? 0) : (variable_struct_get(_sel_m, "sorties_survived") ?? 0);
    var _m_ped = clamp(_m_kills * 2 + _m_sorties, 0, 10);
    var _aid = string(variable_struct_get(_sel_m, "alloy_id") ?? "alloy_vanguard_comp");
    var _al_name = string(variable_struct_get(_sel_m, "alloy_name") ?? "");
    if (_al_name == "" && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "alloy_catalog") && variable_struct_exists(obj_GameManager.alloy_catalog, _aid)) {
        _al_name = string(variable_struct_get(variable_struct_get(obj_GameManager.alloy_catalog, _aid), "name") ?? "Foundry Composite");
    }
    if (_al_name == "") _al_name = "Foundry Composite";
    var _pcomp = variable_struct_get(_sel_m, "part_composition");
    var _wpns_arr = variable_struct_get(_sel_m, "weapons");
    var _w0_id = (is_array(_wpns_arr) && array_length(_wpns_arr) > 0 && is_string(_wpns_arr[0])) ? _wpns_arr[0] : "";
    var _w1_id = (is_array(_wpns_arr) && array_length(_wpns_arr) > 1 && is_string(_wpns_arr[1])) ? _wpns_arr[1] : "";
    var _refit_wp = (_w0_id != "") ? scr_resolve_refit_weapon_part(_w0_id) : undefined;
    var _wpn_dmg = is_struct(_refit_wp)
        ? _refit_wp.damage
        : ((is_struct(_pcomp) && variable_struct_exists(_pcomp, "weapon") && is_struct(_pcomp.weapon))
            ? (variable_struct_get(_pcomp.weapon, "damage") ?? 120)
            : (variable_struct_get(_sel_m, "weapon_damage") ?? 120));
    _wpn_dmg += scr_resolve_refit_melee_trial_bonus(_w1_id);
    var _ap_bon = variable_struct_get(_sel_m, "reactor_ap_bonus") ?? 0;
    var _sel_pcol = variable_struct_get(_sel_m, "custom_paint_color") ?? -1;
    if (_sel_pcol == -1 || (_sel_pcol == c_white && !(variable_struct_get(_sel_m, "is_starter_frame") == true))) {
        _sel_pcol = scr_get_alloy_procedural_color(_aid);
    }
    return {
        source_mech_id: string(variable_struct_get(_sel_m, "id") ?? ""),
        source_blueprint_id: string(variable_struct_get(_sel_m, "blueprint_id") ?? ""),
        alloy_id: _aid,
        is_starter_frame: (variable_struct_get(_sel_m, "is_starter_frame") == true),
        exclusive_faction_id: string(variable_struct_get(_sel_m, "exclusive_faction_id") ?? ""),
        exclusivity_turns_left: variable_struct_get(_sel_m, "exclusivity_turns_left") ?? 0,
        mech_name: string(variable_struct_get(_sel_m, "name") ?? "Prototype MS"),
        grade: string(variable_struct_get(_sel_m, "quality_grade") ?? (variable_struct_get(_sel_m, "locked_grade") ?? "B")),
        quality_grade: string(variable_struct_get(_sel_m, "quality_grade") ?? (variable_struct_get(_sel_m, "locked_grade") ?? "B")),
        mech_spr: variable_struct_get(_sel_m, "sprite_asset") ?? spr_ms_pmc_aegis_visor,
        mech_col: _sel_pcol,
        weapons: variable_struct_get(_sel_m, "weapons") ?? [],
        part_composition: _pcomp,
        weapon_overlay_primary: string(variable_struct_get(_sel_m, "weapon_overlay_primary") ?? ""),
        weapon_overlay_secondary: string(variable_struct_get(_sel_m, "weapon_overlay_secondary") ?? ""),
        alloy_accent_idx: is_numeric(variable_struct_get(_sel_m, "alloy_accent_idx")) ? _sel_m.alloy_accent_idx : scr_resolve_alloy_accent_index(_aid),
        tier_crest_idx: is_numeric(variable_struct_get(_sel_m, "tier_crest_idx")) ? _sel_m.tier_crest_idx : scr_resolve_quality_crest_index(string(variable_struct_get(_sel_m, "quality_grade") ?? (variable_struct_get(_sel_m, "locked_grade") ?? "B"))),
        overlay_primary_offset: variable_struct_get(_sel_m, "overlay_primary_offset"),
        overlay_shield_offset: variable_struct_get(_sel_m, "overlay_shield_offset"),
        is_player_custom: true,
        alloy_name: _al_name,
        final_hull: variable_struct_get(_sel_m, "max_hp") ?? (variable_struct_get(_sel_m, "armor_rating") ?? 750),
        armor_rating: variable_struct_get(_sel_m, "armor_rating") ?? (variable_struct_get(_sel_m, "max_hp") ?? 750),
        total_mass: variable_struct_get(_sel_m, "weight_tonnes") ?? (variable_struct_get(_sel_m, "total_mass") ?? 86),
        net_power: variable_struct_get(_sel_m, "power_output") ?? 14,
        final_spd: variable_struct_get(_sel_m, "speed_rating") ?? (variable_struct_get(_sel_m, "speed") ?? 60),
        final_dmg: _wpn_dmg,
        final_ap: variable_struct_get(_sel_m, "max_ap") ?? (8 + _ap_bon),
        final_acc: 88,
        power_output: variable_struct_get(_sel_m, "power_output") ?? 14,
        cost_cr: variable_struct_get(_sel_m, "cost_cr") ?? 160000,
        pedigree_bonus: _m_ped
    };
};

// Phase I1-I3: Crucible Batch Auto-Repeat, Contract Filter & Fatigue Warning Helper
crucible_repeat_queue = 0;
contract_filter_mode = "ALL"; // "ALL", "HIGH_PAY", "READY"

// Wave 2 (Passes H-N) HQ UI State
subcontract_modal_bp_id = -1;
auction_drawer_open = false;
war_ledger_selected_fid = "faction_a";
title_selected_mutators = [];
title_ng_plus_enabled = false;
legacy_vault_cache = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "load_legacy_vault")) ? obj_GameManager.load_legacy_vault() : undefined;

get_fatigued_sortie_count = function() {
    if (!instance_exists(obj_GameManager) || !variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) return 0;
    var _cnt = 0;
    var _rp = obj_GameManager.facilities.roster_pilots;
    for (var i = 0; i < array_length(_rp); i++) {
        var _p = _rp[i];
        if ((variable_struct_get(_p, "status") ?? "ACTIVE") == "ACTIVE" && (variable_struct_get(_p, "fatigue") ?? 0) >= 50) {
            _cnt++;
        }
    }
    return _cnt;
};

// =========================================================================
// SRW ACE FANTASY: 16 ICONIC ACES DOSSIER, LIVERY SWATCH & RIVALRY WIRE HELPERS
// =========================================================================
iconic_ace_ids = [
    "char_terran_vance",
    "char_terran_briggs",
    "pilot_terran_cole",
    "char_colony_cassian",
    "pilot_colony_sorren",
    "pilot_colony_elysium_zero",
    "char_colony_helmut_zhao",
    "char_syndicate_cruz",
    "pilot_syndicate_nadia",
    "pilot_syndicate_apex_chimera_dread",
    "pilot_syndicate_jackal",
    "char_zaibatsu_renzo",
    "pilot_zaibatsu_null07",
    "char_zaibatsu_shiro_kuroda",
    "pilot_indep_transhuman_nomad_jin",
    "char_martian_node0"
];
rival_dossier_mode = false;
rival_dossier_ace_idx = 0;
rival_dossier_page = 0;
rival_dossier_stage_idx = 0;
rival_dossier_wire_active = false;
rival_dossier_wire_idx = 0;
audience_banter_idx = 0;
audience_last_fid = "";
audience_reaction_speaker = "";
audience_reaction_text = "";
audience_right_tab = 0; // 0: Leader Agenda & Relationship Breakdown, 1: Rivalry Wire

ace_resolve_chassis_sprite = function(_char_id, _chassis_code) {
    var _cid = scr_ace_resolve_char_id(is_string(_char_id) ? _char_id : "");
    var _cc = is_string(_chassis_code) ? string_upper(_chassis_code) : "";
    var _spr = -1;
    if (_cid == "char_terran_vance") _spr = spr_ms_ironclad_idle;
    else if (_cid == "char_terran_briggs") _spr = spr_ms_ballista_idle;
    else if (_cid == "pilot_terran_cole") _spr = spr_ms_ironclad_idle;
    else if (_cid == "char_colony_cassian") _spr = spr_ms_cassian_custom_idle;
    else if (_cid == "pilot_colony_sorren") _spr = spr_ms_kepler_idle;
    else if (_cid == "pilot_colony_elysium_zero") _spr = spr_ms_chronos_idle;
    else if (_cid == "char_colony_helmut_zhao") _spr = spr_ms_aether_idle;
    else if (_cid == "char_syndicate_cruz") _spr = spr_ms_hyena_idle;
    else if (_cid == "pilot_syndicate_nadia") _spr = spr_ms_marauder_idle;
    else if (_cid == "pilot_syndicate_apex_chimera_dread") _spr = spr_ms_iron_reaver_idle;
    else if (_cid == "pilot_syndicate_jackal") _spr = spr_ms_vandal_idle;
    else if (_cid == "char_zaibatsu_renzo") _spr = spr_ms_takahashi_custom_idle;
    else if (_cid == "pilot_zaibatsu_null07") _spr = spr_ms_muramasa_idle;
    else if (_cid == "char_zaibatsu_shiro_kuroda") _spr = spr_ms_kage_idle;
    else if (_cid == "pilot_indep_transhuman_nomad_jin") _spr = spr_ms_custom_hover_sniper_idle;
    else if (_cid == "char_martian_node0") _spr = spr_ms_martian_seeker_idle;
    else if (_cc == "GHA-07") _spr = spr_ms_ironclad_idle;
    else if (_cc == "TCM-03") _spr = spr_ms_ballista_idle;
    else if (_cc == "OCM-09") _spr = spr_ms_aether_idle;
    else if (_cc == "OCX-15") _spr = spr_ms_chronos_idle;
    else if (_cc == "SCR-12") _spr = spr_ms_hyena_idle;
    else if (_cc == "SCA-14") _spr = spr_ms_marauder_idle;
    else if (_cc == "SCX-19") _spr = spr_ms_iron_reaver_idle;
    else if (_cc == "ZX-22") _spr = spr_ms_muramasa_idle;
    else if (_cc == "THS-01") _spr = spr_ms_martian_seeker_idle;
    else if (_cc == "BP_PLAYER_GHOST_SNIPER") _spr = spr_ms_custom_hover_sniper_idle;
    if (_spr != -1 && sprite_exists(_spr)) return _spr;
    return -1;
};

ace_draw_livery_swatch = function(_x, _y, _w, _h, _ace_prof) {
    if (!is_struct(_ace_prof) || !variable_struct_exists(_ace_prof, "ace_livery")) return;
    var _liv = variable_struct_get(_ace_prof, "ace_livery");
    if (!is_struct(_liv)) return;

    var _prev_col = draw_get_color();
    var _c_prim = scr_ace_parse_hex_color(string(variable_struct_get(_liv, "primary_hex") ?? "#FFFFFF"));
    var _c_trim = scr_ace_parse_hex_color(string(variable_struct_get(_liv, "trim_hex") ?? "#CCCCCC"));
    var _c_vis = scr_ace_parse_hex_color(string(variable_struct_get(_liv, "visor_hex") ?? "#00FFFF"));
    var _liv_name = string(variable_struct_get(_liv, "livery_name") ?? "CUSTOM LIVERY");

    draw_set_color(make_color_rgb(14, 18, 28));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    draw_set_color(make_color_rgb(72, 92, 120));
    draw_rectangle(_x, _y, _x + _w, _y + _h, true);

    var _blk_h = max(8, _h - 8);
    var _blk_w = clamp(floor(_blk_h * 0.95), 10, 22);
    var _blk_y = _y + floor((_h - _blk_h) * 0.5);
    var _cols = [_c_prim, _c_trim, _c_vis];
    for (var _bi = 0; _bi < 3; _bi++) {
        var _bx = _x + 5 + (_bi * (_blk_w + 3));
        draw_set_color(_cols[_bi]);
        draw_rectangle(_bx, _blk_y, _bx + _blk_w, _blk_y + _blk_h, false);
        draw_set_color(make_color_rgb(200, 210, 225));
        draw_rectangle(_bx, _blk_y, _bx + _blk_w, _blk_y + _blk_h, true);
    }

    var _lbl_x = _x + 5 + (3 * (_blk_w + 3)) + 5;
    var _lbl_max_w = max(24, (_x + _w - 6) - _lbl_x);
    var _lbl_sc = min(0.76, _lbl_max_w / max(1, string_width(_liv_name)));
    var _lbl_y = _y + floor((_h - string_height("A") * _lbl_sc) * 0.5);
    draw_set_color(make_color_rgb(225, 235, 248));
    draw_text_transformed(_lbl_x, _lbl_y, _liv_name, _lbl_sc, _lbl_sc, 0);
    draw_set_color(_prev_col);
};

ace_draw_mini_silhouette = function(_x, _y, _w, _h, _char_id, _chassis_code) {
    var _prev_col = draw_get_color();
    var _prev_alpha = draw_get_alpha();

    draw_set_color(make_color_rgb(10, 14, 22));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    draw_set_color(make_color_rgb(65, 86, 118));
    draw_rectangle(_x, _y, _x + _w, _y + _h, true);

    var _spr = ace_resolve_chassis_sprite(_char_id, _chassis_code);
    var _col = scr_ace_get_livery_color(_char_id);
    if (_spr != -1 && sprite_exists(_spr)) {
        var _sw = max(1, sprite_get_width(_spr));
        var _sh = max(1, sprite_get_height(_spr));
        var _xoff = sprite_get_xoffset(_spr);
        var _yoff = sprite_get_yoffset(_spr);
        var _sc = max(0.05, min(max(4, _w - 8) / _sw, max(4, _h - 8) / _sh));
        var _dx = _x + _w * 0.5 + (_xoff - _sw * 0.5) * _sc;
        var _dy = _y + _h * 0.5 + (_yoff - _sh * 0.5) * _sc;
        draw_sprite_ext(_spr, 0, _dx, _dy, _sc, _sc, 0, _col, _prev_alpha);
    } else {
        var _fb = "NO RIG";
        var _fb_sc = min(0.70, max(16, _w - 8) / max(1, string_width(_fb)));
        draw_set_color(make_color_rgb(110, 130, 155));
        draw_text_transformed(_x + 6, _y + floor(_h * 0.5) - 6, _fb, _fb_sc, _fb_sc, 0);
    }

    draw_set_color(_prev_col);
    draw_set_alpha(_prev_alpha);
};

ace_get_banter_entries = function(_char_id) {
    var _out = [];
    var _cid_canon = scr_ace_resolve_char_id(is_string(_char_id) ? _char_id : "");
    if (_cid_canon == "") return _out;

    var _seen_pairs = {};
    var _n = array_length(iconic_ace_ids);
    for (var _ai = 0; _ai < _n; _ai++) {
        var _other_id = scr_ace_resolve_char_id(iconic_ace_ids[_ai]);
        if (_other_id == "" || _other_id == _cid_canon) continue;

        var _b = scr_nemesis_get_cross_banter(_cid_canon, _other_id);
        if (!is_struct(_b)) continue;

        var _pid = string(variable_struct_get(_b, "pair_id") ?? (_cid_canon + "_" + _other_id));
        if (variable_struct_exists(_seen_pairs, _pid)) continue;
        variable_struct_set(_seen_pairs, _pid, true);

        var _ba = scr_ace_resolve_char_id(string(variable_struct_get(_b, "char_id_a") ?? ""));
        var _bb = scr_ace_resolve_char_id(string(variable_struct_get(_b, "char_id_b") ?? ""));
        var _rival_id = (_ba == _cid_canon) ? _bb : _ba;
        var _quote_self = (_ba == _cid_canon) ? string(variable_struct_get(_b, "line_a_to_b") ?? "") : string(variable_struct_get(_b, "line_b_to_a") ?? "");
        var _quote_rival = (_ba == _cid_canon) ? string(variable_struct_get(_b, "line_b_to_a") ?? "") : string(variable_struct_get(_b, "line_a_to_b") ?? "");

        var _rprof = scr_ace_get_profile(_rival_id);
        var _rival_name = is_struct(_rprof) ? string(variable_struct_get(_rprof, "name") ?? _rival_id) : _rival_id;

        array_push(_out, {
            pair_id: _pid,
            rival_id: _rival_id,
            rival_name: _rival_name,
            tag: string(variable_struct_get(_b, "relationship_tag") ?? ""),
            context: string(variable_struct_get(_b, "context") ?? ""),
            quote_self: _quote_self,
            quote_rival: _quote_rival
        });
    }
    return _out;
};

/// @function sync_trial_adopted_mpc_fields(_fid, _ts_src, _fallback_lbl)
/// @description Copies full sprite, alloy, tier, and weapon/part metadata onto an adopting faction's contract entry.
sync_trial_adopted_mpc_fields = function(_fid, _ts_src, _fallback_lbl = "") {
    var _lbl = _fallback_lbl;
    if (!instance_exists(obj_FactionManager) || !variable_instance_exists(obj_FactionManager, "mass_production_contracts")) return _lbl;
    if (!variable_struct_exists(obj_FactionManager.mass_production_contracts, _fid)) return _lbl;
    var _mpc = variable_struct_get(obj_FactionManager.mass_production_contracts, _fid);
    if (!is_struct(_mpc)) return _lbl;
    _mpc.sprite_asset = _ts_src.mech_spr;
    _mpc.exported_sprite_asset = _ts_src.mech_spr;
    _mpc.replacement_sprite_asset = _ts_src.mech_spr;
    var _aid = string(variable_struct_get(_ts_src, "alloy_id") ?? "alloy_vanguard_comp");
    var _grd = string(variable_struct_get(_ts_src, "mech_grade") ?? (variable_struct_get(_ts_src, "quality_grade") ?? "C"));
    var _wpn = variable_struct_get(_ts_src, "weapons") ?? [];
    var _pcp = variable_struct_get(_ts_src, "part_composition");
    _mpc.alloy_id = _aid;
    _mpc.exported_alloy_id = _aid;
    _mpc.quality_grade = _grd;
    _mpc.exported_quality_grade = _grd;
    _mpc.weapons = _wpn;
    _mpc.exported_weapons = _wpn;
    _mpc.part_composition = _pcp;
    _mpc.exported_part_composition = _pcp;
    _mpc.is_player_custom = true;
    var _wov_p = string(variable_struct_get(_ts_src, "weapon_overlay_primary") ?? "");
    var _wov_s = string(variable_struct_get(_ts_src, "weapon_overlay_secondary") ?? "");
    var _acc_raw = variable_struct_get(_ts_src, "alloy_accent_idx");
    var _cr_raw  = variable_struct_get(_ts_src, "tier_crest_idx");
    _mpc.weapon_overlay_primary = _wov_p;
    _mpc.weapon_overlay_secondary = _wov_s;
    _mpc.alloy_accent_idx = is_numeric(_acc_raw) ? _acc_raw : scr_resolve_alloy_accent_index(_aid);
    _mpc.tier_crest_idx = is_numeric(_cr_raw) ? _cr_raw : scr_resolve_quality_crest_index(_grd);
    var _rname = string(variable_struct_get(_mpc, "replacement_name") ?? "");
    if (_rname != "") _lbl = _rname;
    return _lbl;
};

/// @function reset_hq_ui_state()
/// @description Resets all transient HQ UI, Crucible, Calibration, Squad, and Modal state on New Campaign / Return to Title (A-069).
reset_hq_ui_state = function() {
    active_tab = 0;
    rd_subtab = 0;
    factory_subtab = 0;
    intro_active = false;
    salvager_intro_active = false;
    salvager_intro_slide = 0;
    forge_lineage_intro_modal = false;
    forge_lineage_intro_seen = false;
    legacy_xtier_hint_seen = false;
    show_settings_modal = false;
    save_modal_mode = "";
    active_tutorial_modal = "";
    show_turn_briefing_modal = false;
    extraction_result_modal = undefined;
    patron_summons_modal = false;
    war_ledger_open = false;
    war_ledger_view = "LEDGER";
    audience_faction_id = "";
    audience_last_fid = "";
    audience_reaction_speaker = "";
    audience_reaction_text = "";
    audience_right_tab = 0;
    crucible_rack_cat_idx = 0;
    crucible_rack_page = 0;
    field_guide_open = false;
    field_guide_page = 0;

    squad_slot_roles = ["VANGUARD", "ASSAULT", "ASSAULT", "SUPPORT"];
    hangar_fleet_filter = "ALL";
    hangar_fleet_selected_idx = 0;
    selected_roster_pilot_idx = 0;
    hire_pilot_page = 0;
    academy_doctrine_idx = 0;
    academy_pair_target_idx = 0;
    academy_pilot_page = 0;
    trial_picker_mech_idx = -1;

    pending_unified_prototype = undefined;
    build_mg_stage = 0;
    build_mg_results = [0, 0, 0, 0, 0];
    weld_active = false;
    quench_active = false;
    part_fab_drawer_open = false;
    part_fab_slot_idx = 0;
    part_fab_selected_idx = 0;
    part_machining_active = false;
    part_machining_recipe = undefined;
    part_machining_cursor = 0.0;
    part_machining_dir = 1;
    part_machining_timer = 300;
    part_machining_last_result = undefined;

    pmc_callsign_edit_active = false;
    pmc_callsign_edit_buf = "";
    title_pmc_callsign = "IRON_RIDGE";
    title_pmc_banner_id = "COBALT_CYAN";
    title_pmc_emblem_id = "SHIELD";
    alloy_rename_active = false;
    alloy_rename_buf = "";
    mech_name_edit_active = false;
    mech_name_edit_target = "assembly";

    crucible_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_syn_flux: 0, mat_tritium: 0 };
    starter_precharged_forge = false;
    starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
    crucible_temp_c = 25.0;
    crucible_pressure_psi = 14.7;
    volatility_meter = 0.0;
    crucible_volatility_cause = "NOMINAL";
    crucible_dopant_id = "";
    crucible_dopant_label = "";
    crucible_process_method = "OIL_QUENCH";
    crucible_furnace_mode = "ARC_SMELT";
    refinery_method_idx = 0;
    refinery_purity_mult = 1.0;
    crucible_vent_count = 0;
    crucible_overclock_enabled = false;
    crucible_advanced_open = false;
    crucible_repeat_queue = 0;
    crucible_subview = 0;
    codex_scroll_offset = 0;
    discovered_master_alloys = {};
    crucible_last_result = undefined;
    alloy_spec_modal = undefined;
    pending_alloy_spec_modal = undefined;

    debrief_modal_open = false;
    debrief_report = undefined;
    showing_victory_modal = false;
    showing_retire_modal = false;
    campaign_victory_shown = false;
    campaign_endless_mode = false;
    stronghold_victory_modal_open = false;
    stronghold_victory_acknowledged = false;
    stronghold_victory_claimed = false;
    stronghold_victory_data = undefined;
    stronghold_defeat_modal_open = false;
    stronghold_defeat_acknowledged = false;
    stronghold_defeat_data = undefined;
    earth_view_mode = "GLOBAL";
    selected_territory_id = "earth_granite_redoubt";

    subcontract_modal_bp_id = -1;
    auction_drawer_open = false;
    hq_strike_modal_corp_id = "";
    rival_dossier_mode = false;
    rival_dossier_ace_idx = 0;
    rival_dossier_page = 0;
    rival_dossier_stage_idx = 0;
    rival_dossier_wire_active = false;
    rival_dossier_wire_idx = 0;
    if (variable_instance_exists(id, "trial_showcase") && is_struct(trial_showcase)) {
        trial_showcase.active = false;
    }
    sync_hq_state_cache();
};
