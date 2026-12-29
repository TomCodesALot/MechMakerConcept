# Document 67: Master Visual Godprint — Mobile Suits, Backgrounds & Characters
**Version:** 2.0.0 (Updated 2026-12-29 — Branch: `master` @ 1979-1985 Golden-Age Real-Robot Cel-Anime Visual Law)  
**Visual North Star:** **1979–1985 Golden-Age Real-Robot Cel-Anime** — **Yoshikazu Yasuhiko & Haruhiko Mikimoto** (Portraits) + **Kunio Okawara** (Mobile Suits & Vehicles, 100% Original IP) + **Mitsuki Nakamura & Shichirō Kobayashi** (Hand-Painted Gouache Backgrounds)  
**Purpose:** Single authoritative aesthetic reference for **all Mobile Suits, Vehicles, Backgrounds, and Characters** so every AI agent and artist on every machine maintains 100% cohesive 1979–1985 hand-inked cel-anime silhouettes, matte cel palettes, gouache luminance discipline, and Gate 5 IP Originality.

---

## 1. Global 1979–1985 Golden-Age Real-Robot Cel-Anime Visual Law (Applies to EVERYTHING)

### 1.1 The Three Locked Visual Pillars

| Pillar | Master Aesthetic Standard | Technical & Engine Specification |
|---|---|---|
| **Pillar 1: Character Portraits** *(Yoshikazu Yasuhiko 1979 / Haruhiko Mikimoto 1982)* | Warm hand-inked charcoal/sepia outlines (`#1C181A`), expressive late-70s anime facial structure, angular brows, feathered hair locks, and clean **2-tone cel shading** (zero painterly skin pores, zero photorealism, zero 2020s glossy airbrushing). Vintage 70s/80s space-opera military uniforms (crisp high collars, braided gold/brass rank trim, analog comms headsets/visors) over **muted analog gouache cockpit/bridge backdrops** (`#12161F`–`#1E242E` with warm amber CRT gauges; **NO** glossy modern neon-cyan grids). | **`200×200` px** RGBA PNG (`origin=0 (0,0)`), chest-up 3/4 bust on opaque/recessed cockpit backdrop, **zero baked borders or text** (`scr_draw_composite_portrait()` draws the frame & layers). |
| **Pillar 2: Mobile Suits & Vehicles** *(Kunio Okawara — 1979 Gundam, Dougram 1981, Votoms 1983)* | Stockier, grounded **1979–1983 Real-Robot cel proportions**, hand-inked outlines & panel seams (`#1C181A` / `#141822`), **matte vintage cel-paint pigments** (slightly desaturated film warmth, never glossy 2020s CGI) with crisp **hand-painted white cel specular streaks**. Classic **1979 cel starburst beams/muzzle flashes** & **flat-shaded cotton-cloud smoke puffs**. **MANDATORY Gate 5 IP Originality:** 100% original hard-sci-fi military silhouettes (sloped ERA reactive blocks, riveted steel housings, recessed visors/slits, grounded hydraulic pistons — **ZERO** Gundam V-fin/chest vents, **ZERO** Zaku dome/snout/spiked pauldrons/power hoses, **ZERO** Eva shoulder pylons). | **`160×160` px** per frame, pure transparent RGBA PNG, **3/4 Front-Right** master facing (`xscale = 1` right, `-1` left), foot anchor at **`origin=9 (80, 145)`**. 4-frame horizontal strips (`640×160` px, `8.0–12.0` FPS) with punchy, ultra-readable key poses. |
| **Pillar 3: Backgrounds & Arenas** *(Mitsuki Nakamura & Shichirō Kobayashi)* | Hand-painted **opaque gouache / poster-color anime backgrounds**: dry-brush sky gradients, painted cumulus clouds, warm tungsten steel hangar girders, Prussian-blue hand-stippled space horizons — **zero sterile vector grids, zero modern photobashed noise**. | **`spr_bg_arena_*`** (`683×384`, `origin=0`): mean RGB **`<= 55.0`**. **`spr_bg_duel_*`** (`683×384`, `origin=0`): sky (`y=0..195`) mean RGB **`<= 65.0`**, ground (`y=205..384`) mean RGB **`<= 60.0`** (`test_background_upgrades.py`). **`spr_loc_*`** (`640×360` or `1024×576`, `origin=0`), **`spr_map_*`** (`1376×768`, `origin=0`). |

