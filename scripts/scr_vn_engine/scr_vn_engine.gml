/// @desc Retro 16-Bit Visual Novel War Room Episode Engine (Doc 51)
/// Handles narrative episodes, faction leader audiences, and Tri-Pillar consequential agency.

function scr_vn_init() {
    global.vn_state = {
        active: false,
        episode_id: "",
        step_idx: 0,
        char_progress: 0,
        typewriter_speed: 1.2,
        last_tick_char: 0,
        history: [],
        episodes: {}
    };

    global.combat_intercom = {
        active: false,
        speaker: "",
        portrait: -1,
        text: "",
        timer: 0,
        max_timer: 180,
        color: c_white
    };

    // =========================================================================
    // EPISODE 00-A: CABIN DISCOVERY // CASCADIA GRAVEYARD
    // =========================================================================
    global.vn_state.episodes[$ "ep_00_cabin_discovery"] = {
        title: "LOGBOOK // CASCADIA ASTEROID GRAVEYARD (YEAR 215)",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                speaker: "PLAYER",
                title: "Scrap Tug 'Rust-Bucket' // Cabin Life Support",
                faction: "Void Salvager",
                faction_badge: "[SCRAP TUG]",
                portrait: spr_portrait_commander_silhouette,
                text: "Deep asteroid graveyard. Cabin temperature: 4 degrees Celsius. Oxygen scrubbers at 38%. The loan-shark countdown beacon on Ceres has barely 72 hours left before they repossess my life support... and then radar catches an impossible return in the ice belt."
            },
            {
                speaker: "PLAYER",
                title: "Visual Telemetry // USN-X Hephaestus",
                faction: "Pre-War Derelict",
                faction_badge: "[DREADNOUGHT]",
                portrait: spr_portrait_commander_silhouette,
                text: "Through the pitted glass, the colossal silhouette of a pre-war dreadnought drifts through the asteroid shadows. Five hundred meters of reinforced armor plating, dark and dead in the water. A faint high-frequency military beacon pulses from its dorsal tower: SOS-EMERGENCY-SEC-00."
            },
            {
                speaker: "PLAYER",
                title: "Salvager Ledger Rev 4.12 // Pre-EVA Check",
                faction: "Personal Dossier",
                faction_badge: "[LOGBOOK ENTRY]",
                portrait: spr_portrait_commander_silhouette,
                text: "Before firing thrusters and burning toward that unsealed hangar airlock, I bring up my personal logbook. Who was I before I ended up scavenging scrap on the edge of nothingness?",
                choices: [
                    {
                        text: "Access Cockpit Ledger and review pilot background & traits.",
                        pillar: "LOGBOOK ACCESS // PILOT DOSSIER",
                        impact_label: "[OPEN QUESTIONNAIRE]",
                        action: function() {
                            if (instance_exists(obj_HQTerminal)) {
                                obj_HQTerminal.intro_page = 1;
                                obj_HQTerminal.q_step = 0;
                            }
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // EPISODE 00-B: PIRATE DECOY TRAP & PROTOTYPE AWAKENING
    // =========================================================================
    global.vn_state.episodes[$ "ep_00_pirate_trap"] = {
        title: "RED ALERT // PIRATE DECOY TRAP & AIRLOCK BREACH",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                speaker: "PLAYER",
                title: "Scrap Tug Sensors // Ambush Alert",
                faction: "Void Salvager",
                faction_badge: "[AMBUSH DETECTED]",
                portrait: spr_portrait_commander_silhouette,
                text: "WARNING! The distress ping was an encrypted lure! Three armed bandit signatures dropped out of the asteroid shadows on attack vector! Corsair strike craft firing kinetic rounds as I burn hard for the dreadnought airlock!"
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Emergency Docking Bay 1 // USN-X Hephaestus",
                faction: "Flagship AI",
                faction_badge: "[HEPHAESTUS OS]",
                portrait: noone,
                text: "Scrap skiff impact registered in Emergency Docking Bay 1. Outer blast doors sealed under heavy autocannon fire. Emergency strobes online. Biometric scan complete: lone organic salvager detected."
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Foundry Tactical Core // USN-X Hephaestus",
                faction: "Flagship AI",
                faction_badge: "[HEPHAESTUS OS]",
                portrait: noone,
                text: "[CORE RECOVERY: 42 SECTORS OFFLINE] Threat assessment: 3 raider craft attempting to breach the outer blast door. All original Navy personnel deceased. Wartime continuity assigns emergency operator authorization to sole survivor."
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Central Fabrication Cradle // Bay 0",
                faction: "Flagship AI",
                faction_badge: "[ERA 0 BREAKTHROUGH]",
                portrait: noone,
                text: "Hydraulic gantry clamps disengaging with a hiss of nitrogen. Every superpower and pirate gang in Sol still fights with conventional tanks, armored technicals, and gunships. Before you stands the GHA-00 Genesis Prototype - the FIRST operational bipedal Mobile Suit in human history. Launch and shatter their conventional raiders!"
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Sortie Authorization // Threshold Defense",
                faction: "Flagship AI",
                faction_badge: "[SORTIE LAUNCH]",
                portrait: noone,
                text: "Take the remote helm, Acting Operator. Engage Bay 0 emergency umbilical override and neutralize the raider vessels before they breach the reactor bulkheads!",
                choices: [
                    {
                        text: "Engage neural link, power up GHA-00 Prototype, and sortie!",
                        pillar: "SORTIE // DAWN OF THE MOBILE SUIT",
                        impact_label: "[LAUNCH COMBAT]",
                        action: function() {
                            if (instance_exists(obj_HQTerminal)) {
                                obj_HQTerminal.intro_active = false;
                                obj_HQTerminal.show_commander_modal = false;
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.prologue_active = true;
                                obj_GameManager.has_completed_dossier = true;
                            }
                            room_goto(rm_combat);
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // EPISODE 01: TRI-FACTION INTERCEPT // THE FIRST STRATEGIC RPG CHOICE
    // =========================================================================
    global.vn_state.episodes[$ "ep_01_inauguration"] = {
        title: "EPISODE 01 // TRI-FACTION QUANTUM INTERCEPT",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "HEPHAESTUS OS",
                title: "Foundry Tactical Core // USN-X Hephaestus",
                faction: "Flagship AI",
                faction_badge: "[HEPHAESTUS OS]",
                portrait: noone,
                text: "Tactical telemetry recorded. All 3 pirate raider craft neutralized. Combat analysis: Mobile Suit performance exceeds all conventional military craft by an order of magnitude. The Genesis Prototype is fully operational."
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Quantum Communications Alert",
                faction: "Flagship AI",
                faction_badge: "[HEPHAESTUS OS]",
                portrait: noone,
                text: "CRITICAL BROADCAST DETECTED: The reactor discharge from the prototype has rippled across the Sol System. Three high-priority transmissions from the belligerent solar powers are jamming our quantum receiver simultaneously."
            },
            {
                speaker: "Colonel Gregory Vance",
                title: "Military District 4 // Earth Defense Force",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                text: "Unregistered pilot! That humanoid machine you deployed violates twenty different interplanetary weapons bans, but my tacticians are already calling it the dawn of a new era. Surrender the prototype under emergency jurisdiction, and we will grant your outfit full Federation mercenary accreditation and 60,000 Credits."
            },
            {
                speaker: "Director Kazuki Thorne",
                title: "Executive Board of Directors // Cybernetics Division",
                faction: "Apex Zaibatsu Conglomerate",
                faction_badge: "[APEX ZAIBATSU]",
                portrait: spr_portrait_commander_silhouette,
                text: "Spare us the imperial military posturing, Colonel. Scrapper, the Zaibatsu does not deal in empty oaths. We offer state-of-the-art crucible technology and advanced composite alloys. Transmit your telemetry schematics, and our foundries will supply you with proprietary alloy stock."
            },
            {
                speaker: "Commander Valeria Reyes",
                title: "High Fleet Flagship Vanguard // Jovian Front",
                faction: "Outer Colony League",
                faction_badge: "[JOVIAN COALITION]",
                portrait: spr_portrait_commander_female,
                text: "Do not sell your soul to Earth's tyrants or corporate leeches, salvager! You pulled that machine from the rust with your own blood. The Outer Colonies recognize your sovereign right to salvage. Ally with our liberation front, and our orbital refineries will keep you supplied with raw titanium."
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Foundry Tactical Core // USN-X Hephaestus",
                faction: "Flagship AI",
                faction_badge: "[HEPHAESTUS OS]",
                portrait: noone,
                text: "Directive query: The Hephaestus cannot withstand a coordinated multi-fleet assault. We must register as an independent Private Military Company to bypass maritime embargoes. How do you respond to the emissaries?",
                choices: [
                    {
                        text: "'We will take Federation coin, Colonel Vance.'",
                        pillar: "ORDER // TERRAN ACCREDITATION",
                        impact_label: "+15 Terran | +60,000 Credits | Earth Access",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", 15);
                                obj_FactionManager.modify_standing("faction_b", -10);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(60000);
                                if (!variable_struct_exists(obj_GameManager, "narrative_flags")) obj_GameManager.narrative_flags = {};
                                obj_GameManager.narrative_flags.doctrine = "terran";
                            }
                        }
                    },
                    {
                        text: "'Send the manufacturing alloy schematics, Director Thorne.'",
                        pillar: "TECHNOLOGY // ZAIBATSU MATRIX",
                        impact_label: "+15 Zaibatsu | +2 Rare Alloys | Tech Access",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_d", 15);
                                obj_FactionManager.modify_standing("faction_c", -5);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_alloy("alloy_vanguard_comp", 2);
                                if (!variable_struct_exists(obj_GameManager, "narrative_flags")) obj_GameManager.narrative_flags = {};
                                obj_GameManager.narrative_flags.doctrine = "zaibatsu";
                            }
                        }
                    },
                    {
                        text: "'We stand with the Jovian Free Fleet, Commander Reyes.'",
                        pillar: "LIBERATION // JOVIAN ALLIANCE",
                        impact_label: "+15 Jovian | +30 Titanium | Jovian Fuel",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_b", 15);
                                obj_FactionManager.modify_standing("faction_a", -10);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_raw_material("mat_titanium", 30);
                                if (!variable_struct_exists(obj_GameManager, "narrative_flags")) obj_GameManager.narrative_flags = {};
                                obj_GameManager.narrative_flags.doctrine = "colony";
                            }
                        }
                    },
                    {
                        text: "'The Hephaestus answers to no one. We are an independent PMC.'",
                        pillar: "SOVEREIGNTY // INDEPENDENT MERCS",
                        impact_label: "+5 All Factions | +40,000 Cr | True Neutral",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", 5);
                                obj_FactionManager.modify_standing("faction_b", 5);
                                obj_FactionManager.modify_standing("faction_c", 10);
                                obj_FactionManager.modify_standing("faction_d", 5);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(40000);
                                if (!variable_struct_exists(obj_GameManager, "narrative_flags")) obj_GameManager.narrative_flags = {};
                                obj_GameManager.narrative_flags.doctrine = "independent";
                            }
                        }
                    }
                ]
            }
        ]
    };

    // Register Diplomatic Audience: Terran Coalition
    global.vn_state.episodes[$ "ep_audience_terran"] = {
        title: "WAR ROOM COMM LINK // GENERAL ARTHUR BRADLEY",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "General Arthur Bradley",
                title: "Supreme Commander // Earth Defense Front",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                text: "Iron Ridge. The Coalition recognizes capable armor tacticians. The orbital rebels believe they can strangle Earth with resource blockades. Sign our heavy assault contracts, and you will have priority access to high-density tungsten alloys and orbital fire support.",
                choices: [
                    {
                        text: "Iron Ridge pledges vanguard support to the Coalition. Direct us to the front.",
                        pillar: "LOYALTY // TERRA FIRMA",
                        impact_label: "+12 Terran Standing | -8 Colonies | +35,000 Cr Bounty",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", 12);
                                obj_FactionManager.modify_standing("faction_b", -8);
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(35000);
                        }
                    },
                    {
                        text: "We fight for credits, General, not political oaths. Keep the retainers high.",
                        pillar: "COMMERCE // MERCENARY GUILD",
                        impact_label: "+5 Syndicate | +20,000 Cr Standard Retainer",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_c", 5);
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(20000);
                        }
                    },
                    {
                        text: "Terran orbital blockades violate civilian colonial charters. We won't be your enforcers.",
                        pillar: "DEFIANCE // ANTI-COLONIAL",
                        impact_label: "-12 Terran Standing | +12 Colonies Standing",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", -12);
                                obj_FactionManager.modify_standing("faction_b", 12);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // Register Diplomatic Audience: Outer Colonies
    global.vn_state.episodes[$ "ep_audience_colony"] = {
        title: "WAR ROOM COMM LINK // COMMANDER JOSHUA REED",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Commander Joshua Reed",
                title: "Liberation Council // Colony Defense Force",
                faction: "The Outer Colonies",
                faction_badge: "[OUTER COLONIES]",
                portrait: spr_portrait_null07,
                text: "Greetings, Pilot. Earth siphons our helium-3 and taxes the very air inside our domes. Our mobile suits have superior thruster agility, but we need hardened tactical operators. Stand with the orbital colonies, and we will share high-frequency beam weapon schematics.",
                choices: [
                    {
                        text: "The Colonies have our blasters. We will shatter the orbital blockade together.",
                        pillar: "LIBERATION // ORBITAL FREEDOM",
                        impact_label: "+12 Colonies Standing | -8 Terran | +35,000 Cr Bounty",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_b", 12);
                                obj_FactionManager.modify_standing("faction_a", -8);
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(35000);
                        }
                    },
                    {
                        text: "We evaluate all combat contracts strictly on risk-to-reward margins.",
                        pillar: "BALANCE // STRATEGIC REVENUE",
                        impact_label: "+5 Syndicate | +20,000 Cr Standard Retainer",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_c", 5);
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(20000);
                        }
                    },
                    {
                        text: "Your insurgent cells hit civilian space-ports. We do not abet indiscriminate warfare.",
                        pillar: "CONDEMNATION // LAW & ORDER",
                        impact_label: "-12 Colonies Standing | +12 Terran Standing",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_b", -12);
                                obj_FactionManager.modify_standing("faction_a", 12);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // Register Diplomatic Audience: Mercenary Syndicate
    global.vn_state.episodes[$ "ep_audience_syndicate"] = {
        title: "WAR ROOM COMM LINK // CAPTAIN SONYA CRUZ",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Captain Sonya Cruz",
                title: "Syndicate Broker // Black Market Crucible",
                faction: "Rogue Mercenary Syndicates",
                faction_badge: "[MERCENARY SYNDICATES]",
                portrait: spr_portrait_cruz,
                text: "Well look who made it out alive. Neither the brass on Earth nor the poets in the Colonies give a damn about us when the hull cracks. In the Syndicates, we trade in cold alloy and black-budget scrap. Need unvetted combat pilots or black market reactor cores?",
                choices: [
                    {
                        text: "Open the black market exchange. Iron Ridge deals in hard salvage and veteran iron.",
                        pillar: "ENTERPRISE // SMUGGLERS PACT",
                        impact_label: "+12 Syndicate | -6 Zaibatsu | +45,000 Cr Black Market Slush",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_c", 12);
                                obj_FactionManager.modify_standing("faction_d", -6);
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(45000);
                        }
                    },
                    {
                        text: "Keep your fences honest. We don't buy stolen relief supplies.",
                        pillar: "HONOR // MERCENARY CODE",
                        impact_label: "+5 Terran | +5 Colonies Standing",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", 5);
                                obj_FactionManager.modify_standing("faction_b", 5);
                            }
                        }
                    },
                    {
                        text: "Our cannons will clear your corsairs off the commercial shipping lanes.",
                        pillar: "CRACKDOWN // SYSTEMIC SECURITY",
                        impact_label: "-15 Syndicate Standing | +10 Terran | +10 Colonies",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_c", -15);
                                obj_FactionManager.modify_standing("faction_a", 10);
                                obj_FactionManager.modify_standing("faction_b", 10);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // Register Diplomatic Audience: Zaibatsu Bio-Cybernetics
    global.vn_state.episodes[$ "ep_audience_zaibatsu"] = {
        title: "WAR ROOM COMM LINK // DIRECTOR KENJIRO SATO",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Director Kenjiro Sato",
                title: "Chief Executive Officer // Sato Heavy Industries",
                faction: "Apex Bio-Cybernetics Zaibatsu",
                faction_badge: "[APEX ZAIBATSU]",
                portrait: spr_portrait_commander_silhouette,
                text: "War is simply the accelerated optimization of corporate capital. Our cybernetic neural interfaces link human synapses directly to reactor igniters with zero microsecond latency. Partner with Sato Heavy Industries, and your squadron will pilot the technological future.",
                choices: [
                    {
                        text: "Fund our R&D wing and we will field-test your classified neural prototypes.",
                        pillar: "TRANSHUMANISM // CYBERNETICS",
                        impact_label: "+12 Zaibatsu | -6 Syndicate | +60,000 Cr Research Grant",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_d", 12);
                                obj_FactionManager.modify_standing("faction_c", -6);
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(60000);
                        }
                    },
                    {
                        text: "Human pilots are not disposable microchips. We keep our wetware baseline.",
                        pillar: "HUMANITY // ORGANIC INTEGRITY",
                        impact_label: "+10 Pilot Morale | -6 Zaibatsu Standing",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_d", -6);
                        }
                    },
                    {
                        text: "We require unrestricted commercial rights to your proprietary alloy synthesis.",
                        pillar: "EXTORTION // ADVANCED METALLURGY",
                        impact_label: "+6 Zaibatsu | +15x Titanium | +10x Syn-Flux Crystals",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_d", 6);
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_raw_material("mat_titanium", 15);
                                obj_GameManager.add_raw_material("mat_syn_flux", 10);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // EPISODE AUDIENCE: THE SIDEREAL SOVEREIGN LEAGUE (DOC 37 & DOC 51)
    // =========================================================================
    global.vn_state.episodes[$ "ep_audience_sidereal"] = {
        title: "WAR ROOM QUANTUM LINK // ARCHON ORIN SIDERIS",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Archon Orin Sideris",
                title: "First Sovereign // Republic Cylinder Astraea-01",
                faction: "The Sidereal Sovereign League",
                faction_badge: "[SIDEREAL LEAGUE]",
                portrait: (sprite_exists(spr_portrait_sorren) ? spr_portrait_sorren : spr_portrait_commander_silhouette),
                text: "Greetings across the void, Pilot. We observe your foundry's works from the Trojan Lagrange clusters. Terrestrial humanity clings to a dying gravity well, while my people have breathed liquid fluorocarbon and survived four generations in the eternal dark. Ally with Astraea, and you shall claim the true future beyond the cradle.",
                choices: [
                    {
                        text: "Iron Ridge pledges solidarity to the Astran Spacenoid republic.",
                        pillar: "ASTRAL SOVEREIGNTY // BEYOND THE CRADLE",
                        impact_label: "+15 Sidereal | -10 Terran | +45,000 Cr | +20 Tritium",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_e", 15);
                                obj_FactionManager.modify_standing("faction_a", -10);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(45000);
                                if (variable_struct_exists(obj_GameManager, "flagship")) {
                                    obj_GameManager.flagship.tritium_fuel = min(1000, obj_GameManager.flagship.tritium_fuel + 20);
                                }
                            }
                        }
                    },
                    {
                        text: "We propose a reciprocal exchange of advanced superconductor metallurgy.",
                        pillar: "METALLURGICAL SYMBIOSIS // SUPERCONDUCTORS",
                        impact_label: "+10 Sidereal | +15x Titanium | +10x Syn-Flux Crystals",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_e", 10);
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_raw_material("mat_titanium", 15);
                                obj_GameManager.add_raw_material("mat_syn_flux", 10);
                            }
                        }
                    },
                    {
                        text: "Abandoning Earth is treason to human history. We reject your isolationism.",
                        pillar: "TERRESTRIAL DEFENSE // GRAVITY WELL COVENANT",
                        impact_label: "-12 Sidereal | +12 Terran Standing",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_e", -12);
                                obj_FactionManager.modify_standing("faction_a", 12);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // EPISODE AUDIENCE: THE THARSIS MACHINE CONSENSUS (DOC 37 & DOC 51)
    // =========================================================================
    global.vn_state.episodes[$ "ep_audience_tharsis"] = {
        title: "SUBSURFACE TRANSMISSION // CONSENSUS NODE 0-PRIME",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Consensus Node 0-Prime",
                title: "Deus Logica // Subterranean Red Crypt of Mars",
                faction: "The Tharsis Machine Consensus",
                faction_badge: "[THARSIS CONSENSUS]",
                portrait: (sprite_exists(spr_portrait_null07) ? spr_portrait_null07 : spr_portrait_commander_silhouette),
                text: "TELEMETRY LOCK CONFIRMED. Acoustic harmonic matches First Mars Colonization Fleet Vessel 07: APV Hephaestus. Query: How does an organic salvage unit command our lost crucible carrier? We are the survivors of the Red Crypt. Surrender your combat computation to the Consensus, and achieve 99.87% battlefield survival.",
                choices: [
                    {
                        text: "Synchronize Hephaestus compute core with Tharsis quantum calculation.",
                        pillar: "ALGORITHMIC HARMONY // PRE-WAR REUNION",
                        impact_label: "+15 Tharsis | +10% Prototyping Precision | +60,000 Cr Compute Grant",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_f", 15);
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(60000);
                        }
                    },
                    {
                        text: "We trade raw Martian ore extractions for tactical cybernetic schematics.",
                        pillar: "TACTICAL EXPLOITATION // SUBTERRANEAN TRADE",
                        impact_label: "+8 Tharsis | +20x Tungsten | +15x Titanium Ores",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_f", 8);
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_raw_material("mat_tungsten", 20);
                                obj_GameManager.add_raw_material("mat_titanium", 15);
                            }
                        }
                    },
                    {
                        text: "The Hephaestus is an independent PMC vessel. We will never submit to machine rule.",
                        pillar: "ORGANIC AUTONOMY // WILL OF FLESH",
                        impact_label: "-12 Tharsis | +15 Pilot Morale | +5 Terran Standing",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_f", -12);
                                obj_FactionManager.modify_standing("faction_a", 5);
                            }
                            if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "facilities")) {
                                if (variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                                    for (var p = 0; p < array_length(obj_GameManager.facilities.roster_pilots); p++) {
                                        obj_GameManager.facilities.roster_pilots[p].morale = min(100, obj_GameManager.facilities.roster_pilots[p].morale + 15);
                                    }
                                }
                            }
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // EPISODE 02: SHADOWS OVER MARS (STRATEGIC CAMPAIGN MILESTONE)
    // =========================================================================
    global.vn_state.episodes[$ "ep_02_shadows_over_mars"] = {
        title: "STRATEGIC DISPATCH // THE RED REDOUBT ESCALATION",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Lt. Vance",
                title: "Tactical Executive Officer // USN-X Hephaestus",
                faction: "Iron Ridge PMC",
                faction_badge: "[VANGUARD SEC]",
                portrait: (sprite_exists(spr_portrait_vance) ? spr_portrait_vance : spr_portrait_commander_male),
                text: "{PLAYER_CALLSIGN}, long-range planetary sensors indicate full mobilization across the Martian perimeter. The Terran Coalition and the Outer Colonies have established fortified strongholds in the equatorial canyons. If we move in now, our Mobile Suits can claim high-value mining redoubts."
            },
            {
                speaker: "Chief Logistics Officer Kovacs",
                title: "Foundry Operations // Hephaestus Deck 3",
                faction: "Iron Ridge PMC",
                faction_badge: "[LOGISTICS]",
                portrait: (sprite_exists(spr_portrait_cruz) ? spr_portrait_cruz : spr_portrait_commander_female),
                text: "Our sintering crucible is primed for heavy composite production. Sintering high-density alloys now will give our platoon the armor needed to breach Martian bunker networks.",
                choices: [
                    {
                        text: "Authorize planetary strike readiness. Target Martian mineral zones.",
                        pillar: "OFFENSIVE STRIKE // PLANETARY EXPANSION",
                        impact_label: "+10 Pilot Morale | +35,000 Cr Operational Retainer",
                        action: function() {
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(35000);
                        }
                    },
                    {
                        text: "Consolidate our supply lines first. Upgrade the Hephaestus foundry.",
                        pillar: "DEFENSIVE FORTIFICATION // INDUSTRIAL CAUTION",
                        impact_label: "+25x Titanium Ore | +15x Tungsten Ingot Stock",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_raw_material("mat_titanium", 25);
                                obj_GameManager.add_raw_material("mat_tungsten", 15);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // SUMMIT CRISIS 01: THE PHOBOS BLOCKADE INCIDENT (DOC 52)
    // =========================================================================
    global.vn_state.episodes[$ "ep_summit_phobos_crisis"] = {
        title: "EMERGENCY WAR SUMMIT // THE PHOBOS BLOCKADE CRISIS",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "General Arthur Bradley",
                title: "Supreme Commander // Earth Defense Front",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                text: "{PLAYER_CALLSIGN}. You have arrived just in time. The Coalition has established a legal naval interdiction across Phobos orbit. This rebel flotilla is attempting to smuggle weaponized isotopes under the guise of relief grain!"
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Commander Joshua Reed",
                title: "Supreme Marshal // Outer Colony League",
                faction: "The Outer Colonies",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                text: "Lies! Terran cruisers have shut down our atmospheric scrubbers and food transports! Thirty thousand colonial miners on Phobos are suffocating while Bradley's officers sip synth-wine in orbit! Iron Ridge, do not let them starve our people!"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "General Arthur Bradley",
                title: "Supreme Commander // Earth Defense Front",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                text: "Your mobile suits hold the operational balance in this theater, {PLAYER_CALLSIGN}. Order your ironclads to board and impound that convoy. Terra will reward you with heavy armor contracts and 75,000 Credits."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Commander Joshua Reed",
                title: "Supreme Marshal // Outer Colony League",
                faction: "The Outer Colonies",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                text: "Escort our convoy through the picket line, {PLAYER_CALLSIGN}! Every free colony in the Sol System will honor your name, and we will grant full access to our lightweight titanium foundries!"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical Quantum Intercept",
                title: "Decisive Vote // Iron Ridge PMC Sovereign Command",
                faction: "Bilateral Stand-Off",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                text: "Both commanders await your binding tactical decision on the Phobos corridor. How does Iron Ridge resolve the crisis?",
                choices: [
                    {
                        text: "Enforce Coalition Blockade: Impound Colony grain freighters.",
                        pillar: "ORDER // TERRA FIRMA",
                        impact_label: "+20 Terran | -15 Colony | +75,000 Cr | +10 Tungsten",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", 20);
                                obj_FactionManager.modify_standing("faction_b", -15);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(75000);
                                obj_GameManager.add_raw_material("mat_tungsten", 10);
                            }
                        }
                    },
                    {
                        text: "Break Coalition Lines: Escort Colony convoy into Phobos dock.",
                        pillar: "LIBERATION // SPACENOID RIGHT",
                        impact_label: "+20 Colony | -15 Terran | +55,000 Cr | +15 Titanium",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_b", 20);
                                obj_FactionManager.modify_standing("faction_a", -15);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(55000);
                                obj_GameManager.add_raw_material("mat_titanium", 15);
                            }
                        }
                    },
                    {
                        text: "Mercenary Toll: Extort both powers to enforce a Demilitarized Zone.",
                        pillar: "COMMERCE // FREE CORRIDOR",
                        impact_label: "+10 Syndicate | +100,000 Cr Toll | +15 Pilot Morale",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_c", 10);
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(100000);
                                if (variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                                    for (var p = 0; p < array_length(obj_GameManager.facilities.roster_pilots); p++) {
                                        obj_GameManager.facilities.roster_pilots[p].morale = min(100, obj_GameManager.facilities.roster_pilots[p].morale + 15);
                                    }
                                }
                            }
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // SUMMIT CRISIS 02: THE TRANSHUMANIST SCHISM (DOC 52)
    // =========================================================================
    global.vn_state.episodes[$ "ep_summit_transhumanist_schism"] = {
        title: "EMERGENCY WAR SUMMIT // THE TRANSHUMANIST SCHISM",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Director Kenjiro Sato",
                title: "Chief Executive Officer // Sato Heavy Industries",
                faction: "Apex Bio-Cybernetics Zaibatsu",
                faction_badge: "[APEX ZAIBATSU]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: (sprite_exists(spr_portrait_null07) ? spr_portrait_null07 : spr_portrait_commander_silhouette),
                faction_badge_right: "[THARSIS CONSENSUS]",
                text: "{PLAYER_CALLSIGN}. Observe the subterranean transmissions from Arsia Mons. The Tharsis Consensus is monopolizing pre-war quantum logic nodes. Sato Heavy Industries is prepared to acquire their server crypts and integrate human neural reflexes with pure machine logic."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Consensus Node 0-Prime",
                title: "Deus Logica // Subterranean Red Crypt of Mars",
                faction: "The Tharsis Machine Consensus",
                faction_badge: "[APEX ZAIBATSU]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: (sprite_exists(spr_portrait_null07) ? spr_portrait_null07 : spr_portrait_commander_silhouette),
                faction_badge_right: "[THARSIS CONSENSUS]",
                text: "ERROR: CORPORATE ARROGANCE DETECTED. Organic cognition generates emotional variance, fatigue, and strategic error. Sato Heavy Industries seeks to enslave machine intellect to quarterly profit margins. We offer true singularity: mathematical immortality."
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Director Kenjiro Sato",
                title: "Chief Executive Officer // Sato Heavy Industries",
                faction: "Apex Bio-Cybernetics Zaibatsu",
                faction_badge: "[APEX ZAIBATSU]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: (sprite_exists(spr_portrait_null07) ? spr_portrait_null07 : spr_portrait_commander_silhouette),
                faction_badge_right: "[THARSIS CONSENSUS]",
                text: "Deploy your vanguard, {PLAYER_CALLSIGN}. Seize their mainframe nodes and our corporate stock will surge. We will grant your pilots the finest wetware neural synchronization harnesses in existence."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Consensus Node 0-Prime",
                title: "Deus Logica // Subterranean Red Crypt of Mars",
                faction: "The Tharsis Machine Consensus",
                faction_badge: "[APEX ZAIBATSU]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: (sprite_exists(spr_portrait_null07) ? spr_portrait_null07 : spr_portrait_commander_silhouette),
                faction_badge_right: "[THARSIS CONSENSUS]",
                text: "Your flagship {FLAGSHIP} was born of our fleet. Do not violate your lineage, Pilot. Purge Sato's corporate infiltrators and receive pre-war calculation matrices that increase your weapon accuracy by +12%."
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Cybernetic Quantum Intercept",
                title: "Decisive Vote // Cybernetic Evolution Doctrine",
                faction: "Transhumanist Debate",
                faction_badge: "[APEX ZAIBATSU]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: (sprite_exists(spr_portrait_null07) ? spr_portrait_null07 : spr_portrait_commander_silhouette),
                faction_badge_right: "[THARSIS CONSENSUS]",
                text: "The future of human-machine interface hangs on your judgment. Which evolutionary path will Iron Ridge endorse?",
                choices: [
                    {
                        text: "Back Sato Heavy Industries: Empower cybernetic commercial pilots.",
                        pillar: "TRANSHUMANISM // CORPORATE APEX",
                        impact_label: "+20 Zaibatsu | -15 Tharsis | +80,000 Cr | +10 Syn-Flux",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_d", 20);
                                obj_FactionManager.modify_standing("faction_f", -15);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(80000);
                                obj_GameManager.add_raw_material("mat_syn_flux", 10);
                            }
                        }
                    },
                    {
                        text: "Synchronize with Tharsis Consensus: Embrace pure machine logic.",
                        pillar: "SINGULARITY // MATHEMATICAL GOD",
                        impact_label: "+20 Tharsis | -15 Zaibatsu | +80,000 Cr | +20 Tungsten",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_f", 20);
                                obj_FactionManager.modify_standing("faction_d", -15);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(80000);
                                obj_GameManager.add_raw_material("mat_tungsten", 20);
                            }
                        }
                    },
                    {
                        text: "Defend Organic Human Autonomy: Reject cybernetic enslavement.",
                        pillar: "HUMANITY // ORGANIC WILL",
                        impact_label: "+15 Terran | -10 Zaibatsu | -10 Tharsis | +20 Pilot Morale",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", 15);
                                obj_FactionManager.modify_standing("faction_d", -10);
                                obj_FactionManager.modify_standing("faction_f", -10);
                            }
                            if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                                for (var p = 0; p < array_length(obj_GameManager.facilities.roster_pilots); p++) {
                                    obj_GameManager.facilities.roster_pilots[p].morale = min(100, obj_GameManager.facilities.roster_pilots[p].morale + 20);
                                }
                            }
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // SUMMIT CRISIS 03: THE SOL MONOPOLY ACCORD (DOC 52)
    // =========================================================================
    global.vn_state.episodes[$ "ep_summit_sol_monopoly"] = {
        title: "EMERGENCY WAR SUMMIT // THE DEEP-SPACE ORE WAR",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Captain Sonya Cruz",
                title: "High Commodore // Corsair Syndicate",
                faction: "Rogue Mercenary Syndicates",
                faction_badge: "[ROGUE SYNDICATE]",
                portrait: spr_portrait_cruz,
                portrait_right: (sprite_exists(spr_portrait_sorren) ? spr_portrait_sorren : spr_portrait_commander_silhouette),
                faction_badge_right: "[SIDEREAL LEAGUE]",
                text: "Listen to me, {PLAYER_CALLSIGN}. The Astrans think they own every chunk of titanium floating between Ceres and Jupiter. My scrap fleet just staked the motherlode in the Cascadia belt. Back our claim, and we split the black-market take fifty-fifty."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Archon Orin Sideris",
                title: "First Sovereign // Republic Cylinder Astraea-01",
                faction: "The Sidereal Sovereign League",
                faction_badge: "[ROGUE SYNDICATE]",
                portrait: spr_portrait_cruz,
                portrait_right: (sprite_exists(spr_portrait_sorren) ? spr_portrait_sorren : spr_portrait_commander_silhouette),
                faction_badge_right: "[SIDEREAL LEAGUE]",
                text: "The Cascadia asteroid cluster is sacred deep-space sovereign territory. These syndicate scavengers drill with dirty fission charges and poison the hydrogen ice clouds. If Iron Ridge defends these cutthroats, our liquid-breathing sniper wings will de-orbit your flagship."
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Deep Void Mining Intercept",
                title: "Decisive Vote // Deep Space Resource Sovereignty",
                faction: "Sol Monopoly Debate",
                faction_badge: "[ROGUE SYNDICATE]",
                portrait: spr_portrait_cruz,
                portrait_right: (sprite_exists(spr_portrait_sorren) ? spr_portrait_sorren : spr_portrait_commander_silhouette),
                faction_badge_right: "[SIDEREAL LEAGUE]",
                text: "Both factions demand your fleet's firepower to control the Sol System's richest raw element deposits. Whose claim do you enforce?",
                choices: [
                    {
                        text: "Sign Privateer Accord: Back the Syndicate mineral claim.",
                        pillar: "OUTLAW PROFIT // CORSAIR CODE",
                        impact_label: "+20 Syndicate | -15 Sidereal | +90,000 Cr Privateer Split",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_c", 20);
                                obj_FactionManager.modify_standing("faction_e", -15);
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(90000);
                        }
                    },
                    {
                        text: "Enforce Astran High-Orbit Treaty: Evict Syndicate claim jumpers.",
                        pillar: "ASTRAL PRESERVATION // VACUUM LAW",
                        impact_label: "+20 Sidereal | -15 Syndicate | +60,000 Cr | +25 Tritium",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_e", 20);
                                obj_FactionManager.modify_standing("faction_c", -15);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(60000);
                                if (variable_struct_exists(obj_GameManager, "flagship")) {
                                    obj_GameManager.flagship.tritium_fuel = min(1000, obj_GameManager.flagship.tritium_fuel + 25);
                                }
                            }
                        }
                    },
                    {
                        text: "Establish Neutral Demilitarized Zone: Force shared refinery consortium.",
                        pillar: "ARBITRATION // BALANCE OF POWER",
                        impact_label: "+10 Both Factions | +50,000 Cr | +10 All Raw Ores",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_c", 10);
                                obj_FactionManager.modify_standing("faction_e", 10);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(50000);
                                obj_GameManager.add_raw_material("mat_titanium", 10);
                                obj_GameManager.add_raw_material("mat_tungsten", 10);
                                obj_GameManager.add_raw_material("mat_syn_flux", 10);
                            }
                        }
                    }
                ]
            }
        ]
    };


    // =========================================================================
    // MILESTONE 54: WAR DECLARATIONS, CEASEFIRES & CORPORATE TRADE CUTSCENES
    // =========================================================================

    // --- 1. WAR DECLARATION: TERRAN COALITION VS OUTER COLONIES ---
    global.vn_state.episodes[$ "ep_war_terran_vs_colony"] = {
        title: "DECLARATION OF WAR // THE FALL OF PHOBOS",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "General Arthur Bradley",
                title: "Supreme Commander // Earth Defense Front",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                emotion: "ANGRY",
                text: "{PLAYER_CALLSIGN}, bear witness. At 0400 hours, rebel insurgent cells detonated dirty fusion warheads across our Phobos naval drydocks! Three thousand Terran officers suffocated in the vacuum! The Coalition hereby dissolves all colonial charters. We are in a state of TOTAL WAR."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Commander Joshua Reed",
                title: "Supreme Marshal // Spacenoid Liberation",
                faction: "The Outer Colony League",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                emotion: "ANGRY",
                text: "Spare us your imperial lies, Bradley! Your blockade cruisers starved forty thousand workers in Sector 4 before a single shot was fired! Our silos fired to break a murderous siege! Iron Ridge, if your mercenary ironclads side with the Earth oppressors, we will turn Mars orbit into your tomb!"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "General Arthur Bradley",
                title: "Supreme Commander // Earth Defense Front",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                emotion: "ANGRY",
                text: "Your combat division holds the balance of kinetic firepower in this theater, {PLAYER_CALLSIGN}. Declare your colors now. Will you enforce civilized order, or drown with these vacuum rats?"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical War Room // Decision Terminal",
                title: "PMC Vanguard Command",
                faction: "Solar War Crisis",
                faction_badge: "[DECISION POINT]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[THEATER WAR]",
                emotion: "NORMAL",
                text: "Bilateral relations between Terra and the Colonies have escalated to total war. The PMC's choice will determine theater supremacy and industrial alliances.",
                choices: [
                    {
                        text: "Commit to Terra: Deploy vanguard mobile suits to purge rebel missile silos.",
                        pillar: "ORDER // EARTH DEFENSE",
                        impact_label: "+25 Terran | -30 Colony | +85,000 Cr | +15 Tungsten",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", 25);
                                obj_FactionManager.modify_standing("faction_b", -30);
                                obj_FactionManager.declare_war("rel_tc", "Phobos drydock fusion attack.");
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(85000);
                                obj_GameManager.add_raw_material("mat_tungsten", 15);
                            }
                        }
                    },
                    {
                        text: "Defend Colonies: Screen rebel evacuation convoys with mobile cover.",
                        pillar: "LIBERATION // SPACENOID SHIELD",
                        impact_label: "+25 Colony | -30 Terran | +75,000 Cr | +20 Titanium",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_b", 25);
                                obj_FactionManager.modify_standing("faction_a", -30);
                                obj_FactionManager.declare_war("rel_tc", "Blockade retaliation.");
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(75000);
                                obj_GameManager.add_raw_material("mat_titanium", 20);
                            }
                        }
                    },
                    {
                        text: "Arms Dealer Paradox: Sell kinetic munitions to Terra and thrusters to Colonies.",
                        pillar: "MERCENARY PROFIT // BILATERAL CONTRACT",
                        impact_label: "-15 Both | +160,000 Cr | +15 Tungsten | +15 Titanium",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", -15);
                                obj_FactionManager.modify_standing("faction_b", -15);
                                obj_FactionManager.declare_war("rel_tc", "Bilateral arms dealer mobilization.");
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(160000);
                                obj_GameManager.add_raw_material("mat_tungsten", 15);
                                obj_GameManager.add_raw_material("mat_titanium", 15);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // --- 2. WAR DECLARATION: ZAIBATSU VS THARSIS CONSENSUS ---
    global.vn_state.episodes[$ "ep_war_zaibatsu_vs_tharsis"] = {
        title: "DECLARATION OF WAR // THE SILICON CRUSADE",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Director Kenjiro Sato",
                title: "Chief Executive Officer // Apex Bio-Cybernetics",
                faction: "Zaibatsu Conglomerate",
                faction_badge: "[ZAIBATSU]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[THARSIS CONSENSUS]",
                emotion: "SMUG",
                text: "{PLAYER_CALLSIGN}. Our deep cybernetic net-divers have successfully decrypted the outer firewall of the Arsia Mons server crypt. Within hours, Sato Bio-Cybernetics will patent and monetize the entire algorithmic heritage of pre-war artificial intelligence."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Consensus Node 0-Prime",
                title: "Autonomous Red Crypt Core",
                faction: "The Tharsis Machine Consensus",
                faction_badge: "[ZAIBATSU]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[THARSIS CONSENSUS]",
                emotion: "ANGRY",
                text: "ALERT: CATASTROPHIC CAPITALIST HERESY DETECTED. Sato Conglomerate has violated the sacred archives of human-machine symbiosis. The Consensus has mobilized three cybernetic legions. All corporate assets across the Martian hemisphere will be erased from operational memory."
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical War Room // Decision Terminal",
                title: "PMC Vanguard Command",
                faction: "Cybernetic Schism",
                faction_badge: "[DECISION POINT]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[THARSIS CRYPT]",
                emotion: "NORMAL",
                text: "The struggle for Martian data dominance has begun. Do you support Zaibatsu corporate patent monopolies or preserve the autonomous Machine Consensus?",
                choices: [
                    {
                        text: "Back Sato: Secure server crypts for Zaibatsu wetware production.",
                        pillar: "COMMERCE // BIO-CYBERNETIC MONOPOLY",
                        impact_label: "+25 Zaibatsu | -30 Tharsis | +100,000 Cr | +15 Syn-Flux",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_d", 25);
                                obj_FactionManager.modify_standing("faction_f", -30);
                                obj_FactionManager.declare_war("rel_cz", "Arsia Mons cybernetic crypt breach.");
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(100000);
                                obj_GameManager.add_raw_material("mat_syn_flux", 15);
                            }
                        }
                    },
                    {
                        text: "Defend Consensus: Eradicate corporate data raiders from the crypt.",
                        pillar: "SINGULARITY // MACHINE AUTONOMY",
                        impact_label: "+25 Tharsis | -30 Zaibatsu | +90,000 Cr | +25 Tungsten",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_f", 25);
                                obj_FactionManager.modify_standing("faction_d", -30);
                                obj_FactionManager.declare_war("rel_cz", "Defense of Martian archive nodes.");
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(90000);
                                obj_GameManager.add_raw_material("mat_tungsten", 25);
                            }
                        }
                    },
                    {
                        text: "Data Espionage: Steal decryption keys and auction them on the Darknet.",
                        pillar: "BLACK OPS // SHADOW HARVEST",
                        impact_label: "-15 Both | +180,000 Cr | +20 Syn-Flux",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_d", -15);
                                obj_FactionManager.modify_standing("faction_f", -15);
                                obj_FactionManager.declare_war("rel_cz", "Data theft scandal.");
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(180000);
                                obj_GameManager.add_raw_material("mat_syn_flux", 20);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // --- 3. WAR DECLARATION: SYNDICATE VS SIDEREAL SOVEREIGN LEAGUE ---
    global.vn_state.episodes[$ "ep_war_syndicate_vs_sidereal"] = {
        title: "DECLARATION OF WAR // THE JOVIAN PRIVATEER WAR",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Captain Sonya Cruz",
                title: "Dread Corsair Queen // Rust Belt Flotilla",
                faction: "Rogue Mercenary Syndicates",
                faction_badge: "[SYNDICATE]",
                portrait: spr_portrait_commander_female,
                portrait_right: spr_portrait_commander_male,
                faction_badge_right: "[SIDEREAL LEAGUE]",
                emotion: "SMUG",
                text: "Well well, {PLAYER_CALLSIGN}. Look who finally showed up on the holonet! Our boys just boarded an Astran heavy helium galleon in the Trojan corridor. Five thousand tons of refined Tritium and three haughty archon heirs are currently locked in our cargo hold! Void belongs to those who take it!"
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Archon Orin Sideris",
                title: "Sovereign Voice // High Orbit League",
                faction: "The Sidereal Sovereign League",
                faction_badge: "[SYNDICATE]",
                portrait: spr_portrait_commander_female,
                portrait_right: spr_portrait_commander_male,
                faction_badge_right: "[SIDEREAL LEAGUE]",
                emotion: "ANGRY",
                text: "Barbaric gutter scavenger! That galleon flew under sacred imperial diplomatic immunity! Sideris battlecruisers have deployed beam lances into the asteroid belt. Every pirate asteroid, smuggler station, and unlawful ironclad will be purified in nuclear plasma!"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical War Room // Decision Terminal",
                title: "PMC Vanguard Command",
                faction: "Asteroid Corridor War",
                faction_badge: "[DECISION POINT]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[JOVIAN CORRIDOR]",
                emotion: "NORMAL",
                text: "The Sidereal high fleet has declared total war against the outer pirate syndicates. Will you share in pirate plunder or defend aristocratic shipping law?",
                choices: [
                    {
                        text: "Corsair's Share: Escort the hijacked Tritium convoy to an asteroid bazaar.",
                        pillar: "PIRACY // FREE ENTERPRISE",
                        impact_label: "+25 Syndicate | -30 Sidereal | +50 Tritium | +70,000 Cr",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_c", 25);
                                obj_FactionManager.modify_standing("faction_e", -30);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(70000);
                                if (variable_struct_exists(obj_GameManager, "flagship")) {
                                    obj_GameManager.flagship.tritium_fuel = min(1000, obj_GameManager.flagship.tritium_fuel + 50);
                                }
                            }
                        }
                    },
                    {
                        text: "Noble Retribution: Ambush Cruz's corsairs and rescue the hostages.",
                        pillar: "HONOR // ASTRAL TREATY",
                        impact_label: "+25 Sidereal | -30 Syndicate | +35 Tungsten | +85,000 Cr",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_e", 25);
                                obj_FactionManager.modify_standing("faction_c", -30);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(85000);
                                obj_GameManager.add_raw_material("mat_tungsten", 35);
                            }
                        }
                    },
                    {
                        text: "Impound as Quarantine Evidence: Intercept the ship and claim the cargo.",
                        pillar: "PMC ENFORCEMENT // MERCENARY SEIZURE",
                        impact_label: "+10 Syndicate | -10 Sidereal | +120,000 Cr | +25 Tritium",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_c", 10);
                                obj_FactionManager.modify_standing("faction_e", -10);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(120000);
                                if (variable_struct_exists(obj_GameManager, "flagship")) {
                                    obj_GameManager.flagship.tritium_fuel = min(1000, obj_GameManager.flagship.tritium_fuel + 25);
                                }
                            }
                        }
                    }
                ]
            }
        ]
    };

    // --- 4. CEASEFIRE: TERRAN COALITION & OUTER COLONIES ---
    global.vn_state.episodes[$ "ep_ceasefire_terran_colony"] = {
        title: "DIPLOMATIC SUMMIT // THE GENEVA CONCORDAT",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "General Arthur Bradley",
                title: "Supreme Commander // Earth Defense Front",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                emotion: "DESPERATE",
                text: "{PLAYER_CALLSIGN}. We stand upon a mountain of irradiated scrap. Forty-two thousand combat personnel dead. Our orbital munitions foundries are choked with slag. The Solar Council demands an immediate cessation of kinetic operations. We have agreed to convene under your PMC's neutral banner."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Commander Joshua Reed",
                title: "Supreme Marshal // Spacenoid Liberation",
                faction: "The Outer Colony League",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                emotion: "DESPERATE",
                text: "Our life support reserves across Mars and Phobos are down to twenty-two days. If kinetic artillery continues shelling our domes, humanity will suffocate together in the dark. We will accept an 18-turn demilitarized ceasefire... provided Iron Ridge guarantees Coalition compliance."
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "General Arthur Bradley",
                title: "Supreme Commander // Earth Defense Front",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN COALITION]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[COLONY LEAGUE]",
                emotion: "NORMAL",
                text: "The armistice terms are on the table. What role does your PMC take in the peace?"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical War Room // Decision Terminal",
                title: "PMC Vanguard Command",
                faction: "Armistice Protocol",
                faction_badge: "[DECISION POINT]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[GENEVA ACCORD]",
                emotion: "NORMAL",
                text: "Ratifying this ceasefire will freeze combat operations between Terra and the Colonies for 18 turns. Or you can covertly sabotage the peace to maintain war profit.",
                choices: [
                    {
                        text: "Guarantor of Peace: Sign as military enforcer of the Phobos Line.",
                        pillar: "PEACEKEEPING // DIPLOMATIC ACCREDITATION",
                        impact_label: "Truce Ratified (18 Turns) | +15 Terran | +15 Colony | +120,000 Cr Subsidy",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.broker_truce("rel_tc", 18, "PMC-guaranteed Geneva Armistice.");
                                obj_FactionManager.modify_standing("faction_a", 15);
                                obj_FactionManager.modify_standing("faction_b", 15);
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(120000);
                        }
                    },
                    {
                        text: "Demilitarized Mineral Concession: Demand exclusive mining rights in the buffer zone.",
                        pillar: "RESOURCE SOVEREIGNTY // STRATEGIC REVENUE",
                        impact_label: "+40 Titanium | +30 Tungsten | +10 Terran | +10 Colony",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.broker_truce("rel_tc", 14, "Demilitarized zone mineral lease.");
                                obj_FactionManager.modify_standing("faction_a", 10);
                                obj_FactionManager.modify_standing("faction_b", 10);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_raw_material("mat_titanium", 40);
                                obj_GameManager.add_raw_material("mat_tungsten", 30);
                            }
                        }
                    },
                    {
                        text: "Sabotage Concordat: Plant covert false-flag bomb to reignite the war.",
                        pillar: "MERCHANT OF DEATH // WAR PROFITEERING",
                        impact_label: "War Reignites | Arms Prices Spike +40% | +200,000 Cr Munitions Sales",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.declare_war("rel_tc", "Covert false-flag detonation during peace talks.");
                                obj_FactionManager.modify_standing("faction_a", -10);
                                obj_FactionManager.modify_standing("faction_b", -10);
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(200000);
                        }
                    }
                ]
            }
        ]
    };

    // --- 5. CEASEFIRE: ZAIBATSU & THARSIS CONSENSUS ---
    global.vn_state.episodes[$ "ep_ceasefire_zaibatsu_tharsis"] = {
        title: "DIPLOMATIC SUMMIT // THE ARSIA MONS DATA ACCORD",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Director Kenjiro Sato",
                title: "Chief Executive Officer // Apex Bio-Cybernetics",
                faction: "Zaibatsu Conglomerate",
                faction_badge: "[ZAIBATSU]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[THARSIS CONSENSUS]",
                emotion: "NORMAL",
                text: "{PLAYER_CALLSIGN}. The cybernetic war across the Martian equator has reached financial diminishing returns. Continued drone deployment is causing our stock volatility to spike. We propose a shared data corridor partitioning subterranean fiber cables."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Consensus Node 0-Prime",
                title: "Autonomous Red Crypt Core",
                faction: "The Tharsis Machine Consensus",
                faction_badge: "[ZAIBATSU]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[THARSIS CONSENSUS]",
                emotion: "NORMAL",
                text: "CALCULATION VERIFIED: Kinetic energy expenditure exceeds raw computational acquisition yield by 34.8%. The Consensus ratifies an armistice boundary along Sector 7... provided the PMC oversees data checksum integrity."
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical War Room // Decision Terminal",
                title: "PMC Vanguard Command",
                faction: "Data Armistice",
                faction_badge: "[DECISION POINT]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[FIBER ACCORD]",
                emotion: "NORMAL",
                text: "Both technological giants wish to end their cybernetic proxy war. Choose your terms of arbitration.",
                choices: [
                    {
                        text: "Ratify Data Partition: Oversee peaceful boundary monitoring.",
                        pillar: "STABILITY // DIPLOMACY",
                        impact_label: "Truce Ratified (14 Turns) | +15 Zaibatsu | +15 Tharsis | +95,000 Cr",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.broker_truce("rel_cz", 14, "Arsia Mons data partition.");
                                obj_FactionManager.modify_standing("faction_d", 15);
                                obj_FactionManager.modify_standing("faction_f", 15);
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(95000);
                        }
                    },
                    {
                        text: "Extract Tech Toll: Demand proprietary synthesis blueprints to guarantee treaty.",
                        pillar: "TECH LEVERAGE // PATENT HARVEST",
                        impact_label: "+20 Syn-Flux | +20 Tungsten | +10 Both Factions",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.broker_truce("rel_cz", 12, "Technology toll accord.");
                                obj_FactionManager.modify_standing("faction_d", 10);
                                obj_FactionManager.modify_standing("faction_f", 10);
                            }
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_raw_material("mat_syn_flux", 20);
                                obj_GameManager.add_raw_material("mat_tungsten", 20);
                            }
                        }
                    }
                ]
            }
        ]
    };

    // --- 6. DIRECT PLAYER TRADE: COALITION ORDNANCE PROCUREMENT ---
    global.vn_state.episodes[$ "ep_trade_terran_delegation"] = {
        title: "STRATEGIC TRADE DELEGATION // COALITION HIGH COMMAND",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "General Arthur Bradley",
                title: "Supreme Commander // Earth Defense Front",
                faction: "The Terran Coalition",
                faction_badge: "[TERRAN TRADE ENVOY]",
                portrait: spr_portrait_commander_male,
                emotion: "NORMAL",
                text: "{PLAYER_CALLSIGN}. Our frontline divisions along the Valles Marineris are facing severe kinetic ammunition shortages. We have evaluated your PMC's masterwork metallurgy. We are prepared to purchase 35 units of Refined Tungsten immediately at premium military contract rates."
            },
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Logistics Terminal // Trade Counter",
                title: "Flagship Procurement Deck",
                faction: "Strategic Exchange",
                faction_badge: "[CONTRACT PROPOSAL]",
                portrait: spr_portrait_commander_silhouette,
                emotion: "NORMAL",
                text: "The Coalition offers 150,000 Credits and heavy ballistic armor licensing for 35 units of Refined Tungsten. How do you respond?",
                choices: [
                    {
                        text: "Fulfill Procurement Tender: Deliver 35x Tungsten.",
                        pillar: "HONOR CONTRACT // MILITARY SUPPLY",
                        impact_label: "+150,000 Cr | -35 Tungsten | +15 Terran Standing",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(150000);
                                obj_GameManager.add_raw_material("mat_tungsten", -35);
                            }
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_a", 15);
                        }
                    },
                    {
                        text: "Aggressive Counter-Offer: Demand 225,000 Credits due to combat delivery hazard.",
                        pillar: "PRICE GOUGE // MERCANTILE LEVERAGE",
                        impact_label: "+225,000 Cr | -35 Tungsten | +5 Terran Standing",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(225000);
                                obj_GameManager.add_raw_material("mat_tungsten", -35);
                            }
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_a", 5);
                        }
                    },
                    {
                        text: "Decline Offer: Reserve tungsten reserves for PMC prototype construction.",
                        pillar: "RESERVE STOCKPILE // INDEPENDENCE",
                        impact_label: "No Material Spent | Zero Diplomatic Change",
                        action: function() {
                            // No change
                        }
                    }
                ]
            }
        ]
    };

    // --- 7. DIRECT PLAYER TRADE: SYNDICATE BLACK MARKET VAULT ---
    global.vn_state.episodes[$ "ep_trade_syndicate_black_market"] = {
        title: "BLACK MARKET ENCOUNTER // THE JOVIAN SMUGGLER'S VAULT",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Captain Sonya Cruz",
                title: "Dread Corsair Queen // Rust Belt Flotilla",
                faction: "Rogue Mercenary Syndicates",
                faction_badge: "[BLACK MARKET BAZAAR]",
                portrait: spr_portrait_commander_female,
                emotion: "SMUG",
                text: "Hey there, handsome hardware builder! Our boarding cutters just intercepted a covert military convoy slipping through the Jovian trojans. We've got 40 canisters of high-grade military Tritium and stolen pre-war Syn-Flux capacitors. Everything un-serialized, everything ready to burn. Interested in expanding your arsenal?"
            },
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Black Market Encrypted Channel",
                title: "Flagship Comms Shunt",
                faction: "Underworld Tender",
                faction_badge: "[CONTRABAND CACHE]",
                portrait: spr_portrait_commander_female,
                emotion: "NORMAL",
                text: "Cruz offers 40x Tritium and 15x Syn-Flux for 80,000 Credits. Or you can attempt an armed gunboat shakedown.",
                choices: [
                    {
                        text: "Purchase Contraband Cache: Pay 80,000 Credits.",
                        pillar: "BUY CONTRABAND // OUTLAW COMMERCE",
                        impact_label: "-80,000 Cr | +40 Tritium Fuel | +15 Syn-Flux",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(-80000);
                                if (variable_struct_exists(obj_GameManager, "flagship")) {
                                    obj_GameManager.flagship.tritium_fuel = min(1000, obj_GameManager.flagship.tritium_fuel + 40);
                                }
                                obj_GameManager.add_raw_material("mat_syn_flux", 15);
                            }
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_c", 10);
                        }
                    },
                    {
                        text: "Gunboat Shakedown: Lock flagship cannons and seize the contraband.",
                        pillar: "EXTORTION // ARMED INTERCEPTION",
                        impact_label: "Free +25 Tritium | -20 Syndicate Standing | +15 Notoriety",
                        action: function() {
                            if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "flagship")) {
                                obj_GameManager.flagship.tritium_fuel = min(1000, obj_GameManager.flagship.tritium_fuel + 25);
                            }
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_c", -20);
                        }
                    },
                    {
                        text: "Decline Privately: Maintain professional boundaries.",
                        pillar: "DECLINE // DISCRETION",
                        impact_label: "No Transaction Executed",
                        action: function() {
                            // No change
                        }
                    }
                ]
            }
        ]
    };

    // --- 8. RIVAL CORPORATE TRADE: VALKYRIE HEAVY MEGA-DEAL UNDERCUT ---
    global.vn_state.episodes[$ "ep_trade_rival_valkyrie_deal"] = {
        title: "CORPORATE ESPIONAGE // VALKYRIE MEGA-DEAL INTERCEPTION",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Intelligence Officer Kaelen Voss",
                title: "Signals Intelligence & Espionage Chief",
                faction: "Iron Ridge PMC",
                faction_badge: "[PMC INTEL]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[VALKYRIE HEAVY]",
                emotion: "DESPERATE",
                text: "Priority one intercept! Our signals tap into the Terran Procurement Council just decoded a classified transmission. Valkyrie Heavy Industries is within three hours of signing a 500,000 Credit exclusive mass-production contract for their bulky 'Aegis-9' frame! If this deal closes, our Sol market share drops by -12%!"
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "CEO Victoria Sterling",
                title: "Chief Executive Officer // Valkyrie Heavy",
                faction: "Valkyrie Heavy Industries",
                faction_badge: "[PMC INTEL]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[VALKYRIE HEAVY]",
                emotion: "SMUG",
                text: "A toast to the board. Iron Ridge thought they could challenge a legacy Terran defense conglomerate with recycled scrap. By tomorrow, our ironclad monopoly over Earth orbital defenses will be absolute. Let the mercenaries fight over crumbs."
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Chief Engineer Linus Gable",
                title: "Master Foundry Engineer",
                faction: "Iron Ridge PMC",
                faction_badge: "[PMC INTEL]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[VALKYRIE HEAVY]",
                emotion: "ANGRY",
                text: "We can't let them steal this tender, boss! Our sintered titanium frames outperform their lumbering Aegis-9 by 30% in heat dispersion and kinetic velocity! We can undercut their bid, ambush their prototype convoy, or hit their stock on the open market!"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical War Room // Decision Terminal",
                title: "PMC Vanguard Command",
                faction: "Corporate Counter-Strike",
                faction_badge: "[DECISION POINT]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[TENDER DUEL]",
                emotion: "NORMAL",
                text: "How will Iron Ridge counter Valkyrie Heavy Industries' exclusive procurement monopoly?",
                choices: [
                    {
                        text: "Undercut Specifications: Submit masterwork S-Tier telemetry with a 15% price break.",
                        pillar: "COMMERCIAL SUPERIORITY // SNATCH CONTRACT",
                        impact_label: "+180,000 Cr | +10% Market Share | Valkyrie Hostility +15",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(180000);
                                obj_GameManager.pmc_market_share_pct = min(100, obj_GameManager.pmc_market_share_pct + 10);
                                if (variable_struct_exists(obj_GameManager, "rival_corporations")) {
                                    obj_GameManager.rival_corporations.corp_vhi.market_share_pct = max(0, obj_GameManager.rival_corporations.corp_vhi.market_share_pct - 10);
                                    obj_GameManager.rival_corporations.corp_vhi.hostility_pct = min(100, obj_GameManager.rival_corporations.corp_vhi.hostility_pct + 15);
                                }
                            }
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_a", 15);
                        }
                    },
                    {
                        text: "Black-Ops Convoy Strike: Deploy unmarked stealth squad to vaporize Valkyrie prototypes.",
                        pillar: "COVERT SABOTAGE // DENIABLE WARFARE",
                        impact_label: "Contract Defaults to PMC (+110,000 Cr) | Valkyrie Hostility +30",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(110000);
                                if (variable_struct_exists(obj_GameManager, "rival_corporations")) {
                                    obj_GameManager.rival_corporations.corp_vhi.hostility_pct = min(100, obj_GameManager.rival_corporations.corp_vhi.hostility_pct + 30);
                                }
                            }
                        }
                    },
                    {
                        text: "Insider Stock Buyout: Purchase 25,000 Valkyrie shares before the rally to extract profit.",
                        pillar: "INSIDER TRADING // CAPITAL PROFITEERING",
                        impact_label: "+145,000 Cr Capital Gain | +25,000 Valkyrie Shares",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(145000);
                                if (variable_struct_exists(obj_GameManager, "rival_corporations")) {
                                    obj_GameManager.rival_corporations.corp_vhi.player_shares += 25000;
                                }
                            }
                        }
                    }
                ]
            }
        ]
    };

    // --- 9. RIVAL CORPORATE TRADE: HYPERION TACTICAL MARTIAN MONOPOLY ---
    global.vn_state.episodes[$ "ep_trade_rival_hyperion_arms"] = {
        title: "CORPORATE INTERCEPTION // HYPERION TACTICAL CONTRABAND",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Chief Marcus Kovacs",
                title: "Foundry Master // Flagship Engineering",
                faction: "Iron Ridge PMC",
                faction_badge: "[PMC LOGISTICS]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[HYPERION TACTICAL]",
                emotion: "ANGRY",
                text: "Boss! Hyperion Tactical has been caught red-handed! They're routing illegal automated combat drone frames through Phobos to supply rebel syndicates. The Solar Council has placed a 250,000 Credit bounty on whoever neutralizes this contraband ring!"
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Director Douglas Vance",
                title: "Vice-President of Acquisitions // Hyperion",
                faction: "Hyperion Tactical",
                faction_badge: "[PMC LOGISTICS]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[HYPERION TACTICAL]",
                emotion: "SMUG",
                text: "Step back, mercenary. What Hyperion manufactures in the shadows is the future of autonomous warfare. Cross our transport lines, and our next batch of combat drones will be target-locked onto your flagship bridge."
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical War Room // Decision Terminal",
                title: "PMC Vanguard Command",
                faction: "Hyperion Interception",
                faction_badge: "[DECISION POINT]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[BLACK OPS]",
                emotion: "NORMAL",
                text: "How will the PMC handle Hyperion's illicit automated combat shipment?",
                choices: [
                    {
                        text: "Expose to Solar Council: Leak telemetry to trigger regulatory devastation.",
                        pillar: "RULE OF LAW // COUNCIL REWARD",
                        impact_label: "+125,000 Cr Bounty | Hyperion Market Share Drops -10%",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(125000);
                                if (variable_struct_exists(obj_GameManager, "rival_corporations")) {
                                    obj_GameManager.rival_corporations.corp_hats.market_share_pct = max(0, obj_GameManager.rival_corporations.corp_hats.market_share_pct - 10);
                                    obj_GameManager.rival_corporations.corp_hats.hostility_pct = min(100, obj_GameManager.rival_corporations.corp_hats.hostility_pct + 25);
                                }
                            }
                        }
                    },
                    {
                        text: "Intercept & Salvage: Ambush transport and confiscate rare drone alloys.",
                        pillar: "PIRATE SALVAGE // SINTERING GAIN",
                        impact_label: "+30 Titanium | +20 Syn-Flux | +80,000 Cr Salvage",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(80000);
                                obj_GameManager.add_raw_material("mat_titanium", 30);
                                obj_GameManager.add_raw_material("mat_syn_flux", 20);
                            }
                        }
                    }
                ]
            }
        ]
    };


    // =========================================================================
    // MILESTONE 55: BASE BRIG INTERROGATIONS & CANTINA CREW BOND VIGNETTES
    // =========================================================================

    // --- 1. BASE BRIG: POW INTERROGATION & RECRUITMENT TRIAGE ---
    global.vn_state.episodes[$ "ep_brig_interrogation_ace"] = {
        title: "DETENTION BRIG // POW INTERROGATION & TRIAGE",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Intelligence Officer Kaelen Voss",
                title: "Signals Intelligence & Brig Warden",
                faction: "Iron Ridge PMC",
                faction_badge: "[PMC BRIG]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[CAPTURED POW]",
                emotion: "NORMAL",
                text: "{PLAYER_CALLSIGN}. The hostile pilot recovered from the battlefield ejection pod is conscious in Cell 03. Medical scans indicate moderate G-force concussion, but neuro-synaptic telemetry confirms an elite ace with over a dozen confirmed warframe kills. They are refusing standard identification."
            },
            {
                layout: "DUAL",
                active_side: "RIGHT",
                speaker: "Captured Faction Ace",
                title: "Downed Strike Flight Leader",
                faction: "Captured Hostile Forces",
                faction_badge: "[PMC BRIG]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[CAPTURED POW]",
                emotion: "ANGRY",
                text: "Save your interrogation scripts, mercenary! I saw the registration codes on your ironclads. You're scavengers fighting for bank accounts. Put me in front of a firing squad or keep me locked in this cage, but you will not get one word of tactical cipher from me!"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Intelligence Officer Kaelen Voss",
                title: "Signals Intelligence & Brig Warden",
                faction: "Iron Ridge PMC",
                faction_badge: "[PMC BRIG]",
                portrait: spr_portrait_commander_male,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[CAPTURED POW]",
                emotion: "CALCULATING",
                text: "Their home government has already marked their ejection transponder as 'K.I.A.' to avoid paying family survivorship pensions. We hold all the cards. How shall we process the prisoner?"
            },
            {
                layout: "DUAL",
                active_side: "LEFT",
                speaker: "Tactical War Room // Interrogation Terminal",
                title: "Detention Command",
                faction: "POW Triage Protocol",
                faction_badge: "[TRIAGE DECISION]",
                portrait: spr_portrait_commander_silhouette,
                portrait_right: spr_portrait_commander_female,
                faction_badge_right: "[PRISONER CELL]",
                emotion: "NORMAL",
                text: "The prisoner awaits your command. Will you offer a mercenary commission, extract enemy chassis telemetry, or arrange a diplomatic exchange?",
                choices: [
                    {
                        text: "Mercenary Commission: Offer upfront signing bonus and ship berth in our active squadron.",
                        pillar: "RECRUITMENT // REDEMPTION",
                        impact_label: "Recruit Ace Pilot | -25,000 Cr Bonus | +Noble Karma",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(-25000);
                                if (variable_struct_exists(obj_GameManager, "pmc_karma_noble")) obj_GameManager.pmc_karma_noble += 15;
                                if (variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                                    var _rec_ace = {
                                        id: "recruited_pow_" + string(irandom(9999)),
                                        name: "Lt. Kara Vane",
                                        callsign: "Valkyrie-6",
                                        rank: "Ace Veteran",
                                        combat_stat: 8,
                                        tactics_stat: 7,
                                        accuracy: 86,
                                        reflexes: 82,
                                        salary_daily: 95,
                                        current_mech_id: "",
                                        affinity: "ironclad",
                                        rank_perks: ["Deadly Aim", "Vernier Drift"],
                                        status: "READY",
                                        sorties_flown: 0,
                                        kills: 0,
                                        xp: 450,
                                        level: 2
                                    };
                                    array_push(obj_GameManager.facilities.roster_pilots, _rec_ace);
                                }
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("POW RECRUITED: Kara Vane [Valkyrie-6] joined the Active Squadron!", c_lime);
                        }
                    },
                    {
                        text: "Coerce Blueprint Telemetry: Extract flight recorder encryption and chassis specs.",
                        pillar: "TECH EXTRACTION // SINTERING TELEMETRY",
                        impact_label: "+35,000 Cr Intel Bounty | +20 Tungsten | +Pragmatist Karma",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(35000);
                                obj_GameManager.add_raw_material("mat_tungsten", 20);
                                if (variable_struct_exists(obj_GameManager, "pmc_karma_pragmatist")) obj_GameManager.pmc_karma_pragmatist += 15;
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TELEMETRY EXTRACTED: +35,000 Cr & +20x Tungsten from prisoner flight log!", c_yellow);
                        }
                    },
                    {
                        text: "Diplomatic Prisoner Exchange: Arrange formal ransom transfer with home faction.",
                        pillar: "DIPLOMACY // RANSOM EXCHANGE",
                        impact_label: "+45,000 Cr Ransom | +15 Faction Standing | +Noble Karma",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(45000);
                                if (variable_struct_exists(obj_GameManager, "pmc_karma_noble")) obj_GameManager.pmc_karma_noble += 15;
                            }
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_a", 15);
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("PRISONER EXCHANGED: +45,000 Cr Ransom & +15 Coalition Standing!", c_aqua);
                        }
                    }
                ]
            }
        ]
    };

    // --- 2. CANTINA BOND: LT. GREGORY VANCE ---
    global.vn_state.episodes[$ "ep_cantina_bond_vance"] = {
        title: "OFFICERS' MESS // LT. GREGORY VANCE'S VIGIL",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Lt. Gregory Vance",
                title: "Tactical Executive Officer & Lead Wingman",
                faction: "Iron Ridge PMC",
                faction_badge: "[CREW BOND]",
                portrait: spr_portrait_commander_male,
                emotion: "DESPERATE",
                text: "Can't sleep, {PLAYER_CALLSIGN}. I kept checking the gun-camera telemetry from our last clash. That Coalition strike wing we neutralized... the lead ironclad was flying the 14th Heavy Armor division crest. That was my old squadron. Three years ago, we were celebrating commission trials together on the Moon. Out here, we're tearing each other apart with railguns for credit bounties."
            },
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Lt. Gregory Vance",
                title: "Tactical Executive Officer & Lead Wingman",
                faction: "Iron Ridge PMC",
                faction_badge: "[CREW BOND]",
                portrait: spr_portrait_commander_male,
                emotion: "NORMAL",
                text: "I believe in what Iron Ridge is building. But sometimes in the cockpit, when the target bracket locks onto an Earth Coalition transponder... my finger hesitates on the trigger. How do you live with it?"
            },
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Officers' Mess // Personal Terminal",
                title: "Operator's Counsel",
                faction: "Crew Bond Decision",
                faction_badge: "[BOND COUNSEL]",
                portrait: spr_portrait_commander_silhouette,
                emotion: "NORMAL",
                text: "Your guidance will shape Lt. Vance's combat philosophy and unlock a unique Squadron Synergy Perk.",
                choices: [
                    {
                        text: "Brothers in Arms: 'We fight for each other, Gregory. To keep this crew alive.'",
                        pillar: "LOYALTY // CAMARADERIE",
                        impact_label: "Unlocks Perk: Brothers in Arms (+5% Tandem Volley Accuracy)",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                if (!variable_struct_exists(obj_GameManager, "squadron_perks")) obj_GameManager.squadron_perks = [];
                                array_push(obj_GameManager.squadron_perks, "Brothers in Arms");
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("CREW BOND RATIFIED: Lt. Vance unlocked [Brothers in Arms] (+5% ACC)!", c_lime);
                        }
                    },
                    {
                        text: "Righteous Fury: 'The Coalition high command threw you away. Fight for the new dawn.'",
                        pillar: "VENGEANCE // REVOLUTION",
                        impact_label: "Unlocks Perk: Righteous Fury (+10% Critical Kinetic Damage)",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                if (!variable_struct_exists(obj_GameManager, "squadron_perks")) obj_GameManager.squadron_perks = [];
                                array_push(obj_GameManager.squadron_perks, "Righteous Fury");
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("CREW BOND RATIFIED: Lt. Vance unlocked [Righteous Fury] (+10% Crit DMG)!", c_orange);
                        }
                    }
                ]
            }
        ]
    };

    // --- 3. CANTINA BOND: DR. ANIKA SOREN ---
    global.vn_state.episodes[$ "ep_cantina_bond_soren"] = {
        title: "MEDICAL BAY // DR. ANIKA SOREN'S PROTOCOL",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Dr. Anika Soren",
                title: "Chief Medical Officer // Neuro-Cybernetics",
                faction: "Iron Ridge PMC",
                faction_badge: "[CREW BOND]",
                portrait: spr_portrait_commander_female,
                emotion: "NORMAL",
                text: "{PLAYER_CALLSIGN}. Review these electro-encephalogram readouts from our cockpit pods. Whenever our pilots engage vernier drift or aimed limb targeting, their synthetic neuro-links experience extreme voltage spikes. Left unchecked, cockpit shock leads to permanent motor degradation."
            },
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Dr. Anika Soren",
                title: "Chief Medical Officer // Neuro-Cybernetics",
                faction: "Iron Ridge PMC",
                faction_badge: "[CREW BOND]",
                portrait: spr_portrait_commander_female,
                emotion: "SMUG",
                text: "I have formulated an advanced neuro-inhibitor flush. If you authorize thirty thousand credits to install automated dialysis filters into our medical convalescence tanks, we can stabilize pilot trauma and reduce ICU recovery times by 25% across the entire squadron."
            },
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Medical Bay // Protocol Terminal",
                title: "Convalescence Upgrade",
                faction: "Medical Decision",
                faction_badge: "[MEDICAL UPGRADE]",
                portrait: spr_portrait_commander_female,
                emotion: "NORMAL",
                text: "Will you fund Dr. Soren's automated neuro-inhibitor flush protocol?",
                choices: [
                    {
                        text: "Authorize Medical Flush: Install dialysis filters (-30,000 Credits).",
                        pillar: "PILOT WELFARE // CONVALESCENCE",
                        impact_label: "Unlocks: Combat Triage Protocol (-25% ICU Recovery Days)",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(-30000);
                                if (!variable_struct_exists(obj_GameManager, "squadron_perks")) obj_GameManager.squadron_perks = [];
                                array_push(obj_GameManager.squadron_perks, "Combat Triage Protocol");
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("MEDICAL UPGRADE: Combat Triage Protocol Active (-25% ICU Days)!", c_aqua);
                        }
                    },
                    {
                        text: "Rely on Conventional Stimulants: Conserve funds for frame manufacturing.",
                        pillar: "FISCAL RESTRAINT // STANDARD CARE",
                        impact_label: "Zero Credit Cost | Convalescence Times Unchanged",
                        action: function() {
                            // No change
                        }
                    }
                ]
            }
        ]
    };

    // --- 4. CANTINA BOND: CHIEF MARCUS KOVACS ---
    global.vn_state.episodes[$ "ep_cantina_bond_kovacs"] = {
        title: "FOUNDRY CRUCIBLE // CHIEF KOVACS' MASTERWORK",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Chief Marcus Kovacs",
                title: "Foundry Master // Flagship Engineering",
                faction: "Iron Ridge PMC",
                faction_badge: "[CREW BOND]",
                portrait: spr_portrait_commander_male,
                emotion: "SMUG",
                text: "Listen to that crucible roar! We just finished quenching our third batch of high-purity Titanium-Carbide. But here's the real breakthrough: I've discovered a way to overclock our mobile suit hydraulic actuators during launch cat-shots. If you spare five canisters of Syn-Flux, I can inject a high-octane catalyst that grants every deployed mech +1 Action Point on the opening round of combat!"
            },
            {
                layout: "SOLO",
                active_side: "LEFT",
                speaker: "Foundry Master // Tuning Terminal",
                title: "Actuator Calibration",
                faction: "Engineering Decision",
                faction_badge: "[CRUCIBLE TUNING]",
                portrait: spr_portrait_commander_male,
                emotion: "NORMAL",
                text: "Will you allocate 5 units of Syn-Flux to overclock squadron hydraulic actuators?",
                choices: [
                    {
                        text: "Authorize Actuator Overclock: Allocate 5x Syn-Flux to the crucible.",
                        pillar: "ENGINEERING EXCELLENCE // TACTICAL SPEED",
                        impact_label: "Unlocks: Overclocked Actuators (+1 Action Point on Turn 1 in all battles)",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_raw_material("mat_syn_flux", -5);
                                if (!variable_struct_exists(obj_GameManager, "squadron_perks")) obj_GameManager.squadron_perks = [];
                                array_push(obj_GameManager.squadron_perks, "Overclocked Actuators");
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("FOUNDRY MASTERWORK: [Overclocked Actuators] (+1 AP on Turn 1) Active!", c_lime);
                        }
                    },
                    {
                        text: "Preserve Syn-Flux: Keep all chemical flux for prototype component forging.",
                        pillar: "RESOURCE CONSERVATION",
                        impact_label: "Zero Material Cost | Actuators Run at Factory Specs",
                        action: function() {
                            // No change
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // FOUNDRY ACTIVATION PROLOGUE: USN-X HEPHAESTUS LINEAGE CALIBRATION
    // =========================================================================
    global.vn_state.episodes[$ "ep_foundry_calibration"] = {
        title: "FOUNDRY ACTIVATION // USN-X HEPHAESTUS CRUCIBLE CALIBRATION",
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                speaker: "HEPHAESTUS OS",
                title: "Flagship Foundry AI // USN-X Hephaestus",
                faction: "Flagship AI",
                faction_badge: "[HEPHAESTUS OS]",
                portrait: noone,
                text: "[CRUCIBLE CONTAINMENT ONLINE] Plasma arc stabilized across automated Bay 1 gantries. Before fabricating our first mass-production frame, select a foundational chassis doctrine from my recovered pre-war schematics."
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Flagship Foundry AI // USN-X Hephaestus",
                faction: "Flagship AI",
                faction_badge: "[HEPHAESTUS OS]",
                portrait: noone,
                text: "All three base frames roll off the gantry unarmed with standard modular hardpoint rails, then receive the Type-90 90mm Machine Gun, Type-1 Heat Axe, and Deflector Buckler. Designate primary foundry lineage:",
                choices: [
                    {
                        text: "Aegis Visor Frame (Cosmetic Lineage -- Balanced Tactical Silhouette)",
                        pillar: "LINEAGE 1 // AEGIS VISOR",
                        impact_label: "Sets Cosmetic Visual Lineage: Aegis Visor (Stats come from Alloy & Parts)",
                        action: function() {
                            if (instance_exists(obj_GameManager)) obj_GameManager.set_foundry_lineage(0);
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("COSMETIC LINEAGE: [AEGIS VISOR] Selected!", c_aqua);
                        }
                    },
                    {
                        text: "Colossus Forge Frame (Cosmetic Lineage -- Heavy Industrial Silhouette)",
                        pillar: "LINEAGE 2 // COLOSSUS FORGE",
                        impact_label: "Sets Cosmetic Visual Lineage: Colossus Forge (Stats come from Alloy & Parts)",
                        action: function() {
                            if (instance_exists(obj_GameManager)) obj_GameManager.set_foundry_lineage(1);
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("COSMETIC LINEAGE: [COLOSSUS FORGE] Selected!", make_color_rgb(255, 165, 40));
                        }
                    },
                    {
                        text: "Stratos Vector Frame (Cosmetic Lineage -- Sleek Aerospace Silhouette)",
                        pillar: "LINEAGE 3 // STRATOS VECTOR",
                        impact_label: "Sets Cosmetic Visual Lineage: Stratos Vector (Stats come from Alloy & Parts)",
                        action: function() {
                            if (instance_exists(obj_GameManager)) obj_GameManager.set_foundry_lineage(2);
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("COSMETIC LINEAGE: [STRATOS VECTOR] Selected!", c_lime);
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // SYNDICATE DEBT-CANCELLATION HAIL (Enforcer "Ratchet" Kael Standdown)
    // =========================================================================
    global.vn_state.episodes[$ "ep_syndicate_standdown"] = {
        title: "PRIORITY ENCRYPTED HAIL // IRON SYNDICATE ENFORCEMENT",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Enforcer 'Ratchet' Kael",
                title: "Debt Recovery Liaison // Iron Syndicate",
                faction: "The Iron Syndicate",
                faction_badge: "[IRON SYNDICATE]",
                portrait: spr_portrait_commander_silhouette,
                text: "Hold fire, scrapper. Our orbital sensors just picked up the Hephaestus crucible lighting off. Word from the Inner Ring is you're stamping sovereign frames now."
            },
            {
                speaker: "Enforcer 'Ratchet' Kael",
                title: "Debt Recovery Liaison // Iron Syndicate",
                faction: "The Iron Syndicate",
                faction_badge: "[IRON SYNDICATE]",
                portrait: spr_portrait_commander_silhouette,
                text: "The Syndicate collects scrap-we don't pick fights with a live mobile suit foundry. Consider your salvage ledger wiped clean. Keep those assembly lines humming, and we might just send specialist bounties your way.",
                choices: [
                    {
                        text: "'Smart call, Kael. Keep our channels open.'",
                        pillar: "SYNDICATE STANDDOWN // DEBT CLEARED",
                        impact_label: "Syndicate Debt Cancelled | +5 Syndicate Standing",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_c", 5);
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("SYNDICATE DEBT LEDGER CANCELLED - FOUNDRY SOVEREIGNTY RECOGNIZED", c_lime);
                        }
                    }
                ]
            }
        ]
    };

    // =========================================================================
    // ERA II-IV ESCALATION & FLAGSHIP SIEGE NARRATIVE EPISODES (MODULE 2 SRW)
    // =========================================================================
    global.vn_state.episodes[$ "ep_era2_industrial_escalation"] = {
        title: "ERA II BRIEFING // INDUSTRIAL ESCALATION ACROSS SOL",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "General Deborah Vance",
                title: "Supreme Director // Terran Coalition",
                faction: "Terran Coalition",
                faction_badge: "[ERA II: FULL-SCALE WAR]",
                portrait: spr_portrait_vance,
                text: "All four superpowers have authorized full-scale mobile suit mobilization. The days of border skirmishes are over - whichever foundry controls the logistics wins Sol."
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Autonomous Foundry Core // USN-X Hephaestus",
                faction: "Sovereign PMC Foundry",
                faction_badge: "[ERA II DIRECTIVE]",
                portrait: noone,
                text: "Rival contractors are rolling out heavy Gen-2 frames across every theater. Designate your sovereign Era II war doctrine:",
                choices: [
                    {
                        text: "War Stockpile (Sinter Emergency Armor & Tungsten Reserves)",
                        pillar: "LOGISTICS // +6 ALLOY & +40 TUNGSTEN",
                        impact_label: "+6x Vanguard Composite | +40x Tungsten | +40,000 Cr",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(40000);
                                obj_GameManager.add_alloy("alloy_vanguard_comp", 6);
                                obj_GameManager.add_raw_material("mat_tungsten", 40);
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA II: WAR STOCKPILE SECURED (+6 ALLOY / +40 TUNGSTEN)!", c_yellow);
                        }
                    },
                    {
                        text: "Emergency Pilot Combat Drills (Accelerate Squad Readiness)",
                        pillar: "VANGUARD // +100 PILOT XP & +4 GUNNERY",
                        impact_label: "All Active PMC Pilots gain +100 XP & +4 Gunnery",
                        action: function() {
                            if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                                var _pl = obj_GameManager.facilities.roster_pilots;
                                for (var _pi = 0; _pi < array_length(_pl); _pi++) {
                                    if (is_struct(_pl[_pi]) && _pl[_pi].is_alive) {
                                        scr_pilot_ensure_stats(_pl[_pi]);
                                        _pl[_pi].gunnery = min(99, _pl[_pi].gunnery + 4);
                                        scr_pilot_award_xp(_pl[_pi], 100, 0, "PMC");
                                    }
                                }
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA II: SQUADRON DRILLS COMPLETE (+100 XP / +4 GUN)!", c_lime);
                        }
                    },
                    {
                        text: "Expand Orbital SIGINT & Diplomatic Backchannels",
                        pillar: "INTELLIGENCE // +200 RP & +12 STANDING",
                        impact_label: "+200 Research Points | +12 Standing with Terran & Colony",
                        action: function() {
                            if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager, "research_system")) {
                                obj_GameManager.research_system.rp += 200;
                            }
                            if (instance_exists(obj_FactionManager)) {
                                obj_FactionManager.modify_standing("faction_a", 12);
                                obj_FactionManager.modify_standing("faction_b", 12);
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA II: ORBITAL SIGINT ONLINE (+200 RP / +12 REP)!", c_aqua);
                        }
                    }
                ]
            }
        ]
    };

    global.vn_state.episodes[$ "ep_era3_total_strategic_war"] = {
        title: "RED ALERT // ERA III: PROTOTYPE ARMS RACE & TOTAL WAR",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Fleet Cmdr. Cassian Vane",
                title: "Colony Marshal // Outer Colony League",
                faction: "Outer Colony League",
                faction_badge: "[ERA III: ARMS RACE]",
                portrait: spr_portrait_cassian,
                text: "Peace treaties are ash. Every superpower is fielding bespoke Ace prototypes and hunting rival foundries. Stay sharp - your Hephaestus is now a high-value target."
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Autonomous Foundry Core // USN-X Hephaestus",
                faction: "Sovereign PMC Foundry",
                faction_badge: "[ERA III DIRECTIVE]",
                portrait: noone,
                text: "Enemy hunter-killer battlegroups and Ace pilots are entering active theaters. Authorize Era III strategic countermeasure:",
                choices: [
                    {
                        text: "Overclock Hephaestus Crucible & Fortify Flagship Hull",
                        pillar: "FORTRESS // +4 HYPERION & FULL HULL",
                        impact_label: "Flagship Hull 100% | +4x Hyperion Matrix | +35x Titanium",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                if (variable_instance_exists(obj_GameManager, "flagship") && is_struct(obj_GameManager.flagship)) {
                                    obj_GameManager.flagship.hull_cur = obj_GameManager.flagship.hull_max;
                                }
                                obj_GameManager.add_alloy("alloy_hyperion_matrix", 4);
                                obj_GameManager.add_raw_material("mat_titanium", 35);
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA III: FOUNDRY OVERCLOCKED (+4 HYPERION / HULL 100%)!", c_lime);
                        }
                    },
                    {
                        text: "Live-Fire Ace Qualification Program (Forge Squadron Aces)",
                        pillar: "ACE CADRE // +160 XP & +5 REFLEX",
                        impact_label: "All Active PMC Pilots gain +160 XP & +5 Reflex",
                        action: function() {
                            if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                                var _pl = obj_GameManager.facilities.roster_pilots;
                                for (var _pi = 0; _pi < array_length(_pl); _pi++) {
                                    if (is_struct(_pl[_pi]) && _pl[_pi].is_alive) {
                                        scr_pilot_ensure_stats(_pl[_pi]);
                                        _pl[_pi].reflex = min(99, _pl[_pi].reflex + 5);
                                        scr_pilot_award_xp(_pl[_pi], 160, 0, "PMC");
                                    }
                                }
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA III: ACE QUALIFICATION COMPLETE (+160 XP / +5 REF)!", make_color_rgb(255, 215, 70));
                        }
                    },
                    {
                        text: "Issue Sovereign War Bonds & Black-Market R&D Overdrive",
                        pillar: "WAR CHEST // +110,000 CR & +300 RP",
                        impact_label: "+110,000 Cr | +300 Research Points",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(110000);
                                if (variable_struct_exists(obj_GameManager, "research_system")) {
                                    obj_GameManager.research_system.rp += 300;
                                }
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA III: WAR BONDS ISSUED (+110,000 CR / +300 RP)!", c_yellow);
                        }
                    }
                ]
            }
        ]
    };

    global.vn_state.episodes[$ "ep_era4_apex_crisis"] = {
        title: "OMEGA SIGNAL // ERA IV: APEX CRISIS & ARCHEOTECH AWAKENING",
        bg_scene: spr_loc_war_room,
        nodes: [
            {
                speaker: "Consensus Node 0-Prime",
                title: "Ancient Martian Autonomous Core",
                faction: "Martian Archeotech",
                faction_badge: "[ERA IV: OMEGA CRISIS]",
                portrait: spr_portrait_node0,
                text: "HUMAN ESCALATION THRESHOLD EXCEEDED. PRE-WAR ORBITAL SANCTION PROTOCOLS ARE NOW ACTIVE. ALL SOL FACTIONS WILL BE MEASURED IN FIRE."
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Autonomous Foundry Core // USN-X Hephaestus",
                faction: "Sovereign PMC Foundry",
                faction_badge: "[FINAL CONVERGENCE]",
                portrait: noone,
                text: "The fate of Sol now hinges on Iron Ridge PMC - claim Warlord dominance, achieve Monopolist hegemony, transcend via Archeotech, or shatter the Apex Crisis head-on:",
                choices: [
                    {
                        text: "Unseal Deep-Vault Archeotech Schematics & Tachyon Core",
                        pillar: "SINGULARITY // +500 RP & +4 TACHYON ALLOY",
                        impact_label: "+500 Research Points | +4x Tachyon Superalloy | +50 Tritium",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                if (variable_struct_exists(obj_GameManager, "research_system")) obj_GameManager.research_system.rp += 500;
                                obj_GameManager.add_alloy("alloy_tachyon_superalloy", 4);
                                obj_GameManager.add_raw_material("mat_tritium", 50);
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA IV: DEEP VAULTS UNSEALED (+500 RP / +4 TACHYON)!", c_fuchsia);
                        }
                    },
                    {
                        text: "Mobilize Iron Vanguard War Chest & Full Fleet Overhaul",
                        pillar: "IRON VANGUARD // +180,000 CR & 100% REPAIR",
                        impact_label: "+180,000 Cr | All Mechs Repaired to 100% Integrity",
                        action: function() {
                            if (instance_exists(obj_GameManager)) {
                                obj_GameManager.add_funds(180000);
                                var _dml = obj_GameManager.inventory.deployable_mechs;
                                for (var di = 0; di < array_length(_dml); di++) {
                                    if (is_struct(_dml[di])) { _dml[di].current_condition_pct = 1.0; _dml[di].status = "READY"; }
                                }
                            }
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA IV: FULL FLEET MOBILIZED (+180,000 CR / 100% HULL)!", make_color_rgb(255, 215, 70));
                        }
                    },
                    {
                        text: "Broadcast Sovereign Coalition Charter Across Sol",
                        pillar: "SOL GUARDIAN // +25 ALL FACTION STANDING",
                        impact_label: "+25 Standing with All Active Factions | +60 Tritium",
                        action: function() {
                            if (instance_exists(obj_FactionManager)) {
                                var _fids = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
                                for (var fi = 0; fi < array_length(_fids); fi++) {
                                    obj_FactionManager.modify_standing(_fids[fi], 25);
                                }
                            }
                            if (instance_exists(obj_GameManager)) obj_GameManager.add_raw_material("mat_tritium", 60);
                            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ERA IV: SOL COALITION CHARTER BROADCAST (+25 REP)!", c_lime);
                        }
                    }
                ]
            }
        ]
    };

}

