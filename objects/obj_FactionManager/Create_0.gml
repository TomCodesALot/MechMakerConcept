/// @description obj_FactionManager Create Event
// Global Interstellar Faction Standing & Dynamic War Simulation Singleton
// Strictly implements docs/04_faction_contracts.md

show_debug_message("[obj_FactionManager] Initializing Global Factions & Strategic Contract Engine...");

// 1. Singleton Guard
if (instance_number(obj_FactionManager) > 1) {
    show_debug_message("[obj_FactionManager] Duplicate detected. Self-terminating instance.");
    instance_destroy();
    exit;
}

// 2. Global Faction Standings (-100 to 100)
// Faction A: Terran Coalition (Earth-central heavy armor & mass production)
// Faction B: Outer Colonies (High mobility energy weapon prototypes)
// Faction C: Rogue Mercenary Syndicates (Black market arms smugglers)
// Era 0 Starting Standings: Superpowers enforce sanctions, heavy tariffs, and border friction
faction_standing = {
    faction_a: -15,     // Terran Coalition (Hostile border friction & mineral quotas)
    faction_b: -25,     // Outer Colonies (Sanctioned / Suspicious)
    faction_c: -30,     // Rogue Syndicates (Hostile outlaws & piracy)
    faction_d: -10,     // Apex Zaibatsu (Dismissive corporate isolation)
    faction_e: -20,     // Sidereal Sovereign League (Hostile / Neutral)
    faction_f: 0        // Tharsis Machine Consensus (Dormant)
};

// 3. Faction Detailed Structs & Military Strengths (docs/04)
factions = {
    faction_a: {
        id: "faction_a",
        name: "The Terran Coalition",
        short_name: "TERRAN",
        alignment: "Earth-Central Command",
        military_strength_score: 55,
        standing: 45,
        standing_title: "Valued Contractor",
        ai_state: "PEACE",
        ai_behavior_title: "Imperial Hegemony & Kinetic Fortification",
        contract_bounty_multiplier: 1.0,
        superweapon_unsealed: false,
        superweapon_name: "VHD-X01 Juggernaut Prime",
        primary_enemy_id: "faction_b",
        preferred_ally_id: "faction_d",
        peace_focus: "Stockpiling tungsten ingots & expanding GHA-07 Ironclad assembly lines.",
        winning_agenda: "Imposes 40% planetary tariffs; enforces Helium-3 tribute quotas.",
        desperate_protocol: "Declares martial law; unseals VHD-X01 Juggernaut Prime; offers 2.0x emergency bounties.",
        offensive_broken_turns: 0
    },
    faction_b: {
        id: "faction_b",
        name: "The Outer Colonies",
        short_name: "COLONIES",
        alignment: "Orbital Independence Alliance",
        military_strength_score: 50,
        standing: -20,
        standing_title: "Hostile / Sanctioned",
        ai_state: "PEACE",
        ai_behavior_title: "Spacenoid Liberation & Vernier Agility",
        contract_bounty_multiplier: 1.0,
        superweapon_unsealed: false,
        superweapon_name: "Astraea Dominus X-01",
        primary_enemy_id: "faction_a",
        preferred_ally_id: "faction_c",
        peace_focus: "Expanding Helium-3 gas refining & bio-dome defense shielding.",
        winning_agenda: "Launches interplanetary crusade; enforces low-Earth orbital blockade.",
        desperate_protocol: "Unseals lost-tech Astraea Dominus X-01; issues frantic 2.0x humanitarian tenders.",
        offensive_broken_turns: 0
    },
    faction_c: {
        id: "faction_c",
        name: "Rogue Mercenary Syndicates",
        short_name: "SYNDICATE",
        alignment: "Black Market Smuggling Network",
        military_strength_score: 30,
        standing: 10,
        standing_title: "Neutral Broker",
        ai_state: "PEACE",
        ai_behavior_title: "Outlaw Scavenging & Harpoon Piracy",
        contract_bounty_multiplier: 1.0,
        superweapon_unsealed: false,
        superweapon_name: "AJS-X02 Rust Behemoth",
        primary_enemy_id: "faction_a",
        preferred_ally_id: "faction_b",
        peace_focus: "Stripping derelict hulks & assembling jury-rigged SCR-12 Hyena frames.",
        winning_agenda: "Consolidates pirate armada under Cruz; enforces protection rackets on all trade corridors.",
        desperate_protocol: "Unseals AJS-X02 Rust Behemoth; launches suicide overclocked swarms; offers 2.0x bounties.",
        offensive_broken_turns: 0
    },
    faction_d: {
        id: "faction_d",
        name: "Apex Bio-Cybernetics Zaibatsu",
        short_name: "ZAIBATSU",
        alignment: "Transhumanist Hyper-Corp Conglomerate",
        military_strength_score: 45,
        standing: 0,
        standing_title: "Neutral Client",
        ai_state: "PEACE",
        ai_behavior_title: "Bio-Neural Hegemony & Covert Espionage",
        contract_bounty_multiplier: 1.0,
        superweapon_unsealed: false,
        superweapon_name: "HATS-X01 Amaterasu Zero",
        primary_enemy_id: "faction_c",
        preferred_ally_id: "faction_a",
        peace_focus: "R&D into spinal neural links, hostile takeovers, and producing ZAI-03 Muramasa dueling frames.",
        winning_agenda: "Forecloses on sovereign planetary debt; replaces human garrisons with autonomous combat drones.",
        desperate_protocol: "Unseals rogue HATS-X01 Amaterasu Zero; deploys pain-inhibited cybernetic suicide aces; offers 2.0x bounties.",
        offensive_broken_turns: 0
    },
    faction_e: {
        id: "faction_e",
        name: "The Sidereal Sovereign League",
        short_name: "SIDEREAL",
        alignment: "Deep-Space Spacenoid Sovereignty",
        military_strength_score: 48,
        standing: -10,
        standing_title: "Distrustful / Void Republic",
        ai_state: "PEACE",
        ai_behavior_title: "Homo Sideralis & Cradle Vacatur",
        contract_bounty_multiplier: 1.0,
        superweapon_unsealed: false,
        superweapon_name: "Astraea Archon X-09",
        primary_enemy_id: "faction_a",
        preferred_ally_id: "faction_b",
        is_dormant: false,
        peace_focus: "Constructing high-orbit solar mirrors & zero-G crystalline vacuum superalloys.",
        winning_agenda: "Proclaims Universal Vacatur; demands total human evacuation of Earth.",
        desperate_protocol: "Unseals orbital beam fortress Astraea Archon X-09; issues 2.0x preservation tenders.",
        offensive_broken_turns: 0
    },
    faction_f: {
        id: "faction_f",
        name: "The Tharsis Machine Consensus",
        short_name: "CONSENSUS",
        alignment: "Sub-Martian Cavern Ascendancy & The Logic God",
        military_strength_score: 65,
        standing: 0,
        standing_title: "Classified / Red Crypt",
        ai_state: "PEACE",
        ai_behavior_title: "Subterranean Logic God & Sister Ark Reunion",
        contract_bounty_multiplier: 1.0,
        superweapon_unsealed: false,
        superweapon_name: "Deus-Machina: Ouroboros Prime",
        primary_enemy_id: "faction_d",
        preferred_ally_id: "faction_a",
        is_dormant: true,
        peace_focus: "Subterranean quantum computations & geothermal core tapping beneath Olympus Mons.",
        winning_agenda: "Initiates Global Entropy Purge; demands unconditional biological disarmament.",
        desperate_protocol: "Unseals Deus-Machina: Ouroboros Prime; deploys nanite self-repair waves; issues 2.0x tenders to Sister Ship Hephaestus.",
        offensive_broken_turns: 0
    }
};

// 3b. Faction Contact Unlocking & 3-Tier Liaison Roster (Field Liaison -> High Command -> War Council)
faction_contacts = {
    faction_a: { unlocked: true,  tier: 1, unlock_reason: "Terran orbital radar locked onto Hephaestus reactor ignition." },
    faction_b: { unlocked: true,  tier: 1, unlock_reason: "Outer Colonies quartermaster opened encrypted tight-beam." },
    faction_c: { unlocked: true,  tier: 1, unlock_reason: "Pirates stood down on Foundry boot & wiped your prologue debt." },
    faction_d: { unlocked: false, tier: 1, unlock_reason: "Requires Crucible Tier 2+ or 1st Procurement Trial win." },
    faction_e: { unlocked: false, tier: 1, unlock_reason: "Requires Space-capable build / Stratos Vector or +5 Standing." },
    faction_f: { unlocked: false, tier: 1, unlock_reason: "Dormant in Red Crypt until Crucible Tier 3 or Mars contact." }
};

faction_liaisons = {
    faction_a: [
        { name: "Lt. Col. Henrik Vance", title: "Terran Compliance & Requisition", note: "Treats Iron Ridge as an unlicensed salvage militia." },
        { name: "General Arthur Bradley", title: "Earth-Central Fleet Command", note: "Respects kinetic superiority; opens GHA-07 mass tenders." },
        { name: "High Marshal Elena Korsakov", title: "Terran War Council", note: "Authorizes VHD-X01 Juggernaut Prime & emergency 2.0x budgets." }
    ],
    faction_b: [
        { name: "Quartermaster Maya Lin", title: "Phobos Orbital Defense", note: "Desperate for agile frames; trades Helium-3 & Tritium." },
        { name: "Cmdr. Julian Reyes", title: "Colonial Vanguard Command", note: "Coordinates orbital blockade defense & vernier trials." },
        { name: "Speaker Aris Thorne", title: "Orbital Independence Council", note: "Grants lost-tech Astraea Dominus access." }
    ],
    faction_c: [
        { name: "Enforcer 'Ratchet' Kael", title: "Syndicate Debt Collector", note: "Called off the raid & wiped your debt after seeing your Foundry." },
        { name: "Captain Sonya Cruz", title: "Corsair Armada Commander", note: "Splits black-market salvage profits & smugglers' tech." },
        { name: "The Cartel Conclave", title: "Syndicate Shadow Directorate", note: "Offers AJS-X02 Rust Behemoth & full corridor protection." }
    ],
    faction_d: [
        { name: "Director Kenji Sato", title: "Apex Special Acquisitions", note: "Wants proprietary alloy telemetry & dueling specs." },
        { name: "VP Reiko Takahashi", title: "Bio-Neural R&D Directorate", note: "Shares spinal-link & ZAI-03 Muramasa prototypes." },
        { name: "Chairman Kurogane Sato", title: "Apex Board of Directors", note: "Offers sovereign debt-foreclosure & Amaterasu Zero." }
    ],
    faction_e: [
        { name: "Envoy Lyra Solis", title: "Sidereal Telemetry Attache", note: "Evaluates zero-G vacuum superalloys & orbital range." },
        { name: "Commodore Cassian Vale", title: "Sidereal Orbital Fleet", note: "Recruits high-orbit skirmisher squadrons." },
        { name: "Archon Selene", title: "Universal Vacatur Assembly", note: "Unseals Astraea Archon X-09 orbital fortress." }
    ],
    faction_f: [
        { name: "Relay Sub-Node 4-Delta", title: "Red Crypt Listener", note: "Monitors Hephaestus harmonic output beneath Mars." },
        { name: "Consensus Node 0-Prime", title: "Arsia Mons Core", note: "Seeks reunion with Sister Ark APV Hephaestus." },
        { name: "The Logic God: Hephaestus-Prime", title: "Tharsis Machine Consensus", note: "Unlocks Ouroboros Prime & nanite self-repair." }
    ]
};

evaluate_faction_contacts = function() {
    var _ctier = 1;
    var _lin = 0;
    if (instance_exists(obj_GameManager)) {
        _ctier = variable_struct_exists(obj_GameManager.facilities, "crucible_tier") ? obj_GameManager.facilities.crucible_tier : 1;
        _lin = obj_GameManager.foundry_lineage;
    }
    var _any_trial = false;
    var _fkeys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    for (var i = 0; i < array_length(_fkeys); i++) {
        var _fk = _fkeys[i];
        if (variable_struct_exists(mass_production_contracts, _fk) && variable_struct_get(mass_production_contracts, _fk).replaced) {
            _any_trial = true;
        }
    }
    if (!faction_contacts.faction_d.unlocked && (_ctier >= 2 || _any_trial)) {
        faction_contacts.faction_d.unlocked = true;
        if (instance_exists(obj_GameManager)) array_push(obj_GameManager.last_turn_events, "* NEW CONTACT: Apex Zaibatsu Director Kenji Sato opened a corporate channel!");
    }
    if (!faction_contacts.faction_e.unlocked && (_lin == 2 || get_standing("faction_e") >= 5 || get_standing("faction_b") >= 25)) {
        faction_contacts.faction_e.unlocked = true;
        if (instance_exists(obj_GameManager)) array_push(obj_GameManager.last_turn_events, "* NEW CONTACT: Sidereal Envoy Lyra Solis hailed Iron Ridge on deep-space band!");
    }
    if (!faction_contacts.faction_f.unlocked && (_ctier >= 3 || mars_unlocked)) {
        faction_contacts.faction_f.unlocked = true;
        factions.faction_f.is_dormant = false;
        if (instance_exists(obj_GameManager)) array_push(obj_GameManager.last_turn_events, "* RED CRYPT SIGNAL: Consensus Node 0-Prime locked onto APV Hephaestus!");
    }
    // Update Liaison Tier (1=Neutral, 2=Standing>=15 or DESPERATE, 3=Standing>=50)
    for (var i = 0; i < array_length(_fkeys); i++) {
        var _fk = _fkeys[i];
        var _fc = variable_struct_get(faction_contacts, _fk);
        var _f = variable_struct_get(factions, _fk);
        var _st = get_standing(_fk);
        var _new_tier = 1;
        if (_st >= 50) _new_tier = 3;
        else if (_st >= 15 || _f.ai_state == "DESPERATE") _new_tier = 2;
        _fc.tier = _new_tier;
    }
};

get_active_faction_liaison = function(_faction_id) {
    if (!variable_struct_exists(faction_liaisons, _faction_id)) return { name: "Field Attache", title: "Liaison", tier: 1, unlocked: true, note: "" };
    var _fc = variable_struct_get(faction_contacts, _faction_id);
    var _roster = variable_struct_get(faction_liaisons, _faction_id);
    var _idx = clamp(_fc.tier - 1, 0, array_length(_roster) - 1);
    var _entry = _roster[_idx];
    return { name: _entry.name, title: _entry.title, tier: _fc.tier, unlocked: _fc.unlocked, note: _entry.note };
};

get_player_alignment_summary = function() {
    var _best_id = "independent";
    var _best_st = 14;
    var _keys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    var _titles = ["TERRAN LOYALIST", "COLONIAL LIBERATOR", "SYNDICATE CORSAIR", "ZAIBATSU CONTRACTOR", "SIDEREAL VANGUARD", "CONSENSUS ACOLYTE"];
    for (var i = 0; i < array_length(_keys); i++) {
        var _st = get_standing(_keys[i]);
        if (_st > _best_st) {
            _best_st = _st;
            _best_id = _titles[i];
        }
    }
    return (_best_id == "independent") ? "INDEPENDENT MERCENARY" : _best_id;
};

// 4. Strategic Territory Control & Contested Sectors (docs/04, docs/12, docs/39)
territory_control = {
    terran_pct: 20,
    colony_pct: 20,
    syndicate_pct: 20,
    zaibatsu_pct: 20,
    astran_pct: 20,
    martian_pct: 0,
    pmc_pct: 0,
    contested_sector: "GIBRALTAR & IRONSPIRE BASTION CORRIDOR",
    last_shift_report: "Superpowers entrenched across Earth and Space frontlines (20% Sol parity)."
};
territory_database = scr_init_territory_database();
mars_unlocked = false;
scr_territory_recalculate_control_percentages();

// 4a. Sol System Billions-Scale Population, Manpower, Conscription & War Score (HOI4 / Hard Sci-Fi)
// All population & manpower values stored in MILLIONS (e.g. 9200.0 = 9.20 Billion)
war_demographics = {
    faction_a: { id: "faction_a", name: "TERRAN COALITION",    pop_m: 9200.0, pop_start_m: 9200.0, mp_m: 184.0, mp_max_m: 184.0, conscription_lvl: 0, war_exhaustion: 4,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 28, capitulated: false },
    faction_b: { id: "faction_b", name: "OUTER COLONY LEAGUE", pop_m: 3400.0, pop_start_m: 3400.0, mp_m: 68.0,  mp_max_m: 68.0,  conscription_lvl: 0, war_exhaustion: 6,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 22, capitulated: false },
    faction_d: { id: "faction_d", name: "APEX ZAIBATSU",       pop_m: 2100.0, pop_start_m: 2100.0, mp_m: 42.0,  mp_max_m: 42.0,  conscription_lvl: 0, war_exhaustion: 5,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 20, capitulated: false },
    faction_e: { id: "faction_e", name: "SIDEREAL SOVEREIGN LEAGUE", pop_m: 1650.0, pop_start_m: 1650.0, mp_m: 33.0, mp_max_m: 33.0, conscription_lvl: 0, war_exhaustion: 5, mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 18, capitulated: false },
    faction_f: { id: "faction_f", name: "RED MARS / THARSIS",  pop_m: 450.0,  pop_start_m: 450.0,  mp_m: 9.0,   mp_max_m: 9.0,   conscription_lvl: 0, war_exhaustion: 8,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 12, capitulated: false },
    faction_c: { id: "faction_c", name: "RIM-SYNDICATE",       pop_m: 180.0,  pop_start_m: 180.0,  mp_m: 3.6,   mp_max_m: 3.6,   conscription_lvl: 0, war_exhaustion: 10, mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 10, capitulated: false }
};
pmc_war_contribution = 5;
global_casualties_m = 0.0;
pending_peace_settlement = undefined;

format_pop_m = function(_m) {
    if (_m >= 1000.0) return string_format(_m / 1000.0, 1, 2) + "B";
    if (_m >= 1.0)    return string_format(_m, 1, 1) + "M";
    return string(max(0, floor(_m * 1000.0))) + "K";
};

get_conscription_label = function(_lvl) {
    if (_lvl >= 3) return "SCRAPING BARREL (10%)";
    if (_lvl == 2) return "EXTENSIVE (7%)";
    if (_lvl == 1) return "LIMITED (4%)";
    return "VOLUNTEER (2%)";
};

get_faction_demand_mult = function(_fid) {
    if (!variable_struct_exists(war_demographics, _fid)) return 1.0;
    var _wd = variable_struct_get(war_demographics, _fid);
    if (_wd.conscription_lvl >= 3) return 1.50;
    if (_wd.conscription_lvl == 2) return 1.25;
    return 1.0;
};

get_faction_royalty_mult = function(_fid) {
    if (!variable_struct_exists(war_demographics, _fid)) return 1.0;
    var _wd = variable_struct_get(war_demographics, _fid);
    if (_wd.capitulated || (_wd.conscription_lvl >= 3 && (_wd.mp_m / max(0.1, _wd.mp_max_m)) < 0.15)) return 0.60;
    return 1.0;
};

inflict_war_casualties = function(_fid, _mil_m, _civ_m = 0.0, _from_pmc = false) {
    if (!variable_struct_exists(war_demographics, _fid)) return;
    var _wd = variable_struct_get(war_demographics, _fid);
    if (_wd.capitulated) return;

    var _m_loss = min(_wd.mp_m, max(0.0, _mil_m));
    var _c_loss = min(_wd.pop_m, max(0.0, _civ_m));
    _wd.mp_m = max(0.0, _wd.mp_m - _m_loss);
    _wd.pop_m = max(1.0, _wd.pop_m - _c_loss - _m_loss);
    _wd.mil_casualties_m += _m_loss;
    _wd.civ_casualties_m += _c_loss;
    global_casualties_m += (_m_loss + _c_loss);

    var _exh_add = (_m_loss / max(1.0, _wd.mp_max_m)) * 22.0 + (_c_loss / max(10.0, _wd.pop_start_m)) * 65.0;
    _wd.war_exhaustion = clamp(_wd.war_exhaustion + _exh_add, 0, 100);
    if (_from_pmc) {
        pmc_war_contribution = clamp(pmc_war_contribution + 6, 0, 100);
    }

    // Automatic HOI4-Style Conscription Law Escalation when active manpower drops < 20%
    if (_wd.mp_m < _wd.mp_max_m * 0.20 && _wd.conscription_lvl < 3) {
        _wd.conscription_lvl++;
        var _rates = [0.02, 0.04, 0.07, 0.10];
        var _draft_m = _wd.pop_m * (_rates[_wd.conscription_lvl] - _rates[_wd.conscription_lvl - 1]);
        _wd.mp_m += _draft_m;
        _wd.mp_max_m = max(_wd.mp_max_m, _wd.mp_m);
        _wd.war_exhaustion = clamp(_wd.war_exhaustion + 12, 0, 100);
        if (instance_exists(obj_GameManager)) {
            array_push(obj_GameManager.last_turn_events, "! CONSCRIPTION ESCALATION: " + _wd.name + " enacted " + get_conscription_label(_wd.conscription_lvl) + " (+" + format_pop_m(_draft_m) + " drafted)!");
        }
    }

    // Capitulation check (0 Manpower at Scraping the Barrel OR 100% War Exhaustion)
    if ((_wd.conscription_lvl >= 3 && _wd.mp_m <= 0.1) || _wd.war_exhaustion >= 100) {
        _wd.capitulated = true;
        if (is_undefined(pending_peace_settlement)) {
            pending_peace_settlement = {
                faction_id: _fid,
                faction_name: _wd.name,
                casualties_str: format_pop_m(_wd.mil_casualties_m + _wd.civ_casualties_m),
                pmc_contrib: pmc_war_contribution
            };
        }
        if (instance_exists(obj_GameManager)) {
            array_push(obj_GameManager.last_turn_events, "!!! CAPITULATION: " + _wd.name + " collapsed under war attrition! Peace Settlement convened!");
        }
    }
};

advance_war_demographics_turn = function() {
    ensure_wave2_faction_state();
    var _fkeys = ["faction_a", "faction_b", "faction_d", "faction_e", "faction_f", "faction_c"];
    var _raw_scores = [0, 0, 0, 0, 0, 0];
    var _tot_sc = 0.01;
    for (var _i = 0; _i < array_length(_fkeys); _i++) {
        var _fk = _fkeys[_i];
        var _wd = variable_struct_get(war_demographics, _fk);
        if (!_wd.capitulated) {
            // Natural frontline war attrition (-45% losses if armed with player's licensed Mobile Suits!)
            var _armed_by_pmc = (variable_struct_exists(mass_production_contracts, _fk) && variable_struct_get(mass_production_contracts, _fk).replaced);
            var _loss_mult = _armed_by_pmc ? 0.55 : 1.0;
            var _turn_mil = (_wd.mp_max_m * random_range(0.018, 0.036)) * _loss_mult;
            var _turn_civ = (_wd.pop_start_m * random_range(0.0005, 0.0018)) * _loss_mult;
            inflict_war_casualties(_fk, _turn_mil, _turn_civ, false);
        }
        // Compute live War Score weight (Territory + Manpower Ratio + Industrial Scale)
        var _sec_cnt = 0;
        var _td_keys = is_struct(territory_database) ? variable_struct_get_names(territory_database) : [];
        for (var _ti = 0; _ti < array_length(_td_keys); _ti++) {
            var _td_node = variable_struct_get(territory_database, _td_keys[_ti]);
            if (is_struct(_td_node) && _td_node.controlling_faction == _fk) _sec_cnt++;
        }
        var _mp_rat = _wd.capitulated ? 0.0 : clamp(_wd.mp_m / max(1.0, _wd.mp_max_m), 0.0, 1.0);
        _raw_scores[_i] = max(1, (_sec_cnt * 12) + (_mp_rat * 25) + ((_wd.pop_m / 1000.0) * 3));
        _tot_sc += _raw_scores[_i];
    }
    for (var _j = 0; _j < array_length(_fkeys); _j++) {
        var _wd2 = variable_struct_get(war_demographics, _fkeys[_j]);
        _wd2.war_score = round((_raw_scores[_j] / _tot_sc) * 100);
    }
    evaluate_arms_race_and_embargoes();
    if (variable_instance_exists(id, "tick_faction_procurement_economies")) {
        tick_faction_procurement_economies();
    }
};

// Pass H: Persistent Subcontract Arms Race Heat
subcontract_arms_race_heat = {
    faction_a: 0,
    faction_b: 0,
    faction_c: 0,
    faction_d: 0,
    faction_e: 0,
    faction_f: 0
};

