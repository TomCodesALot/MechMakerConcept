# Document 67: Master Visual Godprint — Mobile Suits, Backgrounds & Characters
**Version:** 2.1.0 (Unified 1980s Anime + GBA *Super Robot Taisen OG1/OG2* Art Bible — superseding v2.0.0 baseline while preserving all `2.0` / `1979` Visual Law invariants)  
**Visual North Star:** **1979–1985 Golden-Age Real-Robot Cel-Anime + GBA *Super Robot Taisen OG1/OG2*** — **Yoshikazu Yasuhiko & Haruhiko Mikimoto** (Expressive Portraits & Dramatic Ace Cut-Ins) + **Kunio Okawara** (Mobile Suits & Vehicles, 100% Original IP) + **Mitsuki Nakamura & Shichirō Kobayashi** (Hand-Painted Multi-Layered Gouache Backgrounds & Proving Grounds)  
**Purpose:** Single authoritative aesthetic, proportion, shading, staging, alloy-loadout, and Gate 5 IP Originality specification for **all Mobile Suits, Vehicles, Backgrounds, Combat Trials, Portraits, Ace Cut-Ins, and Battle Animations** across all 3 machines (`[Machine-A]`, `[Machine-B]`, `[Machine-C]`).

> **Consolidation Notice:** All visual direction across `docs/33` (Section 4), `docs/48`, `docs/49`, `docs/66`, `docs/72`, `docs/art_team_asset_delivery_report.md`, and `docs/lore_animation_briefs.md` defers to **`docs/67` v2.1.0** as the single source of truth. External raster generation prompts live in [`docs/art_manifests/raster_generation_manifest.md`](./art_manifests/raster_generation_manifest.md).

---

## 1. Unified 1980s Anime + GBA *SRW OG1/OG2* Visual Law (Applies to EVERYTHING)

### 1.1 The Four Locked Visual Pillars

| Pillar | Master Aesthetic Synthesis (1980s Anime + GBA *SRW OG1/OG2*) | Technical & Engine Specification |
|---|---|---|
| **Pillar 1: Character Portraits & Ace Zoom-In Cut-Ins** *(Yoshikazu Yasuhiko 1979 / Haruhiko Mikimoto 1982 + GBA SRW OG1/OG2)* | Warm hand-inked charcoal/sepia outlines (`#1C181A`), expressive late-70s/early-80s anime facial geometry, angular brows, feathered hair locks, and **crisp 2–3 tone GBA *SRW OG1/OG2* cel shading** (zero painterly skin pores, zero photorealism, zero 2020s glossy airbrushing). Vintage 70s/80s space-opera uniforms (high collars, braided gold/brass rank trim, analog comms headsets/visors) over **muted analog gouache cockpit/bridge backdrops** (`#12161F`–`#1E242E` with warm amber CRT gauges; **NO** sterile modern neon-cyan grids). **Ace Cut-Ins (`spr_cutin_<ace_slug>`):** GBA *SRW OG1/OG2* horizontal diagonal slash-framed close-up with fierce brow/visor glare, `ace_livery` diagonal speed-lines, rim lighting, and zero baked text. | **Portraits:** **`200×200` px** pure RGBA PNG (`origin=0 (0,0)`), chest-up 3/4 bust, zero baked borders/text (`scr_draw_composite_portrait()` draws overlays). **Legacy 8 Core Portraits (`vance`, `cole`, `cassian`, `sorren`, `cruz`, `nadia`, `renzo`, `null07`) + `commander_{male,female}` MUST preserve `12 frames @ 8.0 FPS`** (`commander_silhouette` & `node0` = `4 frames`). **Ace Cut-Ins (`spr_cutin_<ace_slug>`):** **`384×128` px** (`origin=0 (0,0)`). |
| **Pillar 2: Mobile Suits & Vehicles** *(Kunio Okawara 1979–1985 Real-Robot + GBA SRW OG1/OG2)* | Stocky, grounded 1979–1983 Real-Robot military proportions (*Gundam* 1979, *Dougram* 1981, *Votoms* 1983, *Layzner* 1985) fused with **GBA *SRW OG1/OG2* compact heroic readability**: `~3.8–4.5` head-height ratio, chunky legible shoulder pauldrons, crisp weapon silhouettes, and recessed glowing visor slits that read cleanly at `1.0x` map and `1.3x` duel scale. **Keyframe Pose Animation Law:** Combat visuals are locked to **crisp, iconic 1980s anime keyframe poses** (`Idle`, `Ground-Charge` / `Flight-Entry`, `Fire/Brace`, `Dynamic Melee/Finisher`, `Hit/Guard`) rather than jittery multi-frame rotoscoped loops — maximizing mechanical punch while guaranteeing clean alignment of alloy-driven armor/silhouette accents and paired weapon loadouts. Crisp 1px hand-inked outlines & panel seams (`#1C181A` charcoal / `#141822` ink-navy), matte 1980s desaturated cel pigments (16–32 tones), clean **2–3 tone flat GBA SRW cel shading** with **`45°` top-left key light**, crisp **hand-painted white cel specular streaks**, **1979 cel starburst muzzle flashes**, and **flat-shaded cotton-cloud smoke puffs**. **MANDATORY Gate 5 IP Originality:** 100% original hard-sci-fi military silhouettes (sloped ERA reactive blocks, riveted steel housings, recessed visors/slits, grounded hydraulic pistons — **ZERO** Gundam V-fin/chest vents/red chin, **ZERO** Zaku dome/snout/spiked pauldrons/power hoses, **ZERO** Eva shoulder pylons). | **`160×160` px** per frame, pure transparent RGBA PNG, **3/4 Front-Right** master facing (`xscale = 1` right, `-1` left), foot anchor at **`origin=9 (80, 145)`**. Horizontal strips (`640×160` px for 4f compatibility, `8.0–12.0` FPS) built around crisp keyframe poses (`Idle`, `Ground-Charge` / `Flight-Entry`, `Fire/Brace`, `Dynamic Melee/Finisher`, `Hit/Guard`) driven by the reusable SRW Duel Choreography Engine (`1.0x -> 1.45x` zoom, speed-lines, 3–5f hit-stop, recoil kickback). **Top-down tokens (`spr_tok_*`):** `48×48` RGBA, `origin=9 (24, 24)`, crisp 1px `#1C181A` outline. |
| **Pillar 3: Combat, Map & Trial Backgrounds** *(Mitsuki Nakamura / Shichirō Kobayashi Gouache + GBA SRW Stage Depth)* | Hand-painted **opaque gouache / poster-color anime backgrounds** layered like GBA *SRW OG1/OG2* battle stages: far horizon (planets, nebulae, jagged ridges, orbital colony rings), mid-ground architectural silhouettes (hangar gantries, shipyard cranes, radar masts, devastated highway pylons, slag smelters), and foreground tactical deck/earth with dry-brush sky gradients, painted cumulus clouds, warm tungsten steel girders, and Prussian-blue stippled space horizons — **zero sterile vector grids, zero photobashed noise**. | **`spr_bg_arena_*`** (`683×384`, `origin=0`): overall mean RGB **`<= 55.0`**. **`spr_bg_duel_*`** (`683×384`, `origin=0`): sky (`y=0..195`) mean RGB **`<= 65.0`**, ground (`y=205..384`) mean RGB **`<= 60.0`**. **`spr_bg_trial_{terran,colony,zaibatsu}`** (`683×384`, `origin=0`, full bbox). **`spr_loc_*`** (`640×360` or `1024×576`, `origin=0`), **`spr_map_*`** (`1376×768`, `origin=0`). |
| **Pillar 4: Staging, Entry Choreography & Trials UI** *(GBA SRW Battle Presentation)* | Dynamic multi-tier battle staging: **Era/Tech-Progression Entry Choreography** (`EARLY_GROUND` stride/dash + cotton dust vs. `ADVANCED_FLIGHT` thruster glide + vernier cones + 3 afterimages), **Dramatic Ace Zoom-In Cut-Ins + Heroic Signature Attack Poses** (`_attack_ace`), and **Proving Ground Combat Trials** (`spr_bg_trial_*`, armored `spr_trial_target_{hulk,drone}`, beveled pixel `spr_snes_trial_stamps` & `spr_snes_faction_crests` with zero tofu/garbled glyphs). | **`spr_trial_target_{hulk,drone}`:** `160×160` 4f, `origin=9 (80, 145)`. **`spr_snes_trial_stamps`:** `84×26` 6f (`0=GRADE S`, `1=GRADE A`, `2=CONDITIONAL`, `3=REJECTED`, `4=MOD II`, `5=TOOLING`). **`spr_snes_faction_crests`:** `64×64` 4f (`0..3=terran/colony/syndicate/zaibatsu`). |