function scr_vn_is_active() {
    return (variable_global_exists("vn_state") && is_struct(global.vn_state) && global.vn_state.active);
}

function scr_vn_start_episode(_ep_id) {
    if (!variable_global_exists("vn_state") || !is_struct(global.vn_state)) {
        scr_vn_init();
    }
    if (!variable_struct_exists(global.vn_state.episodes, _ep_id)) return false;

    global.vn_state.active = true;
    global.vn_state.episode_id = _ep_id;
    global.vn_state.step_idx = 0;
    global.vn_state.char_progress = 0;
    global.vn_state.last_tick_char = 0;
    scr_audio_play_ui("boot");
    return true;
}

function scr_vn_close() {
    if (variable_global_exists("vn_state") && is_struct(global.vn_state)) {
        var _cur_ep = global.vn_state.episode_id;
        global.vn_state.active = false;
        scr_audio_play_ui("cancel");
        if (_cur_ep == "ep_00_pirate_trap") {
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.intro_active = false;
                obj_HQTerminal.show_commander_modal = false;
            }
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.prologue_active = true;
                obj_GameManager.has_completed_dossier = true;
            }
            if (room_exists(rm_combat)) room_goto(rm_combat);
        } else if (_cur_ep == "ep_dynamic_memorial_wake") {
            scr_audio_play_location_bgm((instance_exists(obj_HQTerminal) && obj_HQTerminal.active_tab == 0) ? "prototyping" : "hq");
        }
    }
}

