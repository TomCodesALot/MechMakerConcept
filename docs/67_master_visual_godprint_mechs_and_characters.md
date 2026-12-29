# Document 67: Master Visual Godprint — Mobile Suits & Characters
**Version:** 1.1.0 (Updated 2026-12-27 — Branch: `master` @ Wave 3 100% Combat Strip Parity)  
**Visual North Star:** **GBA Super Robot Taisen (`SRW: Original Generation 1 & 2` / `SRW J`)** + **Classic Universal Century Gundam**  
**Purpose:** Single authoritative aesthetic reference for **all Mobile Suits, Vehicles, and Characters** so every AI agent and artist on every machine maintains 100% cohesive pixel art, silhouettes, palettes, and faction identity.

---

## 1. Global GBA Super Robot Taisen Aesthetic Law (Applies to EVERYTHING)

| Rule | Standard |
|---|---|
| **Art Style** | Authentic **GBA 32-bit Tactical RPG Pixel Art** (`SRW: OG / OG2 / J` + UC Gundam OVA). Crisp 1px dark outlines (`#141822`), bold **2–3 tone flat anime cel-shading**, zero muddy airbrushing, zero photorealism. |
| **Lighting** | Consistent **top-left key light** (`45°`), crisp dark specular shadow planes on bottom-right, bright 1px rim highlights on metallic edges and visors. |
| **Palette Discipline** | Punchy, high-contrast saturated GBA palettes (**16–32 colors per unit/portrait**). Every faction has an unmistakable primary + trim + sensor glow signature. |
| **Mobile Suit Canvas** | **`160×160` px** transparent RGBA PNG, **3/4 Front-Right** master facing (`xscale = 1` faces right), foot anchor at **`(80, 145)`**. **GBA SRW Simple-Readable Animation Standard:** 2–4 frame horizontal strips (`320–640×160`) — crisp, punchy key poses (idle bob, brace+fire recoil, dash-slash arc, hit flash) rather than over-ambitious multi-angle animations. |
| **Music Direction (Companion Law)** | **Natsume SNES SPC700 Style — Hiroyuki Iwatsuki & Haruo Ohashi** (*Wild Guns*, *Gundam Wing: Endless Duel*): energetic slap/synth bass, gritty SNES rock guitar leads, bright synth-brass stabs, driving arcade-mecha drums. |
| **Portrait Canvas** | **`200×200` px** (designed for crisp `64×64` / `96×96` GBA pixel clarity), chest-up 3/4 bust on dark recessed tactical cockpit backdrop (`#101620`), NO baked-in text or borders (`scr_draw_composite_portrait` draws the frame). |
| **Firearm & Limb QA** | Real gun anatomy (stock → receiver → flush 3D box magazine in magwell → handguard → barrel). Weapons NEVER hidden behind shields; every limb physically joined. |

---

## 2. Faction Color & Silhouette Identity Matrix

| Faction | Primary Armor / Uniform | Secondary / Trim | Sensor / Visor Glow | Design Philosophy (Gundam / SRW Archetype) |
|---|---|---|---|---|
| **Iron Ridge PMC (Player)** | Gunmetal Slate `#4A5668` / Olive `#55664C` | Tactical Amber `#E8A838` | Cyan `#00E5FF` | Pragmatic mercenary prototypes (*Gespenst / Huckebein / GM Custom* — customizable via 10 Sintered Alloys + 8 Paint Schemes). |
| **Terran Coalition (`faction_a`)** | Olive Drab `#5C6648` / Fed Navy `#2A3B54` | Brass Gold `#D8A842` / Gunmetal `#3B424C` | Amber `#FFB830` | Earth Federation heavy armor (*GM / Guncannon / Jegan* — blocky sloped plates, heavy shields, 120mm ballistic ordnance). |
| **Outer Colony League (`faction_b`)** | Pearl White `#E4ECF5` / Royal Azure `#284B8C` | Gold Piping `#F0C448` / Crimson `#C83238` | Azure `#40D8FF` | Aristocratic Space-Noble interceptors (*Zeta / Tallgeese / Valsione* — sleek angular wing binders, verniers, beam sabers). |
| **Rim-Syndicate Cartel (`faction_c`)** | Rust Ochre `#8C4B28` / Scrap Charcoal `#3A3532` | Hazard Yellow `#F0B028` / Black Stripes | Fiery Orange `#FF6A20` | Asteroid reaver brawlers (*Zaku II / Kampfer / Gouf* — asymmetric welded plates, rotary vulcans, harpoons, industrial claws). |
| **Apex Zaibatsu (`faction_d`)** | Obsidian `#1D2430` / Cyber Teal `#1E5C64` | Chrome Silver `#B8C8D8` | Neon Cyan `#00F5E8` | Corporate cyber-samurai (*Astray / Astranagant / Grungust* — sleek kabuto crests, monoblades, railguns, neural optics). |
| **Martian Redoubt (`faction_martian`)** | Deep Crimson `#7A1F28` / Dark Iron `#26242A` | Burnished Copper `#C87840` | Red `#FF2838` | Ancient AI logic-fortress guardians (*Quebeley / Neo Zeong* — monolithic silhouettes, heavy beam emitters). |