### 1.2 Shared Production, Continuity & Firearm QA Rules
* **Lighting & Shading Law:** Consistent **top-left key light (`45°`)**, clean 2–3 tone cel shadow planes on bottom-right, crisp hand-painted white cel specular streaks along beveled armor plates, gunmetal barrels, and canopies.
* **Palette Discipline:** Slightly desaturated film-warmth cel pigments (16–32 tones per unit/portrait). Reserve bright highlights for CRT amber readouts, visor optics, vernier cores, and 1979 cel starburst beams.
* **Firearm & Limb QA ("Gun Knowledge"):** Real firearm anatomy (`stock -> receiver -> pistol grip & trigger guard -> flush 3D box magazine in magwell -> handguard -> barrel & flash hider`). Weapons NEVER hidden behind shields; shields must be braced low or swung aside cleanly. Every limb physically joined (`pauldron -> bicep -> elbow servo -> forearm -> hand`).
* **Gilded Cage Atmospheric Continuity (`docs/77_gilded_cage_story_and_atmosphere_design_bible.md`):**
  * **Outer-Ring Hangar / Annex Ring vs. Sealed Bay 0 (`GHA-00`):** Industrial Bay 1 gantries and Annex wings (`Officers' Mess`, `Medbay`, `Outer-Ring Brig`) use warm tungsten overhead lamps, oil-stained steel catwalks, and analog CRT monitors (`#12161F`–`#1E242E` + warm amber gauges).
  * **Command Core Frosted Intercom Aesthetic:** All Captain-to-crew/pilot interactions happen behind sealed bulkheads and frosted telemetry glass over encrypted analog audio/video links — never glossy 2020s holographic sci-fi glass.
* **Music Direction (Companion Law):** **Natsume SNES SPC700 Style — Hiroyuki Iwatsuki & Haruo Ohashi** (*Wild Guns*, *Gundam Wing: Endless Duel*): energetic slap/synth bass, gritty SNES rock guitar leads, bright synth-brass stabs, driving arcade-mecha drums (`docs/68`).

---

## 2. DO-NOT-TOUCH Frozen Explosion & Verified Destruction Asset Rule

1. **`sprites/spr_fx_explosion/` (`96×96`, 4 frames, `origin=9 (48, 48)`) is STRICTLY DO-NOT-TOUCH (verify-only).** Its classic cel-animated multi-tone plasma/fireball burst is locked by exact SHA-256 checksums across root, frame, and layer PNGs:
   * `spr_fx_explosion.png` & Frame 0 (`383b8f77-0fbe-4a0b-b959-dac54da80e22.png`): `ab89b608d25ed33ed04c5cffd675ce8e401033e4abee455c70e9f8f2d4c1502c`
   * Frame 1 (`a3a1de33-bb36-48ce-b8a5-6a50041fa4cd.png`): `9bca7e0e51c096a130b8683a0c3fc9b71b4e8a9b5bc9c64e5620e5826e30eb66`
   * Frame 2 (`842854f3-3ce2-46bc-86f0-077c991694f6.png`): `b296fa628b192530674a3cfffed8d713adf3011996e21ed2853b98f58c4e874e`
   * Frame 3 (`5bca6f7c-e0c3-46de-812f-f349dbc9bfc5.png`): `6e0d37b8e3a0f027163e93a98d38e8b3eba5eec77243f67626c2abf691436c8e`
2. **Already-Upgraded (`357ed80` / `B-012` Waves 1–3) `_destroyed` & `_boost` Assets are Locked Preserved:**
   * `spr_ms_pmc_aegis_visor_{boost,destroyed}`, `spr_ms_pmc_colossus_forge_{boost,destroyed}`, `spr_ms_pmc_stratos_vector_{boost,destroyed}`, `spr_ms_ironclad_{fire_rifle,fire_chaingun,fire_missiles,boost,destroyed,idle_damaged,idle_critical}`, `spr_ms_hyena_walk`, `spr_ms_hephaestus_avatar`, and `spr_loc_colony_cylinder` MUST NOT be downgraded or overwritten by procedural filters.
3. **Working-Tree `.yy` Preservation Rule:** Never modify or revert existing `sprites/spr_ms_*/*.yy` metadata files; any in-repo cleanup on `spr_ms_*` edits **PNG files only** (`<name>.png`, `<fid>.png`, `layers/<fid>/<lid>.png` in lockstep).

---

## 3. Faction Color & Silhouette Identity Matrix

*(All pigments adhere to matte 1979–1985 cel-paint warmth; **Gate 5 IP Originality forbids copying copyrighted Gundam/Zaku/Eva parts**.)*