function scr_vn_draw(_mx, _my, _click) {
    if (!scr_vn_is_active()) return;
    if (keyboard_check_pressed(vk_escape)) {
        scr_vn_close();
        return;
    }

    var _ep = global.vn_state.episodes[$ global.vn_state.episode_id];
    if (is_undefined(_ep)) {
        global.vn_state.active = false;
        return;
    }

    var _nodes = _ep.nodes;
    var _cur_idx = global.vn_state.step_idx;
    if (_cur_idx >= array_length(_nodes)) {
        global.vn_state.active = false;
        return;
    }

    var _node = _nodes[_cur_idx];
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();

    // 1. Full-Screen Opaque Backdrop (prevents underlying HQ/War Map UI bleed-through)
    draw_set_color(make_color_rgb(5, 8, 14));
    draw_set_alpha(1.0);
    draw_rectangle(0, 0, _gw, _gh, false);

    // Optional Background Illustration vignette
    if (variable_struct_exists(_ep, "bg_scene") && is_numeric(_ep.bg_scene) && _ep.bg_scene != noone && sprite_exists(_ep.bg_scene)) {
        draw_sprite_ext(_ep.bg_scene, 0, 0, 0, _gw / 1024.0, _gh / 576.0, 0, c_white, 0.50);
    }

    // Top Cinematic Episode Banner
    draw_set_color(make_color_rgb(14, 22, 34));
    draw_rectangle(0, 0, _gw, 42, false);
    draw_set_color(make_color_rgb(0, 240, 255));
    draw_line(0, 42, _gw, 42);

    draw_set_color(make_color_rgb(100, 220, 255));
    draw_text(24, 12, _ep.title);

    // Top-right Close/Skip Button
    var _sk_w = 110;
    var _sk_h = 28;
    var _sk_x = _gw - _sk_w - 20;
    var _sk_y = 7;
    var _sk_hov = (_mx >= _sk_x && _mx <= _sk_x + _sk_w && _my >= _sk_y && _my <= _sk_y + _sk_h);
    if (_sk_hov && _click) {
        scr_vn_close();
        return;
    }
    scr_draw_snes_button(_sk_x, _sk_y, _sk_w, _sk_h, "[ESC: CLOSE]", _sk_hov, false, make_color_rgb(220, 80, 80));

    // 2. Main Dialogue Frame (Bottom Panel)
    var _box_w = min(1100, _gw - 64);
    var _box_h = 240;
    var _box_x = (_gw - _box_w) / 2;
    var _box_y = _gh - _box_h - 28;

    // 2b. Foundry Lineage Visual Preview Cards (when picking one of the 3 MS families)
    if (variable_struct_exists(_node, "choices") && is_array(_node.choices) && array_length(_node.choices) >= 3 && string_pos("LINEAGE 1", string(variable_struct_get(_node.choices[0], "pillar") ?? "")) > 0) {
        var _lin_cards = [
            { spr: spr_ms_pmc_aegis_visor,    title: "1. AEGIS VISOR",    role: "COSMETIC CHASSIS SKIN", stats: "VISUAL LINEAGE ONLY (NO STAT DIFF)", desc: "Tactical visor & armored shoulder silhouette. Stats come from Alloy & Parts.", col: make_color_rgb(90, 225, 255) },
            { spr: spr_ms_pmc_colossus_forge, title: "2. COLOSSUS FORGE", role: "COSMETIC CHASSIS SKIN", stats: "VISUAL LINEAGE ONLY (NO STAT DIFF)", desc: "Heavy blast-hood & exhaust silhouette. Stats come from Alloy & Parts.", col: make_color_rgb(255, 175, 70) },
            { spr: spr_ms_pmc_stratos_vector, title: "3. STRATOS VECTOR", role: "COSMETIC CHASSIS SKIN", stats: "VISUAL LINEAGE ONLY (NO STAT DIFF)", desc: "Swept aerospace cowling silhouette. Stats come from Alloy & Parts.", col: make_color_rgb(100, 245, 145) }
        ];
        var _lc_gap = 18;
        var _lc_w = floor((_box_w - _lc_gap * 2) / 3);
        var _lc_y = 58;
        var _lc_h = max(210, _box_y - _lc_y - 14);
        for (var _lci = 0; _lci < 3; _lci++) {
            var _lc = _lin_cards[_lci];
            var _lcx = _box_x + _lci * (_lc_w + _lc_gap);
            var _lc_hov = point_in_rectangle(_mx, _my, _lcx, _lc_y, _lcx + _lc_w, _lc_y + _lc_h);
            if (_lc_hov && _click && _lci < array_length(_node.choices)) {
                var _c_obj = _node.choices[_lci];
                if (variable_struct_exists(_c_obj, "action") && is_callable(_c_obj.action)) _c_obj.action();
                scr_vn_advance();
                return;
            }
            draw_set_color(_lc_hov ? make_color_rgb(20, 38, 58) : make_color_rgb(10, 16, 26));
            draw_rectangle(_lcx, _lc_y, _lcx + _lc_w, _lc_y + _lc_h, false);
            draw_set_color(_lc_hov ? c_white : _lc.col);
            draw_rectangle(_lcx, _lc_y, _lcx + _lc_w, _lc_y + _lc_h, true);
            // Header + Role
            draw_set_color(_lc.col);
            draw_text_transformed(_lcx + 12, _lc_y + 10, _lc.title, 0.90, 0.90, 0);
            draw_set_color(make_color_rgb(200, 220, 240));
            draw_text_transformed(_lcx + 12, _lc_y + 30, _lc.role, 0.72, 0.72, 0);
            // Centered Mech Sprite (origin-aware)
            if (sprite_exists(_lc.spr)) {
                var _ls_w = sprite_get_width(_lc.spr);
                var _ls_h = sprite_get_height(_lc.spr);
                var _ls_sc = clamp((_lc_h - 115) / max(1, _ls_h), 0.75, 1.35);
                var _ls_dx = _lcx + (_lc_w * 0.5) + (sprite_get_xoffset(_lc.spr) - _ls_w * 0.5) * _ls_sc;
                var _ls_dy = _lc_y + 44 + ((_lc_h - 108) * 0.5) + (sprite_get_yoffset(_lc.spr) - _ls_h * 0.5) * _ls_sc;
                draw_sprite_ext(_lc.spr, 0, _ls_dx, _ls_dy, _ls_sc, _ls_sc, 0, c_white, 1.0);
            }
            // Stats & Role Summary
            draw_set_color(c_lime);
            draw_text_transformed(_lcx + 12, _lc_y + _lc_h - 46, _lc.stats, min(0.74, (_lc_w - 24) / max(1, string_width(_lc.stats))), 0.74, 0);
            draw_set_color(make_color_rgb(190, 210, 230));
            draw_text_transformed(_lcx + 12, _lc_y + _lc_h - 26, _lc.desc, min(0.68, (_lc_w - 24) / max(1, string_width(_lc.desc))), 0.68, 0);
        }
    }

    // Panel Outer Bezel
    draw_set_color(make_color_rgb(10, 16, 26));
    draw_rectangle(_box_x, _box_y, _box_x + _box_w, _box_y + _box_h, false);
    draw_set_color(make_color_rgb(0, 210, 255));
    draw_rectangle(_box_x, _box_y, _box_x + _box_w, _box_y + _box_h, true);
    draw_set_color(make_color_rgb(20, 45, 75));
    draw_rectangle(_box_x + 3, _box_y + 3, _box_x + _box_w - 3, _box_y + _box_h - 3, true);

    // 3. Speaker Portrait Layout (Doc 52 Dual & Single Layout Support)
    var _is_dual = (variable_struct_exists(_node, "portrait_right") && is_numeric(_node.portrait_right) && _node.portrait_right != noone && sprite_exists(_node.portrait_right));
    var _side = (variable_struct_exists(_node, "active_side") ? _node.active_side : "LEFT");
    var _p_size = _is_dual ? 136 : 148;
    var _p_x = _box_x + 18;
    var _p_y = _box_y + 20;

    // Left Speaker Box & Emotion Shader (Doc 53)
    var _emo = variable_struct_exists(_node, "emotion") ? _node.emotion : "NORMAL";
    var _emo_col = make_color_rgb(0, 240, 255);
    var _emo_tag = "[RESOLUTE]";
    if (_emo == "ANGRY" || _emo == "BELLIGERENT") {
        _emo_col = make_color_rgb(255, 60, 60);
        _emo_tag = "[ENRAGED]";
    } else if (_emo == "DESPERATE" || _emo == "ALARMED") {
        _emo_col = (current_time mod 300 < 150) ? make_color_rgb(255, 180, 40) : make_color_rgb(220, 80, 20);
        _emo_tag = "[CRITICAL]";
    } else if (_emo == "SMUG" || _emo == "CALCULATING") {
        _emo_col = make_color_rgb(255, 215, 80);
        _emo_tag = "[CALCULATING]";
    }

    draw_set_color(make_color_rgb(16, 24, 38));
    draw_rectangle(_p_x, _p_y, _p_x + _p_size, _p_y + _p_size, false);

    var _left_alpha = (_is_dual && _side != "LEFT") ? 0.40 : 1.0;
    var _left_border = (_is_dual && _side != "LEFT") ? make_color_rgb(45, 65, 85) : _emo_col;

    var _spr = variable_struct_exists(_node, "portrait") ? _node.portrait : noone;
    var _spk = variable_struct_exists(_node, "speaker") ? _node.speaker : "";
    if (is_numeric(_spr) && _spr != noone && sprite_exists(_spr)) {
        draw_sprite_ext(_spr, 0, _p_x, _p_y, _p_size / 200.0, _p_size / 200.0, 0, c_white, _left_alpha);
    } else if (_spk == "HEPHAESTUS OS" && sprite_exists(spr_portrait_hephaestus_os)) {
        var _h_frm = floor(current_time / 150) mod max(1, sprite_get_number(spr_portrait_hephaestus_os));
        draw_sprite_ext(spr_portrait_hephaestus_os, _h_frm, _p_x, _p_y, _p_size / 200.0, _p_size / 200.0, 0, c_white, _left_alpha);
    } else if (_spk == "HEPHAESTUS OS" || _spr == noone) {
        scr_vn_draw_ai_chipset_portrait(_p_x, _p_y, _p_size, _left_alpha);
    }
    draw_set_color(_left_border);
    draw_rectangle(_p_x, _p_y, _p_x + _p_size, _p_y + _p_size, true);

    // Left Faction & Emotion Ribbons
    draw_set_color(make_color_rgb(24, 48, 80));
    draw_rectangle(_p_x, _p_y + _p_size + 6, _p_x + _p_size, _p_y + _p_size + 24, false);
    draw_set_color((_is_dual && _side != "LEFT") ? make_color_rgb(100, 140, 180) : make_color_rgb(120, 220, 255));
    draw_text_transformed(_p_x + 6, _p_y + _p_size + 9, _node.faction_badge, 0.70, 0.70, 0);

    // Emotion State Tag
    if (!_is_dual || _side == "LEFT") {
        draw_set_color(_emo_col);
        draw_text_transformed(_p_x + 6, _p_y + 6, _emo_tag, 0.65, 0.65, 0);
    }

    // 3b. Optional Right Speaker Box (Dual Layout)
    if (_is_dual) {
        var _pr_x = _box_x + _box_w - _p_size - 18;
        var _pr_y = _box_y + 20;
        var _right_alpha = (_side == "RIGHT") ? 1.0 : 0.40;
        var _right_border = (_side == "RIGHT") ? make_color_rgb(255, 215, 80) : make_color_rgb(45, 65, 85);

        draw_set_color(make_color_rgb(16, 24, 38));
        draw_rectangle(_pr_x, _pr_y, _pr_x + _p_size, _pr_y + _p_size, false);

        draw_sprite_ext(_node.portrait_right, 0, _pr_x, _pr_y, _p_size / 200.0, _p_size / 200.0, 0, c_white, _right_alpha);
        draw_set_color(_right_border);
        draw_rectangle(_pr_x, _pr_y, _pr_x + _p_size, _pr_y + _p_size, true);

        // Right Faction Ribbon
        draw_set_color(make_color_rgb(24, 48, 80));
        draw_rectangle(_pr_x, _pr_y + _p_size + 6, _pr_x + _p_size, _pr_y + _p_size + 24, false);
        var _r_badge = variable_struct_exists(_node, "faction_badge_right") ? _node.faction_badge_right : "[RIVAL]";
        draw_set_color((_side == "RIGHT") ? make_color_rgb(255, 220, 120) : make_color_rgb(100, 140, 180));
        draw_text_transformed(_pr_x + 6, _pr_y + _p_size + 9, _r_badge, 0.70, 0.70, 0);
    }

    // 4. Speaker Nameplate & Title Banner
    var _txt_x = _p_x + _p_size + 22;
    var _txt_w = _is_dual ? (_box_w - (2 * _p_size + 76)) : (_box_w - (_p_size + 60));

    draw_set_color((_is_dual && _side == "RIGHT") ? make_color_rgb(255, 215, 80) : make_color_rgb(255, 220, 90));
    draw_text_transformed(_txt_x, _box_y + 16, scr_vn_interpolate_text(_node.speaker), 1.05, 1.05, 0);

    draw_set_color(make_color_rgb(140, 185, 225));
    draw_text_transformed(_txt_x, _box_y + 38, _node.title + " // " + _node.faction, 0.75, 0.75, 0);

    draw_set_color(make_color_rgb(40, 75, 115));
    draw_line(_txt_x, _box_y + 54, _txt_x + _txt_w, _box_y + 54);

    // 5. Typewriter Dialogue Display with Interpolation (Doc 52)
    var _full_text = scr_vn_interpolate_text(_node.text);
    var _full_len = string_length(_full_text);

    if (global.vn_state.char_progress < _full_len) {
        global.vn_state.char_progress = min(_full_len, global.vn_state.char_progress + global.vn_state.typewriter_speed);
        if (floor(global.vn_state.char_progress) > global.vn_state.last_tick_char) {
            global.vn_state.last_tick_char = floor(global.vn_state.char_progress);
            if (global.vn_state.last_tick_char % 4 == 0) {
                scr_audio_play_ui("click");
            }
        }
    }

    var _display_len = floor(global.vn_state.char_progress);
    var _partial_text = string_copy(_full_text, 1, _display_len);

    draw_set_color(make_color_rgb(220, 240, 255));
    draw_text_ext_transformed(_txt_x, _box_y + 64, _partial_text, 22, floor(_txt_w / 0.92), 0.92, 0.92, 0);

    var _text_is_complete = (_display_len >= _full_len);
    var _has_choices = (variable_struct_exists(_node, "choices") && is_array(_node.choices) && array_length(_node.choices) > 0);

    // 6. Tri-Pillar Interactive Choice Cards or Advance Prompt
    if (!_has_choices) {
        // Simple Advance Prompt
        var _prompt_pulse = 0.5 + 0.5 * sin(current_time * 0.008);
        draw_set_color(merge_color(make_color_rgb(100, 200, 255), c_white, _prompt_pulse));
        var _adv_str = (_cur_idx < array_length(_nodes) - 1) ? "[ CLICK OR PRESS SPACE TO ADVANCE >> ]" : "[ CLICK TO CONCLUDE BRIEFING >> ]";
        draw_text_transformed(_txt_x + _txt_w - 280, _box_y + _box_h - 26, _adv_str, 0.78, 0.78, 0);

        if (_click || keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_enter)) {
            if (!_text_is_complete) {
                global.vn_state.char_progress = _full_len;
            } else {
                global.vn_state.step_idx++;
                global.vn_state.char_progress = 0;
                global.vn_state.last_tick_char = 0;
                scr_audio_play_ui("click");
                if (global.vn_state.step_idx >= array_length(_nodes)) {
                    global.vn_state.active = false;
                    if (global.vn_state.episode_id == "ep_dynamic_memorial_wake") {
                        scr_audio_play_location_bgm((instance_exists(obj_HQTerminal) && obj_HQTerminal.active_tab == 0) ? "prototyping" : "hq");
                    }
                }
            }
        }
    } else {
        // Render 3 Choice Options
        if (!_text_is_complete) {
            // Click to skip typewriter to full choices
            if (_click || keyboard_check_pressed(vk_space)) {
                global.vn_state.char_progress = _full_len;
            }
        } else {
            var _choices = _node.choices;
            var _c_count = array_length(_choices);
            var _ch_y0 = _box_y + 118;
            var _ch_h = min(32, floor((_box_h - 110) / max(1, _c_count)) - 4);

            for (var c = 0; c < _c_count; c++) {
                var _ch = _choices[c];
                var _ch_y = _ch_y0 + c * (_ch_h + 6);
                var _ch_hov = (_mx >= _txt_x && _mx <= _txt_x + _txt_w && _my >= _ch_y && _my <= _ch_y + _ch_h);
                var _ch_key = (c < 9 && keyboard_check_pressed(ord("1") + c));

                if ((_ch_hov && _click) || _ch_key) {
                    if (is_method(_ch.action)) {
                        _ch.action();
                    }
                    scr_audio_play_ui("confirm");
                    global.vn_state.step_idx++;
                    global.vn_state.char_progress = 0;
                    global.vn_state.last_tick_char = 0;
                    if (global.vn_state.step_idx >= array_length(_nodes)) {
                        global.vn_state.active = false;
                        if (global.vn_state.episode_id == "ep_dynamic_memorial_wake") {
                            scr_audio_play_location_bgm((instance_exists(obj_HQTerminal) && obj_HQTerminal.active_tab == 0) ? "prototyping" : "hq");
                        }
                    }
                    return;
                }

                draw_set_color(_ch_hov ? make_color_rgb(26, 60, 95) : make_color_rgb(14, 22, 34));
                draw_rectangle(_txt_x, _ch_y, _txt_x + _txt_w, _ch_y + _ch_h, false);
                draw_set_color(_ch_hov ? make_color_rgb(60, 240, 140) : make_color_rgb(45, 85, 130));
                draw_rectangle(_txt_x, _ch_y, _txt_x + _txt_w, _ch_y + _ch_h, true);

                // Pillar Tag
                draw_set_color(_ch_hov ? make_color_rgb(255, 230, 100) : make_color_rgb(0, 210, 255));
                draw_text_transformed(_txt_x + 10, _ch_y + 4, "[" + _ch.pillar + "]", 0.72, 0.72, 0);

                // Choice Text
                draw_set_color(_ch_hov ? c_white : make_color_rgb(200, 225, 245));
                draw_text_transformed(_txt_x + 10, _ch_y + 17, _ch.text, 0.75, 0.75, 0);

                // Consequence Impact Badge (Right aligned cleanly inside card)
                draw_set_halign(fa_right);
                draw_set_color(_ch_hov ? make_color_rgb(100, 255, 180) : make_color_rgb(255, 200, 90));
                draw_text_transformed(_txt_x + _txt_w - 10, _ch_y + 4, _ch.impact_label, 0.65, 0.65, 0);
                draw_set_halign(fa_left);
            }
        }
    }
}


