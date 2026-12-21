# MechMakerConcept — Automated Production Queue

**Purpose:** Ordered, self-contained work items for scheduled (`/schedule`) or unattended (`/goal`) production runs.  
**Rule:** Each run executes **one** unchecked `[ ]` item (or one cohesive art batch), passes **all** automated gates below, marks the item `[x]`, and commits + pushes to `origin/master`.

---

## Mandatory Pre-Push Verification Gate
Every automated run **must** pass all of these before committing to `master`:
```powershell
python tools/validate_project.py
python tools/test_phase4_validation.py
python tools/test_debug_mech_builder_and_mining.py
python tools/test_sortie_flow.py
python tools/test_onboarding_tutorial_pipeline.py
python tools/test_refined_combat_system.py
```
If any sprite was added or modified:
```powershell
python tools/audit_sprites.py
```
(Zero issues allowed on any newly added or modified sprite.)

---

## Phase A — Core Gameplay Loop & UI Cohesion (Code / Design)
- [x] **A1. Custom Discovered Alloys -> Hangar Variant Builder Bridge:** Automatically register every newly discovered procedural alloy (`scr_alloy_codex_register_discovery`) into `obj_GameManager.alloy_catalog` so any custom *Schedule 1*–style alloy cooked in the Crucible immediately appears in the Hangar Variant Builder (`[2] HANGAR`) with its exact hex color, armor bonus, and trait.
- [x] **A2. Living War Map Frontline & Enemy Threat Readout (`[1] WAR MAP`):** Surface per-sector resource yields (`+Tungsten / +Silica / +Cr`), enemy threat/staging indicators, and a direct `[DEPLOY SQUAD]` button so `ADVANCE DAY` creates *HOI4*/*Gihren's Greed* strategic pressure.
- [x] **A3. Streamlined HQ Deck & `[ADVANCED OPS]` Toggle:** Keep **War Map**, **Hangar/Forge**, and **R&D Crucible** prominent while tucking secondary subtabs behind a clean toggle to reduce onboarding clutter.
- [x] **A4. Tactical Combat Pacing & `test_refined_combat_system.py` Sync:** Tune enemy turn pacing and combat popups (alloy passives + 5-theater terrain ranks) in `obj_BattleManager`, and update `tools/test_refined_combat_system.py` to match the Single Unified HP Bar UI.

## Phase B — Art & Animation Pipeline (Batch 3 + Legacy Audit)
- [x] **B1. PMC Aegis Visor (`spr_ms_pmc_aegis_visor_*`) — `boost`, `hit`, `destroyed`:** Generate from `spr_ms_pmc_aegis_visor.png` on `#FF00FF`, pass `art-asset-analyst.md` visual check, import (`160x160`, `(80, 145)`), register in `MechMakerConcept.yyp`, and verify `0` audit issues.
- [x] **B2. PMC Colossus Forge (`spr_ms_pmc_colossus_forge_*`) — `boost`, `hit`, `destroyed`:** Generate from `spr_ms_pmc_colossus_forge.png` on `#FF00FF`, pass visual check, import, register in `MechMakerConcept.yyp`, and verify `0` audit issues.
- [x] **B3. PMC Stratos Vector (`spr_ms_pmc_stratos_vector_*`) — `boost`, `hit`, `destroyed`:** Generate from `spr_ms_pmc_stratos_vector.png` on `#FF00FF`, pass visual check, import, register in `MechMakerConcept.yyp`, and verify `0` audit issues.
- [x] **B4. Legacy Sprite Audit Cleanup (`tools/audit_sprites.py`):** Clean interior 1px `[PINHOLES]` and `[WHITE HALO]` artifacts on core faction suits (`centurion`, `aether`, `bloodhound`, `ballista`, `chronos`) while preserving silhouettes.

## Phase C — Persistence & Boot Flow Hardening
- [x] **C1. Save/Load Serialization Audit (`scripts/scr_save_system/scr_save_system.gml`):** Ensure `discovered_alloy_codex`, `foundry_variants`, `refinery_method_idx`, `crucible_process_method`, and `has_seen_syndicate_standdown` serialize and restore cleanly.
- [x] **C2. Boot Continue / New Campaign Prompt (`obj_HQTerminal`):** When `pmc_save_slot_1.json` exists on startup, offer a clean `[CONTINUE CAMPAIGN]` vs `[NEW CAMPAIGN]` modal before launching the cabin intro.

## Phase D — Continuous Gameplay Expansion (Core Loop Features & Components)
- [x] **D1. Enemy Counter-Offensive & Sector Defense Battles (`ADVANCE DAY`):** On `end_turn()`, adjacent hostile factions can stage visible invasion alerts on contested PMC frontline sectors, letting the player defend manually in `rm_combat` or fortify to hold the line.
- [x] **D2. Schedule-1 Style Alloy & Custom Frame Arms Market (`[4] CONTRACTS` / `[3] R&D FORGE`):** Let the player sell surplus cooked custom alloy ingots (`S`-Grade / high-purity batches) or custom-stamped PMC frames directly to factions for Credits + Faction Standing.
- [x] **D3. Pilot Ace Traits & Lineage Synergy in Combat (`obj_BattleManager`):** Wire pilot perks (`Point-Blank Specialist`, `Chaff Decoy`, `Scrapper's Eye`) + alloy traits (`Kinetic Hardened`, `Plasma Conduit`, `Cryo-Crystalline`) into live combat modifiers and floating HUD tags.
- [x] **D4. Dynamic Orbital Drop-Pod & Black-Ops Ambush Encounters (`obj_NemesisManager` + `rm_combat`):** Surface active Nemesis ambush probability in the HQ War Map and spawn Nemesis reinforcements dynamically during contested frontline battles.
- [x] **D5. Clean `spr_ms_oberon_idle` Final White Halo (`tools/audit_sprites.py`):** Bring `tools/audit_sprites.py` to **0 total issues** across all 267+ sprites in the project.

## Phase E — Ongoing Autonomous Polish & Depth (Completed)
- [x] **E1. Post-Battle Salvage & Alloy Yield Debrief Card (`obj_BattleManager` -> `obj_HQTerminal`):** Modal Debrief Card on return from `rm_combat` showing salvaged alloys, rare ore, credits, pilot XP, hull attrition, and 1-click `[REPAIR ALL & RETURN]`.
- [x] **E2. Squadron Formation & Pre-Sortie Role Tagging (`[2] HANGAR`):** Clickable cosmetic role badges (`VANGUARD`, `ASSAULT`, `SUPPORT`) on the 4 Sortie Slots (persisted in save slots, zero combat stat modifiers).
- [x] **E3. Dynamic Custom-Alloy Faction Bounties (`[3] R&D FORGE` / `[4] CONTRACTS`):** Daily rotating faction bounty on `end_turn()` requesting `2x` Trait Ingots (`Kinetic Hardened`, `Zero-Void Matrix`, `Plasma Conduit`, `Cryo-Crystalline`) for `+48,000 Cr` + `+10` Standing.

## Phase F — Completed Automation Queue
- [x] **F1. Multi-Turn War Map Supply Line Bonuses (`[1] WAR MAP`):** Connected PMC-held sectors grant `+10%` passive ore yield per linked supply hub (up to `+50%`) on `ADVANCE DAY`, feeding both Reserves and Crucible raw materials.
- [x] **F2. Pilot Morale & Rest Recovery (`[2] HANGAR` / `ADVANCE DAY`):** Off-duty `ACTIVE` pilots recover `-25` fatigue and `+5` morale per turn, gaining `[RESTED +5%]` (`+5% Acc/Eva` in `rm_combat`) at `0` fatigue.
- [x] **F3. Foundry Batch Production Queue (`[3] R&D FORGE`):** Queue up to 3 consecutive variant chassis stamps (`queue_foundry_batch`) with auto-drain into Assembly Bays on `ADVANCE DAY`.

## Phase G — Completed Automation Queue
> **Locked Combat Architecture:** The tactical battlefield (`obj_BattleManager` / `scr_isometric_math.gml`) MUST remain a **flat Top-Down 2D Tactical Grid with compact unit icons/tokens** (Super Robot Wars / Gihren's Greed style)—do NOT convert the tactical grid to isometric. Full-body animated sprites are reserved for the 2D Duel Clash (`05_combat_clash_and_debrief_placeholder.png`).

- [x] **G1. Sector Mining Outpost Upgrades (`[1] WAR MAP`):** Spend `15,000 Cr` + `10x` Tungsten on PMC-owned sectors to upgrade local extractor yield (`+25%` daily ore per level, up to Level 3 / `+75%`).
- [x] **G2. Crucible Catalyst Overclock Toggle (`[3] R&D FORGE`):** Optional `[OVERCLOCK: ON/OFF]` toggle widening `S`-Grade synthesis odds (`+2` bonus yield, `1.35x` purity) at faster Thermal Quench speed.
- [x] **G3. Post-Battle Ace Kill & MVP Highlights (`obj_BattleManager` -> `E1 Debrief`):** Records `enemy_kills`, `mvp_callsign`, and `mvp_kills` in `last_battle_report` and renders them on the Debrief Card.
- [x] **G4. Top-Down Tactical Unit Tokens (`obj_BattleManager/Draw_0.gml`):** Enhanced top-down hex unit tokens with compact `VGD`/`AST`/`SUP`/`BRACE` role badges and 1-line HP bars, keeping full-body sprites for the 2D Duel Clash.

## Phase H — Completed Automation Queue
- [x] **H1. Crucible Batch Recipe Presets (`[3] R&D FORGE`):** Added 3x 1-click recipe preset buttons (`P1–P3` pulling from discovered Codex formulas or canonical defaults) alongside the repositioned `[OVERCLOCK: ON/OFF]` toggle.
- [x] **H2. Hangar Fleet Quick-Sort (`[2] HANGAR`):** Added `[ALL]`, `[READY]`, `[DAMAGED]`, and `[SORTIE]` fleet filter buttons with index-safe mapping to `deployable_mechs`.
- [x] **H3. War Map Threat Tooltip (`[1] WAR MAP`):** Hovering any frontline sector renders a top-layer tooltip showing connected hostile sector count, combined strength, and Nemesis ambush risk %.

## Phase I — Completed Automation Queue
- [x] **I1. Crucible Batch Auto-Repeat (`[3] R&D FORGE`):** `[COOK x3]` button + auto-continuation in `crucible_resolve_quench()` to synthesize up to 3 consecutive batches using the loaded recipe.
- [x] **I2. Contract Board Quick-Filter (`[4] CONTRACTS`):** Added `[ALL]`, `[HIGH PAY]`, and `[READY]` filter buttons on the Faction Contract Board.
- [x] **I3. Pilot Fatigue Warning Badge (`[1] WAR MAP`):** Displays `[N FATIGUED!]` warning on `[DEPLOY SQUAD TO SECTOR]` when any active pilot has `>= 50` fatigue.

## Phase K — Completed Automation Queue (Faction Animation Expansion)
- [x] **K1. Ballista & Trenchcoat Top-Down Tokens (`sprites/`):** Generated, imported, and wired `spr_tok_ballista` and `spr_tok_trenchcoat` (`48x48`, 0 halo issues).
- [x] **K2. Colony & Syndicate Top-Down Tokens (`sprites/`):** Generated, imported, and wired `spr_tok_aether`, `spr_tok_zephyr`, `spr_tok_hyena`, and `spr_tok_kepler` (`48x48`, 0 halo issues).
- [x] **K3. 2D Duel Clash Target Recoil & Floating Damage Polish (`obj_BattleManager`):** Added directional defender knockback recoil (`def_recoil_x = 28, def_recoil_y = -4`) and color-coded damage-type/brace tags (`-DMG [KINETIC/ENERGY/MELEE] [BRACED -40%]`).

## Phase L — Completed Automation Queue
- [x] **L1. Zaibatsu & Boss Top-Down Tokens (`sprites/`):** Imported & wired `spr_tok_muramasa`, `spr_tok_oberon`, `spr_tok_gorgon`, `spr_tok_siegebreaker`, and `spr_tok_titan_proto` (`48x48`, 0 halo issues).
- [x] **L2. Ballista & Trenchcoat 4-Frame Hit Suites (`sprites/`):** Imported & wired `spr_ms_ballista_hit_kinetic` and `spr_ms_trenchcoat_hit_kinetic` (4 frames @ 10 FPS) in `obj_BattleManager`.
- [x] **L3. Hangar Sortie Squad Preview Strip (`[2] HANGAR`):** Added the 4-slot Active Sortie Squadron preview strip showing slot roles (`VGD`/`AST`/`SUP`) and assigned unit names.

## Phase M — Completed Automation Queue
- [x] **M1. Ballista & Trenchcoat Fire Suites (`sprites/`):** Imported & wired `spr_ms_ballista_fire` and `spr_ms_trenchcoat_fire` (4 frames @ 10 FPS) with barrel-aligned muzzle flashes and recoil.
- [x] **M2. Aether & Hyena Hit Suites (`sprites/`):** Imported & wired `spr_ms_aether_hit_kinetic` and `spr_ms_hyena_hit_kinetic` (4 frames @ 10 FPS) in `obj_BattleManager`.
- [x] **M3. Crucible Stockpile Quick-Sell All (`[3] R&D FORGE`):** Added `[SELL SURPLUS >2x]` button on Discovered Alloy Codex to liquidate excess ingots (`> 2x` stock) in 1 click.

## Phase N — Completed Automation Queue
- [x] **N1. Zephyr Fire/Hit Suites (`sprites/`):** Imported & wired `spr_ms_zephyr_fire` and `spr_ms_zephyr_hit_kinetic` (4 frames @ 10 FPS) + fixed Raise/Aim -> Fire timing (`_t == 12` windup -> `_t == 21` projectile/muzzle launch).
- [x] **N2. Muramasa & Oberon Hit Suites (`sprites/`):** Imported & wired `spr_ms_muramasa_hit_kinetic` and `spr_ms_oberon_hit_kinetic` (4 frames @ 10 FPS) in `obj_BattleManager`.
- [x] **N3. War Map Sector Logistics Summary Bar (`[1] WAR MAP`):** Added live `PMC HUBS | +Cr/d | +kg Ore/d` logistics summary bar at the top of the War Map viewport.

## Phase O — Completed Automation Queue
- [x] **O1. Kepler & Gorgon Fire/Hit Suites (`sprites/`):** Imported & wired `spr_ms_kepler_fire`, `spr_ms_kepler_hit_kinetic`, `spr_ms_gorgon_fire`, and `spr_ms_gorgon_hit_kinetic` (4 frames @ 10 FPS) with exact barrel sockets.
- [x] **O2. Siegebreaker & Titan Prime Hit Suites (`sprites/`):** Imported & wired `spr_ms_siegebreaker_hit_kinetic` and `spr_ms_titan_proto_hit_kinetic` (4 frames @ 10 FPS).
- [x] **O3. Kamaitachi & Bloodhound Hit Suites (`sprites/`):** Imported & wired `spr_ms_kamaitachi_hit_kinetic` and `spr_ms_bloodhound_hit_kinetic` (4 frames @ 10 FPS).

## Phase P — Next Scheduled Automation Queue (Completed)
- [x] **P1. Titan Prime, Oberon & Bloodhound Fire Suites (`sprites/`):** Imported & wired 4-frame firing strips (`spr_ms_titan_proto_fire`, `spr_ms_oberon_fire`, `spr_ms_bloodhound_fire`) + barrel muzzle sockets in `scr_get_mech_barrel_socket`.
- [x] **P2. Marauder, Ronin & Kage Hit/Fire Suites (`sprites/`):** Imported & wired all 6 4-frame kinetic suites (`spr_ms_marauder_fire`, `spr_ms_marauder_hit_kinetic`, `spr_ms_ronin_fire`, `spr_ms_ronin_hit_kinetic`, `spr_ms_kage_fire`, `spr_ms_kage_hit_kinetic`) + muzzle sockets.
- [x] **P3. Hangar Repair All Fleet Button (`[2] HANGAR`):** Added 1-click `REPAIR ALL (Cr)` button in Hangar when any fleet suits have `< 100%` hull integrity, plus Chassis Permadeath on `rm_combat` destruction.

## Phase Q — Completed Automation Queue (Lore-Locked)
- [x] **Q0. Marauder Lore-Accurate Overhaul (`sprites/`):** Re-concepted & imported lore-locked `spr_ms_marauder_idle`, `spr_ms_marauder_fire`, and `spr_ms_marauder_hit_kinetic` (plus refreshed `spr_tok_marauder`) per [lore_animation_briefs.md](docs/lore_animation_briefs.md) (Rust Syndicate spiked shoulder rams, bolted scrap-steel mantlets, welded roll-cage, hydraulic demolition pincer, 90mm shrapnel gun; 0 audit issues).
- [x] **Q1. Remaining Faction Fire/Hit Suites (`sprites/`):** Verified all 4 lore-locked 4-frame fire/hit suites + barrel muzzle sockets for `Siegebreaker`, `Kamaitachi`, `Muramasa`, and `Aether` (`0` audit issues).
- [x] **Q2. Top-Down Unit Tokens for Remaining Suits (`sprites/`):** Slice `48x48` top-down unit bust tokens (`spr_tok_*`) for `Oberon`, `Bloodhound`, `Marauder`, `Ronin`, `Kage`, and `Siegebreaker`.
- [x] **Q3. War Map Sector Garrison Preview (`[1] WAR MAP`):** Show enemy squad composition & estimated difficulty badge on hovered contested sectors.

## Phase R — Lore-Locked Faction Polish & Remaining Boss/Elite Suites
- [x] **R1. Tessen & Vandal Lore-Locked Kinetic Suites + Tokens (`sprites/`):** Imported & wired `spr_ms_tessen_fire`, `spr_ms_tessen_hit_kinetic`, `spr_ms_vandal_fire`, `spr_ms_vandal_hit_kinetic`, plus `48x48` tokens (`spr_tok_tessen`, `spr_tok_vandal`, `spr_tok_kamaitachi`) and barrel/emitter sockets.
- [x] **R2. Iron Reaver Lore Overhaul (`sprites/`):** Replaced legacy programmer-art `spr_ms_iron_reaver_idle` with lore-locked 16-bit concept (`210mm warship cannon`, dorsal rocket pods, spiked battering ram shield & cleaver) + sliced `spr_tok_iron_reaver` + imported & wired 4-frame `spr_ms_iron_reaver_fire` and `spr_ms_iron_reaver_hit_kinetic` + barrel sockets.
- [ ] **R3. Chronos, Martian Seeker & Commander Custom Suites (`sprites/`):** Completed `OC-X04 Chronos Sovereign` (`idle`/`fire`/`hit_kinetic`/`tok`), `Martian Seeker` (`fire`/`hit_kinetic`/`tok`), `Takahashi Custom` (overhauled `idle`/`fire`/`hit_kinetic`/`tok`), and `Cassian Custom` (overhauled `idle`/`fire`/`tok`); `spr_ms_cassian_custom_hit_kinetic` queued on 429 cooldown.

## Phase J — Combat Engine & Kinetic Animation Overhaul (Completed)
- [x] **J1. Complete Core 5-Suit Hit/Kinetic Suites (`sprites/`):** Generated & imported `spr_ms_centurion_hit_kinetic` (4 frames @ 10 FPS) and wired Centurion's full kinetic suite in `obj_BattleManager` (`tools/audit_sprites.py`: 0 issues across 275 sprites).
- [x] **J2. Top-Down Tactical Unit Bust Tokens (`sprites/` + `obj_BattleManager/Draw_0.gml`):** Sliced & imported 5 crisp `48x48` top-down unit bust icons (`spr_tok_ironclad`, `spr_tok_centurion`, `spr_tok_pmc_aegis_visor`, `spr_tok_pmc_colossus_forge`, `spr_tok_pmc_stratos_vector`) and wired `get_unit_token_sprite()`.
- [x] **J4. Kinetic 2D Duel Clash VFX (`obj_BattleManager`):** Added barrel-aligned muzzle flash particle burst at `scr_get_mech_barrel_socket` alongside ejecting brass casings and hit-spark impacts.
- [x] **J3. Top-Down Tactical Command Deck HUD (`obj_BattleManager/Draw_64.gml`):** Added live Alloy Trait badge, `[BRACED]` indicator, and Hull Integrity readout to the selected unit command deck.

---

## Automation Run Log (Synced via `origin/master` for Cross-PC Visibility)
| Date (UTC) | Item | Summary | Gate Result |
| :--- | :--- | :--- | :--- |
| 2026-12-08 | **A1** | Bridged `scr_alloy_codex_register_discovery` -> `obj_GameManager.alloy_catalog` + Hangar Variant Builder + `[TO HANGAR]` button | PASS (5/5 gates) |
| 2026-12-08 | **A2** | Added Living War Map frontline threat rings, resource yield tags, adjacent hostile threat readout & `[DEPLOY SQUAD TO SECTOR]` | PASS (5/5 gates) |
| 2026-12-08 | **A3, A4, C1, C2** | Streamlined 3-deck HQ + `[+OPS]` toggle, synced `test_refined_combat_system.py`, full Crucible/Foundry save/load serialization, and boot Continue/New Campaign modal | PASS (6/6 gates) |
| 2026-12-08 | **B1, B2, B4** | Imported & registered `pmc_aegis_visor` + `pmc_colossus_forge` (`boost`, `hit`, `destroyed`) and repaired 41 legacy `spr_ms_*` sprites (audit 67 -> 1) | PASS (6/6 gates) |
| 2026-12-09 | **B3, D5** | Imported & registered `pmc_stratos_vector` (`boost`, `hit`, `destroyed`) and outlined `spr_ms_oberon_idle` (audit: **0 issues** across 270 sprites) | PASS (6/6 gates) |
| 2026-12-09 | **D1, D2** | Added Frontline Counter-Offensive Defense alerts on `end_turn()` and `[SELL]` Arms Market on Discovered Alloy Codex cards | PASS (6/6 gates) |
| 2026-12-09 | **D3, D4** | Wired Pilot Ace Perks + Cooked Alloy Traits in `obj_BattleManager`, surfaced Nemesis Ambush Risk % in War Map, and queued Phase E | PASS (6/6 gates) |
| 2026-12-10 | **E1, E2, E3** | Implemented Post-Battle Salvage Debrief Card with `[REPAIR ALL & RETURN]`, cosmetic Sortie Role badges, and daily rotating Custom-Alloy Faction Bounties | PASS (6/6 gates) |
| 2026-12-10 | **F1, F2, F3** | Added War Map connected supply line ore bonuses, off-duty Pilot Rest & Morale recovery (`+5% Acc/Eva`), and 3-slot Foundry Batch Production Queue | PASS (6/6 gates) |
| 2026-12-10 | **G1, G2, G3, G4** | Added Sector Outpost Extractor upgrades, Crucible Catalyst Overclock toggle, Post-Battle MVP/Kill Debrief highlights, and Top-Down Tactical Token role badges | PASS (6/6 gates) |
| 2026-12-12 | **H1, H2, H3** | Added Crucible 1-click recipe presets, Hangar fleet quick-sort filters, and War Map frontline threat/ambush hover tooltips | PASS (6/6 gates) |
| 2026-12-13 | **J1, J2, J3, J4** | Imported `spr_ms_centurion_hit_kinetic` + 5 `48x48` Top-Down Unit Bust Tokens (`spr_tok_*`), wired barrel-aligned muzzle flash VFX & Combat HUD Alloy Trait readout | PASS (6/6 gates) |
| 2026-12-13 | **I1, I2, I3** | Added Crucible `[COOK x3]` auto-repeat, Contract Board quick-filters, and War Map pilot fatigue sortie warning | PASS (7/7 gates) |
| 2026-12-13 | **K1, K2, K3** | Imported 6 faction Top-Down Unit Tokens (`Ballista`, `Trenchcoat`, `Aether`, `Zephyr`, `Hyena`, `Kepler`) and added directional clash knockback + damage-type popups | PASS (7/7 gates) |
| 2026-12-13 | **L1, L2, L3** | Imported 5 Zaibatsu/Boss Top-Down Tokens + Ballista/Trenchcoat `hit_kinetic` suites and added Hangar 4-Slot Sortie Squad Preview Strip | PASS (7/7 gates) |
| 2026-12-13 | **M1, M2, M3** | Imported Ballista/Trenchcoat `fire` suites + Aether/Hyena `hit_kinetic` suites and added Crucible `[SELL SURPLUS >2x]` liquidation | PASS (7/7 gates) |
| 2026-12-15 | **N1, N2, N3** | Fixed Raise/Aim -> Fire timing (`_t == 12 -> 21`), imported `Zephyr` fire/hit + `Muramasa`/`Oberon` hit_kinetic suites, and added War Map Logistics Summary Bar | PASS (7/7 gates) |
| 2026-12-15 | **O1, O2, O3** | Imported 8 new 4-frame kinetic suites (`Kepler` fire/hit, `Gorgon` fire/hit, `Siegebreaker`/`Titan Prime`/`Kamaitachi`/`Bloodhound` hit_kinetic) | PASS (7/7 gates) |
| 2026-12-16 | **P3 + Core Lock** | Locked Chassis Permadeath (`rm_combat` -> Hangar/Debrief KIA), Passive Alloy Traits, and Steady Frontline Pressure; added Hangar `[REPAIR ALL]` | PASS (7/7 gates) |
| 2026-12-16 | **P1 + P2 (partial)** | Imported & wired `spr_ms_titan_proto_fire`, `spr_ms_oberon_fire`, `spr_ms_bloodhound_fire`, `spr_ms_marauder_hit_kinetic` + muzzle sockets; held remaining P2 gens to preserve tokens | PASS (7/7 gates) |
| 2026-12-16 | **P2 (complete)** | Imported & wired `spr_ms_marauder_fire`, `spr_ms_ronin_fire`, `spr_ms_ronin_hit_kinetic`, `spr_ms_kage_fire`, `spr_ms_kage_hit_kinetic` + muzzle sockets + exported codev GIFs; queued Phase Q | PASS (7/7 gates) |
| 2026-12-17 | **Q0, Q1, Q2, Q3 + YYP Fix** | Completed all of Phase Q: lore-locked Marauder 4-frame `idle`/`fire`/`hit_kinetic` + refreshed `spr_tok_marauder`; verified Q1 (`Siegebreaker`/`Kamaitachi`/`Muramasa`/`Aether`); sliced & wired Q2 `48x48` tokens (`Bloodhound`/`Marauder`/`Ronin`/`Kage`); added Q3 War Map Garrison & Difficulty tooltip; cleaned `titan_proto_fire` halo (**0/317 audit issues**); purged 30 ghost YYP entries & verified live vertical-slice build (`COMPILE_EXIT=0`, 0 runtime crashes) | PASS (7/7 gates) |
| 2026-12-17 | **R1** | Imported & wired Lore-Locked `Tessen` (`fire`/`hit_kinetic`) & `Vandal` (`fire`/`hit_kinetic`) + `spr_tok_tessen`/`spr_tok_vandal`/`spr_tok_kamaitachi` + muzzle sockets; queued R2 (`Iron Reaver` overhaul) & R3 | PASS (7/7 gates) |
| 2026-12-17 | **Core: Research Loadouts** | Wired HOI4 Research Tree unlocks (`tech_wpn_*`, `tech_sld_*`, `tech_upg_*`) -> Hangar 1-click `AMMO` & `MOD` loadout toggles (`scr_loadout_*`) -> `obj_BattleManager` sortie stats & damage multipliers | PASS (7/7 gates) |
| 2026-12-17 | **Core: Industry + Salvage RE** | Expanded HOI4 Research Tree to 5 branches (44 nodes: split Kinetic/Beam, `INDUSTRY`, `SHIP & OPS`) with 12-icon `spr_tech_icons`; wired `mining_yield`, `crucible_purity`, `ship_repair_disc`, `ship_medbay`; bridged `chassis_salvage_progress` -> Hangar Blueprint Registry `FABRICATE CHASSIS` (`stamp_foreign_chassis`) | PASS (6/6 gates) |
| 2026-12-17 | **Core: Fantasy-Forge Builder** | Built 3-Stage Fantasy Life Mech Assembly Minigame (`Stage 1: Alloy Fitting` -> `Stage 2: Leg Actuators` -> `Stage 3: Eye Sensors`) affecting live suit `max_hp`, `move_bonus`, `sensor_acc_bonus`, and `[S-CALIB]` Masterwork status, plus `[SWAP LINEAGE]` in Builder | PASS (6/6 gates) |
| 2026-12-17 | **Core: 5-Stage Assembly + War Ops** | Expanded Fantasy-Forge to 5 all-unique minigames (`Alloy`, `Leg Pump`, `5x4 Optic Grid`, `Reactor Hold`, `Weapon Memory`) + Full Rollout Results Screen; added War Map Pre-Sortie Strategic Operations (`ORBITAL RECON 8K`, `SABOTAGE 12K`) wired into `rm_combat` | PASS (6/6 gates) |
| 2026-12-17 | **Goal: Save/Hangar + R2 Idle + AI** | Added `territory_database`, `active_sortie_ids`, `has_completed_prologue` to `scr_save_system.gml` + Hangar `ASSEMBLY` telemetry readout; replaced legacy `spr_ms_iron_reaver_idle` + sliced `spr_tok_iron_reaver` (429 hit on `Chronos`, queued); added Smart AI Tactical Brace (`<40%` torso HP / Sniper hold) | PASS (7/7 gates) |
| 2026-12-17 | **Goal: Package Polish & 0-Halo** | Cleaned `spr_ms_tessen_fire` white halo (**0 issues / 326 sprites**); fixed `obj_HQTerminal` top-bar `SAVE`/`LOAD`/`[SFX]`/`[CFG]`/`[DBG]` overlap; added `docs/TESTER_QUICKSTART.md`; expanded `test_refined_combat_system.py` coverage (`R2/R3` remaining art queued on 429) | PASS (7/7 gates) |
| 2026-12-17 | **Core: Heat, Skills, Objectives, Tech** | Wired `tech_ship_aegis_pd` & `tech_wpn_anti_ship_torpedo` into `obj_BattleManager`; added active weapon heat & `[OVERHEAT!]` lockout; added `[K]` Pilot Active Skills (`OVERDRIVE`, `PINPOINT LOCK`, `ECM SMOKE`, `FIELD PATCH`); added `ELIMINATE`/`HOLD_LINE`/`DEMOLITION`/`ESCORT` mission objectives | PASS (7/7 gates) |
| 2026-12-18 | **Phase R2 + R3 (Chronos)** | Imported & wired `spr_ms_iron_reaver_fire`, `spr_ms_iron_reaver_hit_kinetic`, `spr_ms_chronos_idle`, `spr_ms_chronos_fire`, `spr_ms_chronos_hit_kinetic`, and `spr_tok_chronos` + barrel muzzle sockets | PASS (7/7 gates) |
| 2026-12-18 | **Phase R3 + Contracts + Victory** | Imported & wired `Martian Seeker` (`fire`/`hit_kinetic`/`tok`), overhauled `Takahashi Custom` (`idle`/`fire`/`hit_kinetic`/`tok`) & `Cassian Custom` (`idle`/`fire`/`tok`); wired Faction Contracts -> `mission_objective` + Campaign Victory Domination modal (`>= 75%` control) | PASS (7/7 gates) |
| 2026-12-18 | **QA: Main Gameplay Audit & Fixes** | Created `tools/test_main_gameplay_loop.py` & fixed all 8 QA defects: undeclared `_a3_x` crash, `dossier_tech_id` `[ESC]` crash, Stage 3 `[S]` `rm_combat` fall-through, Stronghold `E`/`Space` bleed, Crucible Overclock `quench_mode`, raw `mb_left` modal bleed, and `scr_save_system` round-trip (`territory_control` recalc, `has_completed_dossier`, `campaign_victory_shown`, `campaign_endless_mode`) | PASS (8/8 gates) |
| 2026-12-18 | **UX & Accessibility Refinement** | Fixed Combat HUD tutorial ribbon vs `[STANDARD ALLOY]` collision, dynamic-fitted Combat Stack Drawer (`DETACH`/`W:AUTO`), added 1-line Combat Context Help Strip, cleaned Crucible 3-step header + thermal/codex button labels, and auto-scaled Stronghold/Hangar text to eliminate panel clipping | PASS (8/8 gates) |
| 2026-12-18 | **Lore: Intro/Foundry Consistency** | Replaced legacy beta `Chief Engineer Jessica Vance` in `ep_foundry_calibration` (`scr_vn_engine.gml`) with `PROMETHEUS-NULL` so the derelict dreadnought AI premise stays consistent | PASS (8/8 gates) |
| 2026-12-18 | **Fix: Duel Action Sprites** | Fixed `scr_draw_animated_mobile_suit` skipping Step 5 (`_fire`/`_hit_kinetic`/`_attack_melee`) when `_from_db == true`, and reset `def_anim_timer`/`atk_anim_timer` on hit impact in `obj_BattleManager` so all 4-frame duel animations play live | PASS (8/8 gates) |
| 2026-12-18 | **UI Redesign Pass 1: HQ Shell** | Removed redundant 200px Left Sidebar (`PMC DIRECTIVES`), made `IRON RIDGE PMC` header open Commander Dossier, expanded HQ workspace to full `1334px` width, and collapsed 4 stacked bottom bars into 1 unified `28px` strip | PASS (8/8 gates) |
| 2026-12-18 | **UI Redesign Pass 2: Crucible** | Widened Crucible 2-panel split (`680px` + `614px`) and tucked Overclock, Refinery, Process Methods, and Presets behind `[+ ADVANCED OPS]` toggle so new players see a clean 3-step flow | PASS (8/8 gates) |
| 2026-12-19 | **UI Redesign Pass 3: Average-User Clarity** | Simplified Combat HUD to 5 color-coded core actions + `[+ TACTICS]` tray, streamlined War Map to 1 primary CTA + `[+ SECTOR OPS]` drawer, and decluttered Hangar to a 2-step Mech Builder + `[+ BASE UPGRADES & MASS PRODUCTION]` drawer across the full `1334px` workspace | PASS (7/7 gates) |
| 2026-12-20 | **UI Redesign Pass 4: Blind-Tester Audit Fixes** | Added 4 zero-knowledge blind tester rules (`.agents/rules/blind-tester-*.md`) and resolved all 6 P0 bugs + P1 clarity fixes: fixed Stage 4 Reactor mouse-hold, HQ top-bar 54px/32px overlaps, Combat Settings `_set_tab_y` offset, Combat Unit Status/Forecast overlaps, Hangar 4+ pilot overlap, contradictory HQ/Combat hotkey cheatsheets, Crucible symbol/stock/timing-bar/Guide sync, and stripped dev/internal jargon | PASS (7/7 gates) |
| 2026-12-20 | **UI Redesign Pass 5: Round-2 Blind Audit Polish** | Added global auto-scaling to `scr_draw_snes_button`, fixed Hangar 2nd+ mech build syncing + Rollout War Map shortcut, fixed Combat `[O]` hotkey collision (Settings -> `[F2]`) + `MOVE_MODE` hotkeys, shifted Battle Forecast/Stack/Pre-Clash below panel title bars, fixed 2-column Settings Shortcuts collision, added dark backdrop to `[+ SECTOR OPS]`, renamed `MAP CONTROL` + `YOU`, and made Crucible 8-alloy recipe cards clickable to auto-load hoppers | PASS (7/7 gates) |
| 2026-12-20 | **Game Master Wiring Pass: Full-Loop Cohesion** | Added `.agents/rules/game-master.md` and tied all 8 disconnected loops together: moved `scr_research_advance_turn()` into `end_turn()`, fixed Counter-Offensive `"EARTH"/"SPACE"/"MARS"` regions, consolidated pilot fatigue (`0..100`) & recovery, unified `active_sortie_ids`/`selected_sortie_indices` + custom mech combat stat/sprite/research sync, wired `ESCORT_SORTIE`/`INTERCEPTION_SORTIE` contracts end-to-end, made Combat AAR honest + `total_sorties_won` + Eureka salvage, fixed Territory daily ore/Tritium deliveries + Titanium alias + Emergency Reserve Frame, and completed Save/Load serialization (turn, era, flagship, nodes, POWs) | PASS (7/7 gates) |
| 2026-12-20 | **Game Master Cohesion Pass 2 (`/grill-me` Locked)** | Moved Owned Mechs, `[REPAIR ALL]` & 4-Slot Sortie Squad into `[2] HANGAR` Subtab 1 (`[1. MY FLEET & REPAIR]`, `[2. QUICK BUILD & PILOTS]`, `[3. FORGE PARTS]`, `[4. CUSTOM ACE BAY (ADV)]`), switched Tritium fuel burn to Battle/Sortie launch only, hid `[DBG]` behind `F7`, and wired top-bar `BATTLE!` to populate selected sector context or route to War Map | PASS (7/7 gates) |
| 2026-12-20 | **MechMaker Payoff Loop: Built Weapons & Custom Ace Bay -> Live Combat** | Translated Quick-Build linear weapon ladder (`90mm MG` -> `120mm Rifle` -> `Heavy Autocannon` -> `Beam Carbine`, `Heat Axe` -> `Beam Saber`) and 6-part Custom Ace Bay weapons into live `obj_BattleManager` weapon structs; wired Custom Ace Frame `+15% HP/DMG` ceiling, 6-part passives, auto-slotting, `[ACE CUSTOM]` combat HUD badge, and remaining Research Tree bonuses (`beam_cap`, `railgun_pierce`, `beam_melee`, `missile_blast`, `missile_deflect`, `i_field_beam`) | PASS (7/7 gates) |