| Faction | Primary Armor / Uniform | Secondary / Trim | Sensor / Visor Glow | Design Philosophy (1979–1983 Real-Robot + GBA SRW Doctrine) |
|---|---|---|---|---|
| **Iron Ridge PMC (Player)** | Gunmetal Slate `#4A5668` / Olive `#55664C` | Tactical Amber `#E8A838` | Cyan `#00E5FF` | Pragmatic mercenary prototypes (grounded Wanzer/military hardware — differentiated via 10+ Crucible Alloys & 4 Quality Tiers). |
| **Terran Coalition (`faction_a`)** | Olive Drab `#5C6648` / Fed Navy `#2A3B54` | Brass Gold `#D8A842` / Gunmetal `#3B424C` | Amber `#FFB830` | Heavy industrial armor (blocky sloped ERA plates, NATO tank-turret visors, tower shields, 120mm ballistic ordnance). |
| **Outer Colony League (`faction_b`)** | Pearl White `#E4ECF5` / Royal Azure `#284B8C` | Gold Piping `#F0C448` / Crimson `#C83238` | Azure `#40D8FF` | Aristocratic Space-Noble interceptors (sleek angular wing binders, sensor cowls, verniers, beam lances — zero V-fins). |
| **Rim-Syndicate Cartel (`faction_c`)** | Rust Ochre `#8C4B28` / Scrap Charcoal `#3A3532` | Hazard Yellow `#F0B028` / Black Stripes | Fiery Orange `#FF6A20` | Asteroid reaver brawlers (asymmetric welded steel rollcages, rotary vulcans, harpoons, industrial jaws — zero Zaku domes/snouts/hoses). |
| **Apex Zaibatsu (`faction_d`)** | Obsidian `#1D2430` / Cyber Teal `#1E5C64` | Chrome Silver `#B8C8D8` | Neon Cyan `#00F5E8` | Corporate cyber-samurai (lamellar carbon armor, angular sensor crests, monoblades, railguns, neural optics). |
| **Martian Redoubt (`faction_martian` / `faction_f`)** | Deep Crimson `#7A1F28` / Dark Iron `#26242A` | Burnished Copper `#C87840` | Red `#FF2838` | Ancient AI logic-fortress guardians (monolithic angular silhouettes, cryo-radiators, heavy magnetic rail/beam emitters). |

---

## 4. Alloy-Driven Player Mobile Suit Visual Traits & Weapon Loadout Matrix

Every custom player Mobile Suit built across the **5 PMC Chassis Lineages** (`1. pmc_aegis_visor`, `2. pmc_colossus_forge`, `3. pmc_stratos_vector`, `4. GHA-07 Ironclad / custom_biped`, `5. Custom Modular [hover / tread / aero]`) derives **structural visual traits, surface wear, modular armor accents, and recommended paired weapon loadouts** beyond simple color swaps from the forged Crucible Alloy (`alloy_catalog` in `obj_GameManager/Create_0.gml` & `scr_alloy_discovery_codex.gml`) and Quality Tier (`C`, `B`, `A`, `S`).

### 4.1 Complete 10 Core Crucible Alloys + 3 Codex Variants Visual & Loadout Matrix

| # | Alloy ID (`alloy_catalog`) | Matte Cel Palette & Surface Wear | Distinct Armor / Silhouette & Modular Accents (Beyond Color Swap) | Paired Alloy-Appropriate Weapon Loadout (`obj_GameManager` / `obj_DebugManager` IDs) |
|---|---|---|---|---|
| 1 | `alloy_vanguard_comp` | Gunmetal Slate `#7387A0` / Olive Primer `#6E9173`, chipped edge wear | Chamfered bolted ERA torso blocks, standard square modular hardpoints, dual tow-shackles | `wp_starter_mg_90` (90mm Machine Gun) + `wp_heat_hawk` + `sld_ballistic_buckler` |
| 2 | `alloy_scrapper_slag` | Oxidized Rust `#8C5F46` / Weld-Dark `#3A322E`, scorched weld beads & slag pitting | Asymmetric welded roll-cage bars, exposed hydraulic hoses, bolted scrap-iron shoulder rams | `wp_hydra_rockets` / `wp_starter_mg_90` + `wp_vibro_blade` + bolted mantlet plate |
| 3 | `alloy_aerosteel_flux` | Pearl Ice-Silver `#A5D2EB` / Pale Slate, clean anodized panel seams | Swept aerodynamic shoulder cowls, recessed intake louvers, twin micro-vernier knee fins | `wp_beam_carbine` / `wp_beam_rifle_type6a` + `wp_vibro_blade` + `sld_em_deflector` |
| 4 | `alloy_hyperion_matrix` | Cobalt Tokamak Blue `#50AFEB` / Deep Navy `#1D2C44`, subtle capacitor glow lines | Dorsal plasma cooling fins, dual shoulder capacitor drums, recessed cyan sensor visor | `wp_beam_02` (Particle Pulse Rifle) + `wp_beam_saber_cherenkov` + `sld_em_deflector` (capacitor) |
| 5 | `alloy_adamantine_carbide` | Cast-Iron Charcoal `#5F6978` / Hazard Amber `#E8A838`, heavy bevel scuffing | Thick sloped glacis collar, flanged hexagonal pauldrons, reinforced ankle ground-spades | `wp_heavy_autocannon` / `wp_vulcan_01` (120mm) + `wp_thermal_gladius` + `sld_composite_tower` |
| 6 | `alloy_chobham_reactive` | Desert Khaki-Olive `#9B8C5F` / Dark Steel `#323840`, dusty field abrasion | Layered stepped ERA explosive-reactive brick tiles on chest, skirts & forearm shield | `wp_kinetic_rifle` (120mm Battle Rifle) + `wp_heat_hawk` + `sld_composite_tower` (ERA-tiled) |
| 7 | `alloy_carbon_nanoweave` | Matte Stealth Graphite `#373C48` / Cyan Slit `#00E5FF`, low-sheen matte weave | Faceted radar-absorbent angular shoulder fairings, low-profile chinless visor cowl, shrouded joints | `wp_chaff_flare` + `wp_beam_carbine` (suppressed) + `wp_vibro_blade` (blackened) |
| 8 | `alloy_solar_crimson` | Crimson Oxide `#D24641` / Brass `#D8A842`, thermal heat-tint around vents | Flared dorsal heat-exhaust stacks, spiked breach-ram pauldrons, heavy recoil brace clamps | `wp_rail_03` / `wp_railgun_90` + `wp_thermal_gladius` + `sld_fortress_barrier` |
| 9 | `alloy_depleted_actinide` | Uranium Olive `#78AF4B` / Lead Grey `#3A4046`, radiation hazard stencil | Massive double-thick chest blast shield, bulky counterweighted forearm mounts, armored cowl | `wp_antiship_torpedo` / `wp_heavy_autocannon` + `wp_heat_hawk` (heavy) + `sld_fortress_barrier` |
| 10 | `alloy_tachyon_superalloy` | Prismatic Violet-Indigo `#A573F5` / Pearl `#E4ECF5`, crisp white cel streaks | Multi-vane wing/shoulder emitter pylons (original swept geometry, zero V-fins/Eva), glowing phase slits | `wp_tachyon_05` / `wp_tachyon_lance` + `wp_beam_saber_cherenkov` + `sld_fortress_barrier` (phase) |
| +11 | `alloy_reactive_damascus` *(Codex)* | Layered Crimson-Steel `#B94B55` wave-grain trim | Rippled laminated breastplate & scalloped reactive flank skirts | `wp_micro_missile_swarm` + `wp_thermal_gladius` + `sld_composite_tower` |
| +12 | `alloy_lunar_aerogel` *(Codex)* | Frost White-Blue `#DCEBFA` / Titanium `#64748B` | Skeletonized weight-saved pauldrons, perforated cooling struts, ultra-slim thruster pods | `wp_beam_carbine` + `wp_vibro_blade` + `sld_em_deflector` |
| +13 | `alloy_sol_ferrite` *(Codex)* | Burnished Amber-Gold `#EBB941` / Obsidian `#262A34` | Magnetic accelerator rails along forearms & dorsal capacitor spine | `wp_sol_04` (Hyper-Railgun) + `wp_beam_saber_cherenkov` + `sld_fortress_barrier` |