### 1.2 Shared Production & Continuity Rules
* **Lighting:** Consistent **top-left key light (`45°`)**, clean 2-tone cel shadow planes on bottom-right, crisp hand-painted white cel specular streaks along beveled armor plates, barrels, and canopies.
* **Palette Discipline:** Slightly desaturated film-warmth cel pigments (16–32 tones per unit/portrait). Avoid oversaturated neon plastic gradients; reserve bright highlights for CRT amber readouts, visor optics, and 1979 cel starburst beams.
* **Firearm & Limb QA ("Gun Knowledge"):** Real firearm anatomy (`stock -> receiver -> pistol grip & trigger guard -> flush 3D box magazine in magwell -> handguard -> barrel & flash hider`). Weapons NEVER hidden behind shields; every limb physically joined (`pauldron -> bicep -> elbow servo -> forearm -> hand`).
* **Gilded Cage Atmospheric Continuity (`docs/77_gilded_cage_story_and_atmosphere_design_bible.md`):**
  * **Outer-Ring Hangar / Annex Ring vs. Sealed Bay 0 (`GHA-00`):** Industrial Bay 1 gantries and Annex wings (`Officers' Mess`, `Medbay`, `Outer-Ring Brig`) use warm tungsten overhead lamps, oil-stained steel catwalks, and analog CRT monitors (`#12161F`–`#1E242E` + warm amber gauges).
  * **Command Core Frosted Intercom Aesthetic:** All Captain-to-crew/pilot interactions happen behind sealed bulkheads and frosted telemetry glass over encrypted analog audio/video links — never glossy 2020s holographic sci-fi glass.
* **Music Direction (Companion Law):** **Natsume SNES SPC700 Style — Hiroyuki Iwatsuki & Haruo Ohashi** (*Wild Guns*, *Gundam Wing: Endless Duel*): energetic slap/synth bass, gritty SNES rock guitar leads, bright synth-brass stabs, driving arcade-mecha drums.

---

## 2. Faction Color & Silhouette Identity Matrix

*(All pigments adhere to matte 1979–1985 cel-paint warmth; Doctrine Archetypes below are tactical/silhouette references ONLY — **Gate 5 IP Originality forbids copying copyrighted Gundam/Zaku/Eva parts**.)*

| Faction | Primary Armor / Uniform | Secondary / Trim | Sensor / Visor Glow | Design Philosophy (1979–1983 Real-Robot Doctrine) |
|---|---|---|---|---|
| **Iron Ridge PMC (Player)** | Gunmetal Slate `#4A5668` / Olive `#55664C` | Tactical Amber `#E8A838` | Cyan `#00E5FF` | Pragmatic mercenary prototypes (grounded Wanzer/military hardware — customizable via 10 Sintered Alloys + 8 Paint Schemes). |
| **Terran Coalition (`faction_a`)** | Olive Drab `#5C6648` / Fed Navy `#2A3B54` | Brass Gold `#D8A842` / Gunmetal `#3B424C` | Amber `#FFB830` | Heavy industrial armor (blocky sloped ERA plates, NATO tank-turret visors, tower shields, 120mm ballistic ordnance). |
| **Outer Colony League (`faction_b`)** | Pearl White `#E4ECF5` / Royal Azure `#284B8C` | Gold Piping `#F0C448` / Crimson `#C83238` | Azure `#40D8FF` | Aristocratic Space-Noble interceptors (sleek angular wing binders, sensor cowls, verniers, beam lances — zero V-fins). |
| **Rim-Syndicate Cartel (`faction_c`)** | Rust Ochre `#8C4B28` / Scrap Charcoal `#3A3532` | Hazard Yellow `#F0B028` / Black Stripes | Fiery Orange `#FF6A20` | Asteroid reaver brawlers (asymmetric welded steel rollcages, rotary vulcans, harpoons, industrial jaws — zero Zaku domes/snouts/hoses). |
| **Apex Zaibatsu (`faction_d`)** | Obsidian `#1D2430` / Cyber Teal `#1E5C64` | Chrome Silver `#B8C8D8` | Neon Cyan `#00F5E8` | Corporate cyber-samurai (lamellar carbon armor, angular sensor crests, monoblades, railguns, neural optics). |
| **Martian Redoubt (`faction_martian`)** | Deep Crimson `#7A1F28` / Dark Iron `#26242A` | Burnished Copper `#C87840` | Red `#FF2838` | Ancient AI logic-fortress guardians (monolithic angular silhouettes, cryo-radiators, heavy magnetic rail/beam emitters). |

---

## 3. Master Mobile Suit Godprint Catalog

