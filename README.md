# MechMakerConcept: Iron Vanguard

A retro 16-bit SNES/PS1-inspired Mecha Tactical RPG and Sovereign PMC Management Simulation built in **GameMaker Studio 2** (Modern GML).

---

## ⚡ Cross-PC Migration & AI Session Resumption

When pulling or cloning this repository on a new PC, start any coding agent session with:
> **"Please read `docs/65_session_refresher_active_work_and_migration_handover.md` to get up to speed on our architecture, recent design decisions, and active tasks, then resume where we left off."**

Full context, state machine specifications, test scripts, and architectural roadmaps are maintained in:
📖 **[`docs/65_session_refresher_active_work_and_migration_handover.md`](docs/65_session_refresher_active_work_and_migration_handover.md)**
🎨 **Master Visual Godprint (All Mechs & Characters — GBA SRW / Gundam Style):** **[`docs/67_master_visual_godprint_mechs_and_characters.md`](docs/67_master_visual_godprint_mechs_and_characters.md)**

---

## 📍 Where We Left Off & Next Immediate Tasks

> **Always check [`docs/65_session_refresher_active_work_and_migration_handover.md`](docs/65_session_refresher_active_work_and_migration_handover.md) Section 0 for the live checklist and locked design decisions!**

### ✅ Completed & Pushed on `master`:
1. **Hangar 3.0 — Unified Mech Builder (`dfd2858`, `2505c2a`):**
   * 3-subtab Hangar: **`[1. MY FLEET & REFIT]`** (Post-Build `WPN / MEL / PAINT / RENAME` Refit Bar, 1-click Pilot Picker, `AUTO-ASSIGN BEST PILOTS`, `REPAIR ALL`), **`[2. MECH BUILDER]`** (Direct Pay-on-Build 6-part designer, 1-click Quick Loadouts, 5 Silhouettes, 8 Paint Schemes, Stat Deltas, First-Time 5-Stage Prototype Minigame → Certified Blueprints → Instant Mass Production), and **`[3. PILOTS & HIRING]`**.
   * **Pilot-Earned `[ACE CUSTOM]` Bond:** Assigning any ACE-rank pilot turns their mech into an `[ACE CUSTOM]` (`+15% HP/DMG`).
2. **Living Pilots, Rank-to-Ace Progression & *Dragon Force* Flagship Brig (`8cf3c86`, `1fe8e06`, `2f8b720`):**
   * All 207 relational characters + PMC roster have `Gunnery / Reflex / Resolve`, 5 Ranks (`Rookie → Regular → Veteran → Elite → ACE` with Ace Perks), Living Galaxy off-screen AI clashes, Merciful-First Permadeath + Memorial Wall, *Dragon Force* Brig (`RECRUIT %`, `RELEASE`, `EXECUTE`, Prison Breaks), **Galactic Ace Leaderboard**, full Save/Load persistence, and audio stingers.
3. **UI Redesign Passes 3–5, Game Master Wiring & 100% Art Production Queue (`c2f8260`, `6fc26fc`, `aa59398`, `f205fa9`, `2f8b720`):**
   * Decluttered Combat HUD, War Map, Crucible, Flagship Divisions, Rival Arms Conglomerates, and Brig; fixed all 8 Game Master loop handoffs; completed all 340 sprites (`0` unchecked items in `docs/production_queue.md`).
   * Added permanent specialist rules in `.agents/rules/`: 4 Blind Playtesters, Game Master, and **Character Designer** (Super Robot Taisen & Classic UC Gundam style).