### 4.2 Quality Tier Visual Escalation (4 Tiers Across All 5 PMC Chassis)
* **Tier C (`Industrial`, 1.00x):** Raw matte primer coat, visible weld seams, unaccented visor, standard stenciled unit number.
* **Tier B (`Mil-Spec`, 1.10x):** Clean two-tone GBA SRW cel coat, faction/PMC shoulder stencil, reinforced knee & shoulder trim accent.
* **Tier A (`Ace Custom`, 1.20x):** High-contrast commander shoulder stripe, luminous visor flare, bespoke weapon muzzle/emitter shroud.
* **Tier S (`Masterwork`, 1.35x):** Metallic gold/cyan specular trim, precision dorsal sensor fin / twin stabilizer accent, bespoke Ace aura crest (`[ACE CUSTOM]` compatible).

---

## 5. Battle Staging: Ace Zoom-In Cut-Ins, Signature Poses & Era-Tiered Entry Choreography

### 5.1 Keyframe Pose Law, Dramatic Ace Zoom-In Cut-Ins & SRW Duel Choreography Engine (`GBA SRW OG1/OG2`)
* **Keyframe Pose Animation Philosophy (Core Combat Law — Ref: GBA *SRW OG1* *Alteisen vs R-1* / Kyosuke Route Ep. 1):**
  * **Reference Benchmark:** `youtube.com/watch?v=oFA0RrQVImU` (*Alteisen vs R-1*) and `youtube.com/watch?v=0_PjBxeBV1g` (*SRW OG1* Kyosuke Ep. 1). Never render duels as a wide static two-shot where units stand parked on opposite sides and flash red.
  * **Shot-Reverse-Shot 4-Beat Duel Camera (`obj_BattleManager`):** (1) **Attacker Close-Up (`1.35x–1.45x` zoom)** with speed-lines as attacker fires or lunges off-edge; (2) **Projectile/Dash Tracking Pan** across the gouache stage; (3) **Defender Reaction Close-Up (`1.35x–1.45x` zoom)** snapping to **`_guard`** (shield raised + `35°–65°` angled bullet deflection tracers/sparks), **`_evade`** (vernier sidestep + afterimages), or **`_hit_kinetic`** (`3–5f` hit-stop + white flash + knockback); (4) **Counter Reverse Shot** mirroring Beats 1–3.
  * Rather than jittery multi-frame rotoscoped loops, all mecha duel animations lock onto **crisp, iconic 1980s anime keyframe poses** (stored in engine-compatible `160×160` / `640×160` 4f strips): **`Idle`**, **`Ground-Charge` / `Flight-Entry`**, **`Fire/Brace`**, **`Dynamic Melee/Finisher`**, **`Guard/Block` (`_guard`)**, **`Evade/Sidestep` (`_evade`)**, and **`Hit`**.
  * Holding crisp keyframe silhouettes guarantees **pixel-exact alignment** of alloy-driven armor/silhouette accents (`alloy_*` ERA bricks, dorsal fins, capacitor drums, Quality Tier `C/B/A/S` trim) and paired weapon loadouts (`wp_*` / `sld_*`), while the **SRW Duel Choreography Engine** (`obj_BattleManager`) supplies kinetic punch via GML easing curves, `1.0x -> 1.45x` dramatic camera zoom-in, diagonal anime speed-line overlays, `3–5` frame impact hit-stop, and recoil kickback.
* **Ace Zoom-In Cut-Ins (`spr_cutin_<ace_slug>`, `384×128`, `origin=0`, pure RGBA, zero baked text):**
  * **Rival / Ace / Boss / Twin-Attack Only:** Regular grunt clashes stay fast and portrait-free; `obj_BattleManager.draw_srw_cutin_banner()` fires only on Rival / Named Ace / Boss / `ace_active_skill` / `DOUBLE_TURN_OVERDRIVE` / `TWIN_ATTACK` climaxes alongside the `1.0x -> 1.45x` duel camera zoom-in pulse.
  * Composition: Horizontal diagonal slash-framed close-up of the Ace's eyes/visor and upper collar/hair (`384×128`), `45°` key light, dramatic rim highlight across helmet/hair, and dynamic diagonal speed-lines tinted in the Ace's `ace_livery.visor_hex` / `primary_hex`. Zero baked lettering (UI banner draws clean callsign & quote).
* **Heroic Signature Attack Poses (`_attack_ace` / `_fire_signature`, `640×160` 4f, `origin=9 (80, 145)`):**
  * Dynamic GBA *SRW OG1/OG2* `Dynamic Melee/Finisher` keyframe stances with exaggerated foreshortening within the `160×160` cell: low-angle railgun shoulder lock with deployed ankle stabilizer spades, dual-saber cross-draw dash slash, or reactor overdrive vent flare with 1979 cel starbursts.

### 5.2 Era & Tech-Progression Battle Entry Choreography (`obj_BattleManager`)
Every combat unit entering the 2D Duel Stage is assigned a deterministic entry profile (`resolve_unit_entry_choreography(_u)`):

1. **Tier I — Ground Charge-In (`EARLY_GROUND` — Era 0–1 & Heavy Ground/Tread Units):**
   * **Unit Roster:** `pmc_aegis_visor` (Base/Era 1), `pmc_colossus_forge`, `ms_terran_ironclad_07`, `ms_terran_centurion_02`, `ms_terran_trenchcoat_09`, `ms_terran_ballista_04`, `ms_terran_siegebreaker_01`, `ms_syndicate_hyena_12`, `ms_syndicate_gorgon_04`, `ms_syndicate_marauder_02`, `ms_syndicate_scrapper_01`, `ms_syndicate_iron_reaver_09`, `ms_syndicate_bloodhound_06`, `ms_martian_seeker_01`, and ground `veh_*` tanks/technicals (`veh_terran_mammoth`, `veh_syndicate_technical`, etc.) + all `inf_*` squads.
   * **Choreography:** Enters from off-stage (`x = -120` attacker / `gw + 120` defender) via heavy 2–4 frame **striding dash / tread lunge** leaning forward (`+6°`), kicking up 1980s flat-shaded cotton dust puffs and ground-skid sparks at `(80, 145)`, then plants boots (`screen_shake = 4.0`, heavy hydraulic `snd_mech_step` thud) before raising weapon to fire.