### A. Player PMC Curated Foundry Lineages & Core Roster
| ID / Sprite | Designation | Archetype | Visual Silhouette & Signature Kit | 1979 Cel-Anime & Tier 0 Overhaul Status |
|---|---|---|---|---|
| `spr_ms_pmc_aegis_visor` | **Aegis Visor** | Balanced Mainstay | 100% original olive/gunmetal-slate Wanzer; panoramic tactical amber-gold visor, boxy chamfered shoulder hardpoints, hex-ceramic armor (zero GM/Gundam chest vents or antenna), Type-90 90mm battle rifle + left-forearm ballistic buckler + Type-1 Tactical Heat Axe. | `B-007` Gate 5 Wanzer `idle` + 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic` / `_hit` (`B-016` Okawara cel polish; **`_boost` & `_destroyed` Tier 0 legacy queued in `B-012`/`B-016`**) |
| `spr_ms_pmc_colossus_forge` | **Colossus Forge** | Heavy Assault | 100% original cast-iron industrial dreadnought brawler; broad shoulders, sloped wedge blast-hood w/ amber 3-lens cluster, twin rear exhaust stacks, hydraulic pistons & heavy stomper boots (zero GM/Gundam/Zaku cues), Heavy 120mm Forge Autocannon + Fortress Plate buckler + Thermal Breaker Cleaver. | `B-008` Gate 5 Dreadnought `idle` + 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic` / `_hit` (`B-016` Okawara cel polish; **`_boost` & `_destroyed` Tier 0 legacy queued in `B-012`/`B-016`**) |
| `spr_ms_pmc_stratos_vector` | **Stratos Vector** | High-Speed Interceptor | Grounded conventional aerospace skirmisher; swept twin-fin vernier backpack, tapered aerodynamic shins, low-profile dorsal sensor crest (zero V-fin), beam carbine & plasma saber. | `B-009` Gate 5 Skirmisher `idle` + 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic` / `_hit` (`B-016` Okawara cel polish; **`_boost` & `_destroyed` Tier 0 legacy — `_destroyed` has legacy V-fin — queued in `B-012`/`B-016`**) |
| `spr_ms_ironclad_idle` | **GHA-07 Ironclad** | Terran Armored Shock Trooper (100% Original IP) | Low-profile angular NATO tank-turret head with glowing amber-gold visor & whip antenna, riveted ERA chest armor, symmetrical chamfered pauldrons with lift-rings, olive-drab armor, 120mm box-fed assault autocannon. | `idle`, `attack_melee`, `hit_*` unified (`B-011` NATO Wanzer); **TIER 0 BROKEN (`B-012`):** `_fire_rifle`, `_fire_chaingun`, `_fire_missiles`, `_boost`, `_destroyed`, `_idle_damaged`, `_idle_critical` are **legacy Zaku II dome/snout strips** (Gate 5 violation + morph) queued for immediate `generate_image` replacement |
| `spr_veh_terran_skyhammer_idle` | **Terran Skyhammer** | Era-0 Heavy Attack Gunship | Olive-drab armored twin-turbine attack helicopter, cyan canopy, rocket pods, missiles, chin 30mm autocannon. | `160×160` `_idle` + 4f `_fire` + `_back_idle` (`B-017` Okawara cel harmonization) |
| `spr_veh_terran_sabre_idle` | **Terran Sabre** | Era-0 Supersonic Interceptor | Slate-grey/blue swept-wing supersonic fighter jet, amber canopy, crimson wingtip markings, underslung missiles. | `160×160` `_idle` + 4f `_fire` + `_back_idle` (`B-017` Okawara cel harmonization) |
| `spr_veh_colony_stiletto_idle` | **Colony Stiletto** | Era-0 Space Interceptor | Pearl-white & ice-teal sleek zero-G space fighter, emerald canopy, gold wing trim, twin pulse cannons. | `160×160` `_idle` + 4f `_fire` + `_back_idle` (`B-017` Okawara cel harmonization) |
| `spr_veh_colony_dart_idle` | **Colony Dart** | Era-0 Assault Shuttle | Teal-blue & ceramic-white compact orbital gun-pod, emerald canopy, twin underslung autocannons. | `160×160` `_idle` + 4f `_fire` + `_back_idle` (`B-017` Okawara cel harmonization) |
| `spr_veh_syndicate_chopper_idle` | **Syndicate Chopper** | Era-0 Pirate Gunship | Burnt rust-orange & gunmetal scrap-armored attack chopper, amber visor, hazard stripes, side rotary minigun & rocket pods. | `160×160` `_idle` + 4f `_fire` + `_back_idle` (`B-017` Okawara cel harmonization) |
| `spr_veh_syndicate_bomber_idle` | **Syndicate Bomber** | Era-0 Pirate Heavy Bomber | Rust-orange & charcoal twin-turbofan heavy bomber, amber canopy, hazard stripes, nose twin-autocannons & cluster bomb racks. | `160×160` `_idle` + 4f `_fire` + `_back_idle` (`B-017` Okawara cel harmonization) |
| `spr_veh_zaibatsu_rotor_idle` | **Zaibatsu Rotor** | Era-0 Stealth Tilt-Rotor VTOL | Obsidian-indigo corporate stealth VTOL with twin enclosed ducted fan rings, cyan canopy visor & chin rail-turret. | `160×160` `_idle` + 4f `_fire` + `_back_idle` (`B-017` Okawara cel harmonization) |
| `spr_veh_zaibatsu_drone_jet_idle` | **Zaibatsu Drone Jet** | Era-0 Unmanned Stealth UCAV | Obsidian-indigo cranked-kite unmanned combat drone with glowing electric-cyan AI sensor slit, gold stripes & rail-dart pods. | `160×160` `_idle` + 4f `_fire` + `_back_idle` (`B-017` Okawara cel harmonization) |
| `spr_ms_centurion_idle` | **TH-C02 Centurion** | Shock Breacher | Spartan/Roman shock-assault trooper; angular crested sensor visor, rotary chain vulcan, thermal gladius & tower shield braced low. | `idle` + M4 4f `_fire_chaingun` / `_attack_melee` / `_hit_kinetic` (`B-017` Okawara cel polish; **TIER 0 LEGACY (`B-012`):** `_boost` & `_idle_damaged` pre-upgrade mismatched chassis queued) |

### B. Terran Coalition (`faction_a`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_terran_ironclad_07` | **GHA-07 Ironclad** | Biped | Workhorse olive NATO-turret Wanzer; 120mm battle rifle + cybernetic mace. | `idle`/`attack_melee`/`hit_*` NATO Wanzer; **TIER 0 BROKEN (`B-012`):** 7 legacy Zaku strips (`_fire_rifle`, `_fire_chaingun`, `_fire_missiles`, `_boost`, `_destroyed`, `_idle_damaged`, `_idle_critical`) queued |
| `ms_terran_centurion_02` | **TH-C02 Centurion** | Biped | Roman/Spartan shock-assault trooper; rotary chain vulcan, thermal gladius & braced tower shield. | M4 4f `_fire_chaingun` / `_attack_melee` / `_hit_kinetic` (`B-017` cel sync; **TIER 0 (`B-012`):** `_boost` & `_idle_damaged` pre-upgrade chassis queued) |
| `ms_terran_ballista_04` | **TH-M04 Ballista** | Tread | Tank-tread artillery mobile suit; twin 155mm/180mm recoil howitzers & armored sensor hood (`B-010` ERA chest). | Full `W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_terran_trenchcoat_09` | **TH-T09 Trenchcoat** | Biped | Olive/navy ERA-skirted riot-shield breacher; matte gunmetal combat shotgun & ballistic mantlet. | Full `W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_terran_siegebreaker_01` | **TH-S01 Siegebreaker** | Tread | Superheavy treaded bunker-buster fortress with NATO slab-turret visor head, twin 280mm siege railguns & hydraulic ground spades. | Full `W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_terran_titan_04` | **TH-X04 Titan Prime** | Biped | 100% original Terran command dreadnought; sloped ERA torso, recessed twin-optic visor & swept telemetry fin, twin shoulder railcannons. | Full `W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |

### C. Outer Colony League (`faction_b`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_colony_aether_01` | **OC-A01 Aether Striker** | Aero | Sleek pearl-white/azure zero-G interceptor with dual swept vernier binders & beam carbine. | M4 4f `_fire_beam` / `_attack_saber` / `_hit_kinetic` (`B-017` Okawara cel pass; **TIER 0 (`B-012`):** `spr_ms_custom_aero_striker_{idle,back_idle}` legacy V-fin Gundam socket chassis queued) |
| `ms_colony_kepler_02` | **OC-K02 Kepler** | Hover | Long-range hover-skirt sniper with high-gain sensor dome & spinal capacitor railgun. | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_colony_sylph_01` | **AOD-01 Sylph Interceptor** | Aero | Ultra-light pearl/azure aero-skirmisher; needle beam rifle & vernier thruster pods (`spr_ms_zephyr_*`). | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_colony_oberon_08` | **OC-O08 Oberon** | Biped | Aristocratic royal guard suit with ornate gold-trimmed mantle-pauldrons & beam lance. | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_colony_chronos_01` | **OC-X04 Chronos Sovereign** | Aero | 100% original aerospace sovereign; sleek swept dual-canard sensor cowl, multi-fin wing binders & tachyon beam cannon. | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, Gate 5 V-fin replaced, `origin=9` (`B-017` Okawara cel pass) |
| `ms_colony_cassian_custom` | **Aether Commander (Cassian Custom)** | Aero | 100% original Colony Ace command interceptor; armored azure visor cowl with swept sensor fins, 4 vector thruster wings & long beam carbine. | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |

### D. Rim-Syndicate Cartel (`faction_c`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_syndicate_hyena_12` | **RS-H12 Hyena** | Biped | Asymmetric rust-ochre/hazard-yellow raider; welded steel rollcage head, recessed amber sensor slit, hazard-striped ERA bumper, scrap vulcan & industrial jaw-claw. | M4 4f `_fire_flak` / `_attack_claw` / `_hit_kinetic`; **TIER 0 BROKEN (`B-012`):** `spr_ms_hyena_walk` is a legacy Zaku/Gouf dome+mono-eye clone (Gate 5 violation) queued |
| `ms_syndicate_gorgon_04` | **RS-G04 Gorgon** | Biped | Heavy rust-ochre/charcoal flak & missile-pod bruiser with twin rotary autocannons. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9` (`B-017` cel pass) |
| `ms_syndicate_bloodhound_06` | **RS-B06 Bloodhound** | Tread | Low-slung treaded salvage hunter with harpoon tether & plasma cutter. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9` (`B-017` cel pass; **TIER 0 (`B-012`):** `spr_wpn_rsc_harpoon_winch` 10px MS-Paint vector queued) |
| `ms_syndicate_scrapper_01` | **RS-V03 Vandal Scrapper** | Biped | Welded industrial salvage-loader combat rig; cage rollbar, hydraulic crusher claw & 105mm drum gun. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9` (`B-017` cel pass) |
| `ms_syndicate_marauder_02` | **RS-M02 Marauder Brawler** | Biped | Heavy melee junk-knight with welded slag-plate pauldrons, serrated heat cleaver & furnace exhausts. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9` (`B-017` cel pass) |
| `ms_syndicate_iron_reaver_09` | **RS-R09 Iron Reaver** | Tread | Cartel treaded dreadnought boss rig; quad weapon mounts, armored ramming prow & slag-furnace core. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9` (`B-017` cel pass) |

### E. Apex Zaibatsu (`faction_d`)
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_zaibatsu_kamaitachi_03` | **ZX-K03 Kamaitachi** | Biped | Agile obsidian/cyber-teal/neon-cyan cyber-ninja frame; twin high-frequency monoblades. | Full `W3-E` 4f `_fire_plasma` / `_attack_blade` / `_hit_kinetic` + `_boost`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_zaibatsu_ronin_04` | **ZX-R04 Ronin Master** | Biped | Original lamellar carbon cyber-samurai with tactical sensor fin crest, katana & rail-carbine. | Full `W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_zaibatsu_kage_07` | **ZX-K07 Kage** | Biped | Obsidian/cyber-teal stealth optical-camo assassin with glowing cyan visor slit & silenced rail-rifle. | Full `W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_zaibatsu_tessen_09` | **ZX-T09 Tessen** | Biped | Obsidian/cyber-teal/neon-cyan EW & sub-drone commander suit with holographic fan-shaped sensor array. | Full `W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |
| `ms_zaibatsu_muramasa_03` | **ZX-M03 Muramasa** | Biped | Original obsidian/cyber-teal stealth-recon cyber-duelist; glowing neon-cyan T-visor, High-Frequency Plasma Nodachi & Corporate Rail-Carbine. | `W3-E` 4f `_fire_plasma` / `_attack_blade` / `_hit_kinetic`, Gate 5 red V-fin replaced (`B-017` cel pass; **TIER 0 BROKEN (`B-012`):** `spr_ms_muramasa_sprint` tiny dark mismatched sprite queued) |
| `ms_zaibatsu_takahashi_custom` | **Muramasa Shadow (Takahashi Custom)** | Biped | Renzo Takahashi's 100% original obsidian/gold/neon-cyan executive custom; angular cyber-sensor cowl & twin tachyon sabers. | Full `W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` Okawara cel pass) |