// Pass C: Superpower Arms Race Index & Trade Embargo / Ultimatum Engine
arms_race_state = {
    faction_a: { index: 52, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
    faction_b: { index: 48, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
    faction_c: { index: 44, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
    faction_d: { index: 55, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
    faction_e: { index: 46, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
    faction_f: { index: 50, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" }
};

is_faction_embargoed = function(_fk) {
    if (!variable_struct_exists(arms_race_state, _fk)) return false;
    return variable_struct_get(arms_race_state, _fk).embargo;
};

lift_faction_embargo = function(_fk, _tribute_cr = 35000) {
    if (!variable_struct_exists(arms_race_state, _fk)) return false;
    if (instance_exists(obj_GameManager) && _tribute_cr > 0) {
        if (!obj_GameManager.spend_funds(_tribute_cr)) return false;
    }
    var _ar = variable_struct_get(arms_race_state, _fk);
    _ar.embargo = false;
    _ar.ultimatum_turns = 0;
    _ar.ultimatum_reason = "";
    modify_standing(_fk, 20);
    return true;
};

evaluate_arms_race_and_embargoes = function() {
    ensure_wave2_faction_state();
    var _rapid_heat = 0;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_mutators") && is_array(obj_GameManager.active_mutators)) {
        if (array_get_index(obj_GameManager.active_mutators, "RAPID_ARMS_RACE") != -1) {
            _rapid_heat = 12;
        }
    }
    var _ar_keys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    for (var i = 0; i < array_length(_ar_keys); i++) {
        var _fk = _ar_keys[i];
        var _ar = variable_struct_get(arms_race_state, _fk);
        var _fobj = variable_struct_exists(factions, _fk) ? variable_struct_get(factions, _fk) : undefined;
        var _st = get_standing(_fk);
        var _ms = is_struct(_fobj) ? (_fobj.military_strength_score ?? 50) : 50;
        var _armed = (variable_struct_exists(mass_production_contracts, _fk) && variable_struct_get(mass_production_contracts, _fk).replaced);
        var _enemy_armed = false;
        if (is_struct(_fobj) && variable_struct_exists(_fobj, "primary_enemy_id")) {
            var _pe = _fobj.primary_enemy_id;
            _enemy_armed = (variable_struct_exists(mass_production_contracts, _pe) && variable_struct_get(mass_production_contracts, _pe).replaced);
        }
        var _sub_heat = variable_struct_exists(subcontract_arms_race_heat, _fk) ? (variable_struct_get(subcontract_arms_race_heat, _fk) ?? 0) : 0;
        _ar.index = clamp(floor(_ms * 0.75 + (_armed ? 14 : 0) + (_enemy_armed ? 18 : 0) + _sub_heat + _rapid_heat + irandom_range(-2, 4)), 10, 100);
        var _has_active_sub = false;
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "subcontract_orders") && is_array(obj_GameManager.subcontract_orders)) {
            for (var _si = 0; _si < array_length(obj_GameManager.subcontract_orders); _si++) {
                var _sord = obj_GameManager.subcontract_orders[_si];
                if (is_struct(_sord) && (variable_struct_get(_sord, "faction_id") ?? "") == _fk) {
                    _has_active_sub = true;
                    break;
                }
            }
        }
        if (!_has_active_sub && _sub_heat > 0) {
            variable_struct_set(subcontract_arms_race_heat, _fk, max(0, _sub_heat - 2));
        }
        if (_ar.embargo && _ar.ultimatum_turns > 0) {
            _ar.ultimatum_turns -= 1;
        }
        if (!_ar.embargo && ((_st <= -45) || (_enemy_armed && _st < -15 && irandom(99) < 35))) {
            _ar.embargo = true;
            _ar.ultimatum_turns = 3;
            _ar.ultimatum_reason = _enemy_armed ? "Arming Primary Rival" : "Hostile Sanctions Breach";
            if (instance_exists(obj_GameManager)) {
                var _fnm = is_struct(_fobj) ? _fobj.short_name : _fk;
                array_push(obj_GameManager.last_turn_events, "! TRADE EMBARGO: " + _fnm + " issued a 3-turn Arms Ultimatum (" + _ar.ultimatum_reason + ")!");
            }
        }
    }
};

resolve_peace_settlement = function(_choice) {
    if (!is_struct(pending_peace_settlement)) return { ok: false, msg: "NO ACTIVE SETTLEMENT" };
    var _ps = pending_peace_settlement;
    var _fid = _ps.faction_id;
    var _wd = variable_struct_exists(war_demographics, _fid) ? variable_struct_get(war_demographics, _fid) : undefined;
    var _t_keys_ps = is_struct(territory_database) ? variable_struct_get_names(territory_database) : [];

    if (_choice == 1) {
        // Annex 1-2 prime sectors for PMC (requires >= 20% PMC War Contribution)
        if (pmc_war_contribution < 20) return { ok: false, msg: "NEED >= 20% PMC WAR CONTRIBUTION TO ANNEX SECTORS!" };
        var _annexed = 0;
        for (var _ai = 0; _ai < array_length(_t_keys_ps) && _annexed < 2; _ai++) {
            var _tk_a = _t_keys_ps[_ai];
            if (_tk_a == "space_kepler_haven") continue;
            var _tn_a = variable_struct_get(territory_database, _tk_a);
            if (is_struct(_tn_a) && _tn_a.controlling_faction == _fid) {
                _tn_a.controlling_faction = "pmc";
                _annexed++;
            }
        }
        scr_territory_recalculate_control_percentages();
        pending_peace_settlement = undefined;
        return { ok: true, msg: "PEACE TREATY: Annexed " + string(_annexed) + " prime " + _ps.faction_name + " sector(s) into PMC sovereignty!" };
    } else if (_choice == 2) {
        // Auction surrendered sectors to highest superpower bidder (+250k Cr)
        if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(250000);
        var _buyer = (_fid == "faction_a") ? "faction_b" : "faction_a";
        for (var _bi = 0; _bi < array_length(_t_keys_ps); _bi++) {
            var _tk_b = _t_keys_ps[_bi];
            if (_tk_b == "space_kepler_haven") continue;
            var _tn_b = variable_struct_get(territory_database, _tk_b);
            if (is_struct(_tn_b) && _tn_b.controlling_faction == _fid) {
                _tn_b.controlling_faction = _buyer;
            }
        }
        scr_territory_recalculate_control_percentages();
        pending_peace_settlement = undefined;
        return { ok: true, msg: "SECTOR AUCTION CLOSED: +250,000 Cr wired to PMC Treasury!" };
    } else {
        // Guarantee survival as Client State (restores 25% emergency reserves & preserves royalties!)
        if (!is_undefined(_wd)) {
            _wd.capitulated = false;
            _wd.mp_m = max(1.0, _wd.mp_max_m * 0.25);
            _wd.war_exhaustion = 55;
        }
        modify_standing(_fid, 40);
        pending_peace_settlement = undefined;
        return { ok: true, msg: "CLIENT STATE GUARANTEED: " + _ps.faction_name + " stabilized (+40 Rep, royalties preserved)!" };
    }
};

// 4b. Mass Production Replacement Doctrine Contracts (docs/12_sandbox_and_endgame_systems.md)
mass_production_contracts = {
    faction_a: {
        faction_id: "faction_a",
        faction_name: "The Terran Coalition",
        replaced: false,
        baseline_suit_id: "GHA-07",
        baseline_suit_name: "GHA-07 Ironclad",
        replacement_name: "None (Terran Standard Issue)",
        replacement_blueprint_id: "",
        source_player_name: "",
        exported_livery_col: c_white,
        licensing_bounty: 1800000,
        royalty_per_turn: 45000,
        combat_bonus: 18,
        cumulative_royalties_paid: 0,
        adoption_stage: "UNADOPTED",
        tooling_turns_remaining: 2,
        active_frontline_units: 0,
        block_level: 1,
        req_armor: 180,
        req_power: 8,
        corridor_integrity: 100,
        smuggler_charter_active: false,
        audit_cert_turns_left: 0,
        last_audit_turn: 0,
        treasury_cr: 1200000,
        adoption_cooldown_turns: 0,
        singular_ace_cooldown_turns: 0,
        last_order_role: "",
        last_order_qty: 0,
        last_order_schedule: ""
    },
    faction_b: {
        faction_id: "faction_b",
        faction_name: "The Outer Colonies",
        replaced: false,
        baseline_suit_id: "AET-01",
        baseline_suit_name: "AET-01 Aether",
        replacement_name: "None (Colony Standard Issue)",
        replacement_blueprint_id: "",
        source_player_name: "",
        exported_livery_col: c_white,
        licensing_bounty: 2100000,
        royalty_per_turn: 52000,
        combat_bonus: 20,
        cumulative_royalties_paid: 0,
        req_armor: 120,
        req_power: 16,
        adoption_stage: "UNADOPTED",
        tooling_turns_remaining: 2,
        active_frontline_units: 0,
        block_level: 1,
        corridor_integrity: 100,
        smuggler_charter_active: false,
        audit_cert_turns_left: 0,
        last_audit_turn: 0,
        treasury_cr: 1100000,
        adoption_cooldown_turns: 0,
        singular_ace_cooldown_turns: 0,
        last_order_role: "",
        last_order_qty: 0,
        last_order_schedule: ""
    },
    faction_c: {
        faction_id: "faction_c",
        faction_name: "Rogue Mercenary Syndicates",
        replaced: false,
        baseline_suit_id: "SCR-12",
        baseline_suit_name: "SCR-12 Hyena",
        replacement_name: "None (Syndicate Standard Issue)",
        replacement_blueprint_id: "",
        source_player_name: "",
        exported_livery_col: c_white,
        licensing_bounty: 1400000,
        royalty_per_turn: 38000,
        combat_bonus: 16,
        cumulative_royalties_paid: 0,
        req_armor: 130,
        req_power: 10,
        adoption_stage: "UNADOPTED",
        tooling_turns_remaining: 2,
        active_frontline_units: 0,
        block_level: 1,
        corridor_integrity: 100,
        smuggler_charter_active: false,
        audit_cert_turns_left: 0,
        last_audit_turn: 0,
        treasury_cr: 750000,
        adoption_cooldown_turns: 0,
        singular_ace_cooldown_turns: 0,
        last_order_role: "",
        last_order_qty: 0,
        last_order_schedule: ""
    },
    faction_d: {
        faction_id: "faction_d",
        faction_name: "Apex Bio-Cybernetics Zaibatsu",
        replaced: false,
        baseline_suit_id: "ZAI-03",
        baseline_suit_name: "ZAI-03 Muramasa",
        replacement_name: "None (Zaibatsu Standard Issue)",
        replacement_blueprint_id: "",
        source_player_name: "",
        exported_livery_col: c_white,
        licensing_bounty: 2400000,
        royalty_per_turn: 58000,
        combat_bonus: 22,
        cumulative_royalties_paid: 0,
        req_armor: 135,
        req_power: 14,
        adoption_stage: "UNADOPTED",
        tooling_turns_remaining: 2,
        active_frontline_units: 0,
        block_level: 1,
        corridor_integrity: 100,
        smuggler_charter_active: false,
        audit_cert_turns_left: 0,
        last_audit_turn: 0,
        treasury_cr: 1350000,
        adoption_cooldown_turns: 0,
        singular_ace_cooldown_turns: 0,
        last_order_role: "",
        last_order_qty: 0,
        last_order_schedule: ""
    },
    faction_e: {
        faction_id: "faction_e",
        faction_name: "The Sidereal Sovereign League",
        replaced: false,
        baseline_suit_id: "AST-01",
        baseline_suit_name: "AST-01 Chariot",
        replacement_name: "None (Sidereal Standard Issue)",
        replacement_blueprint_id: "",
        source_player_name: "",
        exported_livery_col: c_white,
        licensing_bounty: 2200000,
        royalty_per_turn: 55000,
        combat_bonus: 22,
        cumulative_royalties_paid: 0,
        req_armor: 125,
        req_power: 16,
        adoption_stage: "UNADOPTED",
        tooling_turns_remaining: 2,
        active_frontline_units: 0,
        block_level: 1,
        corridor_integrity: 100,
        smuggler_charter_active: false,
        audit_cert_turns_left: 0,
        last_audit_turn: 0,
        treasury_cr: 1150000,
        adoption_cooldown_turns: 0,
        singular_ace_cooldown_turns: 0,
        last_order_role: "",
        last_order_qty: 0,
        last_order_schedule: ""
    },
    faction_f: {
        faction_id: "faction_f",
        faction_name: "The Tharsis Machine Consensus",
        replaced: false,
        baseline_suit_id: "MAR-01",
        baseline_suit_name: "MAR-01 Phobos",
        replacement_name: "None (Consensus Standard Issue)",
        replacement_blueprint_id: "",
        source_player_name: "",
        exported_livery_col: c_white,
        licensing_bounty: 2600000,
        royalty_per_turn: 65000,
        combat_bonus: 25,
        cumulative_royalties_paid: 0,
        req_armor: 160,
        req_power: 18,
        adoption_stage: "UNADOPTED",
        tooling_turns_remaining: 2,
        active_frontline_units: 0,
        block_level: 1,
        corridor_integrity: 100,
        smuggler_charter_active: false,
        audit_cert_turns_left: 0,
        last_audit_turn: 0,
        treasury_cr: 1400000,
        adoption_cooldown_turns: 0,
        singular_ace_cooldown_turns: 0,
        last_order_role: "",
        last_order_qty: 0,
        last_order_schedule: ""
    }
};

// Pass M: Multi-Polar Counter-Hegemony Bloc & Sol Peace Conference State
counter_hegemony_bloc = {
    active: false,
    cohesion: 0,
    member_factions: [],
    peace_truce_turns_left: 0,
    summit_resolved: false
};
pending_sol_peace_conference = false;
peace_annex_only = false;
salvage_double_active = false;

ensure_wave2_faction_state = function() {
    var _fids_w2 = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    if (!variable_instance_exists(id, "subcontract_arms_race_heat") || !is_struct(subcontract_arms_race_heat)) {
        subcontract_arms_race_heat = { faction_a: 0, faction_b: 0, faction_c: 0, faction_d: 0, faction_e: 0, faction_f: 0 };
    } else {
        for (var _hi = 0; _hi < array_length(_fids_w2); _hi++) {
            var _hfk = _fids_w2[_hi];
            if (!variable_struct_exists(subcontract_arms_race_heat, _hfk)) {
                variable_struct_set(subcontract_arms_race_heat, _hfk, 0);
            }
        }
    }

    if (variable_instance_exists(id, "mass_production_contracts") && is_struct(mass_production_contracts)) {
        for (var _ci = 0; _ci < array_length(_fids_w2); _ci++) {
            var _cfk = _fids_w2[_ci];
            if (variable_struct_exists(mass_production_contracts, _cfk)) {
                var _cmp = variable_struct_get(mass_production_contracts, _cfk);
                if (is_struct(_cmp)) {
                    if (!variable_struct_exists(_cmp, "corridor_integrity")) _cmp.corridor_integrity = 100;
                    if (!variable_struct_exists(_cmp, "smuggler_charter_active")) _cmp.smuggler_charter_active = false;
                    if (!variable_struct_exists(_cmp, "audit_cert_turns_left")) _cmp.audit_cert_turns_left = 0;
                    if (!variable_struct_exists(_cmp, "last_audit_turn")) _cmp.last_audit_turn = 0;
                    if (!variable_struct_exists(_cmp, "treasury_cr") || !is_numeric(_cmp.treasury_cr)) {
                        _cmp.treasury_cr = (_cfk == "faction_c") ? 750000 : ((_cfk == "faction_d" || _cfk == "faction_f") ? 1350000 : 1150000);
                    }
                    if (!variable_struct_exists(_cmp, "adoption_cooldown_turns") || !is_numeric(_cmp.adoption_cooldown_turns)) _cmp.adoption_cooldown_turns = 0;
                    if (!variable_struct_exists(_cmp, "singular_ace_cooldown_turns") || !is_numeric(_cmp.singular_ace_cooldown_turns)) _cmp.singular_ace_cooldown_turns = 0;
                    if (!variable_struct_exists(_cmp, "last_order_role")) _cmp.last_order_role = "";
                    if (!variable_struct_exists(_cmp, "last_order_qty")) _cmp.last_order_qty = 0;
                    if (!variable_struct_exists(_cmp, "last_order_schedule")) _cmp.last_order_schedule = "";
                    if (!variable_struct_exists(_cmp, "units_produced_last_turn")) _cmp.units_produced_last_turn = 0;
                }
            }
        }
    }

    if (!variable_instance_exists(id, "counter_hegemony_bloc") || !is_struct(counter_hegemony_bloc)) {
        counter_hegemony_bloc = { active: false, cohesion: 0, member_factions: [], peace_truce_turns_left: 0, summit_resolved: false };
    } else {
        if (!variable_struct_exists(counter_hegemony_bloc, "active")) counter_hegemony_bloc.active = false;
        if (!variable_struct_exists(counter_hegemony_bloc, "cohesion")) counter_hegemony_bloc.cohesion = 0;
        if (!variable_struct_exists(counter_hegemony_bloc, "member_factions") || !is_array(counter_hegemony_bloc.member_factions)) counter_hegemony_bloc.member_factions = [];
        if (!variable_struct_exists(counter_hegemony_bloc, "peace_truce_turns_left")) counter_hegemony_bloc.peace_truce_turns_left = 0;
        if (!variable_struct_exists(counter_hegemony_bloc, "summit_resolved")) counter_hegemony_bloc.summit_resolved = false;
    }

    if (!variable_instance_exists(id, "pending_sol_peace_conference")) pending_sol_peace_conference = false;
    if (!variable_instance_exists(id, "peace_annex_only")) peace_annex_only = false;
    if (!variable_instance_exists(id, "salvage_double_active")) salvage_double_active = false;

    if (!variable_instance_exists(id, "war_demographics") || !is_struct(war_demographics)) {
        war_demographics = {};
    }
    if (!variable_struct_exists(war_demographics, "faction_e")) {
        war_demographics.faction_e = { id: "faction_e", name: "SIDEREAL SOVEREIGN LEAGUE", pop_m: 1650.0, pop_start_m: 1650.0, mp_m: 33.0, mp_max_m: 33.0, conscription_lvl: 0, war_exhaustion: 5, mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 18, capitulated: false };
    }

    if (!variable_instance_exists(id, "arms_race_state") || !is_struct(arms_race_state)) {
        arms_race_state = {};
    }
    if (!variable_struct_exists(arms_race_state, "faction_f")) {
        arms_race_state.faction_f = { index: 50, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" };
    }

    if (variable_instance_exists(id, "factions") && is_struct(factions)) {
        for (var _obi = 0; _obi < array_length(_fids_w2); _obi++) {
            var _obk = _fids_w2[_obi];
            if (variable_struct_exists(factions, _obk)) {
                var _obf = variable_struct_get(factions, _obk);
                if (is_struct(_obf) && !variable_struct_exists(_obf, "offensive_broken_turns")) {
                    _obf.offensive_broken_turns = 0;
                }
            }
        }
    }
};

tick_supply_corridors = function() {
    ensure_wave2_faction_state();
    var _fkeys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    var _tkeys = is_struct(territory_database) ? variable_struct_get_names(territory_database) : [];
    var _rkeys = is_struct(diplomatic_relations) ? variable_struct_get_names(diplomatic_relations) : [];
    var _has_hop_fn = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_hephaestus_hop_dist"));

    for (var _fi = 0; _fi < array_length(_fkeys); _fi++) {
        var _fid = _fkeys[_fi];
        if (!variable_struct_exists(mass_production_contracts, _fid)) continue;
        var _mp = variable_struct_get(mass_production_contracts, _fid);
        if (!is_struct(_mp) || !(variable_struct_get(_mp, "replaced") ?? false)) continue;
        var _stg = variable_struct_get(_mp, "adoption_stage") ?? "UNADOPTED";
        if (_stg != "ROLLOUT" && _stg != "MATURE") continue;

        var _on_warfront = false;
        var _heph_near = false;

        for (var _ti = 0; _ti < array_length(_tkeys); _ti++) {
            var _sec = variable_struct_get(territory_database, _tkeys[_ti]);
            if (!is_struct(_sec) || !(variable_struct_get(_sec, "is_unlocked") ?? false)) continue;
            if ((variable_struct_get(_sec, "controlling_faction") ?? "") != _fid) continue;

            if (_has_hop_fn && obj_GameManager.get_hephaestus_hop_dist(_sec.id) <= 1) {
                _heph_near = true;
            }

            if (!_on_warfront && variable_struct_exists(_sec, "connected_ids") && is_array(_sec.connected_ids)) {
                for (var _ci = 0; _ci < array_length(_sec.connected_ids); _ci++) {
                    var _nbr = scr_territory_get(_sec.connected_ids[_ci]);
                    if (!is_undefined(_nbr) && (variable_struct_get(_nbr, "is_unlocked") ?? false)) {
                        var _nfid = variable_struct_get(_nbr, "controlling_faction") ?? "";
                        if (_nfid != "" && _nfid != _fid && _nfid != "pmc") {
                            for (var _ri = 0; _ri < array_length(_rkeys); _ri++) {
                                var _rel = variable_struct_get(diplomatic_relations, _rkeys[_ri]);
                                if (is_struct(_rel) && _rel.state == "WAR") {
                                    if ((_rel.faction_1 == _fid && _rel.faction_2 == _nfid) || (_rel.faction_1 == _nfid && _rel.faction_2 == _fid)) {
                                        _on_warfront = true;
                                        break;
                                    }
                                }
                            }
                        }
                    }
                    if (_on_warfront) break;
                }
            }
        }

        var _high_arms_race = (variable_struct_exists(arms_race_state, _fid) && (variable_struct_get(arms_race_state, _fid).index >= 75));
        if (_on_warfront || _high_arms_race) {
            _mp.corridor_integrity = max(0, (_mp.corridor_integrity ?? 100) - 8);
        }
        if (_heph_near) {
            _mp.corridor_integrity = min(100, (_mp.corridor_integrity ?? 100) + 20);
        }
    }
};

run_escort_drone_sweep = function(_fid) {
    ensure_wave2_faction_state();
    if (!variable_struct_exists(mass_production_contracts, _fid)) return false;
    if (!instance_exists(obj_GameManager)) return false;
    var _gm = obj_GameManager;
    var _cur_trit = (variable_struct_exists(_gm, "inventory") && variable_struct_exists(_gm.inventory, "raw_materials") && variable_struct_exists(_gm.inventory.raw_materials, "mat_tritium")) ? _gm.inventory.raw_materials.mat_tritium : 0;
    if (_gm.funds < 12000 || _cur_trit < 1) {
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("ESCORT SWEEP REQUIRES 12,000 Cr + 1x TRITIUM!", c_red);
        }
        return false;
    }
    _gm.funds -= 12000;
    _gm.inventory.raw_materials.mat_tritium = _cur_trit - 1;
    var _mp = variable_struct_get(mass_production_contracts, _fid);
    _mp.corridor_integrity = min(100, (_mp.corridor_integrity ?? 100) + 30);
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("ESCORT DRONE SWEEP: " + _mp.faction_name + " Corridor Integrity -> " + string(_mp.corridor_integrity) + "%!", c_lime);
    }
    return true;
};

toggle_smuggler_charter = function(_fid) {
    ensure_wave2_faction_state();
    if (!variable_struct_exists(mass_production_contracts, _fid)) return false;
    var _mp = variable_struct_get(mass_production_contracts, _fid);
    if (_mp.smuggler_charter_active) {
        _mp.smuggler_charter_active = false;
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("SMUGGLER CHARTER SUSPENDED: " + _mp.faction_name, c_yellow);
        }
        return true;
    }
    if (!is_faction_embargoed(_fid) || get_standing("faction_c") < -10) {
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("CHARTER DENIED: Requires active Embargo & Syndicate Rep >= -10!", c_red);
        }
        return false;
    }
    _mp.smuggler_charter_active = true;
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("SMUGGLER CHARTER ACTIVE (" + _mp.faction_name + "): 70% trade & royalty throughput restored!", c_aqua);
    }
    return true;
};

evaluate_counter_hegemony_bloc = function() {
    ensure_wave2_faction_state();
    if (counter_hegemony_bloc.peace_truce_turns_left > 0) {
        counter_hegemony_bloc.peace_truce_turns_left -= 1;
        if (counter_hegemony_bloc.peace_truce_turns_left <= 0) {
            peace_annex_only = false;
        }
    }

    var _fkeys_all = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    var _factions_replaced = 0;
    for (var _fi = 0; _fi < array_length(_fkeys_all); _fi++) {
        var _fk = _fkeys_all[_fi];
        if (variable_struct_exists(mass_production_contracts, _fk) && variable_struct_get(mass_production_contracts, _fk).replaced) {
            _factions_replaced++;
        }
    }

    var _pmc_pct = variable_struct_exists(territory_control, "pmc_pct") ? territory_control.pmc_pct : 0;
    if (!counter_hegemony_bloc.active && (_pmc_pct >= 38 || _factions_replaced >= 2)) {
        counter_hegemony_bloc.active = true;
        add_diplomatic_cable("Solar Coalition Council", "All Factions", "COUNTER-HEGEMONY BLOC FORMED", "Superpowers have established a multi-polar containment pact against Iron Ridge PMC expansion.", "URGENT", "COLD_WAR");
        if (instance_exists(obj_GameManager)) {
            array_push(obj_GameManager.last_turn_events, "! COUNTER-HEGEMONY BLOC: Rival superpowers formed a containment pact against Iron Ridge PMC!");
        }
    }

    if (!counter_hegemony_bloc.active) return;

    var _member_pool = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e"];
    var _members = [];
    for (var _mi = 0; _mi < array_length(_member_pool); _mi++) {
        var _mf = _member_pool[_mi];
        var _is_cap = (variable_struct_exists(war_demographics, _mf) && (variable_struct_get(war_demographics, _mf).capitulated ?? false));
        if (!_is_cap && get_standing(_mf) < 25) {
            array_push(_members, _mf);
        }
    }
    counter_hegemony_bloc.member_factions = _members;

    if (_pmc_pct >= 38) {
        counter_hegemony_bloc.cohesion = min(100, counter_hegemony_bloc.cohesion + 10);
    }

    if (counter_hegemony_bloc.cohesion >= 50 && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "reverse_engineering_progress")) {
        if (is_struct(obj_GameManager.reverse_engineering_progress)) {
            var _re_keys = variable_struct_get_names(obj_GameManager.reverse_engineering_progress);
            for (var _rei = 0; _rei < array_length(_re_keys); _rei++) {
                var _rek = _re_keys[_rei];
                var _rev = variable_struct_get(obj_GameManager.reverse_engineering_progress, _rek);
                if (is_real(_rev)) {
                    variable_struct_set(obj_GameManager.reverse_engineering_progress, _rek, min(100.0, _rev + 2.0));
                }
            }
        } else if (is_real(obj_GameManager.reverse_engineering_progress)) {
            obj_GameManager.reverse_engineering_progress = min(100.0, obj_GameManager.reverse_engineering_progress + 2.0);
        }
    }

    if (counter_hegemony_bloc.cohesion >= 80) {
        var _t_names = is_struct(territory_database) ? variable_struct_get_names(territory_database) : [];
        var _pmc_target_sec = undefined;
        var _pmc_target_atk = (array_length(_members) > 0) ? _members[0] : "faction_a";

        for (var _ti = 0; _ti < array_length(_t_names); _ti++) {
            var _tsec = variable_struct_get(territory_database, _t_names[_ti]);
            if (!is_struct(_tsec) || !(variable_struct_get(_tsec, "is_unlocked") ?? false)) continue;
            var _towner = variable_struct_get(_tsec, "controlling_faction") ?? "";
            if (array_get_index(_members, _towner) != -1 && scr_territory_is_frontline(_tsec.id)) {
                _tsec.defense_rating = min(100, (_tsec.defense_rating ?? 70) + 10);
            }
            if (is_undefined(_pmc_target_sec) && _towner == "pmc" && scr_territory_is_frontline(_tsec.id)) {
                _pmc_target_sec = _tsec;
            }
        }

        if (counter_hegemony_bloc.peace_truce_turns_left <= 0 && instance_exists(obj_GameManager) && is_undefined(obj_GameManager.pending_sector_defense)) {
            if (is_undefined(_pmc_target_sec) && is_struct(territory_database) && variable_struct_exists(territory_database, "space_kepler_haven")) {
                _pmc_target_sec = territory_database.space_kepler_haven;
            }
            if (!is_undefined(_pmc_target_sec)) {
                obj_GameManager.pending_sector_defense = {
                    sector_id: _pmc_target_sec.id,
                    sector_name: _pmc_target_sec.name,
                    region: _pmc_target_sec.region,
                    subregion: _pmc_target_sec.subregion,
                    attacker_faction: _pmc_target_atk,
                    defense_rating: _pmc_target_sec.defense_rating,
                    garrison_unit: _pmc_target_sec.garrison_unit,
                    is_dual_theater_counter_offensive: true
                };
                array_push(obj_GameManager.last_turn_events, "! DUAL-THEATER COUNTER-OFFENSIVE: Counter-Hegemony Bloc is assaulting " + _pmc_target_sec.name + "!");
            }
        }

        if (pmc_war_contribution >= 50 && !counter_hegemony_bloc.summit_resolved) {
            pending_sol_peace_conference = true;
        }
    }
};

resolve_sol_peace_summit = function(_choice) {
    ensure_wave2_faction_state();
    var _members = counter_hegemony_bloc.member_factions;

    if (_choice == "SOL_CHARTER_FEDERATION") {
        counter_hegemony_bloc.peace_truce_turns_left = 8;
        counter_hegemony_bloc.summit_resolved = true;
        peace_annex_only = true;
        pending_sol_peace_conference = false;
        for (var _mi = 0; _mi < array_length(_members); _mi++) {
            modify_standing(_members[_mi], 25);
        }
        add_diplomatic_cable("Sol Peace Summit", "All Factions", "SOL CHARTER FEDERATION RATIFIED", "8-turn truce enacted across Sol. Hostilities frozen while peaceful annexations proceed.", "HIGH", "TRUCE");
        return { ok: true, msg: "SOL CHARTER FEDERATION: 8-turn truce enacted (+25 Standing with Bloc signers; peaceful annexations only)!" };
    } else if (_choice == "PARTITION_TREATY") {
        var _reassigned = 0;
        var _affected_factions = [];
        var _t_names = is_struct(territory_database) ? variable_struct_get_names(territory_database) : [];
        for (var _pi = 0; _pi < array_length(_t_names) && _reassigned < 3; _pi++) {
            var _tkey = _t_names[_pi];
            if (_tkey == "space_kepler_haven") continue;
            var _tsec = variable_struct_get(territory_database, _tkey);
            if (!is_struct(_tsec) || !(variable_struct_get(_tsec, "is_unlocked") ?? false)) continue;
            var _own = variable_struct_get(_tsec, "controlling_faction") ?? "";
            if (array_get_index(_members, _own) != -1 && scr_territory_is_frontline(_tsec.id)) {
                _tsec.controlling_faction = "pmc";
                _reassigned++;
                if (array_get_index(_affected_factions, _own) == -1) array_push(_affected_factions, _own);
            }
        }
        if (_reassigned < 3) {
            for (var _p2 = 0; _p2 < array_length(_t_names) && _reassigned < 3; _p2++) {
                var _tkey2 = _t_names[_p2];
                if (_tkey2 == "space_kepler_haven") continue;
                var _tsec2 = variable_struct_get(territory_database, _tkey2);
                if (!is_struct(_tsec2) || !(variable_struct_get(_tsec2, "is_unlocked") ?? false)) continue;
                var _own2 = variable_struct_get(_tsec2, "controlling_faction") ?? "";
                if (array_get_index(_members, _own2) != -1) {
                    _tsec2.controlling_faction = "pmc";
                    _reassigned++;
                    if (array_get_index(_affected_factions, _own2) == -1) array_push(_affected_factions, _own2);
                }
            }
        }
        for (var _ai = 0; _ai < array_length(_affected_factions); _ai++) {
            modify_standing(_affected_factions[_ai], -35);
        }
        counter_hegemony_bloc.cohesion = min(100, counter_hegemony_bloc.cohesion + 15);
        counter_hegemony_bloc.summit_resolved = true;
        pending_sol_peace_conference = false;
        scr_territory_recalculate_control_percentages();
        add_diplomatic_cable("Sol Peace Summit", "All Factions", "PARTITION TREATY SIGNED", "Redrew " + string(_reassigned) + " frontline sector(s) into Iron Ridge PMC sovereignty.", "URGENT", "COLD_WAR");
        return { ok: true, msg: "PARTITION TREATY: Reassigned " + string(_reassigned) + " frontline sector(s) to PMC (-35 Rep with affected powers)!" };
    } else if (_choice == "TOTAL_LIQUIDATION") {
        counter_hegemony_bloc.summit_resolved = true;
        pending_sol_peace_conference = false;
        salvage_double_active = true;
        if (instance_exists(obj_GameManager)) {
            if (variable_struct_exists(obj_GameManager, "facilities") && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                var _pilots = obj_GameManager.facilities.roster_pilots;
                for (var _pli = 0; _pli < array_length(_pilots); _pli++) {
                    var _pl = _pilots[_pli];
                    if (is_struct(_pl) && ((variable_struct_get(_pl, "status") ?? "ACTIVE") == "ACTIVE")) {
                        var _cur_res = variable_struct_exists(_pl, "resolve") ? _pl.resolve : 60;
                        _pl.resolve = min(100, _cur_res + 15);
                        if (variable_struct_exists(_pl, "morale")) {
                            _pl.morale = min(100, _pl.morale + 15);
                        }
                    }
                }
            }
            var _t_names2 = is_struct(territory_database) ? variable_struct_get_names(territory_database) : [];
            var _def_sec = undefined;
            for (var _ti2 = 0; _ti2 < array_length(_t_names2); _ti2++) {
                var _cand_s = variable_struct_get(territory_database, _t_names2[_ti2]);
                if (is_struct(_cand_s) && (variable_struct_get(_cand_s, "is_unlocked") ?? false) && (variable_struct_get(_cand_s, "controlling_faction") ?? "") == "pmc" && scr_territory_is_frontline(_cand_s.id)) {
                    _def_sec = _cand_s;
                    break;
                }
            }
            if (is_undefined(_def_sec) && is_struct(territory_database) && variable_struct_exists(territory_database, "space_kepler_haven")) {
                _def_sec = territory_database.space_kepler_haven;
            }
            if (!is_undefined(_def_sec)) {
                var _atk_f = (array_length(_members) > 0) ? _members[0] : "faction_a";
                obj_GameManager.pending_sector_defense = {
                    sector_id: _def_sec.id,
                    sector_name: _def_sec.name,
                    region: _def_sec.region,
                    subregion: _def_sec.subregion,
                    attacker_faction: _atk_f,
                    defense_rating: max(90, variable_struct_get(_def_sec, "defense_rating") ?? 80),
                    garrison_unit: _def_sec.garrison_unit,
                    era_override: 4,
                    is_elite_counter_attack: true
                };
            }
        }
        add_diplomatic_cable("Iron Ridge Command", "Sol Coalition", "PEACE REJECTED: TOTAL LIQUIDATION", "Iron Ridge PMC walked out of the Sol Peace Conference. All-out Era-4 hostilities engaged!", "URGENT", "WAR");
        return { ok: true, msg: "TOTAL LIQUIDATION: Peace rejected! Pilots +15 Resolve, 2.0x Salvage active, Era-4 Elite counter-attack incoming!" };
    }

    return { ok: false, msg: "INVALID SUMMIT RESOLUTION: " + string(_choice) };
};