2. **Tier II — Thruster Flight-In / Vernier Glide-In (`ADVANCED_FLIGHT` — Era 2+ High-Mobility, Aero, Hover & Exotic-Alloy Units):**
   * **Unit Roster:** `pmc_stratos_vector`, Era 2+ upgraded PMC variants equipped with `prop_vernier_space` / `prop_hydro_jet` or `alloy_aerosteel_flux` / `alloy_hyperion_matrix` / `alloy_tachyon_superalloy` / `alloy_lunar_aerogel`, `ms_colony_aether_01`, `ms_colony_kepler_02`, `ms_colony_sylph_01`, `ms_colony_oberon_08`, `ms_colony_chronos_01`, `ms_colony_cassian_custom`, `ms_zaibatsu_kamaitachi_03`, `ms_zaibatsu_muramasa_03`, `ms_zaibatsu_takahashi_custom`, `ms_zaibatsu_kage_07`, `ms_zaibatsu_ronin_04`, `ms_zaibatsu_tessen_09`, `ms_terran_titan_04`, and air/hover `veh_*` craft (`veh_terran_skyhammer`, `veh_terran_sabre`, `veh_colony_*`, `veh_syndicate_chopper`, `veh_syndicate_bomber`, `veh_zaibatsu_*`).
   * **Choreography:** Enters airborne (`y_offset = -55 -> 0` or level glide) with twin GBA SRW cyan/amber vernier exhaust cones + **3 translucent motion afterimages** (`alpha 0.32 -> 0.14`), executes a crisp reverse-thruster braking flare (`snd_mech_boost`) at the duel mark (`x = 340` / `1026`), and settles cleanly onto ground contact shadow or hover cushion to attack.

---

## 6. Master Mobile Suit & Vehicle Godprint Catalog

### A. Player PMC Curated Foundry Lineages & Core Roster
| ID / Sprite | Designation | Archetype | Visual Silhouette & Signature Kit | 1980s Cel + GBA SRW Overhaul Status |
|---|---|---|---|---|
| `spr_ms_pmc_aegis_visor` | **Aegis Visor** | Balanced Mainstay | 100% original olive/gunmetal-slate Wanzer; panoramic tactical amber-gold visor, boxy chamfered shoulder hardpoints, hex-ceramic armor (zero GM/Gundam chest vents or antenna), Type-90 90mm battle rifle + left-forearm ballistic buckler + Type-1 Tactical Heat Axe. | `idle` + 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic` / `_hit` (`B-007`), `_boost` & `_destroyed` (`357ed80` / `B-012` Waves 1–3). Entry: `EARLY_GROUND` (or `ADVANCED_FLIGHT` w/ Era 2+ verniers). |
| `spr_ms_pmc_colossus_forge` | **Colossus Forge** | Heavy Assault | 100% original cast-iron industrial dreadnought brawler; broad shoulders, sloped wedge blast-hood w/ amber 3-lens cluster, twin rear exhaust stacks, hydraulic pistons & heavy stomper boots (zero GM/Gundam/Zaku cues), Heavy 120mm Forge Autocannon + Fortress Plate buckler + Thermal Breaker Cleaver. | `idle` + 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic` / `_hit` (`B-008`), `_boost` & `_destroyed` (`357ed80` / `B-012` Waves 1–3). Entry: `EARLY_GROUND`. |
| `spr_ms_pmc_stratos_vector` | **Stratos Vector** | High-Speed Interceptor | Grounded conventional aerospace skirmisher; swept twin-fin vernier backpack, tapered aerodynamic shins, low-profile dorsal sensor crest (zero V-fin), beam carbine & plasma saber. | `idle` + 4f `_fire_rifle` / `_attack_melee` / `_hit_kinetic` / `_hit` (`B-009`), `_boost` & `_destroyed` (`357ed80` / `B-012` Waves 1–3). Entry: `ADVANCED_FLIGHT`. |
| `spr_ms_ironclad_idle` | **GHA-07 Ironclad** | Terran Armored Shock Trooper (100% Original IP) | Low-profile angular NATO tank-turret head with glowing amber-gold visor & whip antenna, riveted ERA chest armor, symmetrical chamfered pauldrons with lift-rings, olive-drab armor, 120mm box-fed assault autocannon. | `idle`, `attack_melee`, `hit_{kinetic,energy,melee,rocket,crippled}` (`B-011`) + 7 `357ed80` `B-012` strips (`_fire_rifle`, `_fire_chaingun`, `_fire_missiles`, `_boost`, `_destroyed`, `_idle_damaged`, `_idle_critical`). **QUEUED (`B-012`/`B-017` manifest):** 12 legacy `_crippled`/`_damage_*`/`_hit_{armless,left_arm_off,right_arm_off}` limb-loss overlays. |
| `spr_ms_centurion_idle` | **TH-C02 Centurion** | Shock Breacher | Spartan/Roman shock-assault trooper; angular crested sensor visor, rotary chain vulcan, thermal gladius & tower shield braced low. | `idle` + M4 4f `_fire_chaingun` / `_attack_melee` / `_hit_kinetic`. **M3 PNG cleanup:** `spr_ms_centurion_{idle_damaged,boost,destroyed}`; full manifest redraw queued (`B-012`). |
| `spr_veh_*` (`12` vehicles) | **Era-0 Vehicle Fleet** | Support Armor / Air | Terran (`mammoth`, `skyhammer`, `sabre`), Colony (`stiletto`, `gunship`, `dart`), Syndicate (`technical`, `chopper`, `bomber`), Zaibatsu (`kurogane`, `rotor`, `drone_jet`). | `12/12` `_idle` + `_fire` + `_back_idle` (`160×160`, `origin=9`). **M3 in-repo upgrade:** `spr_veh_wreckage_{plane,tank}`. |