### 🎯 Active Next Roadmap (Work in Order):
- [x] **Stage 1:** Hangar 3.0 clean compile & boot check (`2505c2a`).
- [x] **Stage 2A:** **SRW Combat Cut-In Flash Engine** (`obj_BattleManager`) + **Wave 1 SRW/Gundam Ace Portraits** (`spr_portrait_torval`, `spr_portrait_kuroda`, `spr_portrait_elysium`).
- [ ] **Stage 2B:** Remaining Wave 1b Ace Portraits (`spr_portrait_briggs` + 4–5 named Aces once image quota resets).
- [x] **Stage 3:** **Campaign Pacing, Economy & Era 0→4 Balance Pass** (45-turn Era curve, Era-scaled enemy HP/DMG/payouts/salvage, territory-scaled retainers, 4-turn AI war shifts).
- [x] **Stage 4:** **Blind Playtester Round 3 Cold-Boot Audit & P0/P1 Polish** (Fixed all Round 3 HQ/Hangar/Brig/Minigame/Combat/SRW Cut-In P0/P1 bugs: modal click-through, `[ABORT]` minigame button, exact Refit prices, 2-click Brig `CONFIRM KIA?`, Prologue defeat payout gate, `[ACE CUSTOM]` proportional HP scaling, Era 3+ Enemy Ace AP order-of-ops, `AUTO_SIM` attacker & weapon guards, SRW Cut-In intercom/fade polish).
- [x] **Stage 5A:** **Audio Mix, Streamed BGM & Standalone Export Hardening** (All 6 BGM tracks streamed `preload=false`, `audio_prefs.json` persistence, Beam Saber SFX fix, SRW Cut-In stinger, `IronVanguard.exe` crisp pixel-art Windows export config, `tools/test_release_readiness.py`).
- [x] **Module 1 (1.0):** **Arms-Dealer & Mass-Production Fly-Off Loop** (Hangar 3.0 Certified Blueprints in Fly-Off Arena, `[PROVE IN LIVE TRIAL]` combat override, Territory % × Grade-scaled royalties, 18% Playing-Both-Sides Scandal, and opposing factions deploying your exported custom mechs in their livery in `rm_combat`).
- [x] **Module 2 (1.0):** **Era 2–4 Story Arc, Faction Ultimatums & Campaign Hall of Fame** (3-way strategic Era 2–4 SRW briefings, Interactive Faction Leader Ultimatum modal, Full SRW Campaign Hall of Fame for all 4 victory paths + persistent `hall_of_fame.json` + Endless Sandbox).
- [x] **Module 3 (1.0):** **Combat Mission Variety, 4 Faction AI Doctrines & 3-Phase Crisis Boss** (Sector-advertised `DEMOLITION / ESCORT / HOLD_LINE / ELIMINATE` + `+30k Cr` bonus, 4 distinct faction AI personalities shown in HUD, 3-phase `BOSS_OUROBOROS` with SRW Cut-Ins & drone reinforcements → `CRISIS_SAVIOR` Hall of Fame).
- [x] **Module 5 (1.0):** **3 Save Slots + End-of-Turn Autosave & 3 Difficulty Presets** (Save/Load Archive Picker Modal with metadata, `STORY / MERCENARY / ACE IRONMAN` presets wired into starting funds, combat scaling & permadeath).
- [x] **Module 4A (1.0):** **Visual & Performance Polish Bundle** (Smooth SRW Cut-In portrait fade-out alpha, batched War Map 5-hex clusters, turn-cached Galactic Ace Leaderboard, VN `[ESC]` close hotkey, clean `SKIP GUIDE` label).
- [ ] **Module 4B (FINAL ART WAVE — When Image Quota Resets):** 4 remaining Wave 1b GBA SRW portraits (`spr_portrait_briggs`, `spr_portrait_zhao`, `spr_portrait_jackal`, `spr_portrait_jin`) + standalone Windows/Linux packaging.

---

### 📦 Earlier Historical Milestones (Archived):
1. **Master Animation Bible & Batch 1 (Combat Choreography & Tooling)**:
   * Established [`docs/66_master_animation_bible.md`](docs/66_master_animation_bible.md) (`160x160`, `(80, 145)` foot anchor, `#FF00FF` edge flood-fill, `0`-issue QA gate).
   * Built [`tools/audit_sprites.py`](tools/audit_sprites.py) to catch missing layer PNGs, interior pinholes, white halos, and frozen frames.
   * Regenerated `spr_ms_ironclad_fire_rifle` cleanly and implemented `scr_get_mech_barrel_socket` + modular weapon-raise fallback in `scr_draw_animated_mobile_suit.gml` and 2-phase barrel-socket retaliation in `obj_DebugManager` / `obj_BattleManager`.
2. **Batch 2 — Player PMC Foundry Combat Animations**:
   * Imported, `[APPROVED]`, and registered `fire_rifle` (10 FPS, 4 frames) and `attack_melee` (12 FPS, 4 frames) for all 3 Player PMC Lineages:
     * `spr_ms_pmc_aegis_visor_fire_rifle` & `spr_ms_pmc_aegis_visor_attack_melee`
     * `spr_ms_pmc_colossus_forge_fire_rifle` & `spr_ms_pmc_colossus_forge_attack_melee`
     * `spr_ms_pmc_stratos_vector_fire_rifle` & `spr_ms_pmc_stratos_vector_attack_melee`
   * Zero `spr_ms_pmc_*` issues in `tools/audit_sprites.py`; 100% pass on `tools/test_phase4_validation.py` and `tools/test_debug_mech_builder_and_mining.py`.