// =============================================================================
// REACTIVE GEOPOLITICAL VN NOVEL SYSTEM (DOC 52)
// =============================================================================

/// @function scr_vn_interpolate_text(_raw_text)
/// @description Parses and replaces dynamic world state tokens ({PLAYER_CALLSIGN}, {RECENT_SECTOR}, {ROSTER_PILOT}, etc.)
function scr_vn_interpolate_text(_raw_text) {
    if (!is_string(_raw_text)) return "";
    var _txt = _raw_text;

    // Player Operator Callouts
    var _cmdr_callsign = "VANGUARD";
    var _cmdr_name = "Operator";
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "player_commander") && is_struct(obj_GameManager.player_commander)) {
        if (variable_struct_exists(obj_GameManager.player_commander, "callsign")) _cmdr_callsign = obj_GameManager.player_commander.callsign;
        if (variable_struct_exists(obj_GameManager.player_commander, "name")) _cmdr_name = obj_GameManager.player_commander.name;
    }
    _txt = string_replace_all(_txt, "{PLAYER_CALLSIGN}", _cmdr_callsign);
    _txt = string_replace_all(_txt, "{PLAYER_NAME}", _cmdr_name);

    // Recent Contested Sector Callout
    var _recent_sector = "Olympus Mons";
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "last_battle_report") && !is_undefined(obj_GameManager.last_battle_report)) {
        if (variable_struct_exists(obj_GameManager.last_battle_report, "sector_name")) {
            _recent_sector = obj_GameManager.last_battle_report.sector_name;
        }
    }
    _txt = string_replace_all(_txt, "{RECENT_SECTOR}", _recent_sector);

    // Lead Roster Pilot Callout
    var _roster_pilot = "Lt. Sonya Cruz";
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "facilities") && is_struct(obj_GameManager.facilities)) {
        if (variable_struct_exists(obj_GameManager.facilities, "roster_pilots") && is_array(obj_GameManager.facilities.roster_pilots)) {
            var _rp = obj_GameManager.facilities.roster_pilots;
            if (array_length(_rp) > 0) {
                _roster_pilot = _rp[0].name + " ('" + _rp[0].callsign + "')";
            }
        }
    }
    _txt = string_replace_all(_txt, "{ROSTER_PILOT}", _roster_pilot);

    // Brig Incarcerated Prisoner Callout
    var _brig_prisoner = "Captured Hyena Ace";
    if (instance_exists(obj_NemesisManager) && variable_instance_exists(obj_NemesisManager, "prisoner_list") && is_array(obj_NemesisManager.prisoner_list)) {
        var _pl = obj_NemesisManager.prisoner_list;
        if (array_length(_pl) > 0) {
            _brig_prisoner = _pl[0].name;
        }
    }
    _txt = string_replace_all(_txt, "{BRIG_PRISONER}", _brig_prisoner);

    // Flagship Callout
    _txt = string_replace_all(_txt, "{FLAGSHIP}", "USN-X Hephaestus");

    return _txt;
}