### F. Martian Redoubt / Tharsis Machine Consensus (`faction_martian` / `faction_f`) & Hephaestus Avatar
| DB ID | Unit Name | Drive | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_martian_seeker_01` (`martian_seeker`) | **THS-01 Cryo-Seeker** (`Martian Seeker`) | Biped | 100% original Martian deep-crimson/dark-iron/copper subterranean cryo-skirmisher facing 3/4 front-right; glowing red logic-eye optic, cryo-radiator vents, Type-09 magnetic rail-carbine & sub-zero cryo-blade. | M4 4f `_fire` / `_attack_melee` / `_hit_kinetic` (`B-016` Okawara cel pass; **missing dedicated `spr_ms_martian_seeker_back_idle` queued in `B-016`**) |
| `spr_ms_hephaestus_avatar*` | **USN-X Hephaestus Avatar** | Biped / Boss | Industrial pre-war Directorate mobile-forge guardian unit (`Ares-V / GHA-00` lineage). | **TIER 0 BROKEN (`B-012`):** `spr_ms_hephaestus_avatar` & `_back_idle` have torn/corrupted frames and heavy fringes queued for 1979 Cel-Anime redraw |

### F2. Priority 4 (M4) + Wave 3 Multi-Frame Combat Attack Strip Suite (`3` PMC + `24` Faction/Martian Suits)
All 7 core flagship/PMC units (Priority 4 `2f5490b`) and all 20 Era 1–4 rival Mobile Suits (Wave 3 `W3-B`..`W3-E`) feature 4-frame (`640×160`, anchor `(80, 145)`, `origin=9`) combat action strips (`10.0–12.0` FPS for `_fire*` / `_attack_*`, `10.0` FPS for `_hit_kinetic`), with measured Frame 1 barrel sockets in `scr_get_mech_barrel_socket()` and `scr_ms_db_get_unit_sprite()` wiring (`378` total registered sprites):
* **PMC Aegis Visor (`pmc_aegis_visor`):** `spr_ms_pmc_aegis_visor_fire_rifle`, `spr_ms_pmc_aegis_visor_attack_melee`, `spr_ms_pmc_aegis_visor_hit_kinetic` *(tier 0 legacy `_boost`, `_destroyed` queued in `B-012`/`B-016`)*
* **PMC Colossus Forge (`pmc_colossus_forge`):** `spr_ms_pmc_colossus_forge_fire_rifle`, `spr_ms_pmc_colossus_forge_attack_melee`, `spr_ms_pmc_colossus_forge_hit_kinetic` *(tier 0 legacy `_boost`, `_destroyed` queued in `B-012`/`B-016`)*
* **PMC Stratos Vector (`pmc_stratos_vector`):** `spr_ms_pmc_stratos_vector_fire_rifle`, `spr_ms_pmc_stratos_vector_attack_melee`, `spr_ms_pmc_stratos_vector_hit_kinetic` *(tier 0 legacy `_boost`, `_destroyed` queued in `B-012`/`B-016`)*
* **TH-C02 Centurion (`ms_terran_centurion_02`):** `spr_ms_centurion_fire_chaingun` *(4f rotating rotary barrel + cooling spin-down, tower shield braced low)*, `spr_ms_centurion_attack_melee`, `spr_ms_centurion_hit_kinetic` *(tier 0 legacy `_boost`, `_idle_damaged` queued in `B-012`)*
* **OC-A01 Aether Striker (`ms_colony_aether_01`):** `spr_ms_aether_fire_beam`, `spr_ms_aether_attack_saber`, `spr_ms_aether_hit_kinetic`
* **RS-H12 Hyena (`ms_syndicate_hyena_12`):** `spr_ms_hyena_fire_flak`, `spr_ms_hyena_attack_claw`, `spr_ms_hyena_hit_kinetic` *(tier 0 Zaku `hyena_walk` queued in `B-012`)*
* **THS-01 Cryo-Seeker / Martian Seeker (`ms_martian_seeker_01`):** `spr_ms_martian_seeker_fire`, `spr_ms_martian_seeker_attack_melee`, `spr_ms_martian_seeker_hit_kinetic` *(missing `spr_ms_martian_seeker_back_idle` queued in `B-016`)*

### G. Conventional Era-0 Support Vehicles, Infantry Squads & Top-Down Tactical Tokens
* **Era-0 Vehicle Sprite Parity (`12/12` `_idle` + `12/12` `_fire` + `12/12` `_back_idle`):**
  * **Terran:** `T-720 Mammoth Tank` (`spr_veh_terran_tank_*`), `UH-44 Skyhammer Gunship` (`spr_veh_terran_skyhammer_*`), `A-14 Sabre Strike Jet` (`spr_veh_terran_sabre_*`)
  * **Colony:** `K-4 Stiletto Skimmer` (`spr_veh_colony_stiletto_*`), `V-88 Valkyrie / Hovertank` (`spr_veh_colony_hovertank_*`), `S-10 Dart Hypersonic Interceptor` (`spr_veh_colony_dart_*`)
  * **Syndicate:** `SCR-T01 Rustfang Technical` (`spr_veh_syndicate_technical_*`), `H-09 Buzzsaw Chopper` (`spr_veh_syndicate_chopper_*`), `Scrap Bomber` (`spr_veh_syndicate_bomber_*`)
  * **Zaibatsu:** `Cyber-Tank` (`spr_veh_zaibatsu_tank_*`), `Security Tilt-Rotor VTOL` (`spr_veh_zaibatsu_rotor_*`), `Interceptor Drone UCAV` (`spr_veh_zaibatsu_drone_jet_*`)
  * **TIER 0 BROKEN (`B-012` / `B-017`):** `spr_veh_wreckage_plane`, `spr_veh_wreckage_tank` (crude 10px MS-Paint programmer shapes), `spr_mini_veh_dropship`, `spr_mini_veh_heavy_tank` (opaque grey box backgrounds + cropped `"CONCEPTUAL..."` strip).
* **Faction Infantry Squads (`B-005` + Tier 0 `B-012`):**
  * `spr_inf_{terran,colony,syndicate,zaibatsu}_squad_idle` upgraded to `160×160` (`B-005`).
  * **TIER 0 BROKEN (`B-012`):** All 12 `spr_inf_{terran,colony,syndicate,zaibatsu}_squad_{fire,defeat,back_idle}` strips are tiny 20px programmer-art stick squads clashing with `B-005` `_idle` squads.
* **Top-Down Tactical Hex Tokens (`28/28` `spr_tok_*`):** `48×48` RGBA sprites with normalized `origin=9 (24, 24)` (`B-018` Okawara cel palette sync).

### H. Backgrounds, Locations & Tier 0 Overhaul Queue (Nakamura / Kobayashi Gouache)
* **Location Backdrops (`spr_loc_*`):**
  * **TIER 0 BROKEN P0 (`B-015`):** `spr_loc_colony_cylinder` (`640×360`) has a stark vertical collage seam down the center (`lr_seam=58.6`) — requires full Nakamura/Kobayashi O'Neill interior gouache painting.
  * **Gouache Overhaul (`B-015`):** `spr_loc_{luna_city,space_citadel,hangar_bay,war_room,earth_granite,mars_redoubt}` — warm tungsten steel girders, analog CRT telemetry consoles, painted skies/horizons (compatible with `docs/77` Outer-Ring Hangar & Bay 0 framing).
* **Strategic Maps & Deck (`spr_bg_warmap_deck`, `spr_map_*`, `spr_space_sector_map`):**
  * `spr_map_{earth_global,earth_theater,space_theater,mars_theater}` (`1376×768`, `origin=0`), `spr_space_sector_map` (`1376×768`, `origin=0`), `spr_bg_warmap_deck` (`683×384`, `origin=0`) — muted analog gouache tactical cartography & CRT naval plotting boards (`B-015`).
* **5-Theater Tactical Arenas & Duel Stages (`spr_bg_arena_*`, `spr_bg_duel_*`):**
  * `spr_bg_arena_{earth_badlands,coastal_water,deep_space,mars_slag,hephaestus_hull}` (`683×384`, `origin=0`, **mean RGB `<= 55.0`**).
  * `spr_bg_duel_{earth_badlands,coastal_water,deep_space,mars_slag,hephaestus_hull}` (`683×384`, `origin=0`, **sky `y=0..195` mean RGB `<= 65.0`**, **ground `y=205..384` mean RGB `<= 60.0`**).
  * All 10 theater backdrops queued in `B-015` for hand-painted Nakamura/Kobayashi dry-brush gouache clouds, slag calderas, tungsten hull girders, and Prussian-blue hand-stippled space horizons.

---

## 4. Master Character Godprint & 1979 Cel-Anime Portrait Roster (207 Total Cast)

### A. Faction Character Dress Codes & Yasuhiko / Mikimoto Portrait Standard
All portraits follow **Yoshikazu Yasuhiko (1979 *Mobile Suit Gundam*, *Crusher Joe*)** and **Haruhiko Mikimoto (*Macross* 1982)**: warm hand-inked charcoal/sepia outlines (`#1C181A`), expressive late-70s anime facial geometry, feathered hair locks, clean **2-tone cel shading** (zero painterly skin pores, zero photorealism, zero 2020s glossy airbrushing), over muted analog gouache cockpit/bridge backdrops (`#12161F`–`#1E242E` with warm amber CRT gauges; **NO** modern neon-cyan grids).
* **Terran Coalition:** Double-breasted navy/olive 70s/80s space-opera officer tunics, brass epaulettes, gold collar braid, utilitarian white/navy normal suits.
* **Outer Colony League:** High-collar aristocratic space-noble dress uniforms, gold piping, crimson/azure capes & ascots, sleek zero-G normal suits, silver/crimson half-masks & polarized visors for Aces.
* **Rim-Syndicate Cartel:** Weathered mercenary flight jackets over armored vests, hazard-amber patches, eyepatches, bandanas, cheek scars, battered analog comms headsets.
* **Apex Zaibatsu:** Sterile obsidian/teal corporate coats with subtle circuit piping, sleek analog-era neural headsets, glowing cyan tachyon monocles/optics.
* **Iron Ridge PMC:** Dark slate/gunmetal mercenary flight harnesses with warm amber tactical collars and lived-in pilot gear.