### B. Terran Coalition (`faction_a`)
| DB ID | Unit Name | Drive / Entry | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_terran_ironclad_07` | **GHA-07 Ironclad** | Biped / `EARLY_GROUND` | Workhorse olive NATO-turret Wanzer; 120mm battle rifle + heat axe/mace. | Core 10 strips unified (`B-011` + `357ed80`); 12 legacy `damage_*`/`hit_*_arm_off`/`crippled*` overlays queued in manifest (`B-012`). |
| `ms_terran_centurion_02` | **TH-C02 Centurion** | Biped / `EARLY_GROUND` | Roman/Spartan shock-assault trooper; rotary chain vulcan, thermal gladius & braced tower shield. | M4 4f `_fire_chaingun` / `_attack_melee` / `_hit_kinetic`; M3 PNG halo/shadow cleanup on `_idle_damaged`/`_boost`/`_destroyed` + manifest redraw (`B-012`). |
| `ms_terran_ballista_04` | **TH-M04 Ballista** | Tread / `EARLY_GROUND` | Tank-tread artillery mobile suit; twin 180mm recoil howitzers & ERA armored sensor hood (`B-010`). | Full `W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`B-017` GBA SRW cel pass). |
| `ms_terran_trenchcoat_09` | **TH-T09 Trenchcoat** | Biped / `EARLY_GROUND` | Olive/navy ERA-skirted riot-shield breacher; matte gunmetal combat shotgun & ballistic mantlet. | Full `W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_terran_siegebreaker_01` | **TH-S01 Siegebreaker** | Tread / `EARLY_GROUND` | Superheavy treaded bunker-buster fortress with NATO slab-turret visor head, twin 280mm siege railguns & hydraulic ground spades. | Full `W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_terran_titan_04` | **TH-X04 Titan Prime** | Biped / `ADVANCED_FLIGHT` | 100% original Terran command dreadnought; sloped ERA torso, recessed twin-optic visor & swept telemetry fin, twin shoulder railcannons. | Full `W3-B` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |

### C. Outer Colony League (`faction_b`)
| DB ID | Unit Name | Drive / Entry | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_colony_aether_01` | **OC-A01 Aether Striker** | Aero / `ADVANCED_FLIGHT` | Sleek pearl-white/azure zero-G interceptor with dual swept vernier binders & beam carbine. | M4 4f `_fire_beam` / `_attack_saber` / `_hit_kinetic`. **QUEUED (`B-012` / Gate 5 manifest):** `spr_ms_custom_aero_striker_{idle,back_idle}` legacy V-fin + `spr_ms_aether_idle` & `spr_tok_aether` (remove Gundam chin + yellow chest vents + V-crest horns). *(Note: `spr_tok_ironclad` updated in-repo to `B-011` NATO Wanzer.)* |
| `ms_colony_kepler_02` | **OC-K02 Kepler** | Hover / `ADVANCED_FLIGHT` | Long-range hover-skirt sniper with high-gain sensor dome & spinal capacitor railgun. | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. **QUEUED (`B-012` manifest):** `spr_ms_custom_hover_sniper_{idle,back_idle}` Gate 5 crest/chin fix. |
| `ms_colony_sylph_01` | **AOD-01 Sylph Interceptor** | Aero / `ADVANCED_FLIGHT` | Ultra-light pearl/azure aero-skirmisher; needle beam rifle & vernier thruster pods (`spr_ms_zephyr_*`). | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_colony_oberon_08` | **OC-O08 Oberon** | Biped / `ADVANCED_FLIGHT` | Aristocratic royal guard suit with ornate gold-trimmed mantle-pauldrons & beam lance. | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_colony_chronos_01` | **OC-X04 Chronos Sovereign** | Aero / `ADVANCED_FLIGHT` | 100% original aerospace sovereign; sleek swept dual-canard sensor cowl, multi-fin wing binders & tachyon beam cannon. | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, Gate 5 V-fin replaced, `origin=9`. |
| `ms_colony_cassian_custom` | **Aether Commander (Cassian Custom)** | Aero / `ADVANCED_FLIGHT` | 100% original Colony Ace command interceptor; armored azure visor cowl with swept sensor fins, 4 vector thruster wings & long beam carbine. | Full `W3-C` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |

### D. Rim-Syndicate Cartel (`faction_c`)
| DB ID | Unit Name | Drive / Entry | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_syndicate_hyena_12` | **RS-H12 Hyena** | Biped / `EARLY_GROUND` | Asymmetric rust-ochre/hazard-yellow raider; welded steel rollcage head, recessed amber sensor slit, hazard-striped ERA bumper, scrap vulcan & industrial jaw-claw. | M4 4f `_fire_flak` / `_attack_claw` / `_hit_kinetic` + `357ed80` `spr_ms_hyena_walk` (Gate 5 clean). |
| `ms_syndicate_gorgon_04` | **RS-G04 Gorgon** | Biped / `EARLY_GROUND` | Heavy rust-ochre/charcoal flak & spike-launcher bruiser with twin rotary autocannons. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, 3/4 FRONT-RIGHT, `origin=9`. |
| `ms_syndicate_bloodhound_06` | **RS-B06 Bloodhound** | Tread / `EARLY_GROUND` | Low-slung treaded salvage hunter with harpoon tether & plasma cutter. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9` (`spr_wpn_rsc_harpoon_winch` upgraded in M3). |
| `ms_syndicate_scrapper_01` | **RS-V03 Vandal Scrapper** | Biped / `EARLY_GROUND` | Welded industrial salvage-loader combat rig; cage rollbar, hydraulic crusher claw & 105mm drum gun. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_syndicate_marauder_02` | **RS-M02 Marauder Brawler** | Biped / `EARLY_GROUND` | Heavy melee junk-knight with welded slag-plate pauldrons, serrated heat cleaver & furnace exhausts. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_syndicate_iron_reaver_09` | **RS-R09 Iron Reaver** | Tread / `EARLY_GROUND` | Cartel treaded dreadnought boss rig; quad weapon mounts, armored ramming prow & slag-furnace core. | Full `W3-D` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |

### E. Apex Zaibatsu (`faction_d`)
| DB ID | Unit Name | Drive / Entry | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_zaibatsu_kamaitachi_03` | **ZX-K03 Kamaitachi** | Biped / `ADVANCED_FLIGHT` | Agile obsidian/cyber-teal/neon-cyan cyber-ninja frame; twin high-frequency plasma lances. | Full `W3-E` 4f `_fire_plasma` / `_attack_blade` / `_hit_kinetic` + `_boost`, `origin=9`. |
| `ms_zaibatsu_ronin_04` | **ZX-R04 Ronin Master** | Biped / `ADVANCED_FLIGHT` | Original lamellar carbon cyber-samurai with tactical sensor fin crest, katana & plasma shoulder cannons. | Full `W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_zaibatsu_kage_07` | **ZX-K07 Kage** | Biped / `ADVANCED_FLIGHT` | Obsidian/cyber-teal stealth optical-camo assassin with glowing cyan visor slit & silenced needle pistol. | Full `W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_zaibatsu_tessen_09` | **ZX-T09 Tessen** | Biped / `ADVANCED_FLIGHT` | Obsidian/cyber-teal/neon-cyan EW & sub-drone commander suit with monofilament war-fan sensor array. | Full `W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |
| `ms_zaibatsu_muramasa_03` | **ZX-M03 Muramasa** | Biped / `ADVANCED_FLIGHT` | Original obsidian/cyber-teal stealth-recon cyber-duelist; glowing neon-cyan T-visor, Plasma Nodachi & needle gun. | `W3-E` 4f `_fire_plasma` / `_attack_blade` / `_hit_kinetic`, Gate 5 red V-fin replaced. **QUEUED (`B-012` manifest):** `spr_ms_muramasa_sprint` tiny mismatched runner. |
| `ms_zaibatsu_takahashi_custom` | **Muramasa Shadow (Takahashi Custom)** | Biped / `ADVANCED_FLIGHT` | Renzo Takahashi's 100% original obsidian/gold/neon-cyan executive custom; angular cyber-sensor cowl & twin tachyon sabers. | Full `W3-E` 4f `_fire` / `_attack_melee` / `_hit_kinetic`, `origin=9`. |

### F. Martian Redoubt (`faction_f`) & Hephaestus Avatar
| DB ID | Unit Name | Drive / Entry | Visual Silhouette & Bespoke Weaponry | Sprite & Overhaul Status |
|---|---|---|---|---|
| `ms_martian_seeker_01` | **THS-01 Cryo-Seeker** | Biped / `EARLY_GROUND` | 100% original Martian deep-crimson/dark-iron/copper subterranean cryo-skirmisher; glowing red logic-eye optic, cryo-radiator vents, Type-09 rail-carbine & cryo-blade. | M4 4f `_fire` / `_attack_melee` / `_hit_kinetic`. **QUEUED (`B-016` manifest):** dedicated `spr_ms_martian_seeker_back_idle`. |
| `spr_ms_hephaestus_avatar*` | **USN-X Hephaestus Avatar** | Biped / Boss (`ADVANCED_FLIGHT`) | Industrial pre-war Directorate mobile-forge guardian unit (`Ares-V / GHA-00` lineage). | `spr_ms_hephaestus_avatar` replaced (`357ed80`). **QUEUED (`B-012` manifest):** corrupted `spr_ms_hephaestus_avatar_back_idle`. |

### G. Support Assets, Infantry, Modular Overlays & Combat Trials Stage Specs
* **Infantry Squads (`spr_inf_*`):** `B-005` `_idle` squads (`160×160`, `origin=9`); `spr_inf_suppressed` (`160×160` 4f, upgraded in M3 to GBA SRW crouching smoke-cover pixel art); 12 `_fire`/`_defeat`/`_back_idle` strips queued in `raster_generation_manifest.md` (`B-012`).
* **Modular Weapon Overlays (`spr_wpn_*`):** 12 `abc`/`ocl`/`rsc`/`tc_*` overlays + `spr_wpn_rsc_harpoon_winch` upgraded in M3 to crisp 4f `160×160` GBA SRW pixel weaponry (`#1C181A` ink, flush 3D magazines, white cel speculars).
* **Combat Trials / Military Adoption Proving Grounds & UI:**
  * `spr_bg_trial_terran` (Mojave / Granite Proving Ground), `spr_bg_trial_colony` (L4 Tether Ballistic Track), `spr_bg_trial_zaibatsu` (Shinsei Calibration Dome) — `683×384`, `origin=0`, full bbox, Nakamura/Kobayashi multi-plane stage art.
  * `spr_trial_target_hulk` (armored calibration hulk w/ hazard stripes & hit-plate scoring zones) & `spr_trial_target_drone` (tethered aero fly-off target drone) — `160×160`, 4f, `origin=9 (80, 145)`.
  * `spr_snes_trial_stamps` (`84×26`, 6f, `origin=0`): crisp beveled pixel stamps — `0=GRADE S`, `1=GRADE A`, `2=CONDITIONAL`, `3=REJECTED`, `4=MOD II`, `5=TOOLING` (zero tofu `[X]` glyphs).
  * `spr_snes_faction_crests` (`64×64`, 4f, `origin=0`): `0=TERRAN`, `1=COLONY`, `2=SYNDICATE`, `3=ZAIBATSU` crisp GBA SRW military insignia badges (zero garbled `"ΓΙΗ"` glyphs).
  * `spr_mini_ship_hephaestus` (`64×64`, `origin=4 (32, 32)`): detailed GBA SRW flagship miniature icon.