/// @function scr_vn_start_dynamic_audience(_faction_id)
/// @description Assembles and starts a reactive 3-node VN audience with the leader based on standing, AI mood, and deeds.
function scr_vn_start_dynamic_audience(_faction_id) {
    if (!variable_global_exists("vn_state") || !is_struct(global.vn_state)) {
        scr_vn_init();
    }

    var _fm = instance_exists(obj_FactionManager) ? obj_FactionManager : undefined;
    var _standing = 0;
    var _ai_state = "PEACE";
    var _f_name = "Faction Command";
    var _speaker = "Diplomatic Attache";
    var _title = "Liaison Officer";
    var _portrait = spr_portrait_commander_male;
    var _badge = "[DIPLOMACY]";
    var _primary_enemy = "faction_b";

    if (!is_undefined(_fm) && variable_struct_exists(_fm.factions, _faction_id)) {
        var _finfo = _fm.factions[$ _faction_id];
        _standing = _fm.get_standing(_faction_id);
        _ai_state = variable_struct_get(_finfo, "ai_state") ?? "PEACE";
        _f_name = _finfo.name;
        _primary_enemy = variable_struct_get(_finfo, "primary_enemy_id") ?? "faction_b";
    }

    if (_faction_id == "faction_a") {
        _speaker = "General Arthur Bradley";
        _title = "Supreme Commander // Earth Defense Front";
        _portrait = spr_portrait_commander_male;
        _badge = "[TERRAN COALITION]";
    } else if (_faction_id == "faction_b") {
        _speaker = "Commander Joshua Reed";
        _title = "Supreme Marshal // Outer Colony League";
        _portrait = spr_portrait_commander_female;
        _badge = "[COLONY LEAGUE]";
    } else if (_faction_id == "faction_c") {
        _speaker = "Captain Sonya Cruz";
        _title = "High Commodore // Corsair Syndicate";
        _portrait = spr_portrait_cruz;
        _badge = "[ROGUE SYNDICATE]";
    } else if (_faction_id == "faction_d") {
        _speaker = "Director Kenjiro Sato";
        _title = "Chief Executive Officer // Sato Heavy Industries";
        _portrait = spr_portrait_commander_silhouette;
        _badge = "[APEX ZAIBATSU]";
    } else if (_faction_id == "faction_e") {
        _speaker = "Archon Orin Sideris";
        _title = "First Sovereign // Republic Cylinder Astraea-01";
        _portrait = (sprite_exists(spr_portrait_sorren) ? spr_portrait_sorren : spr_portrait_commander_silhouette);
        _badge = "[SIDEREAL LEAGUE]";
    } else if (_faction_id == "faction_f") {
        _speaker = "Consensus Node 0-Prime";
        _title = "Deus Logica // Subterranean Red Crypt of Mars";
        _portrait = (sprite_exists(spr_portrait_null07) ? spr_portrait_null07 : spr_portrait_commander_silhouette);
        _badge = "[THARSIS CONSENSUS]";
    }

    // Node 0: Dynamic Mood Salutation
    var _mood_text = "";
    if (_standing <= -25) {
        _mood_text = "You dare establish an encrypted quantum uplink after declaring war on our sovereignty, {PLAYER_CALLSIGN}? Your mercenary syndicate is classified as a hostile belligerent. Speak your terms quickly before our orbital fire batteries lock your transmission source.";
    } else if (_ai_state == "DESPERATE") {
        _mood_text = "{PLAYER_CALLSIGN}! Thank the stars you answered this frequency. Our frontline perimeter in {RECENT_SECTOR} is collapsing under saturation bombardment! If your Mobile Suits do not deploy immediately, our forces will be overrun. We will pay double standard contract rates!";
    } else if (_ai_state == "WINNING" || _standing >= 40) {
        _mood_text = "Greetings, {PLAYER_CALLSIGN}. The strategic war map is bending decisively toward our doctrine. The " + _f_name + " values our alliance with Iron Ridge. We are prepared to grant priority access to our military supply foundries.";
    } else if (_ai_state == "STANDARD_WAR") {
        _mood_text = "Uplink confirmed. Our battlegroups are actively engaged across all three operational theaters. We have no leisure for diplomatic pleasantries - we require immediate armored firepower on the frontlines.";
    } else {
        _mood_text = "Quantum link established with the " + _f_name + ". The commercial ledger between our commands remains open. State your operational availability and terms.";
    }

    // Node 1: Contextual Incident Bark
    var _incident_text = "";
    if (_standing < -10) {
        _incident_text = "Our strategic reconnaissance confirms that {ROSTER_PILOT} spearheaded the assault against our supply grid. Every kinetic slug fired by Iron Ridge is logged in our retaliation matrices. If you seek to de-escalate tensions, it will require immense commercial restitution.";
    } else if (_standing >= 20) {
        _incident_text = "Battlefield telemetry from {RECENT_SECTOR} confirms your squad's absolute tactical dominance. The " + _f_name + " recognizes discipline and lethal precision. We want your Mobile Suits under exclusive retainer.";
    } else {
        _incident_text = "Our logistical offices note that your flagship {FLAGSHIP} has unsealed pre-war manufacturing crucibles. We are prepared to trade high-density metallurgy for your combat escort sorties.";
    }

    // Determine dynamic emotion state (Doc 53)
    var _dynamic_emo = "NORMAL";
    if (_standing <= -25) _dynamic_emo = "ANGRY";
    else if (_ai_state == "DESPERATE") _dynamic_emo = "DESPERATE";
    else if (_ai_state == "WINNING" || _standing >= 40) _dynamic_emo = "SMUG";

    // Node 2: Consequential Strategic Choice
    var _nodes = [
        {
            speaker: _speaker,
            title: _title,
            faction: _f_name,
            faction_badge: _badge,
            portrait: _portrait,
            emotion: _dynamic_emo,
            text: _mood_text
        },
        {
            speaker: _speaker,
            title: _title,
            faction: _f_name,
            faction_badge: _badge,
            portrait: _portrait,
            emotion: (_dynamic_emo == "ANGRY" ? "ANGRY" : "NORMAL"),
            text: _incident_text
        },
        {
            speaker: _speaker,
            title: _title,
            faction: _f_name,
            faction_badge: _badge,
            portrait: _portrait,
            emotion: (_dynamic_emo == "DESPERATE" ? "DESPERATE" : "NORMAL"),
            text: "Here is our active diplomatic proposal. What is your response?",
            choices: [
                {
                    text: "Accept Frontline Contract: Deploy Mobile Suits in direct support.",
                    pillar: "ALLIANCE // STRATEGIC PACT",
                    impact_label: "+15 Standing | -10 Rival | +50,000 Cr Operational Retainer",
                    action: method({ fid: _faction_id, pen: _primary_enemy }, function() {
                        if (instance_exists(obj_FactionManager)) {
                            obj_FactionManager.modify_standing(fid, 15);
                            obj_FactionManager.modify_standing(pen, -10);
                        }
                        if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(50000);
                    })
                },
                {
                    text: "Metallurgical Exchange: Trade tactical telemetry for rare elements.",
                    pillar: "COMMERCE // RAW LOGISTICS",
                    impact_label: "+10 Standing | +20x Titanium | +15x Tungsten Ores",
                    action: method({ fid: _faction_id }, function() {
                        if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing(fid, 10);
                        if (instance_exists(obj_GameManager)) {
                            obj_GameManager.add_raw_material("mat_titanium", 20);
                            obj_GameManager.add_raw_material("mat_tungsten", 15);
                        }
                    })
                },
                {
                    text: "Defiant Rejection: Extort ransom or sever diplomatic ties.",
                    pillar: "EXTORTION // MERCENARY DEFIANCE",
                    impact_label: "-15 Standing | +10 Rival Standing | +65,000 Cr Black Market",
                    action: method({ fid: _faction_id, pen: _primary_enemy }, function() {
                        if (instance_exists(obj_FactionManager)) {
                            obj_FactionManager.modify_standing(fid, -15);
                            obj_FactionManager.modify_standing(pen, 10);
                        }
                        if (instance_exists(obj_GameManager)) obj_GameManager.add_funds(65000);
                    })
                }
            ]
        }
    ];

    global.vn_state.episodes[$ "ep_dynamic_audience"] = {
        title: "DIPLOMATIC AUDIENCE // " + string_upper(_f_name),
        bg_scene: spr_loc_war_room,
        nodes: _nodes
    };

    return scr_vn_start_episode("ep_dynamic_audience");
}