### B. Priority Tier 3–4 Named Leaders & Aces Portrait Matrix
| Character ID | Name & Callsign | Faction | Role / Visual Hook (1979 Yasuhiko / Mikimoto Style) | Portrait Asset & Overhaul Wave |
|---|---|---|---|---|
| `char_terran_vance` | **General Deborah Vance** `[Iron Matron]` | Terran | Stern silver-haired Federation Supreme Director, navy dress tunic, brass epaulettes. | `spr_portrait_vance` — Wave 2 harmonization (`B-014`) |
| `pilot_terran_cole` | **Sgt. Sarah / Lt. Marcus Cole** `[Breaker]` | Terran / PMC | Grounded veteran trooper in olive flight harness & analog comms collar. | `spr_portrait_cole` — **Wave 1 P0 (`B-013`: convert 12f painterly -> Yasuhiko cel)** |
| `char_terran_briggs` | **General Gregory Briggs** `[Iron Bastion]` | Terran | Broad-shouldered bearded Federation general, steel-blue eyes, gold rank braid. | `spr_portrait_briggs` — Wave 2 harmonization (`B-014`) |
| `char_colony_cassian` | **Fleet Cmdr. Cassian Vane** `[Silver Falcon]` | Colony | Noble silver-haired Colony Marshal, azure/gold high-collar coat. | `spr_portrait_cassian` — **Wave 1 P0 (`B-013`: convert 12f painterly -> Yasuhiko/Mikimoto cel)** |
| `pilot_colony_sorren` | **Sorren 'Ghost' Lin** `[Ghost of Sol]` | Colony | Quiet Jovian interceptor sniper in sleek zero-G visor suit. | `spr_portrait_sorren` — **Wave 1 P0 (`B-013`: convert 12f painterly -> Yasuhiko/Mikimoto cel)** |
| `pilot_colony_elysium` | **Ace-01 Elysium** `[Elysium]` | Colony | Flowing platinum-blonde masked Ace (silver/crimson half-mask, azure optic slits, crimson cape). | `spr_portrait_elysium` — Wave 2 harmonization (`B-014`) |
| `char_colony_helmut_zhao` | **Admiral Helmut Zhao** `[Starlight Vanguard]` | Colony | Aristocratic veteran space admiral, monocle, crisp white/gold dress coat. | `spr_portrait_zhao` — Wave 2 harmonization (`B-014`) |
| `char_astran_premier_vance` | **Premier Selene Vance-Astraea** `[The Silver Oracle]` | Astraea (`factions_lore.json`) | Fourth-generation Spacenoid diplomat, icy composure, polarized violet ocular visor, silver-white high-collar gown. | `spr_portrait_selene_astran` — **Wave 1 P0 MISSING (`B-013`: create `200×200` Mikimoto/Yasuhiko cel)** |
| `char_astran_ace_lorian` | **Archon Lorian Grey** `[Void Phantom]` | Astraea (`factions_lore.json`) | Liquid-breathing high-G interceptor ace, sleek zero-G pressure collar, piercing cool-blue eyes & feathered silver-ash hair. | `spr_portrait_lorian_astran` — **Wave 1 P0 MISSING (`B-013`: create `200×200` Mikimoto/Yasuhiko cel)** |
| `char_syndicate_cruz` | **Madame Rosalind Cruz** `[Queen of Slag]` | Syndicate | Sharp-eyed smuggling baroness, crimson bandana/coat, industrial gold jewelry. | `spr_portrait_cruz` — **Wave 1 P0 (`B-013`: convert 12f painterly -> Yasuhiko cel)** |
| `pilot_syndicate_nadia` | **Nadia 'Spark' Ortiz** `[Spark]` | Syndicate | Fiery asteroid belt mechanic-pilot with welding goggles & scarred flight vest. | `spr_portrait_nadia` — **Wave 1 P0 (`B-013`: convert 12f painterly -> Yasuhiko cel)** |
| `pilot_syndicate_apex_chimera_dread` | **Captain 'Wreckage' Torval** `[Apex Corsair]` | Syndicate | Rugged scarred merc captain, tousled grey hair, amber-patched jacket, battered analog headset. | `spr_portrait_torval` — Wave 2 harmonization (`B-014`) |
| `pilot_syndicate_jackal` | **Jax 'Jackal' Vance** `[Jackal]` | Syndicate | Smirking renegade brawler with angled eyepatch & hazard-striped leather collar. | `spr_portrait_jackal` — Wave 2 harmonization (`B-014`; wire fix in `plt_syndicate_02`) |
| `char_zaibatsu_renzo` | **Director Renzo Takahashi** `[Executive Zero]` | Zaibatsu | Sleek dark-haired corporate warlord in obsidian/teal cyber-suit. | `spr_portrait_renzo` — **Wave 1 P0 (`B-013`: convert 12f painterly -> Yasuhiko cel)** |
| `pilot_zaibatsu_null07` | **Null-07 (Ren)** `[Neural-Zero]` | Zaibatsu | Pale transhuman test-subject Ace with cranial neural bracket & glowing cyan eyes. | `spr_portrait_null07` — **Wave 1 P0 (`B-013`: convert 12f painterly -> Yasuhiko cel)** |
| `char_zaibatsu_shiro_kuroda` | **Senior Board Member Kuroda** `[Shadow-Board]` | Zaibatsu | Swept-back silver hair, cold smirk, glowing cyan tachyon monocle, dark-teal executive coat. | `spr_portrait_kuroda` — Wave 2 harmonization (`B-014`) |
| `pilot_indep_transhuman_nomad_jin` | **Jin Takahashi-Chen** `[The Hybrid]` | Independent | Wandering dual-heritage cyber-ronin Ace with scarf & cracked neural optic. | `spr_portrait_jin` — Wave 2 harmonization (`B-014`) |
| `char_martian_node0` | **Consensus Node 0-Prime** `[Ares Primus]` | Martian | Holographic crimson/gold quantum AI visage inside an ancient geometric core. | `spr_portrait_node0` — Wave 2 harmonization (`B-014`) |
| `char_martian_arch_vael` | **Arch-Logician Vael-01** `[The High Vector]` | Martian (`factions_lore.json`) | Cyberneticist-hierophant hardwired to Ares Primus; austere crimson/copper collar & crimson optical interface. | `spr_portrait_vael_martian` — **Wave 1 P0 MISSING (`B-013`: create `200×200` Yasuhiko cel)** |
| `char_martian_ace_omega` | **Unit Vector-Omega** `[Cryo-Zero]` | Martian (`factions_lore.json`) | Emotion-severed cyber-synthesized Ace in dark-iron/crimson Martian cryo-flight suit with cold geometric visor. | `spr_portrait_omega_martian` — **Wave 1 P0 MISSING (`B-013`: create `200×200` Yasuhiko cel)** |

> **Note for Wave 2+ Portraits (`B-014`):** `commander_{male,female,silhouette}` and all generic/Tier 1–2 pilots among the 207 cast inherit their faction's 1979 Yasuhiko/Mikimoto cel base portrait + procedural 5-layer scars, cybernetic optics, expressions (`stoic` / `enraged` / `defeated`), and rank pips via `scr_draw_composite_portrait()`.