* **Backgrounds, Maps & Locations (`spr_bg_*`, `spr_loc_*`, `spr_map_*`):**
  * `spr_bg_arena_*` (5 theaters, `683×384`, mean RGB `<= 55.0`), `spr_bg_duel_*` (5 theaters, `683×384`, sky `<= 65.0`, ground `<= 60.0`), `spr_bg_warmap_deck` (`683×384`), `spr_loc_earth_granite` (`640×360`), `spr_loc_mars_redoubt` (`640×360`), `spr_map_{earth,space,mars}_theater` (`1376×768`) — multi-layered 1980s anime gouache + GBA SRW stage depth. `spr_loc_colony_cylinder` (`357ed80`), `spr_loc_hangar_bay` (`1024×576` 2f), and `spr_loc_war_room` (`1024×576` 2f) remain preserved intact.

---

## 7. Master Character Godprint & 1980s Cel + GBA *SRW* Portrait Roster (207 Cast)

### A. Yasuhiko / Mikimoto + GBA *SRW OG1/OG2* Portrait & Cut-In Standard
All portraits (`200×200`, `origin=0`, pure RGBA, zero baked borders/text) combine **Yoshikazu Yasuhiko (1979)** / **Haruhiko Mikimoto (1982)** hand-inked charcoal/sepia outlines (`#1C181A`) and feathered hair locks with **GBA *SRW OG1/OG2* crisp 2–3 tone cel shading**, vintage 70s/80s space-opera uniforms, and muted analog gouache cockpit/bridge backdrops (`#12161F`–`#1E242E` + warm amber CRT gauges; **NO** modern neon-cyan grids or painterly skin pores).
* **Terran Coalition:** Double-breasted navy/olive 70s/80s space-opera officer tunics, brass epaulettes, gold collar braid, utilitarian normal suits.
* **Outer Colony League:** High-collar aristocratic space-noble dress uniforms, gold piping, crimson/azure capes & ascots, sleek zero-G normal suits, silver/crimson half-masks for Aces.
* **Rim-Syndicate Cartel:** Weathered mercenary flight jackets over armored vests, hazard-amber patches, eyepatches, bandanas, cheek scars, battered analog headsets.
* **Apex Zaibatsu:** Sterile obsidian/teal corporate coats with subtle circuit piping, analog-era neural headsets, glowing cyan tachyon monocles/optics.
* **Iron Ridge PMC:** Dark slate/gunmetal mercenary flight harnesses with warm amber tactical collars.