// 4b. Revamped Mass Production Candidate Pools (docs/29)
mass_production_candidates = {
    faction_a: [
        { id: "ms_terran_ironclad_07", name: "GHA-07 Ironclad", doctrine: "Kinetic Trench Fortress", weapon: "Type-77 120mm Autocannon", armor: 2480, power: 12, speed: 45, combat: 480, sprite: spr_ms_ironclad_idle, req_armor: 180, req_power: 8, bounty: 1800000, royalty: 45000 },
        { id: "ms_terran_ballista_04", name: "TH-M04 Ballista", doctrine: "Quadruped Heavy Artillery", weapon: "Twin 200mm Heavy Howitzers", armor: 2350, power: 11, speed: 38, combat: 460, sprite: spr_ms_ballista_idle, req_armor: 170, req_power: 9, bounty: 1750000, royalty: 42000 },
        { id: "ms_terran_centurion_02", name: "TH-C02 Centurion", doctrine: "Hydraulic Linebreaker", weapon: "GAU-88 Rotary Heavy Vulcan", armor: 2200, power: 14, speed: 62, combat: 510, sprite: spr_ms_centurion_idle, req_armor: 160, req_power: 10, bounty: 1900000, royalty: 48000 },
        { id: "ms_terran_trenchcoat_09", name: "TH-T09 Trenchcoat", doctrine: "CQB Slugs & Smokescreen", weapon: "12-Gauge Heavy Slug Autoshotgun", armor: 2150, power: 10, speed: 50, combat: 430, sprite: spr_ms_trenchcoat_idle, req_armor: 155, req_power: 8, bounty: 1600000, royalty: 40000 }
    ],
    faction_b: [
        { id: "ms_colony_aether_01", name: "AET-01 Aether", doctrine: "Zero-G Agile Superiority", weapon: "Twin High-Yield Beam Carbines", armor: 1820, power: 16, speed: 85, combat: 490, sprite: spr_ms_aether_idle, req_armor: 120, req_power: 16, bounty: 2100000, royalty: 52000 },
        { id: "ms_colony_zephyr_05", name: "JCC-Z05 Zephyr", doctrine: "EW Sensor Jammer", weapon: "Pulse Laser Array & Jammer", armor: 1680, power: 15, speed: 92, combat: 470, sprite: spr_ms_zephyr_idle, req_armor: 110, req_power: 15, bounty: 2000000, royalty: 50000 },
        { id: "ms_colony_kepler_02", name: "JCC-K02 Kepler", doctrine: "Orbital Rail-Sniper", weapon: "Magnetic Linear Rail-Rifle", armor: 1720, power: 14, speed: 78, combat: 480, sprite: spr_ms_kepler_idle, req_armor: 115, req_power: 14, bounty: 2050000, royalty: 51000 },
        { id: "ms_colony_oberon_08", name: "JCC-O08 Oberon", doctrine: "Point-Defense Fleet Escort", weapon: "Thermal Beam Lance & PDS", armor: 1950, power: 17, speed: 80, combat: 510, sprite: spr_ms_oberon_idle, req_armor: 130, req_power: 17, bounty: 2200000, royalty: 54000 }
    ],
    faction_c: [
        { id: "ms_syndicate_hyena_12", name: "SCR-12 Hyena", doctrine: "Scrap Harpoon Scavenger", weapon: "Magnetic Harpoon & 80mm Flak", armor: 1980, power: 10, speed: 60, combat: 460, sprite: spr_ms_hyena_idle, req_armor: 130, req_power: 10, bounty: 1400000, royalty: 38000 },
        { id: "ms_syndicate_gorgon_04", name: "ARC-G04 Gorgon", doctrine: "Boarding Cutter & Ram", weapon: "Heavy Thermal Cutter Claw", armor: 2300, power: 12, speed: 52, combat: 490, sprite: spr_ms_gorgon_idle, req_armor: 145, req_power: 11, bounty: 1600000, royalty: 42000 },
        { id: "ms_syndicate_bloodhound_06", name: "ARC-B06 Bloodhound", doctrine: "Wheeled Pack Hunter", weapon: "Quad 70mm Rocket Pods", armor: 1850, power: 9, speed: 72, combat: 440, sprite: spr_ms_bloodhound_idle, req_armor: 120, req_power: 9, bounty: 1350000, royalty: 36000 },
        { id: "ms_syndicate_vandal_03", name: "ARC-V03 Vandal", doctrine: "Ambush Shrapnel & Decoys", weapon: "Flechette Autogun & Flares", armor: 1750, power: 10, speed: 66, combat: 430, sprite: spr_ms_vandal_idle, req_armor: 115, req_power: 9, bounty: 1300000, royalty: 35000 }
    ],
    faction_d: [
        { id: "ms_zaibatsu_muramasa_03", name: "ZAI-03 Muramasa", doctrine: "High-Frequency Tachyon Duelist", weapon: "High-Frequency Tachyon Katana", armor: 1950, power: 14, speed: 82, combat: 500, sprite: spr_ms_muramasa_idle, req_armor: 135, req_power: 14, bounty: 2400000, royalty: 58000 },
        { id: "ms_zaibatsu_kage_07", name: "ZBT-K07 Kage", doctrine: "Optical Camo Assassin", weapon: "Hyper-Velocity Needle Railgun", armor: 1650, power: 13, speed: 88, combat: 480, sprite: spr_ms_kage_idle, req_armor: 120, req_power: 13, bounty: 2300000, royalty: 55000 },
        { id: "ms_zaibatsu_ronin_04", name: "ZBT-R04 Ronin", doctrine: "Autonomous Sub-Drone Carrier", weapon: "Sub-Drone Swarm Pod & Naginata", armor: 2100, power: 16, speed: 75, combat: 520, sprite: spr_ms_ronin_idle, req_armor: 140, req_power: 15, bounty: 2500000, royalty: 60000 },
        { id: "ms_zaibatsu_tessen_09", name: "ZBT-T09 Tessen", doctrine: "EMP Neural Jammer & Deflector", weapon: "Broadband EMP Disruptor", armor: 1820, power: 15, speed: 78, combat: 470, sprite: spr_ms_tessen_idle, req_armor: 125, req_power: 14, bounty: 2250000, royalty: 54000 }
    ],
    faction_e: [
        { id: "ms_astran_chariot_01", name: "AST-01 Chariot", doctrine: "Zero-G Vernier Interceptor", weapon: "Twin Linear Particle Rifles", armor: 1750, power: 17, speed: 90, combat: 510, sprite: spr_ms_aether_idle, req_armor: 120, req_power: 16, bounty: 2200000, royalty: 55000 },
        { id: "ms_astran_seraph_04", name: "AST-04 Seraph", doctrine: "Radiator Beam Skirmisher", weapon: "Coherent Solar Particle Lance", armor: 1820, power: 18, speed: 84, combat: 530, sprite: spr_ms_aether_idle, req_armor: 125, req_power: 17, bounty: 2350000, royalty: 58000 },
        { id: "ms_astran_paladin_09", name: "AST-09 Paladin", doctrine: "Heavy LFIP Immersion Duelist", weapon: "Hyper-Velocity Beam Saber", armor: 2050, power: 19, speed: 82, combat: 540, sprite: spr_ms_aether_idle, req_armor: 135, req_power: 18, bounty: 2500000, royalty: 62000 },
        { id: "ms_astran_orion_06", name: "AST-06 Orion", doctrine: "Deep Void Monocular Sniper", weapon: "Tachyon Waveguide Long-Rifle", armor: 1650, power: 16, speed: 88, combat: 495, sprite: spr_ms_aether_idle, req_armor: 115, req_power: 15, bounty: 2150000, royalty: 53000 }
    ],
    faction_f: [
        { id: "ms_martian_phobos_01", name: "MAR-01 Phobos", doctrine: "Superconductive Cryo-Siege", weapon: "Cryo-Coil Superconductive Lance", armor: 2400, power: 19, speed: 68, combat: 560, sprite: spr_ms_ironclad_idle, req_armor: 155, req_power: 18, bounty: 2600000, royalty: 65000 },
        { id: "ms_martian_deimos_04", name: "MAR-04 Deimos", doctrine: "Sub-Basalt Burrowing Brawler", weapon: "High-Frequency Thermal Drill Claw", armor: 2550, power: 18, speed: 64, combat: 540, sprite: spr_ms_ironclad_idle, req_armor: 165, req_power: 17, bounty: 2500000, royalty: 62000 },
        { id: "ms_martian_vector_07", name: "MAR-07 Vector-Prime", doctrine: "Autonomous Hunter-Killer Swarm", weapon: "Zero-Point Beam Arrays & Sub-Pods", armor: 2200, power: 21, speed: 80, combat: 580, sprite: spr_ms_aether_idle, req_armor: 145, req_power: 20, bounty: 2800000, royalty: 70000 },
        { id: "ms_martian_ares_09", name: "MAR-09 Ares Logica", doctrine: "Logic God Heavy Anchor", weapon: "Tachyon Entropic Disruption Cannon", armor: 2700, power: 22, speed: 60, combat: 600, sprite: spr_ms_ironclad_idle, req_armor: 175, req_power: 21, bounty: 3000000, royalty: 75000 }
    ]
};

roll_playthrough_mass_production_selection = function(_forced_seed = undefined) {
    var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    for (var f = 0; f < array_length(_f_keys); f++) {
        var _fk = _f_keys[f];
        var _pool = variable_struct_get(mass_production_candidates, _fk);
        var _idx = 0;
        if (!is_undefined(_forced_seed)) {
            _idx = (_forced_seed + f * 7) % array_length(_pool);
        } else {
            _idx = irandom(array_length(_pool) - 1);
        }
        var _chosen = _pool[_idx];

        var _contract = variable_struct_get(mass_production_contracts, _fk);
        if (!is_undefined(_contract)) {
            _contract.baseline_suit_id = _chosen.id;
            _contract.baseline_suit_name = _chosen.name;
            _contract.doctrine = _chosen.doctrine;
            _contract.signature_weapon = _chosen.weapon;
            _contract.sprite_asset = _chosen.sprite;
            _contract.req_armor = _chosen.req_armor;
            _contract.req_power = _chosen.req_power;
            _contract.licensing_bounty = _chosen.bounty;
            _contract.royalty_per_turn = _chosen.royalty;
            _contract.combat_bonus = round(_chosen.combat / 25);
            _contract.candidate_index = _idx;
            show_debug_message("[MASS PRODUCTION VARIANCE] " + _fk + " ratified candidate " + string(_idx + 1) + "/4: " + _chosen.name + " (" + _chosen.doctrine + ")");
        }
    }
};

roll_playthrough_mass_production_selection();

factions_overthrown = [];
pmc_expeditions_launched = 0;