---

## 3. Master Mobile Suit Godprint Catalog

### A. Player PMC Curated Foundry Lineages (Unified Mech Builder Silhouettes)
| ID / Sprite | Designation | Archetype | Visual Silhouette & Signature Kit | Wave A GBA-SRW Status |
|---|---|---|---|---|
| `spr_ms_pmc_aegis_visor` | **Aegis Visor** | Balanced Mainstay | 100% original olive/gunmetal-slate Wanzer; panoramic tactical amber-gold visor, boxy chamfered shoulder hardpoints, hex-ceramic armor (zero GM/Gundam chest vents or antenna), Type-90 90mm battle rifle + left-forearm ballistic buckler + Type-1 Tactical Heat Axe. | ✅ **UPGRADED (`B-007` Gate 5 Wanzer `160×160` idle + 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic` / `_hit`)** |
| `spr_ms_pmc_colossus_forge` | **Colossus Forge** | Heavy Assault | 100% original cast-iron industrial dreadnought brawler; broad shoulders, sloped wedge blast-hood w/ amber 3-lens cluster, twin rear exhaust stacks, hydraulic pistons & heavy stomper boots (zero GM/Gundam/Zaku cues), Heavy 120mm Forge Autocannon + Fortress Plate buckler + Thermal Breaker Cleaver. | ✅ **UPGRADED (`B-008` Gate 5 Dreadnought `160×160` idle + 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic` / `_hit`)** |
| `spr_ms_pmc_stratos_vector` | **Stratos Vector** | High-Speed Interceptor | Swept twin-fin vernier backpack, tapered aerodynamic shins, central sensor fin crest (Gate 5 polished, zero V-fin), high-output beam carbine & plasma saber. | ✅ **UPGRADED (GBA SRW 160×160 Gate 5 + M4 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic`)** |
| `spr_ms_ironclad_idle` | **GHA-07 Ironclad** | Terran Armored Shock Trooper (100% Original IP) | Low-profile angular NATO tank-turret head with glowing amber-gold visor & whip antenna, riveted ERA chest armor, symmetrical chamfered pauldrons with lift-rings, olive-drab armor, 120mm box-fed assault autocannon. | ✅ **UPGRADED (GBA SRW 160×160 — IP AUDITED)** |
| `spr_veh_terran_skyhammer_idle` | **Terran Skyhammer** | Era-0 Heavy Attack Gunship | Olive-drab armored twin-turbine attack helicopter, cyan canopy, rocket pods, missiles, chin 30mm autocannon. | ✅ **UPGRADED (GBA SRW 160×160)** |
| `spr_veh_terran_sabre_idle` | **Terran Sabre** | Era-0 Supersonic Interceptor | Slate-grey/blue swept-wing supersonic fighter jet, amber canopy, crimson wingtip markings, underslung missiles. | ✅ **UPGRADED (GBA SRW 160×160)** |
| `spr_veh_colony_stiletto_idle` | **Colony Stiletto** | Era-0 Space Interceptor | Pearl-white & ice-teal sleek zero-G space fighter, emerald canopy, gold wing trim, twin pulse cannons. | ✅ **UPGRADED (GBA SRW 160×160)** |
| `spr_veh_colony_dart_idle` | **Colony Dart** | Era-0 Assault Shuttle | Teal-blue & ceramic-white compact orbital gun-pod, emerald canopy, twin underslung autocannons. | ✅ **UPGRADED (GBA SRW 160×160)** |
| `spr_veh_syndicate_chopper_idle` | **Syndicate Chopper** | Era-0 Pirate Gunship | Burnt rust-orange & gunmetal scrap-armored attack chopper, amber visor, hazard stripes, side rotary minigun & rocket pods. | ✅ **UPGRADED (GBA SRW 160×160)** |
| `spr_veh_syndicate_bomber_idle` | **Syndicate Bomber** | Era-0 Pirate Heavy Bomber | Rust-orange & charcoal twin-turbofan heavy bomber, amber canopy, hazard stripes, nose twin-autocannons & cluster bomb racks. | ✅ **UPGRADED (GBA SRW 160×160)** |
| `spr_veh_zaibatsu_rotor_idle` | **Zaibatsu Rotor** | Era-0 Stealth Tilt-Rotor VTOL | Obsidian-indigo corporate stealth VTOL with twin enclosed ducted fan rings, cyan canopy visor & chin rail-turret. | ✅ **UPGRADED (GBA SRW 160×160)** |
| `spr_veh_zaibatsu_drone_jet_idle` | **Zaibatsu Drone Jet** | Era-0 Unmanned Stealth UCAV | Obsidian-indigo cranked-kite unmanned combat drone with glowing electric-cyan AI sensor slit, gold stripes & rail-dart pods. | ✅ **UPGRADED (GBA SRW 160×160)** |
| `spr_ms_centurion_idle` | **TH-C02 Centurion** | Shock Breacher | Spartan/Roman shock-assault trooper; angular crested sensor visor, rotary chain vulcan, thermal gladius & tower shield braced low. | ✅ **UPGRADED (GBA SRW 160×160 — IP AUDITED)** |

### B. Terran Coalition (`faction_a`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite Status |
|---|---|---|---|---|
| `ms_terran_ironclad_07` | **GHA-07 Ironclad** | Biped | Workhorse olive heavy trooper; 120mm battle rifle + cybernetic mace. | ✅ Full Suite |
| `ms_terran_centurion_02` | **TH-C02 Centurion** | Biped | Roman/Spartan shock-assault trooper; rotary chain vulcan, thermal gladius & braced tower shield. | ✅ UPGRADED (GBA SRW 160×160 — IP AUDITED + M4 4f `_fire_chaingun` / `_attack_melee` / `_hit_kinetic`) |
| `ms_terran_ballista_04` | **TH-M04 Ballista** | Tread | Tank-tread artillery mobile suit; twin 155mm/180mm recoil howitzers & armored sensor hood. | ✅ Full Suite (`W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_terran_trenchcoat_09` | **TH-T09 Trenchcoat** | Biped | Olive/navy ERA-skirted riot-shield breacher; matte gunmetal combat shotgun & ballistic mantlet. | ✅ Full Suite (`W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_terran_siegebreaker_01` | **TH-S01 Siegebreaker** | Tread | Superheavy treaded bunker-buster fortress with NATO slab-turret visor head, twin 280mm siege railguns & hydraulic ground spades. | ✅ Full Suite (`W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_terran_titan_04` | **TH-X04 Titan Prime** | Biped | 100% original Terran command dreadnought; sloped ERA torso, recessed twin-optic visor & swept telemetry fin, twin shoulder railcannons. | ✅ Full Suite (`W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |

### C. Outer Colony League (`faction_b`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite Status |
|---|---|---|---|---|
| `ms_colony_aether_01` | **OC-A01 Aether Striker** | Aero | Sleek pearl-white/azure zero-G interceptor with dual swept vernier binders & beam carbine. | ✅ UPGRADED (GBA SRW 160×160 — IP AUDITED + M4 4f `_fire_beam` / `_attack_saber` / `_hit_kinetic`) |
| `ms_colony_kepler_02` | **OC-K02 Kepler** | Hover | Long-range hover-skirt sniper with high-gain sensor dome & spinal capacitor railgun. | ✅ Full Suite (`W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_colony_sylph_01` | **AOD-01 Sylph Interceptor** | Aero | Ultra-light pearl/azure aero-skirmisher; needle beam rifle & vernier thruster pods (`spr_ms_zephyr_*`). | ✅ Full Suite (`W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_colony_oberon_08` | **OC-O08 Oberon** | Biped | Aristocratic royal guard suit with ornate gold-trimmed mantle-pauldrons & beam lance. | ✅ Full Suite (`W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_colony_chronos_01` | **OC-X04 Chronos Sovereign** | Aero | 100% original aerospace sovereign; sleek swept dual-canard sensor cowl, multi-fin wing binders & tachyon beam cannon. | ✅ Full Suite (`W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, Gate 5 V-fin replaced, `origin=9`) |
| `ms_colony_cassian_custom` | **Aether Commander (Cassian Custom)** | Aero | 100% original Colony Ace command interceptor; armored azure visor cowl with swept sensor fins, 4 vector thruster wings & long beam carbine. | ✅ Full Suite (`W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |

### D. Rim-Syndicate Cartel (`faction_c`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite Status |
|---|---|---|---|---|
| `ms_syndicate_hyena_12` | **RS-H12 Hyena** | Biped | Asymmetric rust-ochre/hazard-yellow raider; welded steel rollcage head, recessed amber sensor slit, hazard-striped ERA bumper, scrap vulcan & industrial jaw-claw. | ✅ UPGRADED (GBA SRW 160×160 — IP AUDITED + M4 4f `_fire_flak` / `_attack_claw` / `_hit_kinetic`) |
| `ms_syndicate_gorgon_04` | **RS-G04 Gorgon** | Biped | Heavy rust-ochre/charcoal flak & missile-pod bruiser with twin rotary autocannons. | ✅ Full Suite (`W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9`) |
| `ms_syndicate_bloodhound_06` | **RS-B06 Bloodhound** | Tread | Low-slung treaded salvage hunter with harpoon tether & plasma cutter. | ✅ Full Suite (`W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9`) |
| `ms_syndicate_scrapper_01` | **RS-V03 Vandal Scrapper** | Biped | Welded industrial salvage-loader combat rig; cage rollbar, hydraulic crusher claw & 105mm drum gun. | ✅ Full Suite (`W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9`) |
| `ms_syndicate_marauder_02` | **RS-M02 Marauder Brawler** | Biped | Heavy melee junk-knight with welded slag-plate pauldrons, serrated heat cleaver & furnace exhausts. | ✅ Full Suite (`W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9`) |
| `ms_syndicate_iron_reaver_09` | **RS-R09 Iron Reaver** | Tread | Cartel treaded dreadnought boss rig; quad weapon mounts, armored ramming prow & slag-furnace core. | ✅ Full Suite (`W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9`) |

### E. Apex Zaibatsu (`faction_d`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite Status |
|---|---|---|---|---|
| `ms_zaibatsu_kamaitachi_03` | **ZX-K03 Kamaitachi** | Biped | Agile obsidian/cyber-teal/neon-cyan cyber-ninja frame; twin high-frequency monoblades. | ✅ Full Suite (`W3-E` 4f `_fire_plasma` / `_attack_blade` / `_hit_kinetic` + `_boost` cleaned, `origin=9`) |
| `ms_zaibatsu_ronin_04` | **ZX-R04 Ronin Master** | Biped | Original lamellar carbon cyber-samurai with tactical sensor fin crest, katana & rail-carbine. | ✅ Full Suite (`W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_zaibatsu_kage_07` | **ZX-K07 Kage** | Biped | Obsidian/cyber-teal stealth optical-camo assassin with glowing cyan visor slit & silenced rail-rifle. | ✅ Full Suite (`W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_zaibatsu_tessen_09` | **ZX-T09 Tessen** | Biped | Obsidian/cyber-teal/neon-cyan EW & sub-drone commander suit with holographic fan-shaped sensor array. | ✅ Full Suite (`W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |
| `ms_zaibatsu_muramasa_03` | **ZX-M03 Muramasa** | Biped | Original obsidian/cyber-teal stealth-recon cyber-duelist; glowing neon-cyan T-visor, High-Frequency Plasma Nodachi & Corporate Rail-Carbine. | ✅ Full Suite (`W3-E` 4f `_fire_plasma` / `_attack_blade` / `_hit_kinetic`, Gate 5 red V-fin replaced, `origin=9`) |
| `ms_zaibatsu_takahashi_custom` | **Muramasa Shadow (Takahashi Custom)** | Biped | Renzo Takahashi's 100% original obsidian/gold/neon-cyan executive custom; angular cyber-sensor cowl & twin tachyon sabers. | ✅ Full Suite (`W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`) |

### F. Martian Redoubt / Tharsis Machine Consensus (`faction_martian` / `faction_f`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite Status |
|---|---|---|---|---|
| `ms_martian_seeker_01` (`martian_seeker`) | **THS-01 Cryo-Seeker** (`Martian Seeker`) | Biped | 100% original Martian deep-crimson/dark-iron/copper subterranean cryo-skirmisher facing 3/4 front-right; glowing red logic-eye optic, cryo-radiator vents, Type-09 magnetic rail-carbine & sub-zero cryo-blade. | ✅ UPGRADED (GBA SRW 160×160 — IP AUDITED + M4 4f `_fire` / `_attack_melee` / `_hit_kinetic`) |

### F2. Priority 4 (M4) + Wave 3 Multi-Frame Combat Attack Strip Suite (`100%` Roster Parity — `3` PMC + `24` Faction/Martian Suits)
All 7 core flagship/PMC units (Priority 4 `2f5490b`) AND all 20 remaining Era 1–4 rival Mobile Suits (Wave 3 `W3-B`..`W3-E`) now feature cohesive, 100% Original-IP 4-frame (`640×160`, anchor `(80, 145)`, `origin=9`) GBA-SRW combat action strips (`10.0–12.0` FPS for `_fire*` / `_attack_*`, `10.0` FPS for `_hit_kinetic`), with measured Frame 1 barrel sockets in `scr_get_mech_barrel_socket()` and full `scr_ms_db_get_roster()` / `obj_BattleManager.get_unit_sprite()` wiring (`367` total registered sprites, `0` audit issues):
* **PMC Aegis Visor (`pmc_aegis_visor`):** `spr_ms_pmc_aegis_visor_fire_rifle`, `spr_ms_pmc_aegis_visor_attack_melee`, `spr_ms_pmc_aegis_visor_hit_kinetic`
* **PMC Colossus Forge (`pmc_colossus_forge`):** `spr_ms_pmc_colossus_forge_fire_rifle`, `spr_ms_pmc_colossus_forge_attack_melee`, `spr_ms_pmc_colossus_forge_hit_kinetic`
* **PMC Stratos Vector (`pmc_stratos_vector` — Gate 5 crest polish):** `spr_ms_pmc_stratos_vector_fire_rifle`, `spr_ms_pmc_stratos_vector_attack_melee`, `spr_ms_pmc_stratos_vector_hit_kinetic` *(newly registered in `.yyp`)*
* **TH-C02 Centurion (`ms_terran_centurion_02`):** `spr_ms_centurion_fire_chaingun` *(4f rotating rotary barrel + cooling spin-down, tower shield braced low)*, `spr_ms_centurion_attack_melee` *(Thermal Gladius cleave)*, `spr_ms_centurion_hit_kinetic`
* **OC-A01 Aether Striker (`ms_colony_aether_01`):** `spr_ms_aether_fire_beam`, `spr_ms_aether_attack_saber`, `spr_ms_aether_hit_kinetic`
* **RS-H12 Hyena (`ms_syndicate_hyena_12`):** `spr_ms_hyena_fire_flak`, `spr_ms_hyena_attack_claw`, `spr_ms_hyena_hit_kinetic`
* **THS-01 Cryo-Seeker / Martian Seeker (`ms_martian_seeker_01`):** `spr_ms_martian_seeker_fire` *(3/4 front-right facing, `yorigin=145`)*, `spr_ms_martian_seeker_attack_melee` *(newly created & registered in `.yyp`)*, `spr_ms_martian_seeker_hit_kinetic` *(3/4 front-right facing, `yorigin=145`)*

### G. Conventional Era-0 Support Vehicles & Top-Down Tactical Tokens (`12/12` + `28/28`)
* **Era-0 Vehicle Sprite Parity (`12/12` `_idle` + `12/12` `_fire`):** All 12 Era-0 conventional vehicles now have matching `160×160` GBA-SRW `_idle` AND 4-frame `640×160` `_fire` strips (`origin=9` `(80, 145)`, transparent RGBA, barrel-aligned muzzle flashes, zero legacy placeholders):
  * **Terran:** `T-720 Mammoth Tank` (`spr_veh_terran_tank_*`), `UH-44 Skyhammer Gunship` (`spr_veh_terran_skyhammer_*`), `A-14 Sabre Strike Jet` (`spr_veh_terran_sabre_*`)
  * **Colony:** `K-4 Stiletto Skimmer` (`spr_veh_colony_stiletto_*`), `V-88 Valkyrie / Hovertank` (`spr_veh_colony_hovertank_*`), `S-10 Dart Hypersonic Interceptor` (`spr_veh_colony_dart_*`)
  * **Syndicate:** `SCR-T01 Rustfang Technical` (`spr_veh_syndicate_technical_*`), `H-09 Buzzsaw Chopper` (`spr_veh_syndicate_chopper_*`), `Scrap Bomber` (`spr_veh_syndicate_bomber_*`)
  * **Zaibatsu:** `Cyber-Tank` (`spr_veh_zaibatsu_tank_*`), `Security Tilt-Rotor VTOL` (`spr_veh_zaibatsu_rotor_*`), `Interceptor Drone UCAV` (`spr_veh_zaibatsu_drone_jet_*`)
  * *Legacy Note:* The 12 `spr_veh_*_back_idle` strips remain legacy (used only if a vehicle is drawn facing away on the world map).
* **Top-Down Tactical Hex Tokens (`28/28` `spr_tok_*`):** All 28 top-down tactical tokens are `48×48` RGBA sprites with normalized `origin=9` `(24, 24)` and Gate-5 IP originality audit verified across all player PMC lineages, Wave B/C rivals, and Martian Redoubt units.

---

## 4. Master Character Godprint & GBA SRW Portrait Roster (207 Total Cast)

### A. Faction Character Dress Codes (GBA SRW Standard)
* **Terran Coalition:** Double-breasted navy/olive Federation officer tunics, brass epaulettes, gold collar braid, utilitarian white/navy normal suits.
* **Outer Colony League:** High-collar aristocratic Zeon/Noble dress uniforms, gold piping, crimson/azure capes & ascots, sleek zero-G normal suits, Char-style half-masks/visors for Aces.
* **Rim-Syndicate Cartel:** Weathered mercenary flight jackets over armored vests, hazard-amber patches, eyepatches, bandanas, cheek scars, battered comms headsets.
* **Apex Zaibatsu:** Sterile obsidian/teal corporate coats with glowing cyan circuit piping, sleek neural headsets, glowing cyan tachyon monocles/optics.
* **Iron Ridge PMC:** Dark slate/gunmetal mercenary flight harnesses with amber/cyan HUD collars and lived-in pilot gear.

### B. Priority Tier 3–4 Named Leaders & Aces Portrait Matrix
| Character ID | Name & Callsign | Faction | Role / Visual Hook (GBA SRW Style) | Portrait Asset |
|---|---|---|---|---|
| `char_terran_vance` | **General Deborah Vance** `[Iron Matron]` | Terran | Stern silver-haired Federation Supreme Director, navy dress tunic, brass epaulettes. | ✅ `spr_portrait_vance` |
| `pilot_terran_cole` | **Sgt. Sarah / Lt. Marcus Cole** `[Breaker]` | Terran / PMC | Grounded veteran trooper in olive flight harness & comms collar. | ✅ `spr_portrait_cole` |
| `char_terran_briggs` | **General Gregory Briggs** `[Iron Bastion]` | Terran | Broad-shouldered bearded Federation general, steel-blue eyes, gold rank braid. | `spr_portrait_briggs` — ✅ UPGRADED (GBA SRW 200×200 — Gate 5 Audited) |
| `char_colony_cassian` | **Fleet Cmdr. Cassian Vane** `[Silver Falcon]` | Colony | Noble silver-haired Colony Marshal, azure/gold high-collar coat. | ✅ `spr_portrait_cassian` |
| `pilot_colony_sorren` | **Sorren 'Ghost' Lin** `[Ghost of Sol]` | Colony | Quiet Jovian interceptor sniper in sleek zero-G visor suit. | ✅ `spr_portrait_sorren` |
| `pilot_colony_elysium` | **Ace-01 Elysium** `[Elysium]` | Colony | Flowing platinum-blonde masked Ace (silver/crimson half-mask, azure optic slits, crimson cape). | ✅ `spr_portrait_elysium` |
| `char_colony_helmut_zhao` | **Admiral Helmut Zhao** `[Starlight Vanguard]` | Colony | Aristocratic veteran space admiral, monocle, crisp white/gold dress coat. | `spr_portrait_zhao` — ✅ UPGRADED (GBA SRW 200×200 — Gate 5 Audited) |
| `char_syndicate_cruz` | **Madame Rosalind Cruz** `[Queen of Slag]` | Syndicate | Sharp-eyed smuggling baroness, crimson bandana/coat, industrial gold jewelry. | ✅ `spr_portrait_cruz` |
| `pilot_syndicate_nadia` | **Nadia 'Spark' Ortiz** `[Spark]` | Syndicate | Fiery asteroid belt mechanic-pilot with welding goggles & scarred flight vest. | ✅ `spr_portrait_nadia` |
| `pilot_syndicate_apex_chimera_dread` | **Captain 'Wreckage' Torval** `[Apex Corsair]` | Syndicate | Rugged scarred merc captain, tousled grey hair, amber-patched jacket, battered headset. | ✅ `spr_portrait_torval` |
| `pilot_syndicate_jackal` | **Jax 'Jackal' Vance** `[Jackal]` | Syndicate | Smirking renegade brawler with angled eyepatch & hazard-striped leather collar. | `spr_portrait_jackal` — ✅ UPGRADED (GBA SRW 200×200 — Gate 5 Audited) |
| `char_zaibatsu_renzo` | **Director Renzo Takahashi** `[Executive Zero]` | Zaibatsu | Sleek dark-haired corporate warlord in obsidian/teal cyber-suit. | ✅ `spr_portrait_renzo` |
| `pilot_zaibatsu_null07` | **Null-07 (Ren)** `[Neural-Zero]` | Zaibatsu | Pale transhuman test-subject Ace with cranial neural bracket & glowing cyan eyes. | ✅ `spr_portrait_null07` |
| `char_zaibatsu_shiro_kuroda` | **Senior Board Member Kuroda** `[Shadow-Board]` | Zaibatsu | Swept-back silver hair, cold smirk, glowing cyan tachyon monocle, dark-teal executive coat. | ✅ `spr_portrait_kuroda` |
| `pilot_indep_transhuman_nomad_jin` | **Jin Takahashi-Chen** `[The Hybrid]` | Independent | Wandering dual-heritage cyber-ronin Ace with scarf & cracked neural optic. | `spr_portrait_jin` — ✅ UPGRADED (GBA SRW 200×200 — Gate 5 Audited) |
| `char_martian_node0` | **Consensus Node 0-Prime** `[Ares Primus]` | Martian | Holographic crimson/gold quantum AI visage inside an ancient geometric core. | ✅ `spr_portrait_node0` |

> **Note for Wave 2+ Portraits:** All remaining generic/Tier 1–2 pilots among the 207 cast automatically inherit their faction's GBA SRW base portrait + procedural 5-layer scars, cybernetic optics, expressions (`stoic` / `enraged` / `defeated`), and rank pips via `scr_draw_composite_portrait()`.