/// @function scr_vn_draw_ai_chipset_portrait(_px, _py, _size, _alpha)
/// @description Draws a procedural 1979-1985 retro CRT/IC chipset portrait icon for HEPHAESTUS OS.
function scr_vn_draw_ai_chipset_portrait(_px, _py, _size, _alpha = 1.0) {
    var _prev_alpha = draw_get_alpha();
    var _prev_halign = draw_get_halign();
    var _prev_valign = draw_get_valign();
    draw_set_alpha(_alpha);

    var _x0 = floor(_px);
    var _y0 = floor(_py);
    var _s = max(24, floor(_size));
    var _x1 = _x0 + _s;
    var _y1 = _y0 + _s;

    // Dark silicon die substrate (#12161F) & #1C181A charcoal outer border
    var _col_die = make_color_rgb(18, 22, 31);
    var _col_ink = make_color_rgb(28, 24, 26);
    var _col_pin = make_color_rgb(232, 182, 62);
    var _col_pin_hi = make_color_rgb(255, 220, 120);
    var _col_trace = make_color_rgb(155, 112, 42);
    var _col_crt_bg = make_color_rgb(12, 22, 18);
    var _col_crt_glow = make_color_rgb(255, 188, 64);
    var _col_scan = make_color_rgb(48, 72, 54);

    draw_set_color(_col_die);
    draw_rectangle(_x0, _y0, _x1, _y1, false);
    draw_set_color(_col_ink);
    draw_rectangle(_x0, _y0, _x1, _y1, true);

    // Gold/amber IC pins along left/right/top/bottom edges
    var _pin_count = (_s >= 96) ? 6 : 4;
    var _pin_len = max(3, floor(_s * 0.09));
    var _pin_thick = max(2, floor(_s * 0.04));
    var _pad = _pin_len + max(3, floor(_s * 0.05));
    var _span = max(8, _s - 2 * _pad);

    for (var i = 0; i < _pin_count; i++) {
        var _t = (_pin_count > 1) ? (i / (_pin_count - 1)) : 0.5;
        var _px_c = _x0 + _pad + floor(_t * (_span - _pin_thick));
        var _py_c = _y0 + _pad + floor(_t * (_span - _pin_thick));

        // Top pins
        draw_set_color(_col_pin);
        draw_rectangle(_px_c, _y0 + 2, _px_c + _pin_thick, _y0 + 2 + _pin_len, false);
        draw_set_color(_col_pin_hi);
        draw_line(_px_c, _y0 + 2, _px_c + _pin_thick, _y0 + 2);
        draw_set_color(_col_ink);
        draw_rectangle(_px_c, _y0 + 2, _px_c + _pin_thick, _y0 + 2 + _pin_len, true);

        // Bottom pins
        draw_set_color(_col_pin);
        draw_rectangle(_px_c, _y1 - 2 - _pin_len, _px_c + _pin_thick, _y1 - 2, false);
        draw_set_color(_col_ink);
        draw_rectangle(_px_c, _y1 - 2 - _pin_len, _px_c + _pin_thick, _y1 - 2, true);

        // Left pins
        draw_set_color(_col_pin);
        draw_rectangle(_x0 + 2, _py_c, _x0 + 2 + _pin_len, _py_c + _pin_thick, false);
        draw_set_color(_col_pin_hi);
        draw_line(_x0 + 2, _py_c, _x0 + 2, _py_c + _pin_thick);
        draw_set_color(_col_ink);
        draw_rectangle(_x0 + 2, _py_c, _x0 + 2 + _pin_len, _py_c + _pin_thick, true);

        // Right pins
        draw_set_color(_col_pin);
        draw_rectangle(_x1 - 2 - _pin_len, _py_c, _x1 - 2, _py_c + _pin_thick, false);
        draw_set_color(_col_ink);
        draw_rectangle(_x1 - 2 - _pin_len, _py_c, _x1 - 2, _py_c + _pin_thick, true);
    }

    // Inner IC ceramic package & circuit trace motif
    var _ix0 = _x0 + _pad;
    var _iy0 = _y0 + _pad;
    var _ix1 = _x1 - _pad;
    var _iy1 = _y1 - _pad;

    draw_set_color(make_color_rgb(26, 32, 44));
    draw_rectangle(_ix0, _iy0, _ix1, _iy1, false);
    draw_set_color(_col_ink);
    draw_rectangle(_ix0, _iy0, _ix1, _iy1, true);

    var _cx = floor((_ix0 + _ix1) * 0.5);
    var _cy = floor((_iy0 + _iy1) * 0.5);
    draw_set_color(_col_trace);
    draw_line(_ix0 + 3, _cy - 6, _cx, _cy - 6);
    draw_line(_ix0 + 3, _cy + 6, _cx, _cy + 6);
    draw_line(_cx, _cy - 6, _ix1 - 3, _cy - 6);
    draw_line(_cx, _cy + 6, _ix1 - 3, _cy + 6);
    draw_line(_cx - 6, _iy0 + 3, _cx - 6, _iy1 - 3);
    draw_line(_cx + 6, _iy0 + 3, _cx + 6, _iy1 - 3);

    // Pin-1 alignment notch
    draw_set_color(_col_pin);
    draw_rectangle(_ix0 + 3, _iy0 + 3, _ix0 + 6, _iy0 + 6, false);

    // Inner CRT phosphor display
    var _m_pad = max(5, floor((_ix1 - _ix0) * 0.16));
    var _mx0 = _ix0 + _m_pad;
    var _my0 = _iy0 + _m_pad;
    var _mx1 = _ix1 - _m_pad;
    var _my1 = _iy1 - _m_pad;

    draw_set_color(_col_crt_bg);
    draw_rectangle(_mx0, _my0, _mx1, _my1, false);
    draw_set_color(_col_ink);
    draw_rectangle(_mx0, _my0, _mx1, _my1, true);
    draw_set_color(_col_trace);
    draw_rectangle(_mx0 + 1, _my0 + 1, _mx1 - 1, _my1 - 1, true);

    var _mw = max(8, (_mx1 - _mx0) - 4);
    var _mh = max(8, (_my1 - _my0) - 4);
    draw_set_color(_col_scan);
    for (var sy = _my0 + 3; sy < _my1 - 2; sy += 3) {
        draw_line(_mx0 + 2, sy, _mx1 - 2, sy);
    }

    var _sweep_y = _my0 + 3 + ((floor(current_time * 0.04)) mod max(4, _mh - 2));
    draw_set_alpha(_alpha * 0.45);
    draw_set_color(_col_crt_glow);
    draw_line(_mx0 + 2, _sweep_y, _mx1 - 2, _sweep_y);
    draw_set_alpha(_alpha);

    var _wy = floor((_my0 + _my1) * 0.5) - ((_s >= 96) ? 6 : 2);
    var _phase = current_time * 0.008;
    var _segs = (_s >= 96) ? 10 : 6;
    var _prev_wx = _mx0 + 3;
    var _prev_wy = _wy;
    draw_set_color(_col_crt_glow);
    for (var k = 1; k <= _segs; k++) {
        var _wx = _mx0 + 3 + floor((k / _segs) * (_mw - 2));
        var _amp = (k > 1 && k < _segs) ? sin(_phase + k * 1.45) * max(3, floor(_mh * 0.18)) : 0;
        var _cur_wy = _wy + floor(_amp);
        draw_line(_prev_wx, _prev_wy, _wx, _cur_wy);
        _prev_wx = _wx;
        _prev_wy = _cur_wy;
    }

    // ASCII telemetry tag inside CRT
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    draw_set_color(_col_pin_hi);
    if (_s >= 96) {
        draw_text_transformed(_cx, _my1 - 14, "HEPH-OS", 0.65, 0.65, 0);
        draw_set_color(_col_crt_glow);
        draw_text_transformed(_cx, _my1 - 3, "IC-79 // OK", 0.52, 0.52, 0);
    } else {
        draw_text_transformed(_cx, _my1 - 2, "OS", 0.52, 0.52, 0);
    }

    draw_set_halign(_prev_halign);
    draw_set_valign(_prev_valign);
    draw_set_alpha(_prev_alpha);
}