3. **Combat, Campaign & Engine Stability**:
   * Unified Single HP Bar (*Gihren's Greed* style), **5-Theater Terrain Ranks (`S/A/B/C/D`: Land, Mountain, Water, Air, Space)** + Propulsion Kits + 4-Slot Sortie Picker, Battlefield Salvage (`3/3` foreign chassis unlock), Sintered Alloy combat passives, and Post-Battle Field Repair Bay.
   * Fixed `.yy` resource linking, missing `centurion` layer PNGs, `scr_territory_process_daily_logistics` crash, and `obj_DebugManager.is_open = false` startup state.

### 🎯 Next Milestones & Missing Features (Full Roadmap in `docs/65`):
1. **Milestone 3 — UI/HUD Overlap Cleanup & Full Multi-Turn Hex Combat Playtest *(Zero Art Quota — Recommended Next)*:**
   * Fix remaining HUD overlaps (`GALACTIC INTEL WIRE` vs. Questionnaire buttons, `[PROMETHEUS-NULL]` directive bar, `SIDEREAL` vs. `[CRITICAL +100%]`, long unit callsigns vs. AP bar, `[DETACH]`/`[W:AUTO]` padding, and blocking HQ top-bar clicks behind modals).
   * Play a full multi-turn hex battle through Side-by-Side Battle Clash -> Victory AAR -> Salvage -> Post-Battle Field Repair Bay -> Save/Load.
2. **Milestone 4 — True *Gihren's Greed* Hex Mechanics & Pre-Clash Command Menu *(Core Gameplay)*:**
   * Upgrade grid distance/pathfinding from 4-way Manhattan to true 6-neighbor odd-q hex BFS + hex distance.
   * Add a pre-clash tactical stance prompt (`CHARGE / VOLLEY / DEFEND / RETREAT`) before Side-by-Side Battle Clashes, plus `BASE` hex capture & supply-line resupply rules.
3. **Milestone 5 — Complete Remaining Art Roster *(When Image Quota Resets)*:**
   * Finish final 3 Batch 3 PMC strips (`pmc_colossus_forge_destroyed`, `pmc_stratos_vector_hit_kinetic`, `pmc_stratos_vector_destroyed`) + Batch 4 faction combat strips and run `SOCKET QA [U]` in `F7`.
4. **Milestone 6 — Campaign Arc, Audio & 1.0 Release Prep:**
   * Dedicated Main Title Screen (`NEW CAMPAIGN / CONTINUE / LOAD / SETTINGS`), Era 2–3 narrative & 4 Grand Victory endings, full 16-bit synth BGM + mechanical Foley SFX pass, and standalone Windows/Linux export.

### ✅ Recently Completed (Synced to `master`):
* **Option A — True *Gihren's Greed* Top-Down Hex Tactical Map (`scr_isometric_math.gml`, `obj_BattleManager`):**
  * Converted `rm_combat` from the legacy isometric diamond grid into a clean **top-down flat-top hex tactical map** with glowing cyan movement hexes, amber/crimson attack range hexes, `BASE`/`COVER`/`E+1` terrain hexes, and crisp **hexagonal unit stack counters** (`[ACE]`, `[x3]`, unified HP bars, zero overlapping sprites).
  * Fixed `spawn_combat_projectile` routing so every player and AI engagement on the hex map launches the full-screen **side-by-side *Gihren's Greed* Battle Clash** cut-in (`start_battle_cinematic`).
* **Full Live In-Game Vertical-Slice QA (6 Fatal Runtime Crashes Fixed):**
  * Fixed `scr_territory_simulate_faction_clash` undefined crash, VN Spacebar input leak, Contract accept/fulfill array-shrink crash, `obj_BattleManager.add_log` initialization order, `show_settings_modal` uninitialized draw crash, `spawn_combat_projectile` AI attack crash, and `M`-key mute `show_toast` crash (rebound combat mute to `V`).
* **Legacy Sprite Cleanup & Batch 3 PMC Animations:**
  * Cleaned 61 legacy sprites (232 frames) via `tools/clean_legacy_sprite_audit.py` (zero pinhole defects; stripped `"ZM-11 IDLE"` watermark from `spr_ms_muramasa_idle` and white halo from `spr_ms_centurion_fire_chaingun`).
  * Imported 6 approved Batch 3 PMC strips via `tools/import_pmc_batch3_sprites.py` (0 audit issues).
* **Milestone 1 — Playable Loop & UI Glue (`obj_HQTerminal`, `scr_vn_engine`):**
  * Fixed overlapping top-bar `ADVANCE [SPC]` / `SORTIE!` buttons and added clickable `[SAVE]`, `[LOAD]`, and `[SFX:ON/OFF]` controls.
  * Expanded HQ Foundry Variant Builder with saved-variants `< / >` selector, callsign tag cycler, and live alloy-tinted `scr_draw_animated_mobile_suit` preview.
  * Surfaced active Faction Liaisons (`get_active_faction_liaison`) and adopted contract role (`[SPEC]` / `[MASS]`) on Faction Procurement Cards, and wired `ep_syndicate_standdown` (Enforcer "Ratchet" Kael).
* **Milestone 2 — GHA-07 Ironclad FN FAL–Inspired Master Base Reference & Core Suite:**
  * Generated and approved the clean FN FAL–inspired Master Base Reference (`exports/ironclad_gifs/gha07_ironclad_master_reference.jpg`, zero white halo, chunky 3D box magazine seated flush in magwell) and imported all 6 core Ironclad states (`idle`, `fire_rifle` with aim-raise anticipation, `attack_melee`, `boost`, `hit_kinetic`, `destroyed`) with updated GIFs & contact sheet in [`exports/ironclad_gifs/`](exports/ironclad_gifs/).

### ✅ Recently Completed Core Mechanics (Synced to `master`):
* **Combat & Animation Engine Fixes (`obj_BattleManager`, `obj_DebugManager`, `scr_draw_animated_mobile_suit`):**
  * Fixed ballistic barrel/recoil desync in `obj_DebugManager/Step_0.gml` using `scr_get_mech_barrel_socket`.
  * Fixed melee counter-attack selection (retaliates in place with melee instead of ranged fire; counter explosions/popups track `+ atk_dash_x`).
  * Removed duplicate procedural muzzle-flash orb when bespoke `*_fire_*` / `*_attack_*` sprites are active.
* **Unified HQ Mech Builder & Economy (`obj_GameManager`, `obj_HQTerminal`, `obj_FactionManager`):**
  * **Slice A:** Lineage-locked PMC Foundry Variant Builder (`foundry_variants`, `compute_foundry_variant_stats`, `save_foundry_variant`, `fabricate_foundry_variant`) with `C/B/A/S` Prototype Tuning scoring and `2x` Mass Production batches.
  * **Slice B:** Tiered Alloy unlock gating (`is_alloy_unlocked`) and Mining Node Hazard / Tech-Bypass or Escort CR gate (`evaluate_mining_node_access` / `deploy_to_node`).
  * **Slice C:** Faction Procurement role adoption (`SPECIALIST` vs. `MASS_PRODUCTION`) and **3-Tier Faction Liaison Roster + Alignment** (`faction_contacts`, `faction_liaisons`, `evaluate_faction_contacts`, `get_active_faction_liaison`, `get_player_alignment_summary`).

---

## 🎮 Core Systems Overview

1. **Strategic Daily HQ Loop (`obj_HQTerminal`)**:
   * Turn-based command deck with Sintering Metallurgy Crucible, R&D Tech Tree, Pilot Cantina, and Procurement Fly-Off Trials.
2. **2:1 Isometric Tactical Combat (`obj_BattleManager`)**:
   * Axonometric grid combat with localized limb destruction (Head, Torso, Left Arm, Right Arm, Legs), dynamic facings, elevation, and cover.
3. **Modular Mech Builder & Forge (`obj_DebugManager` Tab 1)**:
   * Front Mission / Gundam hangar deck with live 3D-feel previewing, 10 sintered alloy finishes, 4 quality grades (C, B, A, S), and weapons outfitting.
4. **The 3 Foundational Foundry Lineages**:
   * **Template 1: Aegis Visor Doctrine** — Medium Balanced Wanzer (Mil-spec, panoramic visor, boxy modularity).
   * **Template 2: Colossus Heavy Forge Doctrine** — Heavy Industrial Dreadnought (Cast-iron brawler, wedge blast-hood, dual exhaust stacks, hydraulic stomper boots).
   * **Template 3: Stratos Vector Doctrine** — Light Agile Recon Skirmisher (Grounded aerospace skirmisher, swept cowlings, twin binocular optics, micro-verniers).
5. **Standard Starter Kit**:
   * All base models begin unarmed and are equipped with the starter trio:
     * **Primary**: Type-90 90mm Kinetic Machine Gun
     * **Melee**: Type-1 Tactical Combat Heat Axe
     * **Shield**: Type-1 Ballistic Deflector Buckler

---

## 🧪 Automated Testing & Verification

Run the verification test suite before committing changes:
```bash
# Verify Mech Builder, 50 Distinct Looks, 10 Alloys, and 3 Lineages:
python3 tools/test_debug_mech_builder_and_mining.py

# Verify Master Campaign & Systems Integration:
python3 tools/test_phase4_validation.py
```

---

## 📂 Project Directory Structure

```text
MechMakerConcept/
├── .agents/rules/     # Automated AI rules and context refreshers
├── docs/              # Master design documents (docs 00 through 65)
├── objects/           # GameMaker Studio 2 game objects (obj_DebugManager, obj_BattleManager, etc.)
├── scripts/           # GML scripts and utility libraries
├── sprites/           # Master 160x160 pixel art mecha and UI sprites
├── tools/             # Automated Python validation and testing harnesses
└── README.md          # Project entry point and migration guide
```