### B. Priority Named Leaders & Aces Portrait Matrix
| Character ID | Name & Callsign | Faction | Portrait Asset (`200×200`) | Frame Contract | Cut-In Asset (`384×128`) & Wave |
|---|---|---|---|---|---|
| `char_terran_vance` | **General Deborah Vance** `[Iron Matron]` | Terran | `spr_portrait_vance` | **12f @ 8.0 FPS** | `spr_cutin_vance` — `B-014` |
| `pilot_terran_cole` | **Lt. Marcus Cole** `[Breaker]` | Terran | `spr_portrait_cole` | **12f @ 8.0 FPS** | `spr_cutin_cole` — `B-013` |
| `char_terran_briggs` | **General Gregory Briggs** `[Trenchwall]` | Terran | `spr_portrait_briggs` | 1f -> **4f** | `spr_cutin_briggs` — `B-014` |
| `char_colony_cassian` | **Fleet Cmdr. Cassian Vane** `[Silver Falcon]` | Colony | `spr_portrait_cassian` | **12f @ 8.0 FPS** | `spr_cutin_cassian` — `B-013` |
| `pilot_colony_sorren` | **Sorren 'Ghost' Lin** `[Ghost of Sol]` | Colony | `spr_portrait_sorren` | **12f @ 8.0 FPS** | `spr_cutin_sorren` — `B-013` |
| `pilot_colony_elysium_zero` | **Ace-01 Elysium** `[Trans-Am Phantom]` | Colony | `spr_portrait_elysium` | 1f -> **4f** | `spr_cutin_elysium` — `B-014` |
| `char_colony_helmut_zhao` | **Admiral Helmut Zhao** `[Starlight Vanguard]` | Colony | `spr_portrait_zhao` | 1f -> **4f** | `spr_cutin_zhao` — `B-014` |
| `char_astran_premier_vance` | **Premier Selene Vance-Astraea** `[Silver Oracle]` | Astraea | `spr_portrait_selene_astran` | New **4f** | Manifest `B-013` |
| `char_astran_ace_lorian` | **Archon Lorian Grey** `[Void Phantom]` | Astraea | `spr_portrait_lorian_astran` | New **4f** | Manifest `B-013` |
| `char_syndicate_cruz` | **Madame Rosalind Cruz** `[Queen of Slag]` | Syndicate | `spr_portrait_cruz` | **12f @ 8.0 FPS** | `spr_cutin_cruz` — `B-013` |
| `pilot_syndicate_nadia` | **Nadia 'Spark' Ortiz** `[Spark]` | Syndicate | `spr_portrait_nadia` | **12f @ 8.0 FPS** | `spr_cutin_nadia` — `B-013` |
| `pilot_syndicate_apex_chimera_dread` | **Captain 'Wreckage' Torval** `[Apex Corsair]` | Syndicate | `spr_portrait_torval` | 1f -> **4f** | `spr_cutin_torval` — `B-014` |
| `pilot_syndicate_jackal` | **Jax 'Jackal' Vance** `[Jackal]` | Syndicate | `spr_portrait_jackal` | 1f -> **4f** | `spr_cutin_jackal` — `B-014` |
| `char_zaibatsu_renzo` | **Director Renzo Takahashi** `[Executive Zero]` | Zaibatsu | `spr_portrait_renzo` | **12f @ 8.0 FPS** | `spr_cutin_renzo` — `B-013` |
| `pilot_zaibatsu_null07` | **Null-07 (Ren)** `[Neural-Zero]` | Zaibatsu | `spr_portrait_null07` | **12f @ 8.0 FPS** | `spr_cutin_null07` — `B-013` |
| `char_zaibatsu_shiro_kuroda` | **Senior Board Member Kuroda** `[Shadow-Board]` | Zaibatsu | `spr_portrait_kuroda` | 1f -> **4f** | `spr_cutin_kuroda` — `B-014` |
| `pilot_indep_transhuman_nomad_jin` | **Jin Takahashi-Chen** `[The Hybrid]` | Independent | `spr_portrait_jin` | 1f -> **4f** | `spr_cutin_jin` — `B-014` |
| `char_martian_node0` | **Consensus Node 0-Prime** `[Ares Primus]` | Martian | `spr_portrait_node0` | **4f** | `spr_cutin_node0` — `B-014` |
| `char_martian_arch_vael` | **Arch-Logician Vael-01** `[High Vector]` | Martian | `spr_portrait_vael_martian` | New **4f** | Manifest `B-013` |
| `char_martian_ace_omega` | **Unit Vector-Omega** `[Cryo-Zero]` | Martian | `spr_portrait_omega_martian` | New **4f** | Manifest `B-013` |
| `commander_*` (`3`) | **Player Commander (`male`, `female`, `silhouette`)** | PMC | `spr_portrait_commander_*` | `male/female` **12f**; `silhouette` **4f** | M3 (`silhouette` upgraded in-repo) + `B-014` |

---

## 8. 7-Axis Visual QA Rubric (Mandatory Sign-Off Gate)

Every new or audited sprite, portrait, cut-in, or backdrop MUST be scored `PASS` / `FAIL` across all 7 axes before integration:
1. **1980s Anime + GBA *SRW OG1/OG2* Style Alignment:** Crisp `#1C181A`/`#141822` ink, 2–3 tone cel shading with `45°` top-left key light, white cel speculars, matte film-warmth pigments, analog gouache backdrops (zero photorealism, zero neon-cyan portrait grids, zero flat programmer polygons).
2. **Ace Zoom-In Cut-Ins & Heroic Signature Poses:** `spr_cutin_<ace_slug>` (`384×128`) exhibits dynamic diagonal framing, `ace_livery` speed-lines, rim lighting, and zero baked text; `_attack_ace` poses convey GBA SRW climax weight.
3. **Era-Tiered Ground-Charge vs. Thruster Flight-In Visual Clarity:** `EARLY_GROUND` units read as heavy striding/treading ground brawlers with cotton-cloud dust; `ADVANCED_FLIGHT` units read as vernier-propped airborne/hover interceptors with clean exhaust plumes & afterimages.
4. **Combat Trials Proving Ground & UI Polish:** `spr_bg_trial_*` proving grounds and `spr_trial_target_{hulk,drone}` read cleanly behind UI HUD; `spr_snes_trial_stamps` (`0..5`) and `spr_snes_faction_crests` (`0..3`) have crisp, legible pixel typography with zero tofu `[X]` or garbled glyphs.
5. **Animation Continuity, Readability & Zero Explosions Regression:** Multi-frame strips (`audit_sprites.py = 0`) maintain consistent chassis silhouette across states, unobstructed weapon barrels with flush 3D box magazines, zero `#FF00FF` leaks/white halos/pinholes, and exact SHA-256 preservation of `spr_fx_explosion`.
6. **Alloy Silhouette Differentiation & Weapon Loadout Pairing:** Each of the 10+ Crucible Alloys & 4 Quality Tiers exhibits distinct armor/trim/wear accents beyond recoloring and pairs cleanly with its alloy-appropriate `wp_*` / `sld_*` loadout.
7. **Gate 5 IP Originality Compliance:** Zero Gundam V-fins/chest vents/red chins, zero Zaku domes/snouts/spiked ball pauldrons/power hoses, zero Evangelion shoulder pylons, and zero 1:1 commercial mecha clones.