// 4c. Bilateral Diplomatic Relations Matrix & Geopolitical AI Engine (docs/21)
// Tracks 6 unique bilateral faction pairs, Tension (0-100), treaty timers, and state machines.
diplomatic_relations = {
    terran_colony: {
        pair_id: "terran_colony",
        faction_1: "faction_a",
        faction_2: "faction_b",
        name_1: "The Terran Coalition",
        name_2: "The Outer Colonies",
        state: "WAR", // WAR, COLD_WAR, TRUCE, ALLIANCE, NON_AGGRESSION
        tension: 88,
        base_friction: 3.0,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Orbital Colonial Sovereignty & Jovian Gas Mine Hegemony",
        historical_grievance: "Centuries of Earth-centric colonial taxation & repressive mineral tariffs",
        total_wars_fought: 4,
        war_duration_turns: 8,
        last_event_turn: 1
    },
    terran_syndicate: {
        pair_id: "terran_syndicate",
        faction_1: "faction_a",
        faction_2: "faction_c",
        name_1: "The Terran Coalition",
        name_2: "Rogue Mercenary Syndicates",
        state: "COLD_WAR",
        tension: 68,
        base_friction: 2.5,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Smuggling contraband past Earth orbital blockades",
        historical_grievance: "Ruthless federal crackdowns on free-trader merchant networks",
        total_wars_fought: 2,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    terran_zaibatsu: {
        pair_id: "terran_zaibatsu",
        faction_1: "faction_a",
        faction_2: "faction_d",
        name_1: "The Terran Coalition",
        name_2: "Apex Bio-Cybernetics Zaibatsu",
        state: "NON_AGGRESSION",
        tension: 35,
        base_friction: 1.0,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Corporate sovereign charter and patent tax disputes",
        historical_grievance: "Federal antitrust threats vs corporate sovereign immunity claims",
        total_wars_fought: 1,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    colony_syndicate: {
        pair_id: "colony_syndicate",
        faction_1: "faction_b",
        faction_2: "faction_c",
        name_1: "The Outer Colonies",
        name_2: "Rogue Mercenary Syndicates",
        state: "ALLIANCE",
        tension: 42,
        base_friction: 1.0,
        treaty_turns_left: 14,
        treaty_max_turns: 18,
        casus_belli: "Mutual defense pact against Earth imperial expansion",
        historical_grievance: "Syndicate price-gouging on life-support parts during blockades",
        total_wars_fought: 1,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    colony_zaibatsu: {
        pair_id: "colony_zaibatsu",
        faction_1: "faction_b",
        faction_2: "faction_d",
        name_1: "The Outer Colonies",
        name_2: "Apex Bio-Cybernetics Zaibatsu",
        state: "COLD_WAR",
        tension: 62,
        base_friction: 2.0,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Zaibatsu patent monopolies and cybernetic pilot debt indentures",
        historical_grievance: "Colony mineral strikes sabotaged by Zaibatsu black-ops contractors",
        total_wars_fought: 2,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    syndicate_zaibatsu: {
        pair_id: "syndicate_zaibatsu",
        faction_1: "faction_c",
        faction_2: "faction_d",
        name_1: "Rogue Mercenary Syndicates",
        name_2: "Apex Bio-Cybernetics Zaibatsu",
        state: "TRUCE",
        tension: 45,
        base_friction: 1.5,
        treaty_turns_left: 9,
        treaty_max_turns: 14,
        casus_belli: "Stolen neuro-link blueprints and pirated bioware tech",
        historical_grievance: "Cartel raids on offshore research installations",
        total_wars_fought: 3,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    terran_astran: {
        pair_id: "terran_astran",
        faction_1: "faction_a",
        faction_2: "faction_e",
        name_1: "The Terran Coalition",
        name_2: "The Sidereal Sovereign League",
        state: "WAR",
        tension: 92,
        base_friction: 3.5,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Universal Planetary Vacatur Edict vs Terran Territorial Sovereignty",
        historical_grievance: "Centuries of Earth-bound neglect and Astran calls to forcibly evacuate Earth",
        total_wars_fought: 3,
        war_duration_turns: 6,
        last_event_turn: 1
    },
    colony_astran: {
        pair_id: "colony_astran",
        faction_1: "faction_b",
        faction_2: "faction_e",
        name_1: "The Outer Colonies",
        name_2: "The Sidereal Sovereign League",
        state: "ALLIANCE",
        tension: 28,
        base_friction: 0.8,
        treaty_turns_left: 20,
        treaty_max_turns: 25,
        casus_belli: "Shared Spacenoid heritage and deep-space mutual defense",
        historical_grievance: "Disagreements over whether to reform trade with Earth or abandon Earth completely",
        total_wars_fought: 0,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    syndicate_astran: {
        pair_id: "syndicate_astran",
        faction_1: "faction_c",
        faction_2: "faction_e",
        name_1: "Rogue Mercenary Syndicates",
        name_2: "The Sidereal Sovereign League",
        state: "COLD_WAR",
        tension: 58,
        base_friction: 1.8,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Black-market mining incursions into Jovian ice rings",
        historical_grievance: "Syndicate piracy against Astran solar collector sails",
        total_wars_fought: 1,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    zaibatsu_astran: {
        pair_id: "zaibatsu_astran",
        faction_1: "faction_d",
        faction_2: "faction_e",
        name_1: "Apex Bio-Cybernetics Zaibatsu",
        name_2: "The Sidereal Sovereign League",
        state: "COLD_WAR",
        tension: 65,
        base_friction: 2.2,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Stolen LFIP liquid-breathing cockpit schematics vs Zaibatsu neuro-tech",
        historical_grievance: "Zaibatsu patent claims over Astran cryogenic genetic strains",
        total_wars_fought: 2,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    terran_martian: {
        pair_id: "terran_martian",
        faction_1: "faction_a",
        faction_2: "faction_f",
        name_1: "The Terran Coalition",
        name_2: "The Tharsis Machine Consensus",
        state: "WAR",
        tension: 96,
        base_friction: 4.0,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Vengeance for the Y142 Martian Colonization Flotilla ambush",
        historical_grievance: "Terrestrial corporate strikes that doomed the first 120,000 Martian colonists",
        total_wars_fought: 1,
        war_duration_turns: 0,
        last_event_turn: 1
    },
    zaibatsu_martian: {
        pair_id: "zaibatsu_martian",
        faction_1: "faction_d",
        faction_2: "faction_f",
        name_1: "Apex Bio-Cybernetics Zaibatsu",
        name_2: "The Tharsis Machine Consensus",
        state: "WAR",
        tension: 90,
        base_friction: 3.5,
        treaty_turns_left: 0,
        treaty_max_turns: 0,
        casus_belli: "Corporate attempts to infiltrate and seize the Ares Primus quantum core",
        historical_grievance: "Zaibatsu espionage black-ops probing subterranean Olympus Mons crypts",
        total_wars_fought: 1,
        war_duration_turns: 0,
        last_event_turn: 1
    }
};

// 4d. Live Diplomatic Cables Log (Command Deck Teletype Feed, docs/21)
diplomatic_cables_log = [
    {
        id: "cable_hist_01",
        turn: 1,
        sender: "The Terran Coalition",
        recipient: "The Outer Colonies",
        title: "DECLARATION OF UNRESTRICTED ENGAGEMENT",
        body: "Federal High Command authorizes unrestricted kinetic strikes along Sector 4 trenches. All colonial craft in Jovian orbit designated hostile.",
        priority: "URGENT",
        state: "WAR"
    },
    {
        id: "cable_hist_02",
        turn: 1,
        sender: "The Outer Colonies",
        recipient: "Rogue Mercenary Syndicates",
        title: "JOVIAN MUTUAL DEFENSE ACCORD RATIFIED",
        body: "Colonial Council ratifies mutual defense pact with Free-Trader Guilds. Joint patrols established along Jupiter orbital corridor.",
        priority: "HIGH",
        state: "ALLIANCE"
    },
    {
        id: "cable_hist_03",
        turn: 1,
        sender: "Apex Bio-Cybernetics Zaibatsu",
        recipient: "Rogue Mercenary Syndicates",
        title: "CEASEFIRE ACCORD: CALLISTO PATENT SETTLEMENT",
        body: "Hostilities suspended for 14 turns following neutral arbitration over seized cybernetic neural schematics.",
        priority: "NORMAL",
        state: "TRUCE"
    },
    {
        id: "cable_hist_04",
        turn: 1,
        sender: "The Terran Coalition",
        recipient: "Apex Bio-Cybernetics Zaibatsu",
        title: "FEDERAL-CORPORATE NON-AGGRESSION PACT",
        body: "Terran Ministry of Commerce confirms mutual non-aggression and preferential tariff status with Zaibatsu industrial habitats.",
        priority: "NORMAL",
        state: "NON_AGGRESSION"
    }
];

// Anti-Hegemonic Coalition Tracker (Balance-of-Power Anti-Blobbing, docs/21)
hegemon_faction_id = "";
coalition_active = false;


// 5. Contract Queues (docs/04)
active_contracts = [];       // Currently accepted contracts with active deadlines
available_contracts = [
    {
        id: "cnt_terran_convoy_01",
        faction: "faction_a",
        faction_name: "The Terran Coalition",
        type: "ESCORT_SORTIE",
        title: "OPERATION MAMMOTH ESCORT: TANK CONVOY DEFENSE",
        briefing: "Terran Coalition requires armored support to escort a supply convoy of T-720 Mammoth Battle Tanks through contested volcanic terrain.",
        required_tier: 1,
        required_quantity: 1,
        delivered_quantity: 0,
        payout_credits: 320000,
        reputation_gain: 15,
        reputation_penalty: -15,
        deadline_days: 25,
        days_remaining: 25,
        penalty_credits: 60000
    },
    {
        id: "cnt_colony_patrol_01",
        faction: "faction_b",
        faction_name: "The Outer Colonies",
        type: "INTERCEPTION_SORTIE",
        title: "SECTOR HARRIER: INTERCEPT SYNDICATE TECHNICALS",
        briefing: "Colony defense militia requests fast tactical interdiction against roving packs of pirate technicals threatening water mining claims.",
        required_tier: 1,
        required_quantity: 1,
        delivered_quantity: 0,
        payout_credits: 280000,
        reward_material_id: "mat_tritium",
        reward_material_amount: 5,
        reputation_gain: 20,
        reputation_penalty: -10,
        deadline_days: 18,
        days_remaining: 18,
        penalty_credits: 40000
    },
    {
        id: "cnt_syndicate_black_01",
        faction: "faction_c",
        faction_name: "Rogue Mercenary Syndicates",
        type: "BLACK_OPS_SALE",
        title: "BLACK MARKET RUN: EXPERIMENTAL TOKAMAK FLUX",
        briefing: "Smugglers will pay top dollar in refined Synthetic Flux for uncataloged magnetic containment rings. 35% Risk of Terran Intelligence leak!",
        required_tier: 1,
        required_quantity: 1,
        delivered_quantity: 0,
        payout_credits: 220000,
        reward_material_id: "mat_syn_flux",
        reward_material_amount: 8,
        tech_leak_risk_pct: 35,
        reputation_gain: 25,
        reputation_penalty: 0,
        deadline_days: 12,
        days_remaining: 12,
        penalty_credits: 0
    },
    {
        id: "cnt_zaibatsu_neural_01",
        faction: "faction_d",
        faction_name: "Apex Bio-Cybernetics Zaibatsu",
        type: "PROTOTYPE_BOUNTY",
        title: "PROJECT SUSANOO: NEURAL-SYNC HARMONIC CORE",
        briefing: "Director Renzo Takahashi requires an over-clocked Tokamak reactor core tuned to >=90% harmonic sync to field-test spinal neural-link interface latency.",
        required_tier: 2,
        required_quantity: 1,
        delivered_quantity: 0,
        payout_credits: 340000,
        reward_material_id: "mat_syn_flux",
        reward_material_amount: 10,
        reputation_gain: 20,
        reputation_penalty: -10,
        deadline_days: 15,
        days_remaining: 15,
        penalty_credits: 50000
    }
];

// 6. Standing Management Methods
get_standing = function(_faction_id) {
    return variable_struct_get(faction_standing, _faction_id) ?? 0;
};

get_reputation = function(_fk) {
    return get_standing(_fk);
};

set_standing = function(_faction_id, _val) {
    var _clamped = clamp(_val, -100, 100);
    variable_struct_set(faction_standing, _faction_id, _clamped);
    if (variable_struct_exists(factions, _faction_id)) {
        variable_struct_get(factions, _faction_id).standing = _clamped;
    }
    return _clamped;
};

modify_standing = function(_faction_id, _delta) {
    var _current = get_standing(_faction_id);
    return set_standing(_faction_id, _current + _delta);
};

// 7. Dynamic Macro War Map & Faction AI Diplomacy Engine (docs/04, docs/12, docs/21)

// 7a. Add Diplomatic Cable to Teletype Log
add_diplomatic_cable = function(_sender = "Unknown Command", _recipient = "Sol Network", _title = "Diplomatic Notice", _body = "", _priority = "NORMAL", _state = "COLD_WAR") {
    var _c_turn = (instance_exists(obj_GameManager)) ? obj_GameManager.current_turn : 1;
    var _cable = {
        id: "cable_" + string(_c_turn) + "_" + string(irandom(9999)),
        turn: _c_turn,
        sender: is_undefined(_sender) ? "Unknown Command" : string(_sender),
        recipient: is_undefined(_recipient) ? "Sol Network" : string(_recipient),
        title: is_undefined(_title) ? "Diplomatic Notice" : string(_title),
        body: is_undefined(_body) ? "" : string(_body),
        priority: is_undefined(_priority) ? "NORMAL" : string(_priority),
        state: is_undefined(_state) ? "COLD_WAR" : string(_state)
    };
    array_push(diplomatic_cables_log, _cable);
    if (array_length(diplomatic_cables_log) > 30) {
        array_delete(diplomatic_cables_log, 0, 1);
    }
    if (_priority == "URGENT" && instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("DIPLOMATIC CRISIS: " + _title, c_red);
    } else if (_priority == "HIGH" && instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("DIPLOMATIC NOTICE: " + _title, c_aqua);
    }
    return _cable;
};

// 7b. Query Bilateral Relation by Faction IDs
get_relation = function(_f1, _f2) {
    var _keys = variable_struct_get_names(diplomatic_relations);
    for (var k = 0; k < array_length(_keys); k++) {
        var _rel = variable_struct_get(diplomatic_relations, _keys[k]);
        if ((_rel.faction_1 == _f1 && _rel.faction_2 == _f2) || (_rel.faction_1 == _f2 && _rel.faction_2 == _f1)) {
            return _rel;
        }
    }
    return undefined;
};

get_relation_by_id = function(_pair_id) {
    if (variable_struct_exists(diplomatic_relations, _pair_id)) {
        return variable_struct_get(diplomatic_relations, _pair_id);
    }
    return undefined;
};

// 7c. Set Diplomatic State & Record Communique
set_diplomatic_state = function(_pair_id, _new_state, _duration, _reason) {
    var _rel = get_relation_by_id(_pair_id);
    if (is_undefined(_rel)) return;
    
    var _old_state = _rel.state;
    _rel.state = _new_state;
    _rel.treaty_turns_left = _duration;
    _rel.treaty_max_turns = _duration;
    _rel.last_event_turn = (instance_exists(obj_GameManager)) ? obj_GameManager.current_turn : 1;
    
    var _priority = (_new_state == "WAR") ? "URGENT" : ((_new_state == "ALLIANCE" || _new_state == "TRUCE") ? "HIGH" : "NORMAL");
    var _title = _rel.name_1 + " & " + _rel.name_2 + ": " + _new_state;
    var _body = _reason + " (State transitioned from " + _old_state + " to " + _new_state + ").";
    add_diplomatic_cable(_rel.name_1, _rel.name_2, _title, _body, _priority, _new_state);
};

// 7d. Modify Bilateral Tension (clamped 0 to 100)
modify_bilateral_tension = function(_pair_id, _delta, _reason) {
    var _rel = get_relation_by_id(_pair_id);
    if (is_undefined(_rel)) return;

    var _old = _rel.tension;
    _rel.tension = clamp(_rel.tension + _delta, 0, 100);

    // Alliance Paranoia Check (Break alliance if tension reaches 75+)
    if (_rel.state == "ALLIANCE" && _rel.tension >= 75) {
        if (_rel.tension >= 85) {
            declare_war(_pair_id, "ALLIED BETRAYAL: Mounting espionage and tensions reached 85+. Alliance shattered into open war!");
        } else {
            set_diplomatic_state(_pair_id, "COLD_WAR", 0, "ALLIANCE FRACTURE: Tension reached " + string(_rel.tension) + " due to mutual paranoia and espionage.");
        }
    }
    // Cold War Boiling Point Check (Escalate to War at 85+)
    else if ((_rel.state == "COLD_WAR" || _rel.state == "NON_AGGRESSION") && _rel.tension >= 85) {
        declare_war(_pair_id, "BOILING POINT: Bilateral tension reached " + string(_rel.tension) + " over " + _rel.casus_belli + ".");
    }
};

// 7e. Formal Declaration of War
declare_war = function(_pair_id, _casus_belli) {
    var _rel = get_relation_by_id(_pair_id);
    if (is_undefined(_rel)) return;

    _rel.state = "WAR";
    _rel.tension = max(88, _rel.tension);
    _rel.treaty_turns_left = 0;
    _rel.treaty_max_turns = 0;
    _rel.war_duration_turns = 0;
    _rel.total_wars_fought += 1;
    _rel.last_event_turn = (instance_exists(obj_GameManager)) ? obj_GameManager.current_turn : 1;

    var _title = "WAR DECLARED: " + string_upper(_rel.name_1) + " VS " + string_upper(_rel.name_2);
    var _body = "Hostilities commenced! Casus Belli: " + _casus_belli + ". All active treaties voided.";
    add_diplomatic_cable(_rel.name_1, _rel.name_2, _title, _body, "URGENT", "WAR");

    // Milestone 54: Visual Novel Geopolitical War Declaration Episode Dispatch
    if (instance_exists(obj_HQTerminal) && !scr_vn_is_active()) {
        if (_pair_id == "rel_tc" && !variable_struct_exists(_rel, "vn_war_shown")) {
            _rel.vn_war_shown = true;
            scr_vn_start_episode("ep_war_terran_vs_colony");
        } else if (_pair_id == "rel_cz" && !variable_struct_exists(_rel, "vn_war_shown")) {
            _rel.vn_war_shown = true;
            scr_vn_start_episode("ep_war_zaibatsu_vs_tharsis");
        } else if ((_pair_id == "rel_ts" || _pair_id == "rel_cs" || _pair_id == "rel_sc") && !variable_struct_exists(_rel, "vn_war_shown")) {
            _rel.vn_war_shown = true;
            scr_vn_start_episode("ep_war_syndicate_vs_sidereal");
        }
    }
};

// 7f. Broker Ceasefire Truce
broker_truce = function(_pair_id, _duration, _reason) {
    var _rel = get_relation_by_id(_pair_id);
    if (is_undefined(_rel)) return;

    _rel.state = "TRUCE";
    _rel.tension = 40;
    _rel.treaty_turns_left = _duration;
    _rel.treaty_max_turns = _duration;
    _rel.war_duration_turns = 0;
    _rel.last_event_turn = (instance_exists(obj_GameManager)) ? obj_GameManager.current_turn : 1;

    var _title = "CEASEFIRE ACCORD: " + string_upper(_rel.name_1) + " - " + string_upper(_rel.name_2);
    var _body = "Armistice signed for " + string(_duration) + " turns. " + _reason;
    add_diplomatic_cable(_rel.name_1, _rel.name_2, _title, _body, "HIGH", "TRUCE");

    // Milestone 54: Visual Novel Geopolitical Ceasefire Episode Dispatch
    if (instance_exists(obj_HQTerminal) && !scr_vn_is_active()) {
        if (_pair_id == "rel_tc") {
            scr_vn_start_episode("ep_ceasefire_terran_colony");
        } else if (_pair_id == "rel_cz") {
            scr_vn_start_episode("ep_ceasefire_zaibatsu_tharsis");
        }
    }
};

// 7g. Broker Coalition Alliance
broker_alliance = function(_pair_id, _duration, _reason) {
    var _rel = get_relation_by_id(_pair_id);
    if (is_undefined(_rel)) return;

    _rel.state = "ALLIANCE";
    _rel.tension = max(20, _rel.tension - 25);
    _rel.treaty_turns_left = _duration;
    _rel.treaty_max_turns = _duration;
    _rel.war_duration_turns = 0;
    _rel.last_event_turn = (instance_exists(obj_GameManager)) ? obj_GameManager.current_turn : 1;

    var _title = "MUTUAL DEFENSE ALLIANCE: " + string_upper(_rel.name_1) + " + " + string_upper(_rel.name_2);
    var _body = "Military alliance ratified for " + string(_duration) + " turns. Joint defense pact established. " + _reason;
    add_diplomatic_cable(_rel.name_1, _rel.name_2, _title, _body, "HIGH", "ALLIANCE");
};

// 7h. Turn Evaluation: Faction AI Geopolitical Simulation (docs/21)
evaluate_faction_ai_turn = function() {
    ensure_wave2_faction_state();
    var _truce_frozen = (counter_hegemony_bloc.peace_truce_turns_left > 0);
    var _keys = variable_struct_get_names(diplomatic_relations);

    for (var k = 0; k < array_length(_keys); k++) {
        var _pid = _keys[k];
        var _rel = variable_struct_get(diplomatic_relations, _pid);

        // 1. Decrement treaty countdowns
        if (_rel.treaty_turns_left > 0) {
            _rel.treaty_turns_left -= 1;
        }

        // 2. State-Specific Dynamics & Mathematical Balancing (docs/21)
        switch (_rel.state) {
            case "ALLIANCE":
                // Core Rule: Alliance Paranoia (+2.5 Tension/turn) to ensure alliances are NOT permanent!
                _rel.tension = min(100, _rel.tension + 2.5);

                // Check for treaty expiration or paranoia fracture (tension >= 75)
                if (_rel.treaty_turns_left <= 0 || _rel.tension >= 75) {
                    if (_rel.tension >= 85 && !_truce_frozen) {
                        declare_war(_pid, "Alliance shattered in betrayal after covert espionage incident!");
                    } else {
                        set_diplomatic_state(_pid, "COLD_WAR", 0, "Alliance expired amidst mutual suspicion and border friction.");
                    }
                }
                break;

            case "TRUCE":
                // Truce Exhaustion: Tension cools by -2.0 per turn
                _rel.tension = max(0, _rel.tension - 2.0);

                // Check for truce expiration
                if (_rel.treaty_turns_left <= 0) {
                    if (_rel.tension >= 60) {
                        set_diplomatic_state(_pid, "COLD_WAR", 0, "Ceasefire accord expired with unresolved territorial grievances.");
                    } else {
                        set_diplomatic_state(_pid, "NON_AGGRESSION", 0, "Ceasefire normalized into fragile border non-aggression.");
                    }
                }
                break;

            case "COLD_WAR":
                // Drift by Base Friction + minor variance
                var _c_drift = _rel.base_friction + irandom_range(-1, 2);
                _rel.tension = clamp(_rel.tension + _c_drift, 0, 100);

                if (_rel.tension >= 85 && !_truce_frozen) {
                    declare_war(_pid, "Covert skirmishes breached the threshold of full-scale warfare.");
                }
                break;

            case "NON_AGGRESSION":
                // Low tension drift
                var _n_drift = (_rel.base_friction * 0.5) + irandom_range(-1, 1);
                _rel.tension = clamp(_rel.tension + _n_drift, 0, 100);

                if (_rel.tension >= 50) {
                    set_diplomatic_state(_pid, "COLD_WAR", 0, "Ideological tension and trade tariffs eroded non-aggression pact.");
                }
                break;

            case "WAR":
                _rel.war_duration_turns += 1;
                // War exhaustion rolls after prolonged conflict (10+ turns)
                if (_rel.war_duration_turns >= 10 && random(100) < 22.0) {
                    broker_truce(_pid, irandom_range(10, 18), "Severe military attrition forces both factions to accept armistice terms.");
                }
                break;
        }
    }

    // 3. Balance-of-Power Anti-Blobbing (Rubber-Banding, docs/21)
    // Check if any single faction controls > 40% of Sol territory
    var _tc = territory_control;
    var _pcts = [
        { id: "faction_a", name: "The Terran Coalition", pct: variable_struct_get(_tc, "terran_pct") ?? 35 },
        { id: "faction_b", name: "The Outer Colonies", pct: variable_struct_get(_tc, "colony_pct") ?? 28 },
        { id: "faction_c", name: "Rogue Mercenary Syndicates", pct: variable_struct_get(_tc, "syndicate_pct") ?? 14 },
        { id: "faction_d", name: "Apex Bio-Cybernetics Zaibatsu", pct: variable_struct_get(_tc, "zaibatsu_pct") ?? 11 },
        { id: "faction_e", name: "The Sidereal Sovereign League", pct: variable_struct_get(_tc, "astran_pct") ?? 12 },
        { id: "faction_f", name: "The Tharsis Machine Consensus", pct: variable_struct_get(_tc, "martian_pct") ?? 0 }
    ];

    var _hegemon = undefined;
    for (var p = 0; p < array_length(_pcts); p++) {
        if (_pcts[p].pct >= 40) {
            _hegemon = _pcts[p];
            break;
        }
    }

    if (!is_undefined(_hegemon)) {
        hegemon_faction_id = _hegemon.id;
        coalition_active = true;

        // Threat surge: Decrease bilateral tensions between the other 3 factions by -15
        for (var k2 = 0; k2 < array_length(_keys); k2++) {
            var _r2 = variable_struct_get(diplomatic_relations, _keys[k2]);
            if (_r2.faction_1 != _hegemon.id && _r2.faction_2 != _hegemon.id) {
                _r2.tension = max(10, _r2.tension - 2.0);

                // Auto-broker Emergency Coalition Alliance if in Cold War or Non-Aggression
                if (_r2.state != "ALLIANCE" && _r2.state != "WAR" && _r2.tension < 55) {
                    broker_alliance(_keys[k2], irandom_range(12, 20), "EMERGENCY COALITION: United defense pact formed against dominant " + _hegemon.name + " (" + string(_hegemon.pct) + "% Sol Control)!");
                }
            }
        }
    } else if (coalition_active) {
        // Hegemon was beaten back below 38%
        var _max_pct = max(_tc.terran_pct, _tc.colony_pct, _tc.syndicate_pct, _tc.zaibatsu_pct);
        if (_max_pct < 35) {
            coalition_active = false;
            hegemon_faction_id = "";
            add_diplomatic_cable("Solar Council", "All Factions", "COALITION DISSOLVED: Sol Balance Restored", "Anti-hegemonic emergency measures deactivated as territory balances re-stabilize.", "NORMAL", "COLD_WAR");
        }
    }

    // 4. Individual Faction AI Brains & Dynamic Behavioral State Evaluation (docs/36, docs/37)
    var _f_ids = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    for (var fi = 0; fi < array_length(_f_ids); fi++) {
        var _fid = _f_ids[fi];
        var _f = variable_struct_get(factions, _fid);
        if (is_struct(_f) && variable_struct_exists(_f, "offensive_broken_turns") && _f.offensive_broken_turns > 0) {
            _f.offensive_broken_turns = max(0, _f.offensive_broken_turns - 1);
        }
        var _fpct = 20;
        if (_fid == "faction_a") _fpct = variable_struct_get(_tc, "terran_pct") ?? 35;
        else if (_fid == "faction_b") _fpct = variable_struct_get(_tc, "colony_pct") ?? 28;
        else if (_fid == "faction_c") _fpct = variable_struct_get(_tc, "syndicate_pct") ?? 14;
        else if (_fid == "faction_d") _fpct = variable_struct_get(_tc, "zaibatsu_pct") ?? 11;
        else if (_fid == "faction_e") _fpct = variable_struct_get(_tc, "astran_pct") ?? 12;
        else if (_fid == "faction_f") _fpct = variable_struct_get(_tc, "martian_pct") ?? 0;

        // Special handling: Tharsis Machine Consensus Awakening (Doc 37, Doc 39)
        if (_fid == "faction_f" && ((variable_struct_get(_f, "is_dormant") ?? false) || !mars_unlocked)) {
            var _cur_turn = (instance_exists(obj_GameManager)) ? obj_GameManager.current_turn : 1;
            if (_cur_turn >= 15) {
                _f.is_dormant = false;
                if (!mars_unlocked) {
                    scr_territory_unlock_mars();
                }
            }
        }

        // Check if currently engaged in active WAR with any faction
        var _in_war = false;
        for (var wk = 0; wk < array_length(_keys); wk++) {
            var _wrel = variable_struct_get(diplomatic_relations, _keys[wk]);
            if ((_wrel.faction_1 == _fid || _wrel.faction_2 == _fid) && _wrel.state == "WAR") {
                _in_war = true;
                break;
            }
        }

        var _old_ai_state = variable_struct_get(_f, "ai_state") ?? "PEACE";

        // DESPERATE STATE: Territory <= 18% OR Military Strength <= 25
        if (_fpct <= 18 || _f.military_strength_score <= 25) {
            _f.ai_state = "DESPERATE";
            _f.contract_bounty_multiplier = 2.0; // Emergency bailout tenders pay +100% bounties!
            if (!_f.superweapon_unsealed) {
                _f.superweapon_unsealed = true;
                var _sw_name = variable_struct_get(_f, "superweapon_name") ?? "Apex Prototype";
                add_diplomatic_cable(_f.name, "All Solar Factions", "EMERGENCY MEASURE: UNSEALED FORBIDDEN WARFRAME", _f.name + " unseals forbidden warframe [" + _sw_name + "] and issues emergency PMC bailout tenders (+100% Bounty)!", "URGENT", "WAR");
            }
        }
        // WINNING STATE: Territory >= 38% OR Military Strength >= 70
        else if (_fpct >= 38 || _f.military_strength_score >= 70) {
            _f.ai_state = "WINNING";
            _f.contract_bounty_multiplier = 0.85; // Imperial hubris squeezes mercenary profit margins
            if (_old_ai_state != "WINNING") {
                add_diplomatic_cable(_f.name, "All Solar Factions", "HEGEMONIC ASCENDANCY CLAIMED", _f.name + " claims strategic superiority across Sol. Planetary tariffs and mineral quotas enforced.", "HIGH", "COLD_WAR");
            }
        }
        // STANDARD WAR
        else if (_in_war) {
            _f.ai_state = "STANDARD_WAR";
            _f.contract_bounty_multiplier = 1.25;
        }
        // PEACE
        else {
            _f.ai_state = "PEACE";
            _f.contract_bounty_multiplier = 1.0;
        }
    }

    evaluate_counter_hegemony_bloc();
};

// 7i-2. Flagship Fleet Siege Evaluator (Doc 64 - Hostile Faction Full Fleet Assault)
evaluate_flagship_siege_assault = function() {
    ensure_wave2_faction_state();
    if (counter_hegemony_bloc.peace_truce_turns_left > 0) {
        return { active: false };
    }
    if (instance_exists(obj_GameManager)) {
        if (variable_instance_exists(obj_GameManager, "flagship_captured_game_over") && obj_GameManager.flagship_captured_game_over) {
            return { active: false };
        }
        if (variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship) && (variable_struct_get(obj_GameManager.flagship, "under_siege") ?? false)) {
            return { active: false };
        }
    }
    var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e"];
    if (variable_instance_exists(id, "mars_unlocked") && mars_unlocked) {
        array_push(_f_keys, "faction_f");
    }
    for (var i = 0; i < array_length(_f_keys); i++) {
        var _fid = _f_keys[i];
        var _std = get_standing(_fid);
        var _f = variable_struct_exists(factions, _fid) ? variable_struct_get(factions, _fid) : undefined;
        if (!is_undefined(_f) && is_struct(_f)) {
            if (variable_struct_exists(_f, "siege_cooldown") && _f.siege_cooldown > 0) {
                _f.siege_cooldown--;
            }
            if ((variable_struct_get(_f, "offensive_broken_turns") ?? 0) > 0) continue;
            if ((variable_struct_get(_f, "siege_cooldown") ?? 0) > 0) continue;
            if (_std <= -80) {
                _f.siege_cooldown = 15; // 15 turns between full armada assault incursions
                var _f_name = variable_struct_exists(_f, "name") ? _f.name : "Hostile Superpower";
                
                add_diplomatic_cable(_f_name, "PMC Hephaestus", "TOTAL WAR: OPERATION FORGE BREACH", 
                    _f_name + " high command drops all restraint. An armada task force has been dispatched to execute [OPERATION FORGE BREACH] and storm the Hephaestus foundry ship directly!", 
                    "URGENT", "WAR");
                    
                if (instance_exists(obj_HQTerminal)) {
                    obj_HQTerminal.show_toast("RED ALERT: " + _f_name + " ARMADA INTERCEPTING FLAGSHIP!", c_red);
                }
                
                return {
                    active: true,
                    faction_id: _fid,
                    faction_name: _f_name,
                    title: "OPERATION FORGE BREACH: FLAGSHIP UNDER SIEGE"
                };
            }
        }
    }
    return { active: false };
};

// 7i. Player Mercenary Diplomatic Actions (docs/21)
player_broker_ceasefire = function(_pair_id) {
    if (!instance_exists(obj_GameManager)) return false;
    var _gm = obj_GameManager;
    var _cost = 50000;
    if (_gm.funds < _cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: Ceasefire diplomacy costs " + string(_cost) + " Cr!", c_red);
        return false;
    }

    var _rel = get_relation_by_id(_pair_id);
    if (is_undefined(_rel)) return false;
    if (_rel.state != "WAR") {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("CANNOT BROKER TRUCE: Factions are not at WAR!", c_yellow);
        return false;
    }

    _gm.funds -= _cost;
    broker_truce(_pair_id, 14, "PMC diplomatic envoy negotiated ceasefire accord.");
    if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("CEASEFIRE RATIFIED: " + _rel.name_1 + " & " + _rel.name_2 + " sign 14-turn truce (-50,000 Cr)!", c_lime);
    return true;
};

player_provoke_crisis = function(_pair_id) {
    if (!instance_exists(obj_GameManager)) return false;
    var _gm = obj_GameManager;
    var _cost = 40000;
    if (_gm.funds < _cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: False-flag strike costs " + string(_cost) + " Cr!", c_red);
        return false;
    }

    var _rel = get_relation_by_id(_pair_id);
    if (is_undefined(_rel)) return false;

    _gm.funds -= _cost;
    modify_bilateral_tension(_pair_id, 25, "PMC false-flag provocation escalated border crisis.");
    if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("PROVOCATION SUCCESSFUL: Tension spiked +25 between " + _rel.name_1 + " and " + _rel.name_2 + " (-40,000 Cr)!", c_orange);
    return true;
};

player_negotiate_coalition = function(_pair_id) {
    if (!instance_exists(obj_GameManager)) return false;
    var _gm = obj_GameManager;
    var _cost = 60000;
    if (_gm.funds < _cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: Coalition pact costs " + string(_cost) + " Cr!", c_red);
        return false;
    }

    var _rel = get_relation_by_id(_pair_id);
    if (is_undefined(_rel)) return false;
    if (_rel.state == "WAR") {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("CANNOT ALLY: Factions are actively at WAR! Broker a truce first.", c_red);
        return false;
    }

    _gm.funds -= _cost;
    broker_alliance(_pair_id, 18, "PMC-brokered defense treaty ratified.");
    if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ALLIANCE RATIFIED: 18-turn Mutual Defense Treaty between " + _rel.name_1 + " and " + _rel.name_2 + " (-60,000 Cr)!", c_aqua);
    return true;
};

// 7j. Dynamic Macro War Map Simulation (Refactored with 6-Pair Diplomacy & Alliances)
simulate_war_turn = function() {
    ensure_wave2_faction_state();
    if (peace_annex_only && counter_hegemony_bloc.peace_truce_turns_left > 0) {
        territory_control.last_shift_report = "SOL CHARTER TRUCE ACTIVE (" + string(counter_hegemony_bloc.peace_truce_turns_left) + " turns remaining) - Superpower-vs-PMC hostilities frozen (peaceful annexations only).";
        return;
    }
    if (counter_hegemony_bloc.peace_truce_turns_left > 0) {
        territory_control.last_shift_report = "SOL CHARTER TRUCE ACTIVE (" + string(counter_hegemony_bloc.peace_truce_turns_left) + " turns remaining) - Superpower-vs-PMC hostilities frozen.";
        return;
    }
    var _mp_war_bonus = function(_fid) {
        if (!variable_struct_exists(mass_production_contracts, _fid)) return 0;
        var _mp = variable_struct_get(mass_production_contracts, _fid);
        if (!is_struct(_mp) || !(variable_struct_get(_mp, "replaced") ?? false)) return 0;
        if ((variable_struct_get(_mp, "adoption_stage") ?? "UNADOPTED") == "TOOLING") return 0;
        var _u = variable_struct_get(_mp, "active_frontline_units") ?? 0;
        if (_u <= 0) return 0;
        return (variable_struct_get(_mp, "combat_bonus") ?? 18) + min(30, floor(_u / 8));
    };
    var _t_bonus = _mp_war_bonus("faction_a");
    var _c_bonus = _mp_war_bonus("faction_b");
    var _s_bonus = _mp_war_bonus("faction_c");
    var _z_bonus = _mp_war_bonus("faction_d");
    var _e_bonus = _mp_war_bonus("faction_e");
    var _f_bonus = _mp_war_bonus("faction_f");

    // Check Alliance Defense Reinforcement (+12 power per active ally)
    var _allies_t = 0;
    var _allies_c = 0;
    var _allies_s = 0;
    var _allies_z = 0;
    var _allies_e = 0;
    var _allies_f = 0;

    var _keys = variable_struct_get_names(diplomatic_relations);
    for (var k = 0; k < array_length(_keys); k++) {
        var _r = variable_struct_get(diplomatic_relations, _keys[k]);
        if (_r.state == "ALLIANCE") {
            if (_r.faction_1 == "faction_a" || _r.faction_2 == "faction_a") _allies_t += 12;
            if (_r.faction_1 == "faction_b" || _r.faction_2 == "faction_b") _allies_c += 12;
            if (_r.faction_1 == "faction_c" || _r.faction_2 == "faction_c") _allies_s += 12;
            if (_r.faction_1 == "faction_d" || _r.faction_2 == "faction_d") _allies_z += 12;
            if (_r.faction_1 == "faction_e" || _r.faction_2 == "faction_e") _allies_e += 12;
            if (_r.faction_1 == "faction_f" || _r.faction_2 == "faction_f") _allies_f += 12;
        }
    }

    var _terran_pwr    = factions.faction_a.military_strength_score + _t_bonus + _allies_t;
    var _colony_pwr    = factions.faction_b.military_strength_score + _c_bonus + _allies_c;
    var _syndicate_pwr = factions.faction_c.military_strength_score + _s_bonus + _allies_s;
    var _zaibatsu_pwr  = factions.faction_d.military_strength_score + _z_bonus + _allies_z;
    var _astran_pwr    = factions.faction_e.military_strength_score + _e_bonus + _allies_e;
    var _martian_pwr   = factions.faction_f.military_strength_score + _f_bonus + _allies_f;

    var _clash_reports = [];
    var _brk_a = ((variable_struct_get(factions.faction_a, "offensive_broken_turns") ?? 0) > 0);
    var _brk_b = ((variable_struct_get(factions.faction_b, "offensive_broken_turns") ?? 0) > 0);
    var _brk_c = ((variable_struct_get(factions.faction_c, "offensive_broken_turns") ?? 0) > 0);
    var _brk_d = ((variable_struct_get(factions.faction_d, "offensive_broken_turns") ?? 0) > 0);
    var _brk_e = ((variable_struct_get(factions.faction_e, "offensive_broken_turns") ?? 0) > 0);
    var _brk_f = ((variable_struct_get(factions.faction_f, "offensive_broken_turns") ?? 0) > 0);

    // Gundam-Style Planetary & Orbital Territory Clashes (Doc 39)
    var _territory_clash_reports = scr_territory_simulate_faction_clash();
    for (var tcr = 0; tcr < array_length(_territory_clash_reports); tcr++) {
        array_push(_clash_reports, _territory_clash_reports[tcr]);
        if (tcr > 0 && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "last_turn_events")) {
            array_push(obj_GameManager.last_turn_events, _territory_clash_reports[tcr]);
        }
    }

    // Clash 1: Terran vs Colony (if at WAR)
    var _rel_tc = get_relation("faction_a", "faction_b");
    if (!is_undefined(_rel_tc) && _rel_tc.state == "WAR") {
        var _clash = (_terran_pwr - _colony_pwr) + irandom_range(-6, 6);
        if (!_brk_a && _clash > 4 && territory_control.colony_pct > 5) {
            var _shift = irandom_range(1, 3);
            territory_control.terran_pct = min(75, territory_control.terran_pct + _shift);
            territory_control.colony_pct = max(0, territory_control.colony_pct - _shift);
            var _rep = (mass_production_contracts.faction_a.replaced) ? 
                ("Terran Coalition fielding " + mass_production_contracts.faction_a.replacement_name + " captures orbital sector (+ " + string(_shift) + "% control)!") :
                ("Terran armored line breaches Colony defenses in Sector 4 (+ " + string(_shift) + "% control)!");
            array_push(_clash_reports, _rep);
            scr_pilot_simulate_ai_clash("faction_a", "faction_b", true, "Sector 4 Orbital");
        } else if (!_brk_b && _clash < -4 && territory_control.terran_pct > 5) {
            var _shift = irandom_range(1, 3);
            territory_control.colony_pct = min(75, territory_control.colony_pct + _shift);
            territory_control.terran_pct = max(0, territory_control.terran_pct - _shift);
            var _rep = (mass_production_contracts.faction_b.replaced) ?
                ("Colony aces in " + mass_production_contracts.faction_b.replacement_name + " shatter Terran line (+ " + string(_shift) + "% control)!") :
                ("Outer Colonies space wing seizes Terran staging perimeter (+ " + string(_shift) + "% control)!");
            array_push(_clash_reports, _rep);
            scr_pilot_simulate_ai_clash("faction_a", "faction_b", false, "Terran Staging Perimeter");
        }
    }

    // Clash 2: Syndicate Opportunism / War vs Terran
    var _rel_ts = get_relation("faction_a", "faction_c");
    if (!is_undefined(_rel_ts) && _rel_ts.state == "WAR" && territory_control.terran_pct > 5) {
        if (!_brk_c && _syndicate_pwr >= 35 && random(100) < 45) {
            territory_control.syndicate_pct = min(35, territory_control.syndicate_pct + 1);
            territory_control.terran_pct = max(0, territory_control.terran_pct - 1);
            array_push(_clash_reports, "Rogue Syndicates conduct hit-and-run raids on Terran supply depots (+1% Syndicate)!");
            scr_pilot_simulate_ai_clash("faction_c", "faction_a", true, "Terran Supply Depot");
        }
    }

    // Clash 3: Zaibatsu Operations
    var _rel_cz = get_relation("faction_b", "faction_d");
    if (!is_undefined(_rel_cz) && _rel_cz.state == "WAR" && territory_control.colony_pct > 5) {
        if (!_brk_d && _zaibatsu_pwr >= 45 && random(100) < 40) {
            territory_control.zaibatsu_pct = min(35, territory_control.zaibatsu_pct + 1);
            territory_control.colony_pct = max(0, territory_control.colony_pct - 1);
            array_push(_clash_reports, "Apex Zaibatsu cyber-legions seize Jovian mining nodes from Colonies (+1% Zaibatsu)!");
            scr_pilot_simulate_ai_clash("faction_d", "faction_b", true, "Jovian Mining Node");
        }
    }

    // Rebalance total percentages to ensure 100% total (accounting for all 6 AI factions + PMC dominion)
    var _astran_pct = variable_struct_exists(territory_control, "astran_pct") ? territory_control.astran_pct : 0;
    var _martian_pct = variable_struct_exists(territory_control, "martian_pct") ? territory_control.martian_pct : 0;
    var _total_factions = territory_control.terran_pct + territory_control.colony_pct + territory_control.syndicate_pct + territory_control.zaibatsu_pct + _astran_pct + _martian_pct;
    var _target_total = 100 - territory_control.pmc_pct;
    if (_total_factions != _target_total && _total_factions > 0) {
        var _diff = _target_total - _total_factions;
        territory_control.terran_pct = max(2, territory_control.terran_pct + _diff);
    }

    if (array_length(_clash_reports) > 0) {
        var _cap_toast = "";
        for (var _ci = 0; _ci < array_length(_clash_reports); _ci++) {
            if (string_copy(string(_clash_reports[_ci]), 1, 2) == "! ") {
                _cap_toast = string(_clash_reports[_ci]);
                break;
            }
        }
        territory_control.last_shift_report = _clash_reports[0];
        if (instance_exists(obj_HQTerminal)) {
            if (_cap_toast != "") {
                obj_HQTerminal.show_toast(_cap_toast, c_orange);
            } else {
                obj_HQTerminal.show_toast("WAR INTEL: " + _clash_reports[0], c_yellow);
            }
        }
    } else {
        territory_control.last_shift_report = "Frontlines static across Sol sectors. Defensive fortifications holding.";
    }
};


// 7b. Pitch Mass-Production Replacement Doctrine (docs/12)
pitch_mass_production_replacement = function(_faction_id, _blueprint_id, _custom_name) {
    if (!variable_struct_exists(mass_production_contracts, _faction_id)) return false;
    var _mp = variable_struct_get(mass_production_contracts, _faction_id);
    if (_mp.replaced) {
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("ALREADY LICENSED: " + _mp.faction_name + " already mass-produces your " + _mp.replacement_name + "!", c_yellow);
        }
        return false;
    }

    var _std = get_standing(_faction_id);
    if (_std < 10) {
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("REJECTED: Standing with " + _mp.faction_name + " too low (" + string(_std) + "/10 needed)!", c_red);
        }
        return false;
    }

    var _has_physical_sample = false;
    if (instance_exists(obj_GameManager)) {
        _has_physical_sample = (array_length(obj_GameManager.inventory.deployable_mechs) > 0);
    }
    if (!_has_physical_sample) {
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("REJECTED: Must have at least 1 functional prototype in Hangar for Ordnance trials!", c_red);
        }
        return false;
    }

    _mp.replaced = true;
    _mp.replacement_blueprint_id = _blueprint_id;
    var _raw_pname = (_custom_name != "") ? _custom_name : "Player Proprietary Chassis";
    _mp.source_player_name = _raw_pname;
    _mp.replacement_name = scr_faction_generate_adopted_designation(_faction_id, _raw_pname, 1);
    _mp.exported_livery_col = scr_faction_get_livery_color(_faction_id);

    // A-059: Snapshot adopted prototype stats & sprite onto _mp so subsequent Trials/Patrols use the adopted suit
    var _pm_src = undefined;
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "inventory")) {
        var _pm_bps = variable_struct_get(obj_GameManager.inventory, "certified_blueprints") ?? [];
        for (var _pbi = 0; _pbi < array_length(_pm_bps); _pbi++) {
            var _pb = _pm_bps[_pbi];
            if (is_struct(_pb) && string(variable_struct_get(_pb, "blueprint_id") ?? (variable_struct_get(_pb, "id") ?? "")) == string(_blueprint_id)) {
                _pm_src = _pb;
                break;
            }
        }
        if (!is_struct(_pm_src)) {
            var _pm_dms = variable_struct_get(obj_GameManager.inventory, "deployable_mechs") ?? [];
            for (var _pmi = 0; _pmi < array_length(_pm_dms); _pmi++) {
                var _pdm = _pm_dms[_pmi];
                if (is_struct(_pdm) && string(variable_struct_get(_pdm, "blueprint_id") ?? "") == string(_blueprint_id)) {
                    _pm_src = _pdm;
                    break;
                }
            }
            if (!is_struct(_pm_src) && array_length(_pm_dms) > 0) _pm_src = _pm_dms[0];
        }
    }
    if (is_struct(_pm_src)) {
        var _pms_spr = variable_struct_get(_pm_src, "sprite_asset") ?? -1;
        var _pms_aid = string(variable_struct_get(_pm_src, "alloy_id") ?? "alloy_vanguard_comp");
        var _pms_grd = string(variable_struct_get(_pm_src, "locked_grade") ?? (variable_struct_get(_pm_src, "quality_grade") ?? "C"));
        var _pms_wpn = variable_struct_get(_pm_src, "weapons") ?? [];
        var _pms_pc  = variable_struct_get(_pm_src, "part_composition");
        var _pms_arm = variable_struct_get(_pm_src, "armor_rating") ?? 700;
        var _pms_pwr = variable_struct_get(_pm_src, "power_output") ?? (variable_struct_get(_pm_src, "net_power") ?? 14);
        var _pms_spd = variable_struct_get(_pm_src, "speed") ?? (variable_struct_get(_pm_src, "boost_speed") ?? 65);
        var _pms_cr  = variable_struct_get(_pm_src, "combat_rating") ?? 500;
        var _pms_cid = string(variable_struct_get(_pm_src, "chassis_id") ?? (variable_struct_get(_pm_src, "mech_type") ?? _blueprint_id));
        _mp.sprite_asset = _pms_spr;
        _mp.exported_sprite_asset = _pms_spr;
        _mp.replacement_sprite_asset = _pms_spr;
        _mp.exported_armor = _pms_arm;
        _mp.replacement_armor = _pms_arm;
        _mp.exported_power = _pms_pwr;
        _mp.replacement_power = _pms_pwr;
        _mp.exported_speed = _pms_spd;
        _mp.replacement_speed = _pms_spd;
        _mp.exported_combat_rating = _pms_cr;
        _mp.replacement_combat_rating = _pms_cr;
        _mp.replacement_chassis_id = _pms_cid;
        _mp.exported_grade = _pms_grd;
        _mp.exported_quality_grade = _pms_grd;
        _mp.quality_grade = _pms_grd;
        _mp.exported_alloy_id = _pms_aid;
        _mp.alloy_id = _pms_aid;
        _mp.exported_weapons = _pms_wpn;
        _mp.weapons = _pms_wpn;
        _mp.exported_part_composition = _pms_pc;
        _mp.part_composition = _pms_pc;
        _mp.is_player_custom = true;
        _mp.weapon_overlay_primary = string(variable_struct_get(_pm_src, "weapon_overlay_primary") ?? "");
        _mp.weapon_overlay_secondary = string(variable_struct_get(_pm_src, "weapon_overlay_secondary") ?? "");
        var _pms_acc = variable_struct_get(_pm_src, "alloy_accent_idx");
        var _pms_cr_i = variable_struct_get(_pm_src, "tier_crest_idx");
        _mp.alloy_accent_idx = is_numeric(_pms_acc) ? _pms_acc : scr_resolve_alloy_accent_index(_pms_aid);
        _mp.tier_crest_idx = is_numeric(_pms_cr_i) ? _pms_cr_i : scr_resolve_quality_crest_index(_pms_grd);
    }

    if (instance_exists(obj_GameManager)) {
        obj_GameManager.add_funds(_mp.licensing_bounty);
    }

    modify_standing(_faction_id, 35);
    if (variable_struct_exists(factions, _faction_id)) {
        variable_struct_get(factions, _faction_id).military_strength_score = min(100, variable_struct_get(factions, _faction_id).military_strength_score + 15);
    }

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("DOCTRINE RATIFIED! " + _mp.faction_name + " adopts " + _mp.replacement_name + "! +" + string(_mp.licensing_bounty) + " Cr Bounty!", c_lime);
    }
    return true;
};