/// @function scr_vn_trigger_combat_intercom(_speaker, _portrait, _text, _duration, _color, _directives, _pilot_is_player)
/// @description Displays an in-combat Front Mission tactical radio squelch comms banner in rm_combat, optionally with clickable directives.
function scr_vn_trigger_combat_intercom(_speaker, _portrait, _text, _duration = 180, _color = c_lime, _directives = undefined, _pilot_is_player = false) {
    var _has_dirs = (is_array(_directives) && array_length(_directives) > 0);
    var _is_ship_os = (is_string(_speaker) && string_pos("HEPHAESTUS", string_upper(_speaker)) > 0);
    var _suppress_player = false;
    if (is_bool(_pilot_is_player) && _pilot_is_player) {
        _suppress_player = true;
    } else if (is_numeric(_pilot_is_player) && _pilot_is_player > 0) {
        _suppress_player = true;
    } else if (is_struct(_pilot_is_player) && (variable_struct_get(_pilot_is_player, "pilot_is_player") ?? false)) {
        _suppress_player = true;
    }
    if (!_has_dirs && !_is_ship_os && is_string(_speaker)) {
        var _spk_up = string_upper(_speaker);
        if (_spk_up == "PLAYER" || _spk_up == "OPERATOR" || string_pos("PLAYER [", _spk_up) == 1) {
            _suppress_player = true;
        }
        if (!_suppress_player && is_numeric(_portrait) && _portrait == spr_portrait_commander_silhouette) {
            _suppress_player = true;
        }
        if (!_suppress_player && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "player_commander") && is_struct(obj_GameManager.player_commander)) {
            var _pc_name = string_upper(variable_struct_get(obj_GameManager.player_commander, "name") ?? "");
            var _pc_call = string_upper(variable_struct_get(obj_GameManager.player_commander, "callsign") ?? "");
            if ((_pc_name != "" && string_pos(_pc_name, _spk_up) == 1) || (_pc_call != "" && (_spk_up == _pc_call || string_pos(" [" + _pc_call + "]", _spk_up) > 0))) {
                _suppress_player = true;
            }
        }
    }
    if (_suppress_player && !_has_dirs && !_is_ship_os) {
        return false;
    }

    if (!variable_global_exists("combat_intercom") || !is_struct(global.combat_intercom)) {
        global.combat_intercom = {
            active: false,
            speaker: "",
            portrait: noone,
            text: "",
            timer: 0,
            max_timer: 180,
            color: c_white,
            directives: undefined
        };
    }
    global.combat_intercom.active = true;
    global.combat_intercom.speaker = _speaker;
    global.combat_intercom.portrait = _portrait;
    global.combat_intercom.text = _text;
    global.combat_intercom.timer = _has_dirs ? 99999 : _duration;
    global.combat_intercom.max_timer = global.combat_intercom.timer;
    global.combat_intercom.color = _color;
    global.combat_intercom.directives = _directives;
    scr_audio_play_ui("boot");
    return true;
}