// 7c. Launch Strategic PMC Offensive to Seize Territory & Overthrow Factions (docs/12)
launch_pmc_offensive = function(_target_faction_id, _mech_idx, _pilot_idx) {
    if (!instance_exists(obj_GameManager)) return false;
    var _gm = obj_GameManager;

    if (_mech_idx < 0 || _mech_idx >= array_length(_gm.inventory.deployable_mechs)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NO MECH SELECTED FOR OFFENSIVE!", c_red);
        return false;
    }
    if (_pilot_idx < 0 || _pilot_idx >= array_length(_gm.facilities.roster_pilots)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NO PILOT SELECTED FOR OFFENSIVE!", c_red);
        return false;
    }

    var _mech = _gm.inventory.deployable_mechs[_mech_idx];
    var _pilot = _gm.facilities.roster_pilots[_pilot_idx];

    if (_mech.status != "READY") {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("SELECTED MECH IS NOT COMBAT READY!", c_red);
        return false;
    }
    if (_pilot.status != "ACTIVE") {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("PILOT IS CURRENTLY UNAVAILABLE / HOSPITALIZED!", c_red);
        return false;
    }

    var _tf = variable_struct_get(factions, _target_faction_id);
    if (is_undefined(_tf)) return false;

    pmc_expeditions_launched += 1;

    var _pilot_cstat = variable_struct_get(_pilot, "combat_stat") ?? floor((variable_struct_get(_pilot, "accuracy") ?? 80) / 10);
    var _pmc_pwr = _mech.armor_rating + _mech.power_output + (_pilot_cstat * 12) + irandom_range(15, 40);
    var _def_pwr = _tf.military_strength_score * 1.8 + irandom_range(10, 30);

    if (_pmc_pwr >= _def_pwr) {
        var _captured = irandom_range(3, 6);
        var _t_key = (_target_faction_id == "faction_a") ? "terran_pct" : ((_target_faction_id == "faction_b") ? "colony_pct" : ((_target_faction_id == "faction_c") ? "syndicate_pct" : "zaibatsu_pct"));
        var _cur_t = variable_struct_get(territory_control, _t_key);
        var _actual_taken = min(_cur_t, _captured);

        variable_struct_set(territory_control, _t_key, max(0, _cur_t - _actual_taken));
        territory_control.pmc_pct = min(100, territory_control.pmc_pct + _actual_taken);

        _tf.military_strength_score = max(0, _tf.military_strength_score - 10);
        modify_standing(_target_faction_id, -30);

        var _salvage_cr = irandom_range(180000, 380000);
        _gm.add_funds(_salvage_cr);
        _gm.add_raw_material("mat_tungsten", irandom_range(2, 5));
        _gm.add_raw_material("mat_tritium", irandom_range(1, 3));
        _gm.total_sorties_won += 1;

        if (variable_struct_get(territory_control, _t_key) <= 0 || _tf.military_strength_score <= 5) {
            variable_struct_set(territory_control, _t_key, 0);
            _tf.military_strength_score = 0;
            _tf.standing_title = "OVERTHROWN / ANNEXED";
            if (array_get_index(factions_overthrown, _target_faction_id) == -1) {
                array_push(factions_overthrown, _target_faction_id);
            }
            territory_control.last_shift_report = "PMC OVERTHROW: " + _tf.name + " collapsed! All territory annexed into PMC Hegemony!";
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("FACTION OVERTHROWN! " + _tf.name + " ANNEXED BY YOUR PMC!", c_yellow);
            }
        } else {
            territory_control.last_shift_report = "PMC VICTORY: Seized " + string(_actual_taken) + "% territory from " + _tf.name + "!";
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("PMC VICTORY! Captured " + string(_actual_taken) + "% territory! Salvaged +" + string(_salvage_cr) + " Cr!", c_lime);
            }
        }
        return true;
    } else {
        _mech.status = "DAMAGED";
        _pilot.status = "HOSPITALIZED";
        _pilot.recovery_days_left = 3;
        _pilot.recovery_days = 3;
        modify_standing(_target_faction_id, -15);
        territory_control.last_shift_report = "PMC OFFENSIVE REPELLED: " + _tf.name + " defensive garrison held line.";
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("OFFENSIVE REPELLED! Mech damaged, pilot hospitalized for 3 turns!", c_red);
        }
        return false;
    }
};

// 8. Contract Methods & Fulfillments (docs/04)
accept_contract = function(_contract_id) {
    var _count = array_length(available_contracts);
    for (var i = 0; i < _count; i++) {
        if (variable_struct_get(available_contracts[i], "id") == _contract_id) {
            var _c = available_contracts[i];
            array_delete(available_contracts, i, 1);
            array_push(active_contracts, _c);
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("CONTRACT ACCEPTED: " + _c.title, c_lime);
            }
            return true;
        }
    }
    return false;
};

fulfill_contract = function(_contract_id) {
    if (!instance_exists(obj_GameManager)) return false;

    for (var c = 0; c < array_length(active_contracts); c++) {
        var _cnt = active_contracts[c];
        if (_cnt.id == _contract_id) {
            // Calculate dynamic AI bounty multiplier (docs/36)
            var _b_mult = 1.0;
            if (variable_struct_exists(factions, _cnt.faction)) {
                _b_mult = variable_struct_get(variable_struct_get(factions, _cnt.faction), "contract_bounty_multiplier") ?? 1.0;
            }
            var _diff_payout_mult = variable_instance_exists(obj_GameManager, "get_difficulty_profile") ? obj_GameManager.get_difficulty_profile().payout_mult : 1.0;
            var _doc_payout_bon = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_squadron_doctrine_payout_bonus")) ? obj_GameManager.get_squadron_doctrine_payout_bonus() : 0.0;
            var _final_payout = round(_cnt.payout_credits * _b_mult * _diff_payout_mult * (1.0 + _doc_payout_bon));

            // A. Mass Production Order Fulfillment
            if (_cnt.type == "MASS_PRODUCTION") {
                // Check if player has ready mech in hangar
                var _found_idx = -1;
                for (var m = 0; m < array_length(obj_GameManager.inventory.deployable_mechs); m++) {
                    if (obj_GameManager.inventory.deployable_mechs[m].status == "READY") {
                        _found_idx = m;
                        break;
                    }
                }
                if (_found_idx == -1) {
                    if (instance_exists(obj_HQTerminal)) {
                        obj_HQTerminal.show_toast("REQUIREMENT UNMET: Need 1 READY mobile suit in hangar!", c_red);
                    }
                    return false;
                }
                // Deliver mech
                array_delete(obj_GameManager.inventory.deployable_mechs, _found_idx, 1);
                obj_GameManager.add_funds(_final_payout);
                modify_standing(_cnt.faction, _cnt.reputation_gain);
                factions.faction_a.military_strength_score = min(100, factions.faction_a.military_strength_score + 8);
                array_delete(active_contracts, c, 1);
                if (instance_exists(obj_HQTerminal)) {
                    var _note = (_b_mult > 1.0) ? " (EMERGENCY +100% BOUNTY)!" : "!";
                    obj_HQTerminal.show_toast("ORDER DELIVERED: +" + string(_final_payout) + " Cr" + _note + " Terran Military Strength +8", c_lime);
                }
                return true;
            }

            // B. Prototype Bounty Fulfillment
            else if (_cnt.type == "PROTOTYPE_BOUNTY") {
                // Check if player forged masterwork in obj_BlueprintManager
                var _has_mw = false;
                if (instance_exists(obj_BlueprintManager)) {
                    _has_mw = (array_length(obj_BlueprintManager.masterwork_inventory) > 0);
                }
                if (!_has_mw) {
                    if (instance_exists(obj_HQTerminal)) {
                        obj_HQTerminal.show_toast("REQUIREMENT UNMET: Must tune Masterwork in R&D Lab first!", c_red);
                    }
                    return false;
                }
                // Deliver masterwork
                array_delete(obj_BlueprintManager.masterwork_inventory, 0, 1);
                obj_GameManager.add_funds(_final_payout);
                obj_GameManager.add_raw_material(_cnt.reward_material_id, _cnt.reward_material_amount);
                modify_standing(_cnt.faction, _cnt.reputation_gain);
                factions.faction_b.military_strength_score = min(100, factions.faction_b.military_strength_score + 10);
                array_delete(active_contracts, c, 1);
                if (instance_exists(obj_HQTerminal)) {
                    var _note = (_b_mult > 1.0) ? " (EMERGENCY BAILOUT BONUS)!" : "!";
                    obj_HQTerminal.show_toast("BOUNTY DELIVERED: +" + string(_final_payout) + " Cr" + _note + " & +" + string(_cnt.reward_material_amount) + " Tritium! Colony Strength +10", c_lime);
                }
                return true;
            }

            // C. Black Ops Sale (High risk / instant cash)
            else if (_cnt.type == "BLACK_OPS_SALE") {
                obj_GameManager.add_funds(_final_payout);
                obj_GameManager.add_raw_material(_cnt.reward_material_id, _cnt.reward_material_amount);
                modify_standing(_cnt.faction, _cnt.reputation_gain);
                factions.faction_c.military_strength_score = min(100, factions.faction_c.military_strength_score + 12);
                array_delete(active_contracts, c, 1);

                // Roll Tech Leak Risk
                var _leak_roll = random(100);
                if (_leak_roll < _cnt.tech_leak_risk_pct) {
                    obj_GameManager.trigger_event_by_id("event_syndicate_leak");
                } else {
                    if (instance_exists(obj_HQTerminal)) {
                        obj_HQTerminal.show_toast("BLACK OPS SALE SUCCESSFUL: +" + string(_final_payout) + " Cr & +" + string(_cnt.reward_material_amount) + " Flux! Syndicate Strength +12", c_aqua);
                    }
                }
                return true;
            }
        }
    }
    return false;
};

show_debug_message("[obj_FactionManager] Contract engine initialized with dynamic war simulation.");

// 9. Load Expanded Faction Lore & Mobile Suits Lineage Databases (JSON with try/catch)
factions_lore_data = undefined;
timeline_suits_data = [];

if (file_exists("factions_lore.json")) {
    try {
        var _buf_fl = buffer_load("factions_lore.json");
        var _json_str = buffer_read(_buf_fl, buffer_string);
        buffer_delete(_buf_fl);
        factions_lore_data = json_parse(_json_str);
        show_debug_message("[obj_FactionManager] Loaded factions_lore.json successfully.");
    } catch (_ex) {
        show_debug_message("[obj_FactionManager] Warning: could not parse factions_lore.json: " + string(_ex));
    }
}

/// @function get_leader_office_lore(_fid)
/// @description Returns leader_offices config entry for a faction with pure-ASCII fallback.
get_leader_office_lore = function(_fid) {
    if (is_struct(factions_lore_data) && variable_struct_exists(factions_lore_data, "leader_offices")) {
        var _lo = factions_lore_data.leader_offices;
        if (is_struct(_lo) && variable_struct_exists(_lo, "leaders") && is_struct(_lo.leaders) && variable_struct_exists(_lo.leaders, _fid)) {
            return {
                office: variable_struct_get(_lo.leaders, _fid),
                action_buttons: variable_struct_exists(_lo, "action_buttons") ? _lo.action_buttons : {},
                factor_labels: variable_struct_exists(_lo, "relationship_factor_labels") ? _lo.relationship_factor_labels : {},
                mood_thresholds: variable_struct_exists(_lo, "mood_thresholds") ? _lo.mood_thresholds : { ALLIED: 75, FRIENDLY: 40, GUARDED: 0, HOSTILE: -40, EMBARGOED: -41 }
            };
        }
    }
    return undefined;
};

/// @function get_relationship_breakdown(_fid)
/// @description Computes transparent +/- relationship factors for the Civ-style Faction Leader Office.
get_relationship_breakdown = function(_fid) {
    var _factors = [];
    var _lore_info = get_leader_office_lore(_fid);
    var _lbls = is_struct(_lore_info) ? _lore_info.factor_labels : {};
    var _get_lbl = function(_map, _k, _fb) {
        if (is_struct(_map) && variable_struct_exists(_map, _k)) return string(variable_struct_get(_map, _k));
        return _fb;
    };

    var _mp = (variable_instance_exists(id, "mass_production_contracts") && variable_struct_exists(mass_production_contracts, _fid))
        ? variable_struct_get(mass_production_contracts, _fid)
        : undefined;
    if (is_struct(_mp) && (variable_struct_get(_mp, "replaced") ?? false)) {
        array_push(_factors, { delta: 15, label: _get_lbl(_lbls, "adopted_fleet_contract", "Active Mass-Production Contract") });
        var _mg = string_upper(string(variable_struct_get(_mp, "exported_quality_grade") ?? (variable_struct_get(_mp, "quality_grade") ?? "")));
        if (_mg == "A" || _mg == "S" || _mg == "X") {
            array_push(_factors, { delta: 10, label: _get_lbl(_lbls, "supplied_a_tier_ms", "Supplied A/S/X-Tier Mobile Suit") });
        }
        var _corr = variable_struct_get(_mp, "corridor_integrity") ?? 100;
        if (_corr >= 80) {
            array_push(_factors, { delta: 5, label: _get_lbl(_lbls, "corridor_protected", "Secured Supply Corridor") });
        } else if (_corr < 50) {
            array_push(_factors, { delta: -8, label: "Raided Supply Corridor (<50%)" });
        }
        if (variable_struct_get(_mp, "smuggler_charter_active") ?? false) {
            array_push(_factors, { delta: (_fid == "faction_c") ? 8 : -10, label: _get_lbl(_lbls, "smuggler_charter", "Contraband Smuggler Charter") });
        }
    }

    var _rival_map = {
        faction_a: "faction_b",
        faction_b: "faction_a",
        faction_c: "faction_d",
        faction_d: "faction_c",
        faction_e: "faction_a",
        faction_f: "faction_d"
    };
    var _riv_fid = variable_struct_exists(_rival_map, _fid) ? variable_struct_get(_rival_map, _fid) : "";
    if (_riv_fid != "" && variable_instance_exists(id, "mass_production_contracts") && variable_struct_exists(mass_production_contracts, _riv_fid)) {
        var _rmp = variable_struct_get(mass_production_contracts, _riv_fid);
        if (is_struct(_rmp) && (variable_struct_get(_rmp, "replaced") ?? false)) {
            array_push(_factors, { delta: -20, label: _get_lbl(_lbls, "armed_rival_faction", "Armed Primary Rival Faction") });
        }
    }

    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "war_bond_portfolio") && is_array(obj_GameManager.war_bond_portfolio)) {
        var _wb_cnt = 0;
        var _sh_cnt = 0;
        for (var _wi = 0; _wi < array_length(obj_GameManager.war_bond_portfolio); _wi++) {
            var _wb = obj_GameManager.war_bond_portfolio[_wi];
            if (!is_struct(_wb) || (_wb.status ?? "") != "ACTIVE" || (_wb.faction_id ?? "") != _fid) continue;
            if ((_wb.kind ?? "") == "WAR_BOND") _wb_cnt++;
            else if ((_wb.kind ?? "") == "COLLAPSE_SHORT") _sh_cnt++;
        }
        if (_wb_cnt > 0) array_push(_factors, { delta: 10, label: _get_lbl(_lbls, "war_bond_investor", "Sovereign War Bond Investor") });
        if (_sh_cnt > 0) array_push(_factors, { delta: -15, label: _get_lbl(_lbls, "collapse_short_bet", "Shorted Faction Collapse") });
    }

    if (is_faction_embargoed(_fid)) {
        array_push(_factors, { delta: -15, label: _get_lbl(_lbls, "embargo_breach", "Active Trade Embargo / Sanctions") });
    }

    var _st_cur = get_standing(_fid);
    if (array_length(_factors) == 0) {
        array_push(_factors, { delta: _st_cur, label: "Baseline Diplomatic Standing" });
    } else {
        var _factor_sum = 0;
        for (var _fi = 0; _fi < array_length(_factors); _fi++) {
            _factor_sum += _factors[_fi].delta;
        }
        var _hist_delta = _st_cur - _factor_sum;
        if (_hist_delta != 0) {
            array_push(_factors, { delta: _hist_delta, label: "Diplomatic & Battlefield History" });
        }
    }
    return _factors;
};

if (file_exists("mobile_suits_timeline.json")) {
    try {
        var _buf_tl = buffer_load("mobile_suits_timeline.json");
        var _json_str2 = buffer_read(_buf_tl, buffer_string);
        buffer_delete(_buf_tl);
        var _t_parsed = json_parse(_json_str2);
        if (variable_struct_exists(_t_parsed, "mobile_suits")) {
            timeline_suits_data = _t_parsed.mobile_suits;
        }
        show_debug_message("[obj_FactionManager] Loaded mobile_suits_timeline.json (" + string(array_length(timeline_suits_data)) + " suits).");
    } catch (_ex) {
        show_debug_message("[obj_FactionManager] Warning: could not parse mobile_suits_timeline.json: " + string(_ex));
    }
}

// 10. Faction Procurement Trials & Competitive Fly-Off Arena (docs/15)
incumbent_doctrines = {
    faction_a: {
        id: "GHA-07",
        name: "GHA-07 Ironclad",
        faction_name: "The Terran Coalition",
        role: "Heavy Trench Assault & Frontline Wall",
        armor: 850,
        power: 12,
        speed: 45,
        mass: 92,
        combat_rating: 480,
        weights: [0.40, 0.15, 0.10, 0.35],
        doctrine_focus: "Heavy Armor & Kinetic Slug Volume",
        evaluator: "General Hector Vance (Terran Munitions Board)"
    },
    faction_b: {
        id: "AET-01",
        name: "AET-01 Aether",
        faction_name: "The Outer Colonies",
        role: "Orbital Interceptor & Energy Striker",
        armor: 640,
        power: 16,
        speed: 120,
        mass: 64,
        combat_rating: 510,
        weights: [0.10, 0.30, 0.40, 0.20],
        doctrine_focus: "High-G Vernier Agility & Fusion Surplus",
        evaluator: "Minister Jun Takahashi (Colony Defense Council)"
    },
    faction_c: {
        id: "SCR-12",
        name: "SCR-12 Hyena",
        faction_name: "Rogue Mercenary Syndicates",
        role: "Guerilla Raider & Resource Scavenger",
        armor: 720,
        power: 10,
        speed: 75,
        mass: 70,
        combat_rating: 440,
        weights: [0.25, 0.15, 0.25, 0.35],
        doctrine_focus: "Cost Efficiency & Armor-Piercing Punch",
        evaluator: "Kruger 'Iron-Eye' (Black Market Boss)"
    },
    faction_d: {
        id: "ZAI-03",
        name: "ZAI-03 Muramasa",
        faction_name: "Apex Bio-Cybernetics Zaibatsu",
        role: "Transhuman Cyber-Striker & Electronic Warfare",
        armor: 780,
        power: 18,
        speed: 95,
        mass: 78,
        combat_rating: 560,
        weights: [0.20, 0.25, 0.25, 0.30],
        doctrine_focus: "Balanced Neural Response & Energy Precision",
        evaluator: "Director Renzo Takahashi (Apex Procurement Bureau)"
    },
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
};

era0_conventional_incumbents = {
    faction_a: {
        id: "veh_terran_mammoth",
        name: "T-720 MAMMOTH TANK",
        faction_name: "The Terran Coalition",
        role: "Heavy Conventional Main Battle Tank",
        armor: 760,
        power: 8,
        speed: 42,
        mass: 80,
        combat_rating: 340,
        weights: [0.40, 0.15, 0.10, 0.35],
        doctrine_focus: "80-Ton Heavy Kinetic Tank Steel",
        evaluator: "General Hector Vance (Terran Munitions Board)",
        is_conventional: true
    },
    faction_b: {
        id: "veh_colony_gunship",
        name: "V-88 VALKYRIE GUNSHIP",
        faction_name: "The Outer Colonies",
        role: "Atmospheric / Orbital Tilt-Jet Gunship",
        armor: 540,
        power: 11,
        speed: 78,
        mass: 45,
        combat_rating: 350,
        weights: [0.10, 0.30, 0.40, 0.20],
        doctrine_focus: "High-Speed Aero-Orbital Gunship",
        evaluator: "Minister Jun Takahashi (Colony Defense Council)",
        is_conventional: true
    },
    faction_c: {
        id: "veh_syndicate_bomber",
        escort_id: "veh_syndicate_technical",
        name: "SCRAP STRIKE BOMBER",
        faction_name: "Rogue Mercenary Syndicates",
        role: "Jury-Rigged Strike Bomber & Technical Convoy",
        armor: 590,
        power: 7,
        speed: 58,
        mass: 52,
        combat_rating: 310,
        weights: [0.25, 0.15, 0.25, 0.35],
        doctrine_focus: "Jury-Rigged Armored Strike Wing",
        evaluator: "Kruger 'Iron-Eye' (Black Market Boss)",
        is_conventional: true
    },
    faction_d: {
        id: "veh_zaibatsu_kurogane",
        name: "KUROGANE CYBER-TANK",
        faction_name: "Apex Bio-Cybernetics Zaibatsu",
        role: "Autonomous Neural-Tread Assault Tank",
        armor: 720,
        power: 12,
        speed: 56,
        mass: 68,
        combat_rating: 365,
        weights: [0.20, 0.25, 0.25, 0.30],
        doctrine_focus: "Autonomous Tracked Precision Firepower",
        evaluator: "Director Renzo Takahashi (Apex Procurement Bureau)",
        is_conventional: true
    },
    faction_e: {
        id: "veh_colony_dart",
        name: "SIDEREAL INTERCEPTOR WING",
        faction_name: "The Sidereal Sovereign League",
        role: "Orbital Aerospace Escort Interceptor",
        armor: 560,
        power: 12,
        speed: 82,
        mass: 44,
        combat_rating: 360,
        weights: [0.10, 0.30, 0.40, 0.20],
        doctrine_focus: "Zero-G Interceptor Squadron",
        evaluator: "Envoy Lyra Solis (Sidereal Telemetry Bureau)",
        is_conventional: true
    },
    faction_f: {
        id: "veh_terran_mammoth",
        name: "T-720 MAMMOTH TANK",
        faction_name: "The Tharsis Machine Consensus",
        role: "Subterranean Heavy Tracked Carrier",
        armor: 780,
        power: 10,
        speed: 40,
        mass: 84,
        combat_rating: 355,
        weights: [0.35, 0.20, 0.15, 0.30],
        doctrine_focus: "Armored Sub-Basalt Tank Column",
        evaluator: "Relay Sub-Node 4-Delta",
        is_conventional: true
    }
};

get_incumbent_specs = function(_faction_id) {
    var _cur_era = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "timeline_era")) ? obj_GameManager.timeline_era : 0;
    var _fac_re_prog = 0;
    var _fac_ms_breakout = (_cur_era >= 2);
    if (instance_exists(obj_GameManager)) {
        var _re_map = { faction_a: "corp_vhi", faction_b: "corp_aod", faction_c: "corp_rust", faction_d: "corp_hats" };
        var _re_cid = variable_struct_get(_re_map, _faction_id) ?? "";
        if (_re_cid != "" && variable_instance_exists(obj_GameManager, "reverse_engineering_progress") && variable_struct_exists(obj_GameManager.reverse_engineering_progress, _re_cid)) {
            _fac_re_prog = variable_struct_get(obj_GameManager.reverse_engineering_progress, _re_cid);
        }
        if (_fac_re_prog >= 100.0) _fac_ms_breakout = true;
    }
    var _fac_adopted = (variable_struct_exists(mass_production_contracts, _faction_id) && (variable_struct_get(variable_struct_get(mass_production_contracts, _faction_id), "replaced") == true));

    // Fix 4 & A-222: Strictly return Era-0 conventional vehicles until Era >= 2, RE >= 100%, or faction adopted a player suit (always conventional when _cur_era < 1)
    if (_cur_era < 1 || (!_fac_ms_breakout && !_fac_adopted)) {
        return variable_struct_exists(era0_conventional_incumbents, _faction_id)
            ? variable_struct_get(era0_conventional_incumbents, _faction_id)
            : era0_conventional_incumbents.faction_a;
    }

    var _base = variable_struct_exists(incumbent_doctrines, _faction_id) ? variable_struct_get(incumbent_doctrines, _faction_id) : incumbent_doctrines.faction_a;

    // A-094 & A-059: If this faction already adopted a player-designed suit in Era 1+, return that faction-themed adopted suit!
    if (variable_struct_exists(mass_production_contracts, _faction_id)) {
        var _mpc_ad = variable_struct_get(mass_production_contracts, _faction_id);
        if (is_struct(_mpc_ad) && (variable_struct_get(_mpc_ad, "replaced") == true)) {
            var _ad_name = string(variable_struct_get(_mpc_ad, "replacement_name") ?? _base.name);
            var _ad_bp = string(variable_struct_get(_mpc_ad, "replacement_chassis_id") ?? (variable_struct_get(_mpc_ad, "replacement_blueprint_id") ?? _base.id));
            var _ad_arm = variable_struct_get(_mpc_ad, "exported_armor") ?? (variable_struct_get(_mpc_ad, "replacement_armor") ?? _base.armor);
            var _ad_pwr = variable_struct_get(_mpc_ad, "exported_power") ?? (variable_struct_get(_mpc_ad, "replacement_power") ?? _base.power);
            var _ad_spd = variable_struct_get(_mpc_ad, "exported_speed") ?? (variable_struct_get(_mpc_ad, "replacement_speed") ?? _base.speed);
            var _ad_cr = variable_struct_get(_mpc_ad, "exported_combat_rating") ?? (variable_struct_get(_mpc_ad, "replacement_combat_rating") ?? _base.combat_rating);
            var _ad_spr = variable_struct_get(_mpc_ad, "exported_sprite_asset") ?? (variable_struct_get(_mpc_ad, "replacement_sprite_asset") ?? (variable_struct_get(_mpc_ad, "sprite_asset") ?? -1));
            var _ad_col = variable_struct_get(_mpc_ad, "exported_livery_col") ?? scr_faction_get_livery_color(_faction_id);
            var _ad_aid = string(variable_struct_get(_mpc_ad, "exported_alloy_id") ?? (variable_struct_get(_mpc_ad, "alloy_id") ?? ""));
            var _ad_qg  = string(variable_struct_get(_mpc_ad, "exported_quality_grade") ?? (variable_struct_get(_mpc_ad, "exported_grade") ?? ""));
            var _ad_wpn = variable_struct_get(_mpc_ad, "exported_weapons") ?? (variable_struct_get(_mpc_ad, "weapons") ?? []);
            var _ad_pc  = variable_struct_get(_mpc_ad, "exported_part_composition") ?? variable_struct_get(_mpc_ad, "part_composition");
            var _ad_ipc = ((variable_struct_get(_mpc_ad, "is_player_custom") == true) || (_ad_aid != "") || is_struct(_ad_pc));
            var _ad_wov_p = string(variable_struct_get(_mpc_ad, "weapon_overlay_primary") ?? "");
            var _ad_wov_s = string(variable_struct_get(_mpc_ad, "weapon_overlay_secondary") ?? "");
            var _ad_acc_raw = variable_struct_get(_mpc_ad, "alloy_accent_idx");
            var _ad_cr_raw  = variable_struct_get(_mpc_ad, "tier_crest_idx");
            var _ad_acc_i = is_numeric(_ad_acc_raw) ? _ad_acc_raw : ((_ad_aid != "") ? scr_resolve_alloy_accent_index(_ad_aid) : undefined);
            var _ad_cr_i  = is_numeric(_ad_cr_raw) ? _ad_cr_raw : ((_ad_qg != "") ? scr_resolve_quality_crest_index(_ad_qg) : undefined);
            return {
                id: (_ad_bp != "") ? _ad_bp : _base.id,
                name: _ad_name,
                faction_name: _base.faction_name,
                role: "Adopted Faction Standard (BLK-" + string(variable_struct_get(_mpc_ad, "block_level") ?? 1) + ")",
                armor: _ad_arm,
                power: _ad_pwr,
                speed: _ad_spd,
                mass: _base.mass,
                combat_rating: _ad_cr,
                sprite_asset: _ad_spr,
                livery_col: _ad_col,
                alloy_id: _ad_aid,
                quality_grade: _ad_qg,
                weapons: _ad_wpn,
                part_composition: _ad_pc,
                weapon_overlay_primary: _ad_wov_p,
                weapon_overlay_secondary: _ad_wov_s,
                alloy_accent_idx: _ad_acc_i,
                tier_crest_idx: _ad_cr_i,
                is_player_custom: _ad_ipc,
                weights: _base.weights,
                doctrine_focus: _base.doctrine_focus,
                evaluator: _base.evaluator
            };
        }
    }

    // Dynamically query mass_production_contracts for active playthrough line chassis (docs/29)
    if (variable_struct_exists(mass_production_contracts, _faction_id)) {
        var _mpc = variable_struct_get(mass_production_contracts, _faction_id);
        if (is_struct(_mpc) && variable_struct_exists(_mpc, "baseline_suit_name")) {
            _base.name = _mpc.baseline_suit_name;
            variable_struct_set(_base, "id", _mpc.baseline_suit_id);
            _base.armor = round(_mpc.req_armor * 5.2);
            _base.power = _mpc.req_power;
            _base.doctrine_focus = variable_struct_get(_mpc, "doctrine") ?? _base.doctrine_focus;
        }
    }

    // Dynamically query competitor catalog for active era chassis (docs/27)
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "competitor_catalog")) {
        var _corp_map = { faction_a: "corp_vhi", faction_b: "corp_aod", faction_c: "corp_rust", faction_d: "corp_hats" };
        var _cid = variable_struct_get(_corp_map, _faction_id) ?? "corp_vhi";
        if (variable_struct_exists(obj_GameManager.competitor_catalog, _cid)) {
            var _cp = variable_struct_get(obj_GameManager.competitor_catalog, _cid);
            if (!is_undefined(_cp.active_line_chassis)) {
                return {
                    id: _cp.active_line_chassis.id,
                    name: _cp.active_line_chassis.name,
                    faction_name: _base.faction_name,
                    role: _cp.active_line_chassis.class + " (" + _cp.branch_name + ")",
                    armor: _cp.active_line_chassis.armor,
                    power: _cp.active_line_chassis.power,
                    speed: _cp.active_line_chassis.speed,
                    mass: _base.mass,
                    combat_rating: _cp.active_line_chassis.combat,
                    weights: _base.weights,
                    doctrine_focus: _cp.doctrine,
                    evaluator: _base.evaluator
                };
            }
        }
    }
    return _base;
};

get_trial_corporate_modifiers = function(_faction_id) {
    var _res = {
        corp_id: "",
        player_edge_pts: 0.0,
        rival_edge_pts: 0.0,
        board_veto_pts: 0.0,
        corp_eliminated: false
    };
    if (!instance_exists(obj_GameManager)) return _res;
    var _gm = obj_GameManager;
    var _cid = "";
    if (_faction_id == "faction_a") _cid = "corp_vhi";
    else if (_faction_id == "faction_b") _cid = "corp_aod";
    else if (_faction_id == "faction_c") _cid = "corp_rust";
    else if (_faction_id == "faction_d") _cid = "corp_hats";
    _res.corp_id = _cid;
    if (_cid == "") return _res;

    if (variable_instance_exists(_gm, "player_market_edge_vs") && is_struct(_gm.player_market_edge_vs) && variable_struct_exists(_gm.player_market_edge_vs, _cid)) {
        var _pe = variable_struct_get(_gm.player_market_edge_vs, _cid);
        if (is_struct(_pe) && (variable_struct_get(_pe, "turns_left") ?? 0) > 0) {
            _res.player_edge_pts = variable_struct_get(_pe, "bonus_pts") ?? 0;
        }
    }
    if (variable_instance_exists(_gm, "rival_corporations") && is_struct(_gm.rival_corporations) && variable_struct_exists(_gm.rival_corporations, _cid)) {
        var _rc = variable_struct_get(_gm.rival_corporations, _cid);
        if (is_struct(_rc)) {
            var _elim = (variable_struct_get(_rc, "is_acquired") ?? false) || (variable_struct_get(_rc, "is_destroyed") ?? false);
            _res.corp_eliminated = _elim;
            if (!_elim) {
                if (variable_struct_get(_rc, "controlling_interest") ?? false) {
                    _res.board_veto_pts = 15.0;
                }
                if (variable_struct_exists(_rc, "market_edge_vs") && is_struct(_rc.market_edge_vs) && variable_struct_exists(_rc.market_edge_vs, "player")) {
                    var _re = variable_struct_get(_rc.market_edge_vs, "player");
                    if (is_struct(_re) && (variable_struct_get(_re, "turns_left") ?? 0) > 0) {
                        _res.rival_edge_pts = variable_struct_get(_re, "bonus_pts") ?? 0;
                    }
                }
            }
        }
    }
    return _res;
};

tick_faction_procurement_economies = function() {
    ensure_wave2_faction_state();
    var _fids = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    var _td_keys = is_struct(territory_database) ? variable_struct_get_names(territory_database) : [];
    for (var _fi = 0; _fi < array_length(_fids); _fi++) {
        var _fid = _fids[_fi];
        if (!variable_struct_exists(mass_production_contracts, _fid)) continue;
        var _mp = variable_struct_get(mass_production_contracts, _fid);
        if (!is_struct(_mp)) continue;

        if ((variable_struct_get(_mp, "adoption_cooldown_turns") ?? 0) > 0) {
            _mp.adoption_cooldown_turns = max(0, _mp.adoption_cooldown_turns - 1);
        }
        if ((variable_struct_get(_mp, "singular_ace_cooldown_turns") ?? 0) > 0) {
            _mp.singular_ace_cooldown_turns = max(0, _mp.singular_ace_cooldown_turns - 1);
        }

        var _sec_income = 0;
        for (var _ti = 0; _ti < array_length(_td_keys); _ti++) {
            var _sec = variable_struct_get(territory_database, _td_keys[_ti]);
            if (is_struct(_sec) && (variable_struct_get(_sec, "controlling_faction") ?? "") == _fid && (variable_struct_get(_sec, "is_unlocked") ?? false)) {
                _sec_income += (variable_struct_get(_sec, "daily_credits") ?? 8000) * 6;
            }
        }
        if (_sec_income <= 0) _sec_income = 75000;
        var _we = (variable_struct_exists(war_demographics, _fid) && is_struct(variable_struct_get(war_demographics, _fid)))
            ? (variable_struct_get(variable_struct_get(war_demographics, _fid), "war_exhaustion") ?? 0)
            : 0;
        var _upkeep = _we * 650;
        var _cur_t = variable_struct_get(_mp, "treasury_cr") ?? 1000000;
        _mp.treasury_cr = clamp(_cur_t + max(15000, _sec_income - _upkeep), 0, 6000000);
    }
};

get_procurement_eligibility = function(_faction_id, _mode = "MASS_PROD") {
    ensure_wave2_faction_state();
    if (!variable_struct_exists(mass_production_contracts, _faction_id)) {
        return { ok: false, reason: "UNKNOWN FACTION", treasury_cr: 0, cooldown: 0 };
    }
    var _mp = variable_struct_get(mass_production_contracts, _faction_id);
    var _treas = variable_struct_get(_mp, "treasury_cr") ?? 0;

    if (_mode == "SINGULAR_ACE") {
        var _st = get_standing(_faction_id);
        var _acd = variable_struct_get(_mp, "singular_ace_cooldown_turns") ?? 0;
        if (_st < 20) return { ok: false, reason: "REQUIRES FRIENDLY STANDING (>= +20)", treasury_cr: _treas, cooldown: _acd };
        if (_acd > 0) return { ok: false, reason: "TOO SOON: Ace Commission Cooldown (" + string(_acd) + "T)", treasury_cr: _treas, cooldown: _acd };
        if (_treas < 180000) return { ok: false, reason: "INSUFFICIENT FACTION TREASURY (" + string(_treas) + " Cr)", treasury_cr: _treas, cooldown: _acd };
        return { ok: true, reason: "ELIGIBLE", treasury_cr: _treas, cooldown: 0 };
    }

    var _cd = variable_struct_get(_mp, "adoption_cooldown_turns") ?? 0;
    var _min_req = max(220000, floor((variable_struct_get(_mp, "licensing_bounty") ?? 1400000) * 0.20));
    if (_cd > 0) {
        return { ok: false, reason: "TOO SOON: Retooling Cooldown (" + string(_cd) + "T)", treasury_cr: _treas, cooldown: _cd };
    }
    if (_treas < _min_req) {
        return { ok: false, reason: "INSUFFICIENT FACTION TREASURY (" + string(_treas) + " Cr)", treasury_cr: _treas, cooldown: 0 };
    }
    return { ok: true, reason: "ELIGIBLE", treasury_cr: _treas, cooldown: 0 };
};

get_trial_reaction_message = function(_faction_id, _grade_key, _passed, _role, _mech_name, _inc_name) {
    var _g = string_upper(string(_grade_key));
    if (string_pos("S", _g) > 0) _g = "S";
    else if (string_pos("A", _g) > 0) _g = "A";
    else if (string_pos("B", _g) > 0) _g = "B";
    else _g = "F";

    if (_faction_id == "faction_a") {
        if (_g == "S") return "TERRAN MUNITIONS BOARD: " + _mech_name + " shrugged off 120mm sabot hits and outperformed " + _inc_name + ". Authorizing top-priority " + _role + "!";
        if (_g == "A") return "TERRAN MUNITIONS BOARD: Solid ballistic integrity on " + _mech_name + ". Approved for " + _role + " field deployment.";
        if (_g == "B") return "TERRAN MUNITIONS BOARD: Marginal glacis margin against " + _inc_name + ". Reinforce armor plating before re-submitting.";
        return "TERRAN MUNITIONS BOARD: Unacceptable structural breach under standard tank fire. Rejected.";
    } else if (_faction_id == "faction_b") {
        if (_g == "S") return "COLONY DEFENSE COUNCIL: Exceptional vernier thrust! " + _mech_name + " out-maneuvered " + _inc_name + " effortlessly. Clearing " + _role + "!";
        if (_g == "A") return "COLONY DEFENSE COUNCIL: Strong orbital delta-v and reactor headroom. " + _mech_name + " wins the " + _role + " tender.";
        if (_g == "B") return "COLONY DEFENSE COUNCIL: Thruster response trails " + _inc_name + " in zero-G turns. Tune verniers and return.";
        return "COLONY DEFENSE COUNCIL: Too sluggish for orbital interception. Tender declined.";
    } else if (_faction_id == "faction_c") {
        if (_g == "S") return "SYNDICATE CONCLAVE: That " + _mech_name + " tore " + _inc_name + " apart! Naming our terms for an immediate " + _role + "!";
        if (_g == "A") return "SYNDICATE CONCLAVE: Mean, durable, and cheaper to field than expected. Locking in " + _role + "!";
        if (_g == "B") return "SYNDICATE CONCLAVE: Almost had it, scrapper. Needs heavier punch to beat " + _inc_name + ".";
        return "SYNDICATE CONCLAVE: Looks like floating salvage. Bring real firepower next run.";
    } else if (_faction_id == "faction_d") {
        if (_g == "S") return "ZAIBATSU PROCUREMENT: Telemetry on " + _mech_name + " exceeds neural-sync tolerances by 22%. Ratifying " + _role + ".";
        if (_g == "A") return "ZAIBATSU PROCUREMENT: Precision sensors and power curve beat " + _inc_name + ". " + _role + " contract ready.";
        if (_g == "B") return "ZAIBATSU PROCUREMENT: Sub-optimal sensor latency versus " + _inc_name + ". Recalibrate optics and resubmit.";
        return "ZAIBATSU PROCUREMENT: Efficiency below corporate baseline. Bid terminated.";
    } else if (_faction_id == "faction_e") {
        if (_g == "S") return "SIDEREAL ASSEMBLY: " + _mech_name + " achieves void-grade combat parity. Authorizing " + _role + " requisition.";
        if (_g == "A") return "SIDEREAL ASSEMBLY: Clean orbital profile against " + _inc_name + ". Approved for " + _role + ".";
        return "SIDEREAL ASSEMBLY: Insufficient deep-space endurance against " + _inc_name + ".";
    }
    if (_passed) return "CONSENSUS NODE: " + _mech_name + " exceeded " + _inc_name + " benchmark. Issuing " + _role + ".";
    return "CONSENSUS NODE: Combat delta negative versus " + _inc_name + ". Resubmit after refit.";
};

compute_trial_order_profile = function(_faction_id, _mech, _composite_score, _passed) {
    var _mp = variable_struct_exists(mass_production_contracts, _faction_id) ? variable_struct_get(mass_production_contracts, _faction_id) : undefined;
    var _unit_cost = variable_struct_exists(_mech, "cost_cr") ? _mech.cost_cr : 160000;
    var _q_grade = string_upper(string(variable_struct_get(_mech, "quality_grade") ?? "C"));
    var _is_mw = (variable_struct_get(_mech, "is_masterwork") ?? false);
    var _is_ace = (_composite_score >= 112.0) && (_unit_cost > 200000 || _q_grade == "S" || _q_grade == "S_GRADE_MASTERWORK" || _is_mw);
    var _role = _is_ace ? "ACE CUSTOM UNIT" : "MASS PRODUCTION CONTRACT";
    var _mode = _is_ace ? "ACE_CUSTOM" : "MASS_PROD";

    var _bays_max = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_fab_bays_max"))
        ? obj_GameManager.get_fab_bays_max()
        : 1;
    var _rate_bon = floor(scr_research_get_bonus("fab_batch_rate_bonus"));
    var _payout_mult = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_difficulty_profile"))
        ? obj_GameManager.get_difficulty_profile().payout_mult
        : 1.0;

    var _treas = is_struct(_mp) ? (variable_struct_get(_mp, "treasury_cr") ?? 1000000) : 1000000;
    var _bounty = is_struct(_mp) ? (variable_struct_get(_mp, "licensing_bounty") ?? 1600000) : 1600000;
    var _roy_base = is_struct(_mp) ? (variable_struct_get(_mp, "royalty_per_turn") ?? 42000) : 42000;

    var _order_qty = 1;
    var _upt = 1;
    var _bays_needed = 1;
    var _upfront_cr = 0;
    var _per_unit_cr = 0;

    if (_is_ace) {
        _order_qty = (_composite_score >= 125.0) ? 3 : 2;
        _upt = 1 + _rate_bon;
        _bays_needed = 1;
        _upfront_cr = round(clamp(floor(_bounty * 0.14), 120000, max(120000, floor(_treas * 0.50))) * _payout_mult);
        _per_unit_cr = round((75000 + floor(_composite_score * 450)) * _payout_mult);
    } else {
        _order_qty = (_composite_score >= 115.0) ? 8 : 6;
        _upt = 2 + _rate_bon;
        _bays_needed = (_order_qty >= 8 && _bays_max >= 2) ? 2 : 1;
        _upfront_cr = round(clamp(floor(_bounty * 0.12), 95000, max(95000, floor(_treas * 0.45))) * _payout_mult);
        _per_unit_cr = round((38000 + floor(_composite_score * 220)) * _payout_mult);
    }

    var _turns_est = max(1, ceil(_order_qty / max(1, _upt)));
    var _sched_lbl = string(_order_qty) + " units @ " + string(_upt) + "/turn (" + string(_turns_est) + "T | " + string(_bays_needed) + " Bay" + (_bays_needed > 1 ? "s" : "") + ")";
    var _total_contract = _upfront_cr + (_per_unit_cr * _order_qty);
    var _license_lump = round(clamp(floor(_total_contract * 0.65), 110000, max(110000, floor(_treas * 0.70))));

    return {
        intended_role: _role,
        mode: _mode,
        order_qty: _order_qty,
        units_per_turn: _upt,
        bay_slots_needed: _bays_needed,
        schedule_label: _sched_lbl,
        upfront_cr: _upfront_cr,
        per_unit_cr: _per_unit_cr,
        license_lump_sum_cr: _license_lump,
        royalty_per_turn: _roy_base
    };
};

check_suit_trial_gate = function(_faction_id, _mech, _trial_result = undefined) {
    var _mech_id = is_struct(_mech) ? string(variable_struct_get(_mech, "id") ?? "") : "";
    if (_mech_id == "" && is_struct(_trial_result)) _mech_id = string(variable_struct_get(_trial_result, "source_mech_id") ?? "");
    var _bp_id = is_struct(_mech) ? string(variable_struct_get(_mech, "blueprint_id") ?? "") : "";
    if (_bp_id == "" && is_struct(_trial_result)) _bp_id = string(variable_struct_get(_trial_result, "source_blueprint_id") ?? "");
    var _bp_match_ok = (_bp_id != "" && _bp_id != "bp_player_custom");

    var _is_starter = (is_struct(_mech) && ((variable_struct_get(_mech, "is_starter_frame") ?? false) || (variable_struct_get(_mech, "is_commander_flagship") ?? false))) || (_mech_id == "ms_salvager_starter_01");
    var _ex_fid = is_struct(_mech) ? string(variable_struct_get(_mech, "exclusive_faction_id") ?? "") : "";
    var _ex_turns = is_struct(_mech) ? (variable_struct_get(_mech, "exclusivity_turns_left") ?? 0) : 0;
    if (!(_ex_turns > 0 && _ex_fid != "" && _ex_fid != _faction_id)) {
        _ex_fid = "";
        _ex_turns = 0;
    }

    if (instance_exists(obj_GameManager)) {
        var _gm = obj_GameManager;
        if (variable_instance_exists(_gm, "inventory") && is_struct(_gm.inventory) && variable_struct_exists(_gm.inventory, "deployable_mechs") && is_array(_gm.inventory.deployable_mechs)) {
            for (var _dmi = 0; _dmi < array_length(_gm.inventory.deployable_mechs); _dmi++) {
                var _dm = _gm.inventory.deployable_mechs[_dmi];
                if (!is_struct(_dm)) continue;
                var _did = string(variable_struct_get(_dm, "id") ?? "");
                var _dbp = string(variable_struct_get(_dm, "blueprint_id") ?? "");
                if ((_mech_id != "" && _did == _mech_id) || (_bp_match_ok && _dbp == _bp_id)) {
                    if ((variable_struct_get(_dm, "is_starter_frame") ?? false) || (variable_struct_get(_dm, "is_commander_flagship") ?? false) || _did == "ms_salvager_starter_01") {
                        _is_starter = true;
                    }
                    var _d_fid = string(variable_struct_get(_dm, "exclusive_faction_id") ?? "");
                    var _d_turns = variable_struct_get(_dm, "exclusivity_turns_left") ?? 0;
                    if (_d_turns > 0 && _d_fid != "" && _d_fid != _faction_id) {
                        _ex_fid = _d_fid;
                        _ex_turns = _d_turns;
                    }
                }
            }
        }
        if (variable_instance_exists(_gm, "certified_blueprints") && is_array(_gm.certified_blueprints)) {
            for (var _cbi = 0; _cbi < array_length(_gm.certified_blueprints); _cbi++) {
                var _cb = _gm.certified_blueprints[_cbi];
                if (!is_struct(_cb)) continue;
                var _cid = string(variable_struct_get(_cb, "id") ?? "");
                var _csm = string(variable_struct_get(_cb, "source_mech_id") ?? "");
                if ((_bp_match_ok && _cid == _bp_id) || (_mech_id != "" && _csm == _mech_id)) {
                    if ((variable_struct_get(_cb, "is_starter_frame") ?? false) || (variable_struct_get(_cb, "is_commander_flagship") ?? false)) {
                        _is_starter = true;
                    }
                    var _c_fid = string(variable_struct_get(_cb, "exclusive_faction_id") ?? "");
                    var _c_turns = variable_struct_get(_cb, "exclusivity_turns_left") ?? 0;
                    if (_c_turns > 0 && _c_fid != "" && _c_fid != _faction_id) {
                        _ex_fid = _c_fid;
                        _ex_turns = _c_turns;
                    }
                }
            }
        }
    }

    if (_is_starter) {
        return {
            ok: false,
            block_reason: "STARTER_FRAME",
            message: "Starter frame excluded from Faction Trials - forge a new bespoke suit.",
            exclusive_faction_id: "",
            exclusivity_turns_left: 0
        };
    }
    if (_ex_turns > 0 && _ex_fid != "" && _ex_fid != _faction_id) {
        return {
            ok: false,
            block_reason: "EXCLUSIVITY_LOCK",
            message: "LOCKED: " + string_upper(_ex_fid) + " EXCLUSIVITY (" + string(_ex_turns) + " TURNS LEFT)",
            exclusive_faction_id: _ex_fid,
            exclusivity_turns_left: _ex_turns
        };
    }
    return { ok: true, block_reason: "", message: "", exclusive_faction_id: "", exclusivity_turns_left: 0 };
};

run_procurement_trial = function(_faction_id, _mech) {
    var _inc = get_incumbent_specs(_faction_id);
    if (is_undefined(_mech)) return undefined;

    var _mech_id = string(variable_struct_get(_mech, "id") ?? "");
    var _bp_id = string(variable_struct_get(_mech, "blueprint_id") ?? "");
    var _alloy_id = string(variable_struct_get(_mech, "alloy_id") ?? "alloy_vanguard_comp");

    var _gate = check_suit_trial_gate(_faction_id, _mech);
    if (!_gate.ok) {
        return {
            faction_id: _faction_id,
            incumbent_id: _inc.id,
            incumbent_name: _inc.name,
            candidate_name: _mech.name,
            source_mech_id: _mech_id,
            source_blueprint_id: _bp_id,
            alloy_id: _alloy_id,
            exclusive_faction_id: _gate.exclusive_faction_id,
            exclusivity_turns_left: _gate.exclusivity_turns_left,
            composite_score: 0,
            passed: false,
            blocked: true,
            block_reason: _gate.block_reason,
            intended_role: (_gate.block_reason == "STARTER_FRAME") ? "BLOCKED" : "LOCKED",
            reaction_message: _gate.message,
            report: _gate.message
        };
    }

    var _cand_armor = variable_struct_get(_mech, "armor_rating") ?? 600;
    var _cand_power = variable_struct_get(_mech, "power_output") ?? 10;
    var _cand_speed = variable_struct_get(_mech, "speed") ?? 60;
    var _cand_mass = variable_struct_get(_mech, "total_mass") ?? (variable_struct_get(_mech, "weight_tonnes") ?? 86);
    var _cand_combat = variable_struct_get(_mech, "combat_rating") ?? 400;
    var _role_eval = scr_score_mech_for_faction(_mech, _faction_id);

    // 4 Diagnostic Phase Scores (Base 100 is exact parity with incumbent)
    var _score_armor = clamp((_cand_armor / max(1, _inc.armor)) * 100.0, 20.0, 160.0);
    var _score_power = clamp((_cand_power / max(1, _inc.power)) * 100.0, 20.0, 160.0);
    var _score_speed = clamp((_cand_speed / max(1, _inc.speed)) * 100.0, 20.0, 160.0);
    var _score_combat = clamp((_cand_combat / max(1, _inc.combat_rating)) * 100.0, 20.0, 160.0);

    var _w = _inc.weights;
    var _base_weighted = (_score_armor * _w[0]) + (_score_power * _w[1]) + (_score_speed * _w[2]) + (_score_combat * _w[3]);

    // Faction Standing Bonus (-20 to +20)
    var _st_bonus = get_standing(_faction_id) / 5.0;

    // Combat-Proven Pedigree Telemetry Bonus (0 to 25 pts) from active PMC squad deployments (docs/25)
    var _pedigree_bonus = 0.0;
    var _pedigree_rating = "UNTESTED";
    if (variable_struct_exists(_mech, "combat_pedigree") && is_struct(_mech.combat_pedigree)) {
        _pedigree_bonus = variable_struct_get(_mech.combat_pedigree, "telemetry_bonus") ?? 0.0;
        _pedigree_rating = variable_struct_get(_mech.combat_pedigree, "pedigree_rating") ?? "UNTESTED";
    }

    // Certified Blueprint Grade Bonus (Hangar 3.0 -> Fly-Off Arena bridge)
    var _cert_g = string_upper(string(variable_struct_get(_mech, "locked_grade") ?? (variable_struct_get(_mech, "quality_grade") ?? "C")));
    var _cert_pts = (_cert_g == "S" || _cert_g == "S_GRADE_MASTERWORK") ? 12.0 : ((_cert_g == "A") ? 8.0 : ((_cert_g == "B") ? 4.0 : 0.0));
    var _corp_mods = get_trial_corporate_modifiers(_faction_id);
    var _edge_swing = _corp_mods.player_edge_pts + _corp_mods.board_veto_pts - _corp_mods.rival_edge_pts;
    var _composite_score = round((_base_weighted + _st_bonus + _pedigree_bonus + _cert_pts + _edge_swing + _role_eval.mass_efficiency_delta + _role_eval.role_synergy_bonus) * 10.0) / 10.0;

    // S-Grade Masterwork OSS Pitch Score Bonus (+25% multiplier) (Goal D)
    var _oss_bonus_pct = 0.0;
    if (variable_struct_exists(_mech, "oss_pitch_bonus_pct")) {
        _oss_bonus_pct = _mech.oss_pitch_bonus_pct;
    } else if (variable_struct_exists(_mech, "is_masterwork") && _mech.is_masterwork) {
        _oss_bonus_pct = 25.0;
    } else if (variable_struct_exists(_mech, "quality_grade") && _mech.quality_grade == "S_GRADE_MASTERWORK") {
        _oss_bonus_pct = 25.0;
    }

    if (_oss_bonus_pct > 0.0) {
        _composite_score = round(_composite_score * (1.0 + (_oss_bonus_pct / 100.0)) * 10.0) / 10.0;
    }

    var _passed = (_role_eval.gate_passed && _composite_score >= 100.0);
    var _grade_lbl = !_role_eval.gate_passed ? "GRADE F" : ((_composite_score >= 125.0) ? "GRADE S" : ((_composite_score >= 100.0) ? "GRADE A" : ((_composite_score >= 85.0) ? "GRADE B" : "GRADE F")));
    var _ord_prof = compute_trial_order_profile(_faction_id, _mech, _composite_score, _passed);
    var _reaction = get_trial_reaction_message(_faction_id, _grade_lbl, _passed, _ord_prof.intended_role, _mech.name, _inc.name);

    var _report = "";
    if (_passed) {
        _report = _reaction + " [" + _ord_prof.intended_role + " | " + _ord_prof.schedule_label + "]";
        if (_pedigree_bonus > 0) {
            _report += " [Combat Telemetry: " + _pedigree_rating + " (+" + string(_pedigree_bonus) + " pts)]";
        }
        if (_corp_mods.player_edge_pts > 0) _report += " [SIGINT Edge +" + string(floor(_corp_mods.player_edge_pts)) + "]";
        if (_corp_mods.board_veto_pts > 0) _report += " [51% Board Veto +" + string(floor(_corp_mods.board_veto_pts)) + "]";
        if (_oss_bonus_pct > 0.0) {
            _report += " [* S-Grade Masterwork Pitch: +" + string(floor(_oss_bonus_pct)) + "% OSS Score *]";
        }
    } else {
        var _deficit = 100.0 - _composite_score;
        _report = _reaction + " (Deficit: " + string(_deficit) + " pts vs " + _inc.name + ").";
        if (!_role_eval.gate_passed) _report += " [" + _role_eval.gate_reason + "]";
        if (_corp_mods.rival_edge_pts > 0) _report += " [Rival Intel Edge -" + string(floor(_corp_mods.rival_edge_pts)) + "]";
    }

    return {
        faction_id: _faction_id,
        incumbent_id: _inc.id,
        incumbent_name: _inc.name,
        candidate_name: _mech.name,
        source_mech_id: _mech_id,
        source_blueprint_id: _bp_id,
        alloy_id: _alloy_id,
        derived_role: _role_eval.role.label,
        derived_role_id: _role_eval.role.id,
        mass_efficiency_delta: _role_eval.mass_efficiency_delta,
        role_synergy_bonus: _role_eval.role_synergy_bonus,
        hard_gate_ok: _role_eval.gate_passed,
        candidate_armor: _cand_armor,
        candidate_power: _cand_power,
        candidate_speed: _cand_speed,
        candidate_combat: _cand_combat,
        incumbent_armor: _inc.armor,
        incumbent_power: _inc.power,
        incumbent_speed: _inc.speed,
        incumbent_combat: _inc.combat_rating,
        score_armor: round(_score_armor),
        score_power: round(_score_power),
        score_speed: round(_score_speed),
        score_combat: round(_score_combat),
        standing_bonus: round(_st_bonus),
        pedigree_bonus: _pedigree_bonus,
        pedigree_rating: _pedigree_rating,
        player_edge_bonus: _corp_mods.player_edge_pts,
        board_veto_bonus: _corp_mods.board_veto_pts,
        rival_edge_penalty: _corp_mods.rival_edge_pts,
        composite_score: _composite_score,
        grade: _grade_lbl,
        passed: _passed,
        blocked: false,
        intended_role: _ord_prof.intended_role,
        order_mode: _ord_prof.mode,
        order_qty: _ord_prof.order_qty,
        units_per_turn: _ord_prof.units_per_turn,
        bay_slots_needed: _ord_prof.bay_slots_needed,
        schedule_label: _ord_prof.schedule_label,
        upfront_cr: _ord_prof.upfront_cr,
        per_unit_cr: _ord_prof.per_unit_cr,
        license_lump_sum_cr: _ord_prof.license_lump_sum_cr,
        royalty_per_turn: _ord_prof.royalty_per_turn,
        reaction_message: _reaction,
        report: _report
    };
};