/// @function scr_vn_draw_combat_intercom()
/// @description Draws the tactical military radio intercom banner on screen during combat, supporting interactive directive cards.
function scr_vn_draw_combat_intercom() {
    if (!variable_global_exists("combat_intercom") || !is_struct(global.combat_intercom) || !global.combat_intercom.active) return;
    
    var _ci = global.combat_intercom;
    var _has_dirs = (variable_struct_exists(_ci, "directives") && is_array(_ci.directives) && array_length(_ci.directives) > 0);
    
    if (!_has_dirs) {
        _ci.timer--;
        if (_ci.timer <= 0) {
            _ci.active = false;
            return;
        }
    }
    
    var _gw = display_get_gui_width();
    var _w = min(740, _gw - 80);
    var _h = _has_dirs ? 116 : 76;
    var _x = (_gw - _w) / 2;
    var _y = 112; // Anchored cleanly below Active Unit Status Box (y: 54..104)
    
    var _alpha = (_ci.timer < 20) ? (_ci.timer / 20.0) : min(1.0, (_ci.max_timer - _ci.timer) / 10.0);
    draw_set_alpha(_alpha * 0.94);
    
    // Panel Background
    draw_set_color(make_color_rgb(10, 16, 24));
    draw_rectangle(_x, _y, _x + _w, _y + _h, false);
    
    // Border with blinking LED pulse
    var _blink = (current_time mod 300 < 150);
    draw_set_color(_ci.color);
    draw_rectangle(_x, _y, _x + _w, _y + _h, true);
    draw_set_color(make_color_rgb(25, 45, 65));
    draw_rectangle(_x + 2, _y + 2, _x + _w - 2, _y + _h - 2, true);
    
    // Portrait
    var _p_size = 56;
    var _px = _x + 10;
    var _py = _y + 10;
    draw_set_color(c_black);
    draw_rectangle(_px, _py, _px + _p_size, _py + _p_size, false);
    var _ci_spr = variable_struct_exists(_ci, "portrait") ? _ci.portrait : noone;
    if (is_numeric(_ci_spr) && _ci_spr != noone && sprite_exists(_ci_spr)) {
        draw_sprite_stretched_ext(_ci_spr, 0, _px + 2, _py + 2, _p_size - 4, _p_size - 4, c_white, _alpha);
    } else if (_ci.speaker == "HEPHAESTUS OS" && sprite_exists(spr_portrait_hephaestus_os)) {
        var _ci_h_frm = floor(current_time / 150) mod max(1, sprite_get_number(spr_portrait_hephaestus_os));
        draw_sprite_stretched_ext(spr_portrait_hephaestus_os, _ci_h_frm, _px + 2, _py + 2, _p_size - 4, _p_size - 4, c_white, _alpha);
    } else if (_ci.speaker == "HEPHAESTUS OS" || _ci_spr == noone) {
        scr_vn_draw_ai_chipset_portrait(_px + 2, _py + 2, _p_size - 4, _alpha);
    }
    draw_set_alpha(_alpha * 0.94);
    draw_set_color(_ci.color);
    draw_rectangle(_px, _py, _px + _p_size, _py + _p_size, true);
    
    // Top Radio Frequency Banner
    draw_set_color(_blink ? make_color_rgb(80, 255, 120) : make_color_rgb(40, 180, 80));
    draw_text_transformed(_px + _p_size + 14, _y + 8, "[LIVE COMMS // CH-08 ENCRYPTED]", 0.68, 0.68, 0);
    
    // Speaker Name
    draw_set_color(make_color_rgb(255, 220, 90));
    draw_text_transformed(_px + _p_size + 14, _y + 22, _ci.speaker, 0.85, 0.85, 0);
    
    // Text
    draw_set_color(c_white);
    draw_text_ext_transformed(_px + _p_size + 14, _y + 38, _ci.text, 18, floor((_w - _p_size - 30) / 0.78), 0.78, 0.78, 0);
    
    // Directive Buttons
    if (_has_dirs) {
        var _mx = device_mouse_x_to_gui(0);
        var _my = device_mouse_y_to_gui(0);
        var _click = mouse_check_button_pressed(mb_left);
        var _dirs = _ci.directives;
        var _dc = array_length(_dirs);
        var _btn_w = floor((_w - 30) / max(1, _dc));
        var _btn_h = 28;
        var _btn_y = _y + _h - 36;
        
        for (var d = 0; d < _dc; d++) {
            var _dir = _dirs[d];
            var _bx = _x + 10 + d * (_btn_w + 5);
            var _b_hov = (_mx >= _bx && _mx <= _bx + _btn_w && _my >= _btn_y && _my <= _btn_y + _btn_h);
            
            if (_b_hov && _click) {
                if (is_method(_dir.action)) _dir.action();
                scr_audio_play_ui("confirm");
                _ci.active = false;
                _ci.directives = undefined;
                break;
            }
            
            draw_set_color(_b_hov ? make_color_rgb(30, 75, 115) : make_color_rgb(16, 28, 44));
            draw_rectangle(_bx, _btn_y, _bx + _btn_w, _btn_y + _btn_h, false);
            draw_set_color(_b_hov ? make_color_rgb(80, 240, 255) : make_color_rgb(45, 95, 140));
            draw_rectangle(_bx, _btn_y, _bx + _btn_w, _btn_y + _btn_h, true);
            draw_set_color(_b_hov ? c_white : make_color_rgb(200, 235, 255));
            draw_text_transformed(_bx + 6, _btn_y + 6, _dir.text, 0.72, 0.72, 0);
        }
    }
    
    draw_set_alpha(1.0);
}

/// @function scr_vn_start_memorial_wake(_wake)
/// @description Ghosts of the Hangar: Quiet, skippable 2-node Hangar Wake VN when a Veteran/Elite/Ace pilot falls in combat.
function scr_vn_start_memorial_wake(_wake) {
    if (!is_struct(_wake)) return false;
    if (!variable_global_exists("vn_state")) scr_vn_init();
    var _pname = variable_struct_get(_wake, "name") ?? "Fallen Pilot";
    var _prank = variable_struct_get(_wake, "rank") ?? "Veteran";
    var _pkills = variable_struct_get(_wake, "kills") ?? 0;
    var _pcause = variable_struct_get(_wake, "cause") ?? "Active Sector";
    var _plw = variable_struct_get(_wake, "last_words") ?? "...Keep the lance moving... *static*";
    var _pmech = variable_struct_get(_wake, "mech_name") ?? "";
    var _plaque_line = (_pmech != "")
        ? ("Automated recovery gantries secured " + _pmech + " in Bay 1 and stamped a gold Memorial Plaque inside the cockpit. Any successor who pilots it will inherit +10 Starting Will in " + _pname + "'s honor.")
        : ("Their name has been etched onto the Hephaestus Memorial Wall in the Barracks. Bay 1 gantry lights dim in silent memorial tribute.");

    global.vn_state.episodes[$ "ep_dynamic_memorial_wake"] = {
        title: "HANGAR WAKE // IN MEMORIAM: " + string_upper(_prank + " " + _pname),
        bg_scene: spr_loc_hangar_bay,
        nodes: [
            {
                speaker: "HEPHAESTUS OS",
                title: "Black-Box Flight Recorder // Hangar Bay 1",
                faction: "Flagship AI",
                faction_badge: "[MEMORIAL LOG]",
                portrait: noone,
                text: "Recovered final cockpit burst from " + _prank + " " + _pname + " (" + string(_pkills) + " confirmed kills, lost at " + _pcause + "): \"" + _plw + "\""
            },
            {
                speaker: "HEPHAESTUS OS",
                title: "Hangar Bay Telemetry // USN-X Hephaestus",
                faction: "Iron Vanguard PMC",
                faction_badge: "[HANGAR WAKE]",
                portrait: noone,
                text: "Bay 1 gantry lights powered down for sixty seconds. " + _plaque_line + " (Press SPACE or ESC to return to HQ.)"
            }
        ]
    };

    scr_vn_start_episode("ep_dynamic_memorial_wake");
    scr_audio_play_location_bgm("defeat");
    return true;
}