award_procurement_contract = function(_faction_id, _mech, _trial_result, _contract_mode = "CONTRACT") {
    if (!variable_struct_exists(mass_production_contracts, _faction_id)) return false;
    if (!is_struct(_mech)) return false;
    var _mp = variable_struct_get(mass_production_contracts, _faction_id);
    var _f = variable_struct_get(factions, _faction_id);

    var _mech_id = string(variable_struct_get(_mech, "id") ?? (is_struct(_trial_result) ? (variable_struct_get(_trial_result, "source_mech_id") ?? "") : ""));
    var _bp_id = string(variable_struct_get(_mech, "blueprint_id") ?? (is_struct(_trial_result) ? (variable_struct_get(_trial_result, "source_blueprint_id") ?? "bp_custom") : "bp_custom"));
    var _alloy_id = string(variable_struct_get(_mech, "alloy_id") ?? (is_struct(_trial_result) ? (variable_struct_get(_trial_result, "alloy_id") ?? "alloy_vanguard_comp") : "alloy_vanguard_comp"));

    // Authoritative Fix 3 & Fix 14 gate against canonical deployable_mechs & certified_blueprints
    var _gate_aw = check_suit_trial_gate(_faction_id, _mech, _trial_result);
    if (!_gate_aw.ok) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_gate_aw.message, c_red);
        return false;
    }

    var _comp_score = is_struct(_trial_result) ? (variable_struct_get(_trial_result, "composite_score") ?? 100.0) : 100.0;
    var _ord_prof = compute_trial_order_profile(_faction_id, _mech, _comp_score, true);
    if (is_struct(_trial_result)) {
        if (variable_struct_exists(_trial_result, "intended_role")) _ord_prof.intended_role = _trial_result.intended_role;
        if (variable_struct_exists(_trial_result, "order_qty")) _ord_prof.order_qty = _trial_result.order_qty;
        if (variable_struct_exists(_trial_result, "units_per_turn")) _ord_prof.units_per_turn = _trial_result.units_per_turn;
        if (variable_struct_exists(_trial_result, "bay_slots_needed")) _ord_prof.bay_slots_needed = _trial_result.bay_slots_needed;
        if (variable_struct_exists(_trial_result, "schedule_label")) _ord_prof.schedule_label = _trial_result.schedule_label;
        if (variable_struct_exists(_trial_result, "upfront_cr")) _ord_prof.upfront_cr = _trial_result.upfront_cr;
        if (variable_struct_exists(_trial_result, "per_unit_cr")) _ord_prof.per_unit_cr = _trial_result.per_unit_cr;
        if (variable_struct_exists(_trial_result, "license_lump_sum_cr")) _ord_prof.license_lump_sum_cr = _trial_result.license_lump_sum_cr;
    }

    var _is_license = (string_upper(string(_contract_mode)) == "LICENSE");
    var _cur_era = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "timeline_era")) ? obj_GameManager.timeline_era : 0;
    var _q_grade = string(variable_struct_get(_mech, "quality_grade") ?? "C");
    var _standing = get_standing(_faction_id);

    // Fix 12: Allocate USN-X Hephaestus Fabrication Bays for [ACCEPT CONTRACT] (0 bays for [SELL BLUEPRINT LICENSE])
    if (!_is_license && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "allocate_fab_contract_order")) {
        var _alloc_ok = obj_GameManager.allocate_fab_contract_order({
            mode: _ord_prof.mode,
            faction_id: _faction_id,
            faction_name: _f.name,
            suit_id: _mech_id,
            suit_name: _mech.name,
            blueprint_id: _bp_id,
            units_total: _ord_prof.order_qty,
            units_per_turn: _ord_prof.units_per_turn,
            bay_slots_used: _ord_prof.bay_slots_needed,
            per_unit_cr: _ord_prof.per_unit_cr,
            alloy_id: _alloy_id,
            quality_grade: _q_grade
        });
        if (!_alloc_ok) return false;
    }

    var _is_upgrade = _mp.replaced;
    var _is_specialist = (_ord_prof.intended_role == "ACE CUSTOM UNIT");
    var _adopted_role = _is_specialist ? "SPECIALIST" : "MASS_PRODUCTION";
    var _next_blk = _is_upgrade ? min(3, _mp.block_level + 1) : 1;
    var _fac_desig = scr_faction_generate_adopted_designation(_faction_id, _mech.name, _next_blk);
    var _fac_livery = scr_faction_get_livery_color(_faction_id);

    if (!_is_license || _cur_era >= 1) {
        _mp.replaced = true;
    }
    _mp.adoption_role = _adopted_role;
    _mp.adopted_role = _adopted_role;
    _mp.last_order_role = _ord_prof.intended_role;
    _mp.last_order_qty = _is_license ? 0 : _ord_prof.order_qty;
    _mp.last_order_schedule = _is_license ? "0 Bays (Faction Self-Manufacture)" : _ord_prof.schedule_label;
    _mp.source_player_name = _mech.name;
    _mp.replacement_name = _fac_desig;
    _mp.replacement_blueprint_id = (_bp_id != "") ? _bp_id : "bp_custom";
    var _exp_w_src = variable_struct_get(_mech, "weapons") ?? (is_struct(_trial_result) ? (variable_struct_get(_trial_result, "weapons") ?? []) : []);
    var _exp_pc_src = variable_struct_get(_mech, "part_composition") ?? (is_struct(_trial_result) ? variable_struct_get(_trial_result, "part_composition") : undefined);
    _mp.exported_grade = variable_struct_get(_mech, "locked_grade") ?? _q_grade;
    _mp.exported_quality_grade = _mp.exported_grade;
    _mp.exported_alloy_id = _alloy_id;
    _mp.exported_weapons = _exp_w_src;
    _mp.exported_part_composition = _exp_pc_src;
    _mp.alloy_id = _alloy_id;
    _mp.quality_grade = _mp.exported_grade;
    _mp.weapons = _exp_w_src;
    _mp.part_composition = _exp_pc_src;
    _mp.is_player_custom = true;
    var _exp_wov_p = string(variable_struct_get(_mech, "weapon_overlay_primary") ?? (is_struct(_trial_result) ? (variable_struct_get(_trial_result, "weapon_overlay_primary") ?? "") : ""));
    var _exp_wov_s = string(variable_struct_get(_mech, "weapon_overlay_secondary") ?? (is_struct(_trial_result) ? (variable_struct_get(_trial_result, "weapon_overlay_secondary") ?? "") : ""));
    var _exp_acc_raw = variable_struct_get(_mech, "alloy_accent_idx");
    var _exp_cr_raw  = variable_struct_get(_mech, "tier_crest_idx");
    _mp.weapon_overlay_primary = _exp_wov_p;
    _mp.weapon_overlay_secondary = _exp_wov_s;
    _mp.alloy_accent_idx = is_numeric(_exp_acc_raw) ? _exp_acc_raw : scr_resolve_alloy_accent_index(_alloy_id);
    _mp.tier_crest_idx = is_numeric(_exp_cr_raw) ? _exp_cr_raw : scr_resolve_quality_crest_index(_mp.exported_grade);
    _mp.sprite_asset = variable_struct_get(_mech, "sprite_asset") ?? -1;
    _mp.exported_sprite_asset = _mp.sprite_asset;
    _mp.replacement_sprite_asset = _mp.sprite_asset;
    _mp.exported_livery_col = _fac_livery;
    _mp.exported_armor = variable_struct_get(_mech, "armor_rating") ?? 700;
    _mp.replacement_armor = _mp.exported_armor;
    _mp.exported_power = variable_struct_get(_mech, "power_output") ?? (variable_struct_get(_mech, "net_power") ?? 14);
    _mp.replacement_power = _mp.exported_power;
    _mp.exported_speed = variable_struct_get(_mech, "speed") ?? (variable_struct_get(_mech, "boost_speed") ?? 65);
    _mp.replacement_speed = _mp.exported_speed;
    _mp.exported_combat_rating = variable_struct_get(_mech, "combat_rating") ?? 500;
    _mp.replacement_combat_rating = _mp.exported_combat_rating;
    _mp.replacement_chassis_id = string(variable_struct_get(_mech, "chassis_id") ?? (variable_struct_get(_mech, "mech_type") ?? _mp.replacement_blueprint_id));
    _mp.combat_bonus = max(_is_upgrade ? _mp.combat_bonus + 4 : 18, floor(_comp_score / 5));
    _mp.adoption_stage = "TOOLING";
    _mp.tooling_turns_remaining = 2;
    _mp.active_frontline_units = 0;
    _mp.units_produced_last_turn = 0;
    _mp.block_level = _next_blk;
    _mp.adoption_cooldown_turns = 8;
    _mp.last_audit_turn = (instance_exists(obj_GameManager) ? obj_GameManager.current_turn : 1);

    // Dynamic Lore & Global Stats Tracking in obj_BlueprintManager (docs/35)
    if (instance_exists(obj_BlueprintManager)) {
        var _base_suit_id = _mp.baseline_suit_id;
        obj_BlueprintManager.record_suit_replacement(_base_suit_id, _fac_desig, true, _faction_id);
        var _new_bid = _mp.replacement_blueprint_id;
        obj_BlueprintManager.record_suit_adoption(_new_bid, _faction_id, _fac_desig, true, _is_license ? 1500 : _ord_prof.order_qty * 100);
    }

    // Register Blueprint Weakness in obj_GameManager (Arms Dealer Paradox - docs/25)
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "register_exported_blueprint_weakness")) {
        obj_GameManager.register_exported_blueprint_weakness(_mp.replacement_blueprint_id, _fac_desig);
    }

    // Calculate upfront payout (Contract upfront vs Blueprint License lump sum, capped by faction treasury)
    var _bounty = _is_license ? _ord_prof.license_lump_sum_cr : _ord_prof.upfront_cr;
    if (_is_upgrade) {
        _mp.royalty_per_turn = round(_mp.royalty_per_turn * 1.15);
    } else if (!_is_specialist && _standing >= 20) {
        _mp.royalty_per_turn = round(_mp.royalty_per_turn * 1.10);
    }
    var _ftreas = variable_struct_get(_mp, "treasury_cr") ?? _bounty;
    _bounty = min(_bounty, max(50000, _ftreas));
    _mp.treasury_cr = max(0, _ftreas - _bounty);

    var _grant_info = undefined;
    if (instance_exists(obj_GameManager)) {
        obj_GameManager.funds += _bounty;
        // Fix 14: 8-Turn Exclusivity Lockout on source suit & blueprint (0-Bay License retains Hangar prototype)
        if (variable_instance_exists(obj_GameManager, "apply_suit_exclusivity_lock")) {
            obj_GameManager.apply_suit_exclusivity_lock(_mech_id, _bp_id, _faction_id, 8, !_is_license);
        }
        // Fix 13: Eager Faction Material Grants matching alloy & standing
        if (variable_instance_exists(obj_GameManager, "grant_faction_eager_materials")) {
            _grant_info = obj_GameManager.grant_faction_eager_materials(_faction_id, _alloy_id, _standing);
        }
        var _grant_txt = is_struct(_grant_info) ? (" | Materials: " + _grant_info.summary) : "";
        var _log_msg = _is_license
            ? ("! BLUEPRINT LICENSE SOLD (" + _f.name + "): " + _fac_desig + " [0 Bays] | +" + string(_bounty) + " Cr, 8T Exclusivity" + _grant_txt)
            : ("! CONTRACT AWARDED [" + _ord_prof.intended_role + "]: " + _f.name + " ordered " + _fac_desig + " (" + _ord_prof.schedule_label + ") | Upfront +" + string(_bounty) + " Cr" + _grant_txt);
        array_push(obj_GameManager.last_turn_events, _log_msg);
    }

    // Boost Faction Military Rating & Standing
    _f.military_strength_score = min(100, _f.military_strength_score + (_is_upgrade ? 10 : 20));
    modify_standing(_faction_id, _is_upgrade ? 15 : 25);

    // Multi-Faction Arms Dealing Geopolitical Ripple Effect (docs/15)
    if (_faction_id == "faction_a") {
        modify_standing("faction_b", -25);
        modify_standing("faction_c", -10);
    } else if (_faction_id == "faction_b") {
        modify_standing("faction_a", -30);
        modify_standing("faction_c", -5);
    } else if (_faction_id == "faction_c") {
        modify_standing("faction_a", -15);
        modify_standing("faction_d", -10);
    } else if (_faction_id == "faction_d") {
        modify_standing("faction_a", -10);
        modify_standing("faction_b", -15);
    }

    if (instance_exists(obj_HQTerminal)) {
        var _toast_text = _is_license
            ? ("LICENSE SOLD! " + _f.name + " +" + string(_bounty) + " Cr (0 Bays | 8T Exclusivity)")
            : ("CONTRACT SIGNED! " + _f.name + " (" + _ord_prof.schedule_label + ") +" + string(_bounty) + " Cr!");
        obj_HQTerminal.show_toast(_toast_text, c_lime);
    }
    return true;
};

sell_blueprint_license = function(_faction_id, _mech, _trial_result = undefined) {
    return award_procurement_contract(_faction_id, _mech, _trial_result, "LICENSE");
};

fulfill_singular_ace_order = function(_faction_id, _mech) {
    var _elig = get_procurement_eligibility(_faction_id, "SINGULAR_ACE");
    if (!_elig.ok) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_elig.reason, c_red);
        return false;
    }
    if (!is_struct(_mech)) return false;
    var _mech_id = string(variable_struct_get(_mech, "id") ?? "");
    var _gate_sa = check_suit_trial_gate(_faction_id, _mech);
    if (!_gate_sa.ok) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_gate_sa.message, c_red);
        return false;
    }

    var _mp = variable_struct_get(mass_production_contracts, _faction_id);
    var _q_grade = string_upper(string(variable_struct_get(_mech, "quality_grade") ?? "C"));
    var _pay = (_q_grade == "S") ? 250000 : ((_q_grade == "A") ? 215000 : 180000);
    _pay = min(_pay, _mp.treasury_cr);
    _mp.treasury_cr = max(0, _mp.treasury_cr - _pay);
    _mp.singular_ace_cooldown_turns = 3;

    if (instance_exists(obj_GameManager)) {
        obj_GameManager.funds += _pay;
        if (variable_instance_exists(obj_GameManager, "grant_faction_eager_materials")) {
            obj_GameManager.grant_faction_eager_materials(_faction_id, variable_struct_get(_mech, "alloy_id") ?? "", get_standing(_faction_id));
        }
        array_push(obj_GameManager.last_turn_events, "* SINGULAR ACE ORDER (" + _mp.faction_name + "): Delivered 1x " + _mech.name + " (+ " + string(_pay) + " Cr, 3T Ace cooldown)");
    }
    modify_standing(_faction_id, 10);
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("SINGULAR ACE DELIVERED TO " + string_upper(_mp.faction_name) + ": +" + string(_pay) + " Cr!", c_lime);
    }
    return true;
};


// 10b. 4-Phase Fly-Off Tournament Engine & Modernization Lifecycle (docs/26)
run_procurement_trial_phase = function(_faction_id, _mech, _phase_idx = 4, _refinements = []) {
    var _inc = get_incumbent_specs(_faction_id);
    if (is_undefined(_mech)) return undefined;

    var _mech_id = string(variable_struct_get(_mech, "id") ?? "");
    var _bp_id = string(variable_struct_get(_mech, "blueprint_id") ?? "");
    var _alloy_id = string(variable_struct_get(_mech, "alloy_id") ?? "alloy_vanguard_comp");

    var _gate_ph = check_suit_trial_gate(_faction_id, _mech);
    if (!_gate_ph.ok) {
        return {
            phase: _phase_idx,
            faction_id: _faction_id,
            incumbent_id: _inc.id,
            incumbent_name: _inc.name,
            candidate_name: _mech.name,
            source_mech_id: _mech_id,
            source_blueprint_id: _bp_id,
            alloy_id: _alloy_id,
            exclusive_faction_id: _gate_ph.exclusive_faction_id,
            exclusivity_turns_left: _gate_ph.exclusivity_turns_left,
            composite_score: 0,
            grade: (_gate_ph.block_reason == "STARTER_FRAME") ? "BLOCKED" : "LOCKED",
            passed: false,
            blocked: true,
            block_reason: _gate_ph.block_reason,
            intended_role: (_gate_ph.block_reason == "STARTER_FRAME") ? "BLOCKED" : "LOCKED",
            reaction_message: _gate_ph.message,
            report: _gate_ph.message
        };
    }

    var _cand_armor = variable_struct_get(_mech, "armor_rating") ?? 600;
    var _cand_power = variable_struct_get(_mech, "power_output") ?? 10;
    var _cand_speed = variable_struct_get(_mech, "speed") ?? 60;
    var _cand_mass = variable_struct_get(_mech, "total_mass") ?? (variable_struct_get(_mech, "weight_tonnes") ?? 86);
    var _cand_combat = variable_struct_get(_mech, "combat_rating") ?? 400;
    var _role_eval = scr_score_mech_for_faction(_mech, _faction_id);

    // Apply Emergency Field Refinements
    var _ref_power_mod = 1.0;
    var _ref_armor_mod = 1.0;
    var _ref_speed_mod = 1.0;
    var _ref_combat_mod = 1.0;
    for (var rf = 0; rf < array_length(_refinements); rf++) {
        var _r = _refinements[rf];
        if (_r == "OVERCLOCK_REACTOR") { _ref_power_mod += 0.15; }
        else if (_r == "WELD_ARMOR") { _ref_armor_mod += 0.12; _ref_speed_mod -= 0.05; }
        else if (_r == "TUNE_VERNIERS") { _ref_speed_mod += 0.15; _ref_armor_mod -= 0.05; }
        else if (_r == "RECALIBRATE_SENSORS") { _ref_combat_mod += 0.10; }
    }
    _cand_armor = round(_cand_armor * _ref_armor_mod);
    _cand_power = round(_cand_power * _ref_power_mod);
    _cand_speed = round(_cand_speed * _ref_speed_mod);
    _cand_combat = round(_cand_combat * _ref_combat_mod);
    var _cand_mass_ph = variable_struct_get(_mech, "total_mass") ?? (variable_struct_get(_mech, "weight_tonnes") ?? 86);
    var _adj_stats_ph = {
        armor_rating: _cand_armor,
        power_output: _cand_power,
        speed: _cand_speed,
        total_mass: _cand_mass_ph,
        combat_rating: _cand_combat,
        part_composition: variable_struct_get(_mech, "part_composition")
    };
    var _role_eval_ph = scr_score_mech_for_faction(_adj_stats_ph, _faction_id);

    // 4 Diagnostic Phase Scores (Base 100 is exact parity with incumbent)
    var _score_armor = clamp((_cand_armor / max(1, _inc.armor)) * 100.0, 20.0, 160.0);
    var _score_power = clamp((_cand_power / max(1, _inc.power)) * 100.0, 20.0, 160.0);
    var _score_speed = clamp((_cand_speed / max(1, _inc.speed)) * 100.0, 20.0, 160.0);
    var _score_combat = clamp((_cand_combat / max(1, _inc.combat_rating)) * 100.0, 20.0, 160.0);

    var _w = _inc.weights;
    var _base_weighted = (_score_armor * _w[0]) + (_score_power * _w[1]) + (_score_speed * _w[2]) + (_score_combat * _w[3]);
    var _st_bonus = get_standing(_faction_id) / 5.0;

    // Combat-Proven Pedigree Telemetry Bonus (0 to 25 pts) from active PMC squad deployments (docs/25)
    var _pedigree_bonus = 0.0;
    var _pedigree_rating = "UNTESTED";
    if (variable_struct_exists(_mech, "combat_pedigree") && is_struct(_mech.combat_pedigree)) {
        _pedigree_bonus = variable_struct_get(_mech.combat_pedigree, "telemetry_bonus") ?? 0.0;
        _pedigree_rating = variable_struct_get(_mech.combat_pedigree, "pedigree_rating") ?? "UNTESTED";
    }

    // Certified Blueprint Grade Bonus (Hangar 3.0 -> Fly-Off Arena bridge)
    var _cert_g = string_upper(string(variable_struct_get(_mech, "locked_grade") ?? (variable_struct_get(_mech, "quality_grade") ?? "C")));
    var _cert_pts = (_cert_g == "S" || _cert_g == "S_GRADE_MASTERWORK") ? 12.0 : ((_cert_g == "A") ? 8.0 : ((_cert_g == "B") ? 4.0 : 0.0));
    var _corp_mods = get_trial_corporate_modifiers(_faction_id);
    var _composite_score = round((_base_weighted + _st_bonus + _pedigree_bonus + _cert_pts + _corp_mods.player_edge_pts + _role_eval_ph.mass_efficiency_delta + _role_eval_ph.role_synergy_bonus) * 10.0) / 10.0;

    // S-Grade Masterwork OSS Pitch Score Bonus (+25% multiplier) (Goal D)
    var _oss_bonus_pct = 0.0;
    if (variable_struct_exists(_mech, "oss_pitch_bonus_pct")) {
        _oss_bonus_pct = _mech.oss_pitch_bonus_pct;
    } else if (variable_struct_exists(_mech, "is_masterwork") && _mech.is_masterwork) {
        _oss_bonus_pct = 25.0;
    } else if (variable_struct_exists(_mech, "quality_grade") && _mech.quality_grade == "S_GRADE_MASTERWORK") {
        _oss_bonus_pct = 25.0;
    }

    if (_oss_bonus_pct > 0.0) {
        _composite_score = round(_composite_score * (1.0 + (_oss_bonus_pct / 100.0)) * 10.0) / 10.0;
    }

    var _grade = "GRADE F";
    var _passed = false;
    if (_role_eval_ph.gate_passed) {
        if (_composite_score >= 125.0) { _grade = "GRADE S"; _passed = true; }
        else if (_composite_score >= 100.0) { _grade = "GRADE A"; _passed = true; }
        else if (_composite_score >= 85.0) { _grade = "GRADE B"; _passed = false; }
        else { _grade = "GRADE F"; _passed = false; }
    }

    // Phase 1 specific: Static Viability Audit
    var _p1_critique = (_score_power >= 100) ? 
        "Viability Confirmed: Power grid surplus easily handles military avionics." :
        "Warning: Reactor output is marginal; sustained energy weapons may face throttling.";

    // Phase 2 specific: Proving Grounds Benchmarks
    var _p2_kinetic = round(_score_armor * 0.95);
    var _p2_thermal = round(_score_power * 0.92);
    var _p2_vernier = round(_score_speed * 1.05);
    var _p2_ecm = round(_score_combat * 0.94);

    // Phase 3 specific: Operational Duel vs Rival Corporate Entry
    var _rival_corp = "Valkyrie Heavy";
    var _rival_score = 98.0;
    if (_faction_id == "faction_b") { _rival_corp = "Astraea Dynamics"; _rival_score = 104.0; }
    else if (_faction_id == "faction_c") { _rival_corp = "Rustworks Cartel"; _rival_score = 94.0; }
    else if (_faction_id == "faction_d") { _rival_corp = "Hyperion Tactical"; _rival_score = 108.0; }
    if (_corp_mods.corp_eliminated) {
        _rival_corp += " [LIQUIDATED]";
        _rival_score = max(40.0, _rival_score - 25.0);
    } else {
        _rival_score = max(40.0, _rival_score + _corp_mods.rival_edge_pts - _corp_mods.board_veto_pts);
    }

    var _ord_prof = compute_trial_order_profile(_faction_id, _mech, _composite_score, _passed);
    var _reaction = get_trial_reaction_message(_faction_id, _grade, _passed, _ord_prof.intended_role, _mech.name, _inc.name);

    var _report = "";
    if (_passed) {
        _report = _reaction + " (" + _grade + " | " + _ord_prof.intended_role + " | " + _ord_prof.schedule_label + ")";
        if (_pedigree_bonus > 0) {
            _report += " [Combat Telemetry: " + _pedigree_rating + " (+" + string(_pedigree_bonus) + " pts)]";
        }
        if (_corp_mods.player_edge_pts > 0) _report += " [SIGINT Edge +" + string(floor(_corp_mods.player_edge_pts)) + "]";
        if (_corp_mods.board_veto_pts > 0) _report += " [51% Board Veto -15 Rival]";
        if (_oss_bonus_pct > 0.0) {
            _report += " [* S-Grade Masterwork Pitch: +" + string(floor(_oss_bonus_pct)) + "% OSS Score *]";
        }
    } else {
        var _deficit = 100.0 - _composite_score;
        _report = _reaction + " (" + _grade + ", short by " + string(_deficit) + " pts vs " + _inc.name + ").";
        if (!_role_eval_ph.gate_passed) _report += " [" + _role_eval_ph.gate_reason + "]";
    }

    return {
        phase: _phase_idx,
        faction_id: _faction_id,
        incumbent_id: _inc.id,
        incumbent_name: _inc.name,
        candidate_name: _mech.name,
        source_mech_id: _mech_id,
        source_blueprint_id: _bp_id,
        alloy_id: _alloy_id,
        derived_role: _role_eval_ph.role.label,
        derived_role_id: _role_eval_ph.role.id,
        mass_efficiency_delta: _role_eval_ph.mass_efficiency_delta,
        role_synergy_bonus: _role_eval_ph.role_synergy_bonus,
        hard_gate_ok: _role_eval_ph.gate_passed,
        candidate_armor: _cand_armor,
        candidate_power: _cand_power,
        candidate_speed: _cand_speed,
        candidate_combat: _cand_combat,
        incumbent_armor: _inc.armor,
        incumbent_power: _inc.power,
        incumbent_speed: _inc.speed,
        incumbent_combat: _inc.combat_rating,
        score_armor: round(_score_armor),
        score_power: round(_score_power),
        score_speed: round(_score_speed),
        score_combat: round(_score_combat),
        standing_bonus: round(_st_bonus),
        pedigree_bonus: _pedigree_bonus,
        pedigree_rating: _pedigree_rating,
        player_edge_bonus: _corp_mods.player_edge_pts,
        board_veto_bonus: _corp_mods.board_veto_pts,
        rival_edge_penalty: _corp_mods.rival_edge_pts,
        composite_score: _composite_score,
        grade: _grade,
        passed: _passed,
        blocked: false,
        intended_role: _ord_prof.intended_role,
        order_mode: _ord_prof.mode,
        order_qty: _ord_prof.order_qty,
        units_per_turn: _ord_prof.units_per_turn,
        bay_slots_needed: _ord_prof.bay_slots_needed,
        schedule_label: _ord_prof.schedule_label,
        upfront_cr: _ord_prof.upfront_cr,
        per_unit_cr: _ord_prof.per_unit_cr,
        license_lump_sum_cr: _ord_prof.license_lump_sum_cr,
        royalty_per_turn: _ord_prof.royalty_per_turn,
        reaction_message: _reaction,
        report: _report,
        p1_critique: _p1_critique,
        p2_benchmarks: { kinetic: _p2_kinetic, thermal: _p2_thermal, vernier: _p2_vernier, ecm: _p2_ecm },
        p3_rival_corp: _rival_corp,
        p3_rival_score: _rival_score,
        p3_duel_win: (_composite_score >= _rival_score),
        refinements_applied: _refinements
    };
};

expedite_adoption_tooling = function(_faction_id) {
    if (!variable_struct_exists(mass_production_contracts, _faction_id)) return false;
    var _mp = variable_struct_get(mass_production_contracts, _faction_id);
    if (_mp.adoption_stage != "TOOLING") return false;

    var _cost = 40000;
    if (instance_exists(obj_GameManager)) {
        if (obj_GameManager.funds < _cost) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: 40,000 Cr required to expedite shipyard tooling!", c_red);
            return false;
        }
        obj_GameManager.funds -= _cost;
    }

    _mp.tooling_turns_remaining = max(0, _mp.tooling_turns_remaining - 1);
    if (_mp.tooling_turns_remaining <= 0) {
        _mp.adoption_stage = "ROLLOUT";
        _mp.active_frontline_units = 50;
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TOOLING COMPLETE! " + _mp.faction_name + " begins frontline rollout with 50 units!", c_lime);
    } else {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TOOLING EXPEDITED: " + string(_mp.tooling_turns_remaining) + " turn(s) remaining for " + _mp.faction_name + "!", c_aqua);
    }
    return true;
};

upgrade_adoption_block_ii = function(_faction_id) {
    if (!variable_struct_exists(mass_production_contracts, _faction_id)) return false;
    var _mp = variable_struct_get(mass_production_contracts, _faction_id);
    if (!_mp.replaced || _mp.block_level >= 2) return false;

    _mp.block_level = 2;
    var _b2_src = variable_struct_get(_mp, "source_player_name") ?? "";
    if (_b2_src != "") _mp.replacement_name = scr_faction_generate_adopted_designation(_faction_id, _b2_src, 2);
    _mp.royalty_per_turn = round(_mp.royalty_per_turn * 1.25);
    _mp.combat_bonus += 4;
    var _bounty = 450000;

    if (instance_exists(obj_GameManager)) {
        obj_GameManager.funds += _bounty;
        array_push(obj_GameManager.last_turn_events, "! BLOCK II MODERNIZATION: " + _mp.faction_name + " accepted Block II spec for " + _mp.replacement_name + "! Modernization Bounty: +" + string(_bounty) + " Cr!");
    }
    var _f = variable_struct_get(factions, _faction_id);
    _f.military_strength_score = min(100, _f.military_strength_score + 10);

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("BLOCK II MODERNIZED! +" + string(_bounty) + " Cr Bounty & +25% Royalties!", c_lime);
    }
    return true;
};

upgrade_adoption_block_iii = function(_faction_id) {
    if (!variable_struct_exists(mass_production_contracts, _faction_id)) return false;
    var _mp = variable_struct_get(mass_production_contracts, _faction_id);
    if (!_mp.replaced || _mp.block_level != 2) return false;

    _mp.block_level = 3;
    var _b3_src = variable_struct_get(_mp, "source_player_name") ?? "";
    if (_b3_src != "") _mp.replacement_name = scr_faction_generate_adopted_designation(_faction_id, _b3_src, 3);
    _mp.royalty_per_turn = round(_mp.royalty_per_turn * 1.20);
    _mp.combat_bonus = min(30, _mp.combat_bonus + 6);
    var _bounty = 750000;

    if (instance_exists(obj_GameManager)) {
        obj_GameManager.funds += _bounty;
        var _new_ace_unit = {
            id: "ace_custom_" + string(_mp.replacement_blueprint_id) + "_" + string(irandom(9999)),
            blueprint_id: _mp.replacement_blueprint_id,
            callsign: _mp.replacement_name + " [BLOCK III ACE]",
            name: _mp.replacement_name + " (Block III Ace)",
            class: "Ace Commander",
            weight_class: "HEAVY ASSAULT",
            assigned_pilot: "Unassigned",
            status: "READY",
            current_condition_pct: 1.0,
            armor_rating: 980,
            power_output: 22,
            speed: 85,
            combat_rating: 680,
            spec_type: "COMMANDER_CUSTOM",
            combat_pedigree: {
                sorties_deployed: 0,
                sorties_survived: 0,
                confirmed_kills: 0,
                ace_kills: 0,
                damage_mitigated: 0,
                pedigree_rating: "UNTESTED",
                telemetry_bonus: 0.0
            }
        };
        array_push(obj_GameManager.inventory.deployable_mechs, _new_ace_unit);
        array_push(obj_GameManager.last_turn_events, "! BLOCK III APEX SPEC: " + _mp.faction_name + " ratified Block III Vanguard! Prestige Bounty: +" + string(_bounty) + " Cr & Free Ace Custom added to Hangar!");
    }
    var _f = variable_struct_get(factions, _faction_id);
    _f.military_strength_score = min(100, _f.military_strength_score + 15);

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("BLOCK III APEX RATIFIED! +" + string(_bounty) + " Cr & Ace Unit Commissioned!", c_lime);
    }
    return true;
};

// 11. Interstellar Commodity Trade System (docs/15)
get_faction_trade_inventory = function(_faction_id) {
    var _st = get_standing(_faction_id);
    var _buy_mult = 1.0;
    var _sell_mult = 1.0;

    if (_st >= 30) {
        _buy_mult = 0.85;  // 15% discount
        _sell_mult = 1.15; // 15% bonus selling
    } else if (_st < 0) {
        _buy_mult = 1.25;  // 25% tariff surcharge
        _sell_mult = 0.85; // 15% penalty selling
    }

    // Dynamic Demand Multipliers by Faction Doctrine
    var _items = [
        // Category 0: Raw Minerals
        {
            cat: "minerals",
            id: "mat_tungsten",
            name: "Refined Tungsten (W)",
            desc: "Heavy ballistic refractory metal.",
            base_price: 400,
            demand_mult: (_faction_id == "faction_a" ? 1.4 : (_faction_id == "faction_b" ? 0.9 : 1.0)),
            stock_faction: 50
        },
        {
            cat: "minerals",
            id: "mat_silica_carb",
            name: "Silica-Carbon (SiC)",
            desc: "Thermal insulator and ceramic base.",
            base_price: 150,
            demand_mult: (_faction_id == "faction_b" ? 1.3 : (_faction_id == "faction_a" ? 1.0 : 1.1)),
            stock_faction: 80
        },
        {
            cat: "minerals",
            id: "mat_syn_flux",
            name: "Synthetic Flux (Flux)",
            desc: "Catalytic fusing agent for alloy smelting.",
            base_price: 800,
            demand_mult: (_faction_id == "faction_c" ? 1.4 : (_faction_id == "faction_d" ? 1.2 : 0.9)),
            stock_faction: 30
        },
        {
            cat: "minerals",
            id: "mat_tritium",
            name: "Plasma-Charged Tritium (T)",
            desc: "High-energy fusion reactor fuel.",
            base_price: 1200,
            demand_mult: (_faction_id == "faction_b" ? 1.5 : (_faction_id == "faction_d" ? 1.3 : 1.0)),
            stock_faction: 20
        },

        // Category 1: Synthesized Alloys
        {
            cat: "alloys",
            id: "alloy_vanguard_comp",
            name: "Vanguard Composite Plating",
            desc: "Tier-1 heavy kinetic armor alloy.",
            base_price: 5500,
            demand_mult: (_faction_id == "faction_a" ? 1.5 : 1.0),
            stock_faction: 15
        },
        {
            cat: "alloys",
            id: "alloy_hyperion_matrix",
            name: "Hyperion Superconductor Matrix",
            desc: "High-spec Tokamak magnetic liner.",
            base_price: 8500,
            demand_mult: (_faction_id == "faction_b" ? 1.5 : (_faction_id == "faction_d" ? 1.4 : 1.0)),
            stock_faction: 10
        },
        {
            cat: "alloys",
            id: "alloy_aerosteel_flux",
            name: "Aerosteel Vernier Alloy",
            desc: "Ultra-lightweight high-thrust frame alloy.",
            base_price: 7000,
            demand_mult: (_faction_id == "faction_d" ? 1.4 : (_faction_id == "faction_b" ? 1.3 : 1.0)),
            stock_faction: 12
        },
        {
            cat: "alloys",
            id: "alloy_adamantine_carbide",
            name: "Adamantine Heavy Carbide",
            desc: "Extreme density siege armor alloy.",
            base_price: 11000,
            demand_mult: (_faction_id == "faction_c" ? 1.5 : (_faction_id == "faction_a" ? 1.3 : 1.0)),
            stock_faction: 8
        },

        // Category 2: Modular Components
        {
            cat: "parts",
            slot: "weapons",
            id: "wp_vulcan_01",
            name: "WP-01 Rotary Vulcan (120mm)",
            desc: "Rapid-fire solid kinetic autocannon.",
            base_price: 45000,
            demand_mult: (_faction_id == "faction_a" ? 1.3 : (_faction_id == "faction_c" ? 1.4 : 1.0)),
            part_data: { id: "wp_vulcan_01", name: "WP-01 Rotary Vulcan (120mm)", slot: "weapons", armor: 100, mass: 12, power_draw: 3, damage: 180, bonus: "Sustained Fire" },
            stock_faction: 4
        },
        {
            cat: "parts",
            slot: "weapons",
            id: "wp_beam_02",
            name: "WP-02 Particle Pulse Rifle",
            desc: "High-AP coherent particle beam rifle.",
            base_price: 60000,
            demand_mult: (_faction_id == "faction_b" ? 1.4 : (_faction_id == "faction_d" ? 1.3 : 0.9)),
            part_data: { id: "wp_beam_02", name: "WP-02 Particle Pulse Rifle", slot: "weapons", armor: 80, mass: 8, power_draw: 10, damage: 240, bonus: "Armor Piercing" },
            stock_faction: 3
        },
        {
            cat: "parts",
            slot: "heads",
            id: "hd_aether_02",
            name: "HD-02 Aether EW-Dome",
            desc: "Electronic warfare targeting head.",
            base_price: 25000,
            demand_mult: (_faction_id == "faction_b" ? 1.4 : 1.0),
            part_data: { id: "hd_aether_02", name: "HD-02 Aether EW-Dome", slot: "heads", armor: 90, mass: 2, power_draw: 4, bonus: "+18% Evasion" },
            stock_faction: 5
        },
        {
            cat: "parts",
            slot: "torsos",
            id: "tr_hyperion_02",
            name: "TR-02 Hyperion Tokamak Torso",
            desc: "42 MW high-power fusion torso chassis.",
            base_price: 95000,
            demand_mult: (_faction_id == "faction_d" ? 1.4 : (_faction_id == "faction_b" ? 1.3 : 1.0)),
            part_data: { id: "tr_hyperion_02", name: "TR-02 Hyperion Tokamak Torso", slot: "torsos", armor: 360, mass: 20, power_output: 42, bonus: "High-Spec Fusion Core" },
            stock_faction: 2
        }
    ];

    var _war_demand = get_faction_demand_mult(_faction_id);
    for (var i = 0; i < array_length(_items); i++) {
        var _it = _items[i];
        _it.buy_price = round(_it.base_price * _it.demand_mult * _buy_mult * _war_demand);
        _it.sell_price = round(_it.base_price * _it.demand_mult * 0.70 * _sell_mult * _war_demand);
    }

    return _items;
};

execute_trade_buy = function(_faction_id, _item, _qty) {
    if (!instance_exists(obj_GameManager)) return false;
    var _cost = _item.buy_price * _qty;
    if (obj_GameManager.funds < _cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: Needs " + string(_cost) + " Cr!", c_red);
        return false;
    }

    obj_GameManager.funds -= _cost;

    if (_item.cat == "minerals") {
        obj_GameManager.add_raw_material(_item.id, _qty);
    } else if (_item.cat == "alloys") {
        obj_GameManager.add_alloy(_item.id, _qty);
    } else if (_item.cat == "parts") {
        for (var q = 0; q < _qty; q++) {
            obj_GameManager.add_part_to_inventory(_item.part_data);
        }
    }

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("TRADE PURCHASE: +" + string(_qty) + "x " + _item.name + " (-" + string(_cost) + " Cr)", c_lime);
    }
    return true;
};

execute_trade_sell = function(_faction_id, _item, _qty) {
    if (!instance_exists(obj_GameManager)) return false;

    // Check player stock
    var _available = 0;
    if (_item.cat == "minerals") {
        _available = obj_GameManager.get_raw_material(_item.id);
    } else if (_item.cat == "alloys") {
        _available = obj_GameManager.get_alloy(_item.id);
    } else if (_item.cat == "parts") {
        var _slot_arr = variable_struct_get(obj_GameManager.inventory.parts, _item.slot) ?? [];
        for (var p = 0; p < array_length(_slot_arr); p++) {
            if (_slot_arr[p].id == _item.id) _available++;
        }
    }

    if (_available < _qty) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT STOCK TO SELL!", c_red);
        return false;
    }

    // Deduct stock
    if (_item.cat == "minerals") {
        obj_GameManager.spend_raw_material(_item.id, _qty);
    } else if (_item.cat == "alloys") {
        obj_GameManager.spend_alloy(_item.id, _qty);
    } else if (_item.cat == "parts") {
        var _slot_arr2 = variable_struct_get(obj_GameManager.inventory.parts, _item.slot);
        var _removed = 0;
        for (var p2 = array_length(_slot_arr2) - 1; p2 >= 0; p2--) {
            if (_slot_arr2[p2].id == _item.id) {
                array_delete(_slot_arr2, p2, 1);
                _removed++;
                if (_removed >= _qty) break;
            }
        }
    }

    var _payout = _item.sell_price * _qty;
    obj_GameManager.funds += _payout;

    // Slight Standing Adjustment (+1 with buyer)
    modify_standing(_faction_id, 1);

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("TRADE SALE: Sold " + string(_qty) + "x " + _item.name + " (+" + string(_payout) + " Cr)", c_yellow);
    }
    return true;
};

// 12. Dynamic Frontline World Reflection Methods (docs/27)
get_faction_active_line_chassis = function(_faction_id) {
    if (!variable_struct_exists(mass_production_contracts, _faction_id)) return undefined;
    var _mp = variable_struct_get(mass_production_contracts, _faction_id);
    if (_mp.replaced) {
        return {
            name: _mp.replacement_name,
            blueprint_id: _mp.replacement_blueprint_id,
            is_player_designed: true,
            block_level: _mp.block_level,
            adoption_stage: _mp.adoption_stage,
            combat_bonus: _mp.combat_bonus,
            active_units: _mp.active_frontline_units
        };
    } else {
        var _inc = get_incumbent_specs(_faction_id);
        return {
            name: _inc.name,
            blueprint_id: _inc.id,
            is_player_designed: false,
            block_level: 1,
            adoption_stage: "INCUMBENT_LINE",
            combat_bonus: 0,
            active_units: 150
        };
    }
};

get_faction_patrol_squad = function(_faction_id) {
    var _chassis = get_faction_active_line_chassis(_faction_id);
    if (is_undefined(_chassis)) return [];
    var _spr = spr_ms_ironclad_idle;
    if (variable_struct_exists(mass_production_contracts, _faction_id)) {
        var _mp_p = variable_struct_get(mass_production_contracts, _faction_id);
        _spr = variable_struct_get(_mp_p, "exported_sprite_asset") ?? (variable_struct_get(_mp_p, "replacement_sprite_asset") ?? (variable_struct_get(_mp_p, "sprite_asset") ?? _spr));
    }
    var _squad = [];
    for (var u = 0; u < 4; u++) {
        array_push(_squad, {
            unit_id: "patrol_" + _faction_id + "_" + string(u + 1),
            callsign: _chassis.name + " Unit-" + string(u + 1),
            chassis_name: _chassis.name,
            blueprint_id: _chassis.blueprint_id,
            sprite_asset: _spr,
            is_player_designed: _chassis.is_player_designed,
            armor: (_chassis.is_player_designed ? 2200 : 1800) + (_chassis.block_level * 150),
            combat_rating: 450 + (_chassis.combat_bonus * 5)
        });
    }
    return _squad;
};


// 13. Diplomatic Battlefield Intervention Matrix (docs/28)
evaluate_battlefield_faction_intervention = function(_sector_sphere) {
    var _interventions = [];
    var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d"];
    for (var f = 0; f < array_length(_f_keys); f++) {
        var _fid = _f_keys[f];
        var _std = get_standing(_fid);
        var _f_info = variable_struct_get(factions, _fid);
        var _fname = _f_info.name;

        // ALLIED INTERVENTION (Standing >= +25)
        if (_std >= 25) {
            if (_fid == "faction_a") {
                array_push(_interventions, {
                    faction_id: _fid, faction_name: _fname, type: "ALLIED_ASSIST",
                    action_id: "orbital_mac_strike", title: "Terran Orbital MAC Strike",
                    desc: "Terran cruisers in orbit fire a 380mm kinetic slug at the enemy lead combatant!",
                    dmg_to_boss: irandom_range(350, 450), hit_penalty: 0, ap_mod: 0, heat_spike: 0, armor_repair: 0
                });
            } else if (_fid == "faction_b") {
                array_push(_interventions, {
                    faction_id: _fid, faction_name: _fname, type: "ALLIED_ASSIST",
                    action_id: "ecm_sensor_blind", title: "Colony ECM Blinding Chaff",
                    desc: "Colony drones saturate the battlespace with radar chaff, stripping -20% accuracy and -1 AP from hostiles!",
                    dmg_to_boss: 0, hit_penalty: 20, ap_mod: -1, heat_spike: 0, armor_repair: 0
                });
            } else if (_fid == "faction_c") {
                array_push(_interventions, {
                    faction_id: _fid, faction_name: _fname, type: "ALLIED_ASSIST",
                    action_id: "field_repair_drop", title: "Syndicate Field Rig Repair",
                    desc: "Syndicate salvage riggers drop emergency nanite canisters, restoring +250 armor across Allied units!",
                    dmg_to_boss: 0, hit_penalty: 0, ap_mod: 0, heat_spike: 0, armor_repair: 250
                });
            } else if (_fid == "faction_d") {
                array_push(_interventions, {
                    faction_id: _fid, faction_name: _fname, type: "ALLIED_ASSIST",
                    action_id: "cyber_neural_overload", title: "Zaibatsu Cyber-Neural Overload",
                    desc: "Zaibatsu electronic warfare infiltrates the enemy reactor, spiking heat by +40 and disabling special weapons!",
                    dmg_to_boss: 0, hit_penalty: 0, ap_mod: 0, heat_spike: 40, armor_repair: 0
                });
            }
        }
        // HOSTILE HINDRANCE (Standing <= -20)
        else if (_std <= -20) {
            if (_fid == "faction_a") {
                array_push(_interventions, {
                    faction_id: _fid, faction_name: _fname, type: "HOSTILE_HINDRANCE",
                    action_id: "airspace_lockout", title: "Terran Airspace Lockout",
                    desc: "Terran orbital defense declares an interdiction corridor; Allied units suffer -2 AP on turn 1!",
                    allied_ap_penalty: 2, allied_heat_penalty: 0, spawn_flankers: false, allied_acc_penalty: 0
                });
            } else if (_fid == "faction_b") {
                array_push(_interventions, {
                    faction_id: _fid, faction_name: _fname, type: "HOSTILE_HINDRANCE",
                    action_id: "thermal_flare_storm", title: "Colony Thermal Flare Storm",
                    desc: "Colony satellites reflect concentrated solar radiation, reducing Allied heat dissipation by -15!",
                    allied_ap_penalty: 0, allied_heat_penalty: 15, spawn_flankers: false, allied_acc_penalty: 0
                });
            } else if (_fid == "faction_c") {
                array_push(_interventions, {
                    faction_id: _fid, faction_name: _fname, type: "HOSTILE_HINDRANCE",
                    action_id: "mercenary_flankers", title: "Syndicate Pirate Flankers",
                    desc: "Hostile syndicate raiders deploy auxiliary skirmishers to pinch Allied supply lines!",
                    allied_ap_penalty: 0, allied_heat_penalty: 0, spawn_flankers: true, allied_acc_penalty: 0
                });
            } else if (_fid == "faction_d") {
                array_push(_interventions, {
                    faction_id: _fid, faction_name: _fname, type: "HOSTILE_HINDRANCE",
                    action_id: "targeting_scrambler_worm", title: "Zaibatsu Scrambler Worm",
                    desc: "Zaibatsu cyber-command infiltrates Allied optics, inflicting -15% accuracy!",
                    allied_ap_penalty: 0, allied_heat_penalty: 0, spawn_flankers: false, allied_acc_penalty: 15
                });
            }
        }
    }
    return _interventions;
};

// =============================================================================
// THE PROMETHEUS PROTOCOL: DIPLOMATIC REVOLUTION (doc 38)
// =============================================================================
on_mobile_suit_revolution = function() {
    show_debug_message("[obj_FactionManager] The Prometheus Revolution triggered! Factions pivoting from hostility to desperate cooperation...");

    // 1. Diplomatic Truce & Standing Surge (+35 to all active factions)
    var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e"];
    for (var f = 0; f < array_length(_f_keys); f++) {
        var _fid = _f_keys[f];
        variable_struct_set(faction_standing, _fid, clamp(variable_struct_get(faction_standing, _fid) + 35, 15, 80));
        if (variable_struct_exists(factions, _fid)) {
            var _fc = variable_struct_get(factions, _fid);
            _fc.standing = variable_struct_get(faction_standing, _fid);
            _fc.standing_title = "Arms Monopoly Partner";
            _fc.contract_bounty_multiplier = 3.0; // 300% bounty surge for player's mobile suit!
            _fc.ai_state = "MS_REVERSE_ENGINEERING";
            _fc.ai_behavior_title = "Desperate Reverse-Engineering & High-Bounty Procurement";
        }
    }

        // 2. Inject Urgent Prometheus High-Bounty Tenders
    array_push(available_contracts, {
        id: "cnt_prometheus_linebreaker_01",
        faction: "faction_a",
        faction_name: "The Terran Coalition",
        type: "PROMETHEUS_TENDER",
        title: "* THE PROMETHEUS TENDER: BREAK THE TRENCH LINE *",
        briefing: "Terran High Command offers an astronomical 3.0x bounty to deploy your bipedal Mobile Suit into Sector 4 to crush entrenched heavy tank battalions!",
        required_tier: 2,
        required_quantity: 1,
        delivered_quantity: 0,
        payout_credits: 750000,
        reward_material_id: "mat_tungsten",
        reward_material_amount: 50,
        reputation_gain: 30,
        reputation_penalty: -10,
        deadline_days: 35,
        days_remaining: 35,
        penalty_credits: 0
    });
    array_push(available_contracts, {
        id: "cnt_prometheus_colony_01",
        faction: "faction_b",
        faction_name: "The Outer Colonies",
        type: "PROMETHEUS_TENDER",
        title: "* LIBERATION PACT: ORBITAL BEACHHEAD MOBILE SUIT DEFENSE *",
        briefing: "Colonial Alliance requests Mobile Suit tactical superiority to shatter an incoming tank invasion force. Offers emergency Tritium reserves.",
        required_tier: 2,
        required_quantity: 1,
        delivered_quantity: 0,
        payout_credits: 680000,
        reward_material_id: "mat_tritium",
        reward_material_amount: 25,
        reputation_gain: 35,
        reputation_penalty: -15,
        deadline_days: 28,
        days_remaining: 28,
        penalty_credits: 0
    });

    if (variable_struct_exists(territory_control, "last_shift_report")) {
        territory_control.last_shift_report = "GLOBAL CEASEFIRE: Superpowers suspend operations to negotiate Mobile Suit contracts with the Iron Vanguard!";
    }
};

reset_campaign_state = function() {
    faction_standing = {
        faction_a: 0,
        faction_b: 0,
        faction_c: 0,
        faction_d: 0,
        faction_e: 0,
        faction_f: 0
    };

    var _def_ms = { faction_a: 55, faction_b: 50, faction_c: 30, faction_d: 45, faction_e: 48, faction_f: 65 };
    var _fkeys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    for (var _fi = 0; _fi < array_length(_fkeys); _fi++) {
        var _fk = _fkeys[_fi];
        if (variable_struct_exists(factions, _fk)) {
            var _f = variable_struct_get(factions, _fk);
            _f.military_strength_score = variable_struct_get(_def_ms, _fk);
            _f.standing = 0;
            _f.standing_title = (_fk == "faction_f") ? "Classified / Red Crypt" : "Neutral";
            _f.ai_state = "PEACE";
            _f.contract_bounty_multiplier = 1.0;
            _f.superweapon_unsealed = false;
            _f.offensive_broken_turns = 0;
            _f.siege_cooldown = 0;
            _f.is_dormant = (_fk == "faction_f");
        }
    }

    faction_contacts = {
        faction_a: { unlocked: true,  tier: 1, unlock_reason: "Terran orbital radar locked onto Hephaestus reactor ignition." },
        faction_b: { unlocked: true,  tier: 1, unlock_reason: "Outer Colonies quartermaster opened encrypted tight-beam." },
        faction_c: { unlocked: true,  tier: 1, unlock_reason: "Pirates stood down on Foundry boot & wiped your prologue debt." },
        faction_d: { unlocked: false, tier: 1, unlock_reason: "Requires Crucible Tier 2+ or 1st Procurement Trial win." },
        faction_e: { unlocked: false, tier: 1, unlock_reason: "Requires Space-capable build / Stratos Vector or +5 Standing." },
        faction_f: { unlocked: false, tier: 1, unlock_reason: "Dormant in Red Crypt until Crucible Tier 3 or Mars contact." }
    };

    active_contracts = [];
    available_contracts = [
        {
            id: "cnt_terran_convoy_01",
            faction: "faction_a",
            faction_name: "The Terran Coalition",
            type: "ESCORT_SORTIE",
            title: "OPERATION MAMMOTH ESCORT: TANK CONVOY DEFENSE",
            briefing: "Terran Coalition requires armored support to escort a supply convoy of T-720 Mammoth Battle Tanks through contested volcanic terrain.",
            required_tier: 1,
            required_quantity: 1,
            delivered_quantity: 0,
            payout_credits: 320000,
            reputation_gain: 15,
            reputation_penalty: -15,
            deadline_days: 25,
            days_remaining: 25,
            penalty_credits: 60000
        },
        {
            id: "cnt_colony_patrol_01",
            faction: "faction_b",
            faction_name: "The Outer Colonies",
            type: "INTERCEPTION_SORTIE",
            title: "SECTOR HARRIER: INTERCEPT SYNDICATE TECHNICALS",
            briefing: "Colony defense militia requests fast tactical interdiction against roving packs of pirate technicals threatening water mining claims.",
            required_tier: 1,
            required_quantity: 1,
            delivered_quantity: 0,
            payout_credits: 280000,
            reward_material_id: "mat_tritium",
            reward_material_amount: 5,
            reputation_gain: 20,
            reputation_penalty: -10,
            deadline_days: 18,
            days_remaining: 18,
            penalty_credits: 40000
        },
        {
            id: "cnt_syndicate_black_01",
            faction: "faction_c",
            faction_name: "Rogue Mercenary Syndicates",
            type: "BLACK_OPS_SALE",
            title: "BLACK MARKET RUN: EXPERIMENTAL TOKAMAK FLUX",
            briefing: "Smugglers will pay top dollar in refined Synthetic Flux for uncataloged magnetic containment rings. 35% Risk of Terran Intelligence leak!",
            required_tier: 1,
            required_quantity: 1,
            delivered_quantity: 0,
            payout_credits: 220000,
            reward_material_id: "mat_syn_flux",
            reward_material_amount: 8,
            tech_leak_risk_pct: 35,
            reputation_gain: 25,
            reputation_penalty: 0,
            deadline_days: 12,
            days_remaining: 12,
            penalty_credits: 0
        },
        {
            id: "cnt_zaibatsu_neural_01",
            faction: "faction_d",
            faction_name: "Apex Bio-Cybernetics Zaibatsu",
            type: "PROTOTYPE_BOUNTY",
            title: "PROJECT SUSANOO: NEURAL-SYNC HARMONIC CORE",
            briefing: "Director Renzo Takahashi requires an over-clocked Tokamak reactor core tuned to >=90% harmonic sync to field-test spinal neural-link interface latency.",
            required_tier: 2,
            required_quantity: 1,
            delivered_quantity: 0,
            payout_credits: 340000,
            reward_material_id: "mat_syn_flux",
            reward_material_amount: 10,
            reputation_gain: 20,
            reputation_penalty: -10,
            deadline_days: 15,
            days_remaining: 15,
            penalty_credits: 50000
        }
    ];

    for (var _mi = 0; _mi < array_length(_fkeys); _mi++) {
        var _mfk = _fkeys[_mi];
        if (variable_struct_exists(mass_production_contracts, _mfk)) {
            var _mp = variable_struct_get(mass_production_contracts, _mfk);
            _mp.replaced = false;
            _mp.replacement_name = "Standard Issue";
            _mp.replacement_blueprint_id = "";
            _mp.source_player_name = "";
            _mp.exported_livery_col = c_white;
            _mp.adoption_stage = "INCUMBENT";
            _mp.tooling_turns_remaining = 2;
            _mp.active_frontline_units = 0;
    _mp.units_produced_last_turn = 0;
            _mp.cumulative_royalties_paid = 0;
            _mp.block_level = 1;
            _mp.corridor_integrity = 100;
            _mp.smuggler_charter_active = false;
            _mp.audit_cert_turns_left = 0;
            _mp.last_audit_turn = 0;
            _mp.treasury_cr = (_mfk == "faction_c") ? 750000 : ((_mfk == "faction_d" || _mfk == "faction_f") ? 1350000 : 1150000);
            _mp.adoption_cooldown_turns = 0;
            _mp.singular_ace_cooldown_turns = 0;
            _mp.last_order_role = "";
            _mp.last_order_qty = 0;
            _mp.last_order_schedule = "";
        }
    }

    diplomatic_relations = {
        terran_colony: { pair_id: "terran_colony", faction_1: "faction_a", faction_2: "faction_b", name_1: "The Terran Coalition", name_2: "The Outer Colonies", state: "WAR", tension: 88, base_friction: 3.0, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Orbital Colonial Sovereignty & Jovian Gas Mine Hegemony", historical_grievance: "Centuries of Earth-centric colonial taxation & repressive mineral tariffs", total_wars_fought: 4, war_duration_turns: 8, last_event_turn: 1 },
        terran_syndicate: { pair_id: "terran_syndicate", faction_1: "faction_a", faction_2: "faction_c", name_1: "The Terran Coalition", name_2: "Rogue Mercenary Syndicates", state: "COLD_WAR", tension: 68, base_friction: 2.5, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Smuggling contraband past Earth orbital blockades", historical_grievance: "Ruthless federal crackdowns on free-trader merchant networks", total_wars_fought: 2, war_duration_turns: 0, last_event_turn: 1 },
        terran_zaibatsu: { pair_id: "terran_zaibatsu", faction_1: "faction_a", faction_2: "faction_d", name_1: "The Terran Coalition", name_2: "Apex Bio-Cybernetics Zaibatsu", state: "NON_AGGRESSION", tension: 35, base_friction: 1.0, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Corporate sovereign charter and patent tax disputes", historical_grievance: "Federal antitrust threats vs corporate sovereign immunity claims", total_wars_fought: 1, war_duration_turns: 0, last_event_turn: 1 },
        colony_syndicate: { pair_id: "colony_syndicate", faction_1: "faction_b", faction_2: "faction_c", name_1: "The Outer Colonies", name_2: "Rogue Mercenary Syndicates", state: "ALLIANCE", tension: 42, base_friction: 1.0, treaty_turns_left: 14, treaty_max_turns: 18, casus_belli: "Mutual defense pact against Earth imperial expansion", historical_grievance: "Syndicate price-gouging on life-support parts during blockades", total_wars_fought: 1, war_duration_turns: 0, last_event_turn: 1 },
        colony_zaibatsu: { pair_id: "colony_zaibatsu", faction_1: "faction_b", faction_2: "faction_d", name_1: "The Outer Colonies", name_2: "Apex Bio-Cybernetics Zaibatsu", state: "COLD_WAR", tension: 62, base_friction: 2.0, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Zaibatsu patent monopolies and cybernetic pilot debt indentures", historical_grievance: "Colony mineral strikes sabotaged by Zaibatsu black-ops contractors", total_wars_fought: 2, war_duration_turns: 0, last_event_turn: 1 },
        syndicate_zaibatsu: { pair_id: "syndicate_zaibatsu", faction_1: "faction_c", faction_2: "faction_d", name_1: "Rogue Mercenary Syndicates", name_2: "Apex Bio-Cybernetics Zaibatsu", state: "TRUCE", tension: 45, base_friction: 1.5, treaty_turns_left: 9, treaty_max_turns: 14, casus_belli: "Stolen neuro-link blueprints and pirated bioware tech", historical_grievance: "Cartel raids on offshore research installations", total_wars_fought: 3, war_duration_turns: 0, last_event_turn: 1 },
        terran_astran: { pair_id: "terran_astran", faction_1: "faction_a", faction_2: "faction_e", name_1: "The Terran Coalition", name_2: "The Sidereal Sovereign League", state: "WAR", tension: 92, base_friction: 3.5, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Universal Planetary Vacatur Edict vs Terran Territorial Sovereignty", historical_grievance: "Centuries of Earth-bound neglect and Astran calls to forcibly evacuate Earth", total_wars_fought: 3, war_duration_turns: 6, last_event_turn: 1 },
        colony_astran: { pair_id: "colony_astran", faction_1: "faction_b", faction_2: "faction_e", name_1: "The Outer Colonies", name_2: "The Sidereal Sovereign League", state: "ALLIANCE", tension: 28, base_friction: 0.8, treaty_turns_left: 20, treaty_max_turns: 25, casus_belli: "Shared Spacenoid heritage and deep-space mutual defense", historical_grievance: "Disagreements over whether to reform trade with Earth or abandon Earth completely", total_wars_fought: 0, war_duration_turns: 0, last_event_turn: 1 },
        syndicate_astran: { pair_id: "syndicate_astran", faction_1: "faction_c", faction_2: "faction_e", name_1: "Rogue Mercenary Syndicates", name_2: "The Sidereal Sovereign League", state: "COLD_WAR", tension: 58, base_friction: 1.8, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Black-market mining incursions into Jovian ice rings", historical_grievance: "Syndicate piracy against Astran solar collector sails", total_wars_fought: 1, war_duration_turns: 0, last_event_turn: 1 },
        zaibatsu_astran: { pair_id: "zaibatsu_astran", faction_1: "faction_d", faction_2: "faction_e", name_1: "Apex Bio-Cybernetics Zaibatsu", name_2: "The Sidereal Sovereign League", state: "COLD_WAR", tension: 65, base_friction: 2.2, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Stolen LFIP liquid-breathing cockpit schematics vs Zaibatsu neuro-tech", historical_grievance: "Zaibatsu patent claims over Astran cryogenic genetic strains", total_wars_fought: 2, war_duration_turns: 0, last_event_turn: 1 },
        terran_martian: { pair_id: "terran_martian", faction_1: "faction_a", faction_2: "faction_f", name_1: "The Terran Coalition", name_2: "The Tharsis Machine Consensus", state: "WAR", tension: 96, base_friction: 4.0, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Vengeance for the Y142 Martian Colonization Flotilla ambush", historical_grievance: "Terrestrial corporate strikes that doomed the first 120,000 Martian colonists", total_wars_fought: 1, war_duration_turns: 0, last_event_turn: 1 },
        zaibatsu_martian: { pair_id: "zaibatsu_martian", faction_1: "faction_d", faction_2: "faction_f", name_1: "Apex Bio-Cybernetics Zaibatsu", name_2: "The Tharsis Machine Consensus", state: "WAR", tension: 90, base_friction: 3.5, treaty_turns_left: 0, treaty_max_turns: 0, casus_belli: "Corporate attempts to infiltrate and seize the Ares Primus quantum core", historical_grievance: "Zaibatsu espionage black-ops probing subterranean Olympus Mons crypts", total_wars_fought: 1, war_duration_turns: 0, last_event_turn: 1 }
    };

    diplomatic_cables_log = [
        { id: "cable_hist_01", turn: 1, sender: "The Terran Coalition", recipient: "The Outer Colonies", title: "DECLARATION OF UNRESTRICTED ENGAGEMENT", body: "Federal High Command authorizes unrestricted kinetic strikes along Sector 4 trenches. All colonial craft in Jovian orbit designated hostile.", priority: "URGENT", state: "WAR" },
        { id: "cable_hist_02", turn: 1, sender: "The Outer Colonies", recipient: "Rogue Mercenary Syndicates", title: "JOVIAN MUTUAL DEFENSE ACCORD RATIFIED", body: "Colonial Council ratifies mutual defense pact with Free-Trader Guilds. Joint patrols established along Jupiter orbital corridor.", priority: "HIGH", state: "ALLIANCE" },
        { id: "cable_hist_03", turn: 1, sender: "Apex Bio-Cybernetics Zaibatsu", recipient: "Rogue Mercenary Syndicates", title: "CEASEFIRE ACCORD: CALLISTO PATENT SETTLEMENT", body: "Hostilities suspended for 14 turns following neutral arbitration over seized cybernetic neural schematics.", priority: "NORMAL", state: "TRUCE" },
        { id: "cable_hist_04", turn: 1, sender: "The Terran Coalition", recipient: "Apex Bio-Cybernetics Zaibatsu", title: "FEDERAL-CORPORATE NON-AGGRESSION PACT", body: "Terran Ministry of Commerce confirms mutual non-aggression and preferential tariff status with Zaibatsu industrial habitats.", priority: "NORMAL", state: "NON_AGGRESSION" }
    ];

    hegemon_faction_id = "";
    coalition_active = false;

    territory_control = {
        terran_pct: 20, colony_pct: 20, syndicate_pct: 20, zaibatsu_pct: 20, astran_pct: 20, martian_pct: 0, pmc_pct: 0,
        contested_sector: "GIBRALTAR & IRONSPIRE BASTION CORRIDOR",
        last_shift_report: "Superpowers entrenched across Earth and Space frontlines (20% Sol parity)."
    };
    territory_database = scr_init_territory_database();
    mars_unlocked = false;
    scr_territory_recalculate_control_percentages();

    war_demographics = {
        faction_a: { id: "faction_a", name: "TERRAN COALITION",         pop_m: 9200.0, pop_start_m: 9200.0, mp_m: 184.0, mp_max_m: 184.0, conscription_lvl: 0, war_exhaustion: 4,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 28, capitulated: false },
        faction_b: { id: "faction_b", name: "OUTER COLONY LEAGUE",      pop_m: 3400.0, pop_start_m: 3400.0, mp_m: 68.0,  mp_max_m: 68.0,  conscription_lvl: 0, war_exhaustion: 6,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 22, capitulated: false },
        faction_d: { id: "faction_d", name: "APEX ZAIBATSU",            pop_m: 2100.0, pop_start_m: 2100.0, mp_m: 42.0,  mp_max_m: 42.0,  conscription_lvl: 0, war_exhaustion: 5,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 20, capitulated: false },
        faction_e: { id: "faction_e", name: "SIDEREAL SOVEREIGN LEAGUE", pop_m: 1650.0, pop_start_m: 1650.0, mp_m: 33.0,  mp_max_m: 33.0,  conscription_lvl: 0, war_exhaustion: 5,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 18, capitulated: false },
        faction_f: { id: "faction_f", name: "RED MARS / THARSIS",       pop_m: 450.0,  pop_start_m: 450.0,  mp_m: 9.0,   mp_max_m: 9.0,   conscription_lvl: 0, war_exhaustion: 8,  mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 12, capitulated: false },
        faction_c: { id: "faction_c", name: "RIM-SYNDICATE",            pop_m: 180.0,  pop_start_m: 180.0,  mp_m: 3.6,   mp_max_m: 3.6,   conscription_lvl: 0, war_exhaustion: 10, mil_casualties_m: 0.0, civ_casualties_m: 0.0, war_score: 10, capitulated: false }
    };

    arms_race_state = {
        faction_a: { index: 52, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
        faction_b: { index: 48, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
        faction_c: { index: 44, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
        faction_d: { index: 55, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
        faction_e: { index: 46, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" },
        faction_f: { index: 50, embargo: false, ultimatum_turns: 0, ultimatum_reason: "" }
    };

    subcontract_arms_race_heat = { faction_a: 0, faction_b: 0, faction_c: 0, faction_d: 0, faction_e: 0, faction_f: 0 };
    counter_hegemony_bloc = { active: false, cohesion: 0, member_factions: [], peace_truce_turns_left: 0, summit_resolved: false };
    pending_peace_settlement = undefined;
    pending_sol_peace_conference = false;
    peace_annex_only = false;
    salvage_double_active = false;
    pmc_war_contribution = 5;
    global_casualties_m = 0.0;
    factions_overthrown = [];
    pmc_expeditions_launched = 0;

    if (variable_instance_exists(id, "roll_playthrough_mass_production_selection")) {
        roll_playthrough_mass_production_selection();
    }
    ensure_wave2_faction_state();
};
