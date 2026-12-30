# Document 65: Master Session Refresher, Cross-PC Migration Handover, & Active State
**Document Version:** 4.7.0 (Updated 2026-12-29 — Branch: `master` @ `0a91d150` + War Map & 5-Theater Background Polish Pass + M2/M3 Hardening)  
**Role:** Lead Game Developer, Game Master & Technical Systems Architect  
**Target Engine:** GameMaker Studio 2 (Modern GML — LTS 2026)  
**System Integrations:** `obj_GameManager`, `obj_HQTerminal`, `obj_BattleManager`, `obj_FactionManager`, `obj_NemesisManager`, `obj_BlueprintManager`, `obj_AudioManager`  
**Purpose:** Single source of truth so ANY AI instance or developer on ANY machine pulling `origin/master` immediately knows what was just shipped, what design decisions are locked, and the exact Priority 1–4 checklist to execute next.

---

## 0. LIVE STATUS & NEXT PRIORITIZED ROADMAP (READ THIS FIRST!)

> [!IMPORTANT]
> **3-Machine Autonomous Polish Setup (`docs/71` v2.0 + `docs/73` Backlog — Active Now):**
> Because chat history does NOT transfer across PCs, **every AI session on Machine A, B, or C MUST proactively message the user on first sync** confirming this machine's role and listing the exact automations (both `sidecar-id` and Dashboard `display_name`) to enable or leave disabled (enforced via `always_on` rule `.agents/rules/session-context-refresher.md`):
>
> | Machine | Status | Automations to **ENABLE** (Notify User With Exact Display Name & `<automation-card>`) | Leave **DISABLED** |
> |---|---|---|---|
> | **`[Machine-A]`** (`/home/tom/Documents/MechMakerConcept`, `:00/:30 ET`, `[LANE-A]` GML/UI/QA) | ✅ **Aligned v2.0** (`evening` pending toggle) | 1) `overnight-ui-layout-polisher` (`3:00 AM ET`, updated)<br>2) `morning-handover-digest` (`6:30 AM ET`, updated)<br>3) `evening-ticket-fixer-qa` (`9:00 PM ET`, created `"enabled": false` pending user toggle)<br>4) `nightly-qa-codev-zip` (`11:00 PM ET`, updated) | **7 foreign sidecars removed** (`overnight-gba-art-sprint`, `early-morning-gba-art-sprint`, `wave-a-gba-art-retool`, `midday-combat-balance-audit`, `daily-economy-pacing-audit`, `daily-lore-dialogue-expansion`, `daily-blind-tester-sweep`) |
> | **`[Machine-B]`** (`/home/tom/GameMakerProjects/MechMakerConcept`, `:20 ET`, `[LANE-B]` Visual Art/Sprites) | ✅ **ALL 3 ENABLED** | 1) `overnight-gba-art-sprint` — **Overnight GBA-SRW Art Sprint #1 [Machine-B Lane] (1:20 AM ET)**<br>2) `early-morning-gba-art-sprint` — **Early-Morning GBA-SRW Art Sprint #2 [Machine-B Lane] (5:20 AM ET)**<br>3) `wave-a-gba-art-retool` — **Morning GBA-SRW Art Sprint #3 [Machine-B Lane] (9:20 AM ET)** | All other 7 sidecars |
> | **`[Machine-C]`** (Third PC, `:40 ET`, `[LANE-C]` Audits/Sims/Lore — NEVER edits `.gml`/`sprites/`) | ⏳ Pending user setup/enable | 1) `midday-combat-balance-audit` (`11:40 AM ET`)<br>2) `daily-economy-pacing-audit` (`1:40 PM ET`)<br>3) `daily-lore-dialogue-expansion` (`4:40 PM ET`)<br>4) `daily-blind-tester-sweep` (`7:40 PM ET`) | All 3 Art Sprints + all 4 Machine-A GML/UI/Zip jobs |
>
> See [`docs/71_multi_machine_agents_and_automations_registry.md`](./71_multi_machine_agents_and_automations_registry.md) Section 3.3 for full sidecar specs and [`docs/73_autonomous_polish_backlog.md`](./73_autonomous_polish_backlog.md) for the live ticket queue!

### ✅ Just Shipped & Verified (`d534a15` .. `0a91d150` + `[Machine-A]` Background Polish & M2/M3 Hardening)
1. **`d534a15` — Wave B GBA-SRW Art Started (`ZX-M03 Muramasa`):**
   * Upgraded `ZX-M03 Muramasa` (`spr_ms_muramasa_idle`) to a `160×160` 100% Original-IP GBA Super Robot Taisen sprite and exported its `2×` animated `.gif` & `.png` showcase assets to `docs/art_showcase/zaibatsu/`.
2. **`ad67cc6` — GBA-SRW Combat Juice (`obj_BattleManager`):**
   * Added anime horizontal speed-lines, melee dash & evade vernier afterimages, directional barrel-aligned starburst muzzle flashes, twin-arc cross-cleave plasma slash, and expanding impact/ricochet shockwave rings.
3. **`ebcdc4e` — Beta Polish & Wave 2 Roadmap (`docs/70`, `tools/test_release_readiness.py`):**
   * Polished the 5-Beat Salvager Opening Arc pacing/dialogue (Slide 3 BGM sync, Beat 3 radio opening, `skip_tutorial()` cleanup), fixed HQ/Battle UI modal & text-overflow issues, and restored Flagship `DIV 3–6`, Field Guide `[?]`, and Diplomatic Audience modals.
   * Upgraded Trial Arena environments & FX, added `bgm_defeat_somber` hook/fallback + `obj_AudioManager` one-shot completion cleanup, hardened `boot_log.txt` (`!= -1` / `try-catch`) & save/load release stability guards, and authored `docs/70_next_wave_feature_roadmap_and_design_brief.md`.
   * **Cold Boot Confirmed Active:** `dev_fast_boot_to_war_map = false` is already set in `objects/obj_HQTerminal/Create_0.gml` — booting straight into the Title Screen (`NEW CAMPAIGN` / `CONTINUE` / `SETTINGS` / `QUIT`) and the 5-Beat Salvager Opening Arc.
4. **`4244c66` — ALL 6 Wave 2 Passes (`H, J, K, L, M, N`) Complete (+3,894 lines across 18 files, 8/8 Python QA suites 0 errors):**
   * **Pass H (Bonds, Cartels & Auctions):** 5-turn Sovereign War Bonds, 6-turn Collapse Shorts (`2.4x` payout with conflict-of-interest anti-cheese), Allied Sub-Contracting Cartels (`+8` Arms Race/T, `12%` leak spawning Knockoff Rival Elites + weakness intel), and 4-turn Black-Market Salvage Auctions (`ACE_PART`, `RARE_DOPANT`, `ARCHEOTECH_CORE`).
   * **Pass J (Corridors, Smuggling & Audits):** Supply Corridor Integrity along War Map lanes, `faction_c` Syndicate Smuggler Charters (`"ESCORT"` intercepts), and 8-turn Foundry Compliance Audits with SIGINT falsification risk/reward.
   * **Pass K (Formations, Support Guard & CIWS):** Automatic Heroic Wingman Support Defense (SRW Cut-In + shield-arc VFX), 3 Squadron Formations, and `USN-X Hephaestus` `[OVERWATCH CIWS]` defensive envelope.
   * **Pass L (EW, Destructible Cover & Trauma Rehab):** `[EW PING]` Lock-On + 2-turn `ECM_CHAFE_CLOUD`, Destructible Cover (`220 → 100 → Craterization`), and Pilot Trauma with Medbay Neuro-Counseling & Zaibatsu Cyber-Splice rehab.
   * **Pass M (Counter-Hegemony, Peace Summits & Endless Ops):** Multi-Polar Counter-Hegemony Bloc escalation, Sol Peace & Partition Conference, and Victory-Path-Specific Endless Contracts (`RECONSTRUCTION`, `ANTITRUST_DEFENSE`, `VOID_ANOMALY`).
   * **Pass N (Power-Fantasy NG+ Vault, Mutators & Ironman Scoring):** `legacy_vault.json` NG+ carrying all 3 heirlooms together (`crucible_tier >= 2` unseal), 4 combinable Title Screen Mutators, and Ironman (`1.5x`) Hall of Fame scoring.
5. **`c8e0418` — Wave 2 Gate 2 Cross-Module Fixes & Stage 8 QA (`[Machine-A]`, 8/8 Python QA Suites Passing):**
   * **Cross-Module GML Fixes:** Single-ticked `evaluate_counter_hegemony_bloc()` + added `peace_annex_only` truce protection in `scr_territory_resolve_ai_skirmishes()`; added `war_demographics.faction_e` & `arms_race_state.faction_f` parity so War Bonds/Shorts work cleanly across all 6 factions; forwarded `mission_objective` & `is_smuggler_intercept` in `pending_sector_defense` for Smuggler `"ESCORT"` intercepts; added `scr_load_game()` `else` reset defaults for Wave 2 structs (`blueprint_weakness_bonuses`, `subcontract_arms_race_heat`, `counter_hegemony_bloc`, etc.); wired `obj_BattleManager` Pass M `VOID_ANOMALY` Ouroboros boss hook, `endless_contracts_completed` AAR tracking, `salvage_double_active` (`2.0x` Liquidation) salvage multiplier, and `ANTITRUST_DEFENSE` penalty & auction variety polish.
   * **Stage 8 / Pass M Regression Tests & Multi-Machine Registry (`docs/71`):** Added Stage 8 & Pass M regression checks in `tools/test_main_gameplay_loop.py` and `tools/test_refined_combat_system.py` (all 8/8 Python QA suites passing), refreshed `docs/65` & `docs/69`, and added `docs/71_multi_machine_agents_and_automations_registry.md`.
6. **`[Machine-B]` Priorities 1–4 Shipped (`f4cff1c`, `cd9a6da`, `a5e0c24` + M4):**
   * **Priority 1 (`f4cff1c`):** Full Wave B + C 100% Original-IP GBA-SRW Art Sprint (all 23/23 rival & flagship idle sprites + 21/21 `_back_idle`s + `spr_ms_martian_seeker_idle_strip4.png` + 4 Stage 2B `200×200` Gate 5 audited portraits `briggs`/`zhao`/`jackal`/`jin` + `characters_roster.json` / `scr_nemesis_system.gml` / `scr_mobile_suit_database.gml` wiring + `docs/art_showcase/` 2× GIF/PNG exports).
   * **Priority 2 (`cd9a6da`):** Audio hook & `.yy` metadata verification (all 6 `bgm_*` streamed `compression: 3`, `preload: false`; added `audience_faction_f` + `audio_exists()` guards in `scr_audio_manager.gml`; no synthesis).
   * **Priority 3 (`a5e0c24`):** Clean Proton `GMAssetCompiler.exe` compile (`COMPILE_EXIT=0`) + live multi-turn Wave 2 `Runner.exe` playtest & Blind-Tester audit (`0` Code Errors, clean `boot_log.txt`, 3 runtime crash fixes + UI/ASCII glyph polish, untracked `MechMakerConcept_1.0_CoDev_Playtest.zip` & standalone `IronVanguard.exe` smoke test).
   * **Priority 4 (`2f5490b`):** Upgraded all 21 multi-frame 4-frame `160×160` `_fire*` / `_attack_*` / `_hit_kinetic` combat strips across the 3 PMC Lineages (`Aegis Visor`, `Colossus Forge`, `Stratos Vector`) + Wave B Core 4 (`TH-C02 Centurion`, `OC-A01 Aether Striker`, `RS-H12 Hyena`, `Martian Seeker`), polished `spr_ms_pmc_stratos_vector` crest per Gate 5, registered `spr_ms_pmc_stratos_vector_hit_kinetic` & `spr_ms_martian_seeker_attack_melee` in `MechMakerConcept.yyp`, and fixed combat lookup / `_has_bespoke_fire_spr` / `obj_DebugManager` hit-sprite wiring.
7. **`[Machine-B]` Open-Item Polish & Era-0 Vehicle Repair (`41a35f8`):**
   * **Era-0 Vehicle `_fire` Parity & Barrel Sockets:** Upgraded 8 legacy Era-0 vehicle `_fire` strips (`spr_veh_terran_skyhammer_fire`, `spr_veh_terran_sabre_fire`, `spr_veh_colony_stiletto_fire`, `spr_veh_colony_dart_fire`, `spr_veh_syndicate_chopper_fire`, `spr_veh_syndicate_bomber_fire`, `spr_veh_zaibatsu_rotor_fire`, `spr_veh_zaibatsu_drone_jet_fire`) to 4-frame `160×160` GBA-SRW strips (`origin=(80, 145)`) achieving `12/12` Era-0 vehicle `_fire` parity; updated `scr_get_mech_barrel_socket()` (`mech_type`-first resolution, 12 `veh_*` sockets, and `ms_syndicate_marauder_02` precedence fix before `hyena`).
   * **Top-Down Hex Token Audit & Lookup (`28/28`):** Upgraded 23 `spr_tok_*` `48×48` tokens (including 6 Gate-5 IP fixes + 4 normalized `origin=9` `(24, 24)`) and hardened `get_unit_token_sprite()` in `obj_BattleManager/Create_0.gml` for canonical DB IDs and custom/player blueprint aliases.
   * **Portraits, Roster Sync & ASCII Hygiene:** Wired Stage 2B portrait assignments (`elysium`, `torval`, `kuroda`) across synced 207-entry `datafiles/characters_roster.json` & `characters_roster.json`, and cleaned non-Latin1 characters out of `obj_BattleManager` (`Step_0.gml`, `Draw_0.gml`, `Draw_64.gml`).
   * **Regression & Live Proton Verification:** Added `tools/test_release_readiness.py` Checks 13–18 (10/10 QA suites passing), wiped `GMS2CACHE/MechMakerC_8956F5AE`, compiled `MechMakerConcept.win` via Proton `GMAssetCompiler.exe` (`COMPILE_EXIT=0`), and verified full live `Runner.exe` hex combat & `S-10 Dart` Era-0 clash with `0` `Code Error` popups.
8. **`[Machine-B]` Wave 3 Pre-1.0 Expansion & Polish Pipeline (`W3-A`..`W3-E` + Final Live Proton Verification):**
   * **W3-A (`add847f`) — Core Wave 3 Gameplay, Strict Preset Balance, `settings.json` & Polish:**
     - **SRW Twin / Combo Team Attacks:** Adjacent wingman (`hex_dist == 1`), `Bond >= 2` or `>= 2` shared sorties (`scr_pilot_get_shared_sorties` / `scr_pilot_record_shared_sorties`), and `SP >= 35`; `[T] TWIN ATTACK` HUD button + hex gold link + 5th `CLASH_PROMPT` option; Dual SRW Cut-In Banner (`draw_srw_cutin_banner()` + `trigger_dual_srw_cutin()`) calling `scr_audio_duck_bgm(0.35, 60)`; dual-unit 2D Duel Clash & non-duel fallback dealing `1.65x` combined damage ignoring `35%` armor (`0.65` factor); Field Guide `[?]` Entry 12 + `tools/test_refined_combat_system.py` Section 10.
     - **Strict Difficulty Preset Balance (`STORY` / `STANDARD` / `IRONMAN`):** Unified `get_difficulty_profile()` on `obj_GameManager` spanning economy, Era 1–4 enemy scaling, base healing, ICU bonus, KIA penalty, and `1.5x` Ironman HoF multiplier, verified via headless Turn 1 -> Era 4 Ouroboros Boss -> NG+ simulation (`tools/sim_difficulty_balance.py` + `tools/test_main_gameplay_loop.py` Stage 9).
     - **Persistent `settings.json`:** `scr_get_default_settings()` / `scr_load_settings()` / `scr_save_settings()` / `scr_apply_settings()` with all 9 required keys (`master_volume`, `bgm_volume`, `sfx_volume`, `master_muted`, `bgm_muted`, `sfx_muted`, `fullscreen`, `combat_speed`, `duels_enabled`), `try/catch` & `!= -1` guards, legacy `audio_prefs.json` migration, `cinematic_speed_accum` sub-step safety, and `tools/test_release_readiness.py` Check 19.
     - **Quick-Win Polish:** Cleaned all 119 non-Latin1 glyphs across 8 GML files (`obj_GameManager`, `scr_nemesis_system`, `scr_research_tree_system`, `scr_vn_engine`, `scr_territory_war_system`, `obj_FactionManager`, `obj_BlueprintManager`, `scr_alloy_discovery_codex`), restored ASCII `[APEX BOSS] OUROBOROS` badge & `APEX CRISIS [K]` button, and modernized `tools/test_goal_g_exhaustive.py:67`.
   * **W3-B (`672b704`) — Terran Coalition Combat Strips (12 Strips + Ironclad Cleanup & Wiring):** Upgraded/created 4f `160×160` `_fire`, `_attack_melee`, `_hit_kinetic` strips (`origin=9 (80, 145)`) for `TH-M04 Ballista`, `TH-T09 Trenchcoat`, `TH-S01 Siegebreaker`, and `TH-X04 Titan Prime` + cleaned `spr_ms_ironclad_fire_rifle` magenta fringes; wired `.yyp`, `scr_ms_db_get_roster()`, `scr_get_mech_barrel_socket()`, and `obj_BattleManager.get_unit_sprite()` Step 2/3 action resolution (`353` sprites, `0` issues).
   * **W3-C (`4a1d131`) — Outer Colony League Combat Strips (15 Strips + Wiring & Gate 5):** Upgraded/created 4f `160×160` combat strips (`origin=9 (80, 145)`) for `OC-K02 Kepler`, `AOD-01 Sylph Interceptor` (`zephyr`), `OC-O08 Oberon`, `OC-X04 Chronos Sovereign` (replaced legacy Gate-5 V-fin), and `Cassian Custom`; split `zephyr`/`sylph` out from `aether` in `scr_get_mech_barrel_socket()` and fixed `"sylph"` shadowing in `get_unit_sprite()` (`358` sprites, `0` issues).
   * **W3-D (`2830b23`) — Rim-Syndicate Cartel Combat Strips (15 Strips + Facing/Origin=9 Normalization & Wiring):** Upgraded/created 4f `160×160` combat strips for `RS-G04 Gorgon`, `RS-B06 Bloodhound`, `RS-V03 Vandal Scrapper`, `RS-M02 Marauder Brawler`, and `RS-R09 Iron Reaver`; unified all 5 Syndicate `_idle` + `_hit_kinetic` + `_fire` + `_attack_melee` strips to 3/4 FRONT-RIGHT (`xscale = +1`), normalized `origin=0`/`yorigin=144` to `origin=9 (80, 145)`, and removed `"marauder"` shadowing by `"hyena"` (`363` sprites, `0` issues).
   * **W3-E (`833ac8b`) — Apex Zaibatsu Combat Strips (18 Strips + Kamaitachi Boost Fix & Wiring):** Upgraded/created 4f `160×160` combat strips for `ZX-K03 Kamaitachi`, `ZX-R04 Ronin`, `ZX-K07 Kage`, `ZX-T09 Tessen`, `ZX-M03 Muramasa` (replaced legacy red V-fin strips with Priority 1 obsidian/cyber-teal), and `Takahashi Custom`; cleaned `#FF00FF` flare + `origin=9` on `spr_ms_kamaitachi_boost`, wired `muramasa` strips in `scr_ms_db_get_roster()`, split `kamaitachi` & `muramasa` barrel sockets, and removed `"ronin"` shadowing (`367` sprites, `0` issues).
   * **Live Proton Verification & Final Runtime Polish:** Compiled `MechMakerConcept.win` via Proton `GMAssetCompiler.exe` (`COMPILE_EXIT=0` after `GMS2CACHE/MechMakerC_8956F5AE` wipe), verified live `Runner.exe` (`settings.json` persistence across restart, Title-Screen `CONTINUE` -> `AUTOSAVE` load, `Stratos Ace` + `Colossus Forge` Twin Attack + Dual SRW Cut-In + `TH-X04 Titan Prime` duel clash with `0` `Code Error` windows & clean `boot_log.txt`), and fixed 3 live-caught bugs (`c_cyan -> c_aqua` in `scr_save_system.gml`, Title-Screen Load Modal same-frame click-through + Tab 2 Hotkeys spacing in `obj_HQTerminal/Draw_64.gml`, and `Stratos Ace` `sprite_asset`/`mech_type` sync + Duel Clash top-right `[F7: DEBUG]` clearance in `obj_BattleManager`).
   * **Parallel `[Machine-A]` Delivery (`aa22853`):** Iconic Cast Deepening & SRW Ace Fantasy Pass (16 Tier 3–4 Aces enriched with `ace_livery`, `ace_active_skill`, `ace_passive_aura`, 7-stage `rivalry_dialogue` + 12 `cross_character_banter` pairs, `scr_ace_*` GML helpers, `docs/68` Part E, `docs/72`).
9. **`[Machine-A]` `c27903c` — Proton Live Pass & Stability Polish (`11/11` QA, `IGOR_EXIT=0`):**
   * Fixed `active_combat_context` lethal-kill crash, hardened `scr_save_system.gml` persistence, separated Mars & Sidereal diplomatic audience rooms, added modal click-through guards, and polished UI across 13 files (`+425/-232` lines).
10. **`[Machine-A]` `5a89060` — Flagship Siege Protocol & Campaign Goals Unification (`docs/64`, `15/15` QA, `IGOR_EXIT=0`):**
   * Added Map 24 (`USN-X HEPHAESTUS // EXTERIOR HULL`), 3-wave boarding escalation across all 6 factions, Point-Defense Flak (`process_flagship_siege_turn_step()`), 20-turn asymmetric `offensive_broken_turns` lockout, HQ Red Alert (`OPERATION FORGE BREACH`) & Game Over (`FOUNDRY CAPTURED`) modals, Unified Campaign Victory (`pending_victory_modal`, `showing_victory_modal`, Endless Ops bridge), 3-Tier Campaign Horizon (`HORIZON` tab in War Ledger + `PHASE X/3` Dossier badge), and Visible War-Map Rollouts (`scr_territory_get_garrison_spec` reflecting `deployable_mechs[0]` + `mass_production_contracts`) across 17 files (`+1,963/-176` lines).
11. **`[Machine-A]` Post-`5a89060` Live Proton `DISPLAY=:0` Verification & Defect-Hardening Pass (`IGOR_EXIT=0`, `4/4` Live Scenarios PASS):**
   * **Live Proton Harness (`tools/qa_live_proton_flagship_siege_and_horizon.py`):** Clean-compiled `MechMakerConcept.win` via Proton `Igor.exe` (`IGOR_EXIT=0`) and verified 4/4 scenarios on `DISPLAY=:0` with `0` `Code Error` windows and clean `boot_log.txt`: (A) War-Map Rollouts (`spr_mini_ms_*`) + Campaign Horizon (`PHASE X/3` & `[CAMPAIGN HORIZON]` toggle), (B) Map 24 Flagship Siege Victory via `AUTO_SIM` (PD Flak, Wave 1->3 Champion Cut-In, `+250k Cr`, `20T` lockout, `debrief_modal_open` dismissal), (C) Map 24 1-HP Defeat -> `FOUNDRY CAPTURED` Game Over -> Save Slot load recovery, and (D) Unified Victory `campaign_victory_data` `scr_load_game()` round-trip -> `[ENDLESS SANDBOX]`.
   - **6 Hardening Fixes Landed:**
     1. Fixed fatal `_fac_norm` nested-function closure crash in `obj_BattleManager/Create_0.gml` (`_make_siege_unit(..., _fac_id)` across all 4 calls), clamped Wave 3 `_named_rv.era_tier` bounds, and synced `_hu.hp` on PD Flak hits in `process_flagship_siege_turn_step()`.
     2. Fixed `spr_ms_siegebreaker_fire` -> `spr_ms_siegebreaker_anchor` idle/blueprint sprite references in `obj_BattleManager/Create_0.gml:1568` and `obj_BlueprintManager/Create_0.gml:334,370`.
     3. Serialized & restored `campaign_victory_data` (with legacy fallback struct synthesis when `pending_victory_modal || campaign_won`) and `has_seen_ep01` / `has_seen_cabin_intro` in `scripts/scr_save_system/scr_save_system.gml`.
     4. Initialized `has_seen_ep01 = false; has_seen_cabin_intro = false;` in `obj_GameManager/Create_0.gml`, fixed `variable_struct_exists` -> `variable_instance_exists` checks in `obj_HQTerminal/Create_0.gml`, and suppressed VN triggers (`ep_01_inauguration`, `ep_00_cabin_discovery`, `ep_foundry_calibration`, `ep_syndicate_standdown`, `pending_memorial_wake`) while post-battle debrief, siege, game-over, or victory modals are active (`obj_HQTerminal/{Create_0,Step_0}.gml`).
     5. Dynamically sized `debrief_modal_open` (`_dbw = 580`, `_dbh`, `_db_by`) from wrapped `ACE COMM // ...` height in `obj_HQTerminal/Draw_64.gml` so banter never overlaps `[REPAIR ALL & RETURN]`.
     6. Widened and centered `[PROCEED TO HQ COMMAND TERMINAL]` (`_btn_p_w = max(380, string_width(...) + 40)`) in `obj_BattleManager/Draw_64.gml`.
12. **`[Machine-B]` `fe1dfbf` — Operation Clean Crucible & Iron Vanguard 1.0 RC2 (`A-001..A-028`, `19/19` QA + Live Proton `DISPLAY=:0` Pass):**
   * Resolved all 28 `[LANE-A]` RC2 backlog tickets (`A-001..A-028`) across Engine/Economy/Persistence/Audio (`obj_GameManager`, `obj_FactionManager`, `scr_territory_war_system.gml`, `scr_save_system.gml`, `narrative_events.json` mirrors, `rm_init/RoomCreationCode.gml`, `obj_AudioManager`), Tactical Combat/Flagship Siege (`obj_BattleManager`), HQ Terminal/Crucible/Calibration/Intel Wire (`obj_HQTerminal`), and Test/Sim alignment (`tools/*.py`, including `tools/test_rc2_gate2_regressions.py`).
   * **Verification:** Gate 1 (`19/19` QA suites + `367/367` sprites + all 8 `[GML CHECK]` anomalies fixed + `[RC2 CHECK]`/`[RC2 AUDIT]` passing) and Gate 2 (`3` Reviewer shards `[APPROVED]` + Challenger 1 regressions + Challenger 2 clean Proton `GMAssetCompiler.exe` `COMPILE_EXIT=0` & live `Runner.exe` `DISPLAY=:0` Scenarios A-D `0` errors).
   * **Next Active Sprint (`4bf93fe` + `C-004`):** `[Machine-C]` landed `4bf93fe` (*Railroad Tycoon* Competitor AI Antagonist spec `docs/75_competitor_antagonist_tycoon_spec.md` + `tools/sim_competitor_ai.py` + `A-029..A-033`), and `C-004` is now **UNBLOCKED** for `[Machine-C]`'s post-fix Blind-Tester Re-Audit while `[LANE-A]` queues `A-029..A-033`.
13. **`[Machine-B]` `acf5db7` — Railroad Tycoon Competitor AI Antagonist (`A-029..A-033`, `C-005`) & `C-004` Re-Audit (`21/21` QA + Live Proton `DISPLAY=:0` Pass):**
   * **End-to-End Competitor AI Antagonist System (`A-029..A-033`):** Implemented the per-turn 5-stance AI decision loop (`CLAIM_NODE`, `UNDERCUT_TENDER`, `STEAL_TECH`, `ROLLOUT_MS`, `SABOTAGE_RIVAL`) with `alpha_player(t, D)` scaling (`STORY`/`STANDARD`/`IRONMAN`), `100%` zero-sum Sol market pool conservation (`reconcile_market_share_pool()` / `transfer_market_share()`), 20-node `owner_id`/`CORP_CONTROLLED`/`DESTROYED` mining race preserving `ACTIVE_MINING` + resource-denial scarcity surcharges + restored `war_map_mode == 1` `[MINING (20)]` UI, 3-way non-destructive blueprint/alloy espionage + `player_rd_freeze_turns` + Counter-Espionage Raid + `obj_NemesisManager` `faction_a..d` mapping, `node_distress_mult` + `51%` trial veto/edge + Path A (`51%`/`100%`) & Path B (`can_launch_hq_strike`, `launch_hq_strike_battle`, `execute_corporate_hq_strike`, `60%/40%` redistribution) with unified `!is_eliminated` gates, `datafiles/competitor_ai_lore.json` `.yyp` bundling & HQ Stock Exchange/Intel Wire wiring, and `scr_save_system.gml` persistence + legacy isolation (`reset_rival_corporations_baseline()`).
   * **`C-004` & `C-005` Verified:** Fixed `skip_tutorial()` `part_composition` (`a022_skip_tutorial_part_composition=True`, `15/15` `[RC2 AUDIT]` + `10/10` `[RC2 CHECK]`), extended `tools/sim_competitor_ai.py` with `verify_live_gml_competitor_contracts()`, and added `tools/test_competitor_ai_antagonist.py` (including 4 Gate 2 defect regressions).
   * **Verification:** Gate 1 (`21/21` QA suites + `367/367` sprites, wiped `GMS2CACHE/MechMakerC_8956F5AE`, Proton `GMAssetCompiler.exe` `COMPILE_EXIT=0`, live Proton `Runner.exe` `qa_live_proton_flagship_siege_and_horizon.py` + Competitor AI Stock Exchange/Mining/HQ Strike smoke check `0` Code Errors) and Gate 2 (`2` Reviewer shards `[APPROVED]` + Final Challenger `[APPROVED]`). All `A-029..A-033`, `C-004`, and `C-005` tickets marked `DONE:acf5db7` in `docs/73`.
14. **`[Machine-A]` `0a91d150` Sync, War Map & 5-Theater Background Polish Pass, & Live Proton 5-Theater Audit (`22/22` QA + `IGOR_EXIT=0`):**
   * **Live-Tested Verification Matrix (So `[Machine-B]` & `[Machine-C]` Know What Has Already Been Tested Live on `DISPLAY=:0`):**
     - ✅ **Tested & PASS Live (`IGOR_EXIT=0`, `0` Code Errors, Zero `AUTO_SIM`):**
       - Strategic Sol System War Map (`spr_bg_warmap_deck`, Earth/Space/Mars theaters, `[MINING (20)]`, Mars Blackout/Unlock + `F5`/`F9` `mars_unlocked` save/load).
       - Competitor AI Stock Exchange (`[4] CONTRACTS`, Era bar clearance, market share pool).
       - Flagship Siege & Campaign Horizon (`tools/qa_live_proton_flagship_siege_and_horizon.py` **4/4 Scenarios PASS**).
       - **All 5 Tactical Battle & 2D Duel Clash Theaters (Manual Ranged & Melee Attacks, 2D Duel Clash ON):** `EARTH_BADLANDS`, `COASTAL_WATER`, `DEEP_SPACE`, `MARS_SLAG`, `HEPHAESTUS_HULL` (plus `WASD` vs `[A]`/`[S]`/`[D]` hotkey fix, Phase 2–4 melee dash decay, Phase 4 counter-slash targeting, Phase 3 vertical popup spacing, and `_shut >= 106` telemetry threshold).
       - **22/22 Python QA Suites (`/usr/bin/python3`):** **100% PASS** (`378` sprites audited, `0` issues).
     - 🎯 **Open Action Items Relayed to Other Machines (`docs/73_autonomous_polish_backlog.md`):**
       - **`[Machine-B]` (`[LANE-B]`):** **`B-007`..`B-011`** (`P0`: `spr_ms_pmc_aegis_visor`, `spr_ms_pmc_colossus_forge`, `spr_ms_pmc_stratos_vector`, `GHA-07 Ironclad` `_attack_melee`/`_hit*` Zaku-morph fix; `P2`: `spr_ms_ballista_*` chest vents).
       - **`[Machine-A]` (`[LANE-A]`):** **`A-034` Part 1 (`OPEN`)** (`P2`: realign `stratos` muzzle socket after `B-009` completes; **`A-034` Part 2 DONE** — condensed-squad melee timing & `scr_ms_db_get_unit_sprite()` fallback).
   * **Merged Polish Pass (`f31c1328` rebased onto `0a91d150`):** Preserved 11 new `683x384` `spr_bg_*` sprites (`spr_bg_warmap_deck`, 5 `spr_bg_arena_*`, 5 `spr_bg_duel_*`), 5 upgraded `spr_loc_*`/`spr_map_*` assets, 8 live Mars territory IDs + 5 legacy aliases in `scr_territory_get_battle_map_id()`, War Map radar sweep/beacons/Red Crypt blackout, and `resolve_arena_theater()` cross-milestone `_is_space_ctx` routing for Orbital HQ Strikes & Shadow Raids (`tools/test_background_upgrades.py`).
   * **Live Proton `DISPLAY=:0` Verification & 11 Runtime/QA Fixes:** Clean-compiled via `runtime-2026.1.1.30` `Igor.exe` (`IGOR_EXIT=0`), passed `qa_live_proton_flagship_siege_and_horizon.py` `4/4` (`0` Code Errors), and manually playtested all 5 combat theaters (`EARTH_BADLANDS`, `COASTAL_WATER`, `DEEP_SPACE`, `MARS_SLAG`, `HEPHAESTUS_HULL` with 2D Duel Clash ON, zero `AUTO_SIM`), War Map `[MINING (20)]`, Mars Blackout/Unlock, and Competitor AI Stock Exchange. Fixed `WASD` camera/combat hotkey conflict (`obj_BattleManager/Step_0.gml`), War Map/Dossier label collisions (`obj_HQTerminal/Draw_64.gml`), `deployable_mechs` `sprite_asset` fallback & melee `atk_dash_x` decay (`obj_BattleManager/Create_0.gml`), `mars_unlocked` save persistence (`scripts/scr_save_system/scr_save_system.gml`), dynamic `THEATER: MARS/SPACE` HUD (`obj_BattleManager/Draw_64.gml`), stale Brig UI assertions (`tools/test_goal_e_exhaustive.py`), and 5 Gate 2 Challenger live-verified GML fixes (counter `melee_cleave_target = 0` targeting `340 + atk_dash_x`, Phase 3 damage popup spacing `394`/`422`/`452`, shutter bottom telemetry threshold `_shut >= 106`, Mars Blackout `_mb_y1 = _rad_y + 34` header clearance, and Stock Exchange `_era_y = _ry + 30` / `_cd_y_start = _mbar_y + _mbar_h + 8`, re-verified `IGOR_EXIT=0` + `4/4` Proton + 4 live screenshots).
   * **`[LANE-B]` Animation Relay & Follow-Up (`docs/73`):** Filed `OPEN` `[LANE-B]` tickets **`B-007`..`B-011`** for `[Machine-B]` (PMC Aegis Visor IP/hit-swap/frame-3 artifact, Colossus Forge GM-clone vs heavy dreadnought doctrine, Stratos Vector V-crest/wing-pack & barrel muzzle height, Ballista minor UC chest vents, and `GHA-07 Ironclad` Zaku-clone morph across `hit`/`melee` strips vs `spr_ms_ironclad_idle`) plus `[LANE-A]` follow-up **`A-034`** (paired `stratos` socket alignment `OPEN` waiting on `B-009`, condensed-squad melee timing & sprite lookup fallback now complete in Part 2).
15. **`[Machine-A]` Sidecar v2.0 Alignment, `A-034` Part 2 & Crucible / Calibration / Stock Exchange UX Polish (`22/22` QA + `IGOR_EXIT=0` + Live Proton):**
   * **Sidecar v2.0 Alignment (`/home/tom/.gemini/config/sidecars/`):** Removed all 7 foreign `[Machine-B]`/`[Machine-C]` sidecar folders, updated `overnight-ui-layout-polisher`, `morning-handover-digest`, and `nightly-qa-codev-zip` to `docs/71` v2.0 (`[Machine-A]`, `docs/73` `[LANE-A]` queue, `git pull --rebase`, 22-suite `/usr/bin/python3` QA grants), and created `evening-ticket-fixer-qa` (`9:00 PM ET`, `"enabled": false` pending user toggle).
   * **`A-034` Part 2 (`obj_BattleManager/Create_0.gml`, `scr_mobile_suit_database.gml`, `docs/73`):** Fixed condensed-squad melee timing (`_cond_mult = 1.4` for melee, `645.0` dash reach, bounded Phase 1/2 post-cleave recovery `_t >= 65 && _t <= 85`) and added `mech_type`/`chassis_id`/`blueprint_id` fallback + lowercase `_short_aliases` map in `scr_ms_db_get_unit_sprite()` when `id` is an instance ID (e.g., `"ALLIED_0"`). `A-034` Part 1 (`stratos` `_my_off` socket realignment) remains `OPEN` waiting on `[Machine-B]` `B-009`.
   * **UX & Game-Feel Polish (`obj_HQTerminal`, `obj_GameManager`, `scr_save_system.gml`):**
     - **Alloy Crucible:** Hoisted target-window/Forge-tier locals, added animated furnace heat-ember pulse + rising ember motes, optimal-band brackets + `LV.0-5` tier pips, and quench flash grade stamp + `snd_ui_stamp` (`audio_exists()`-guarded) audio feedback.
     - **5-Stage Mech Calibration:** Added cross-stage hit/miss flash rings, screen-pop border/text badges (`build_mg_trigger_feedback`, decaying in `Step_0.gml` across stage transitions into Stage 5), per-stage seam/TTL/shot progress indicators, and `audio_exists()`-guarded `snd_ui_confirm`/`snd_impact_armor`/`snd_alarm_critical` cues.
     - **Competitor AI Stock Exchange:** Added live market-share trend delta tracking (`prev_market_share_pct` / `pmc_prev_market_share_pct` snapshotted per turn & persisted in `scr_save_system.gml`) + `+N%`/`-N%`/`0%` badges, crisp `51%` hostile-takeover threshold markers on both the global share bar and split card Hostility/Equity bar, hovered corp-card/button highlights, and trade/ops UI SFX.
   * **Verification:** Clean Proton `runtime-2026.1.1.30` `Igor.exe` compile (`IGOR_EXIT=0`), live non-autoresolved `DISPLAY=:0` Proton `Runner.exe` checks (`0` Code Errors, clean `boot_log.txt`), and all `22/22` `/usr/bin/python3` QA suites passing (`0` errors, `378/378` sprites audited).
16. **`[Machine-A]` 15 User Playtest Fixes (Groups 1–4, R1–R5) + Gate 1 & Gate 2 Verification (`23/23` QA + `IGOR_EXIT=0` + Live `Runner.exe`):**
   * **Group 1 — Intro, Silent Protagonist, 4-Step Tutorial & Era-0 Gate (`scr_vn_engine.gml`, `obj_GameManager`, `obj_HQTerminal`, `obj_FactionManager`, `obj_BattleManager`, `docs/73`):** Restricted intro & initial pirate battle speakers to Player + `HEPHAESTUS OS` (numeric `portrait: noone` + `is_numeric` guards + procedural `scr_vn_draw_ai_chipset_portrait` + `B-020` `[LANE-B]` ticket), suppressed spoken player battle barks via `pilot_is_player` (preserving M53 NPC lines & `"Operator"` HUD), enforced `is_starter_frame` trial rejection + non-auto-trial `patron_summons_modal` + 4-step guided pipeline (`1: Mine Ore -> 2: Forge Alloy -> 3: Build Mech in Hangar -> 4: Submit New Suit to Faction Trial`), and gated Era-0 trial incumbents strictly to conventional vehicles (`veh_terran_mammoth`, `veh_colony_gunship`, `veh_syndicate_technical`, `veh_zaibatsu_kurogane`) in both `get_incumbent_specs` and `start_military_trial_showcase` (`_ms_race_live = (_cur_era >= 1)`).
   * **Group 2 — Crucible, 118-Element Hopper, Quench, Codex, Hotkeys & `MENU` (`obj_HQTerminal`, `obj_BattleManager`, `scr_alloy_discovery_codex.gml`, `scr_save_system.gml`):** Fixed `>4000 PSI` / `>3500 C` volatility + `crucible_volatility_cause` + hopper `"IN:X | OWN:Y"` clamp, surfaced owned 118 Periodic Table elements (`get_owned_periodic_elements`, purge refund) & plain-English Quench Bath live stat deltas, added Codex recipe pre-check & auto-load (`crucible_load_codex_recipe`), unbound `vk_space` from `end_turn()`, and wired working `[SAVE GAME]` / `[LOAD SAVE]` / `[RETURN TO TITLE SCREEN]` inside both HQ & Battle `MENU` modals.
   * **Group 3 — Trials Depth, Hephaestus Fabrication Bays, Licensing & 8-Turn Exclusivity (`A-037`, `scr_research_tree_system.gml`, `obj_GameManager`, `obj_FactionManager`, `obj_HQTerminal`):** Stopped `MECH_ORDER` spam (`FLASHPOINT`/`SORTIE` fallback), displayed trial reactions/intended role/order schedules, integrated finite `USN-X Hephaestus` Fabrication Bays + 6-tab `[FABRICATION]` Research branch, wired real `source_mech_id`/`source_blueprint_id` + eager material grants + `[SELL BLUEPRINT LICENSE]` (0 bays), and enforced 8-turn `exclusivity_turns_left` lockout across Hangar/Blueprints/Trials/Save.
   * **Group 4 — SRW Duel Choreography Engine (`A-043`, `A-044`, `obj_BattleManager`, `scr_draw_animated_mobile_suit.gml`):** Wired `16/16` `spr_cutin_*` slash-banners, `1.0x -> 1.45x` 2D duel-stage zoom, diagonal speed-lines, `hitstop_frames`, `atk_recoil_x`/`def_recoil_x` springs, `EARLY_GROUND` vs `ADVANCED_FLIGHT` entry choreography, and `_attack_ace` pose hook.
   * **Verification:** Reconciled `test_onboarding_tutorial_pipeline.py` & `test_flagship_siege_mechanic.py`, added `tools/test_playtest_15_fixes.py` (including all Gate 2 & Repair Iteration 2 regressions), passed **23/23** `/usr/bin/python3` QA suites (`0` errors, `405` sprites audited, pure ASCII GML, `0` `sprites/`/`datafiles/` edits), compiled cleanly via `Igor.exe` (`IGOR_EXIT=0`), and verified live `Runner.exe` (`gamescope` headless, `0` Code Errors, clean `boot_log.txt`).

### 🧱 Earlier Shipped Beta / 1.0 Foundations (Already Live on `master`)
* **5-Beat *"Lone Salvager & USN-X Hephaestus"* Opening Arc & Crucible Alchemy:** Full cold-boot Title Screen (`dev_fast_boot_to_war_map = false`), `0` starting mechs → Cold-Start Crucible → Bay 1 assembly → Pirate Boarding Defense → 3-way Superpower Trial summon; plus Discovery Codex `[RE-COOK]`, 4 Quench Baths, 118-Element Rare Dopants, Stat-Threshold Trait Synthesizer, Custom Naming, Patent Royalties, and 3 Spec Tenders (`scr_save_system` persistent).
* **Animated 4-Stage Military Adoption Trials (`obj_HQTerminal`, Passes 1–3):** Era-accurate conventional & rival MS competitors, Pre-Trial VS Lineup + Test Pilot Picker, PiP telemetry feed, `+25%` Blowout Bidding War betrayal, 3-Way Deals, and live Frontline Rollout across `obj_FactionManager.territory_database` & `rm_combat`.
* **War Map, Tactical Hex Combat, Living Pilots & Hangar 3.0:** Movable `USN-X Hephaestus` + Orbital Strike, compact frontline hex combat with Unified Hull HP, 55% stack splash, 4 Faction AI Doctrines, 3-Phase Era 4 Boss (`BOSS_OUROBOROS`), SRW Spirit Commands & Cut-In Flash Banner, 207-character `obj_NemesisManager` Rank-to-Ace progression + Merciful Permadeath + *Dragon Force* Brig + Ghosts of the Hangar Memorial Wake, Hangar 3.0 3-subtab Unified Mech Builder (`[1. MY FLEET & REFIT]`, `[2. MECH BUILDER]`, `[3. PILOTS & HIRING]`), Pilot-Earned `[ACE CUSTOM]` bonds, Pass B/C/E (Named Rivals, Embargoes, Ace Part Salvage, 5 Faction Leader Audience Rooms), 3 Manual Save Slots + Autosave + 3 Difficulty Presets, and Wave A `12/12` GBA-SRW sprites + `25/25` SFX + `5/6` full-length `.ogg` BGM tracks.

### 🔒 Locked User `/grill-me` Design Decisions (DO NOT REVERT)
* **Hangar Architecture:** 3 subtabs (`[1. MY FLEET & REFIT]`, `[2. MECH BUILDER]`, `[3. PILOTS & HIRING]`). Direct Unlock & Pay-on-Build (no separate Forge Parts middleman).
* **Prototype Minigame:** First-Time Prototype Only (locks `C/B/A/S` grade on a Certified Blueprint); subsequent copies build instantly at that locked grade.
* **Ace Custom Rule:** Pilot-Earned Bond — seating an ACE-rank pilot (or 3+ bonded sorties) turns any mech into `[ACE CUSTOM]` (`+15% HP/DMG` + Ace bonuses).
* **Economy & Fuel:** Mercenary Standard (Chassis Permadeath ON with Emergency Reserve Frame fallback; Tritium fuel burns ONLY on Battle/Sortie launch, not idle HQ days).
* **Permadeath Rule:** Merciful Injury First (healthy normal loss → ICU/POW; injured/exhausted or `>30%` overkill → `Resolve` roll vs. Permanent KIA).
* **Brig Rule:** *Dragon Force*-style (`RECRUIT` with refusal/persuasion conditions, `RELEASE`, `EXECUTE`, plus Escape risk).
* **Character & Mecha Art Style:** **GBA Super Robot Taisen (`SRW: OG / OG2 / J`)** + **100% Original Hard-Sci-Fi IP** (zero Gundam V-fins / Zaku domes/snouts/hoses) — crisp 1px dark outlines (`#141822`), punchy 16–32 color palettes, and clean 2–3 tone flat anime cel-shading. **Full catalog, Gate 5 IP rules & hex palettes locked in `docs/67_master_visual_godprint_mechs_and_characters.md`.**
* **Music Direction:** **Hiroyuki Iwatsuki & Haruo Ohashi (Natsume SNES SPC700: *Wild Guns* / *Gundam Wing: Endless Duel*)** locked in `docs/68_iwatsuki_snes_soundtrack_direction.md` (`compression: 3`, `preload: false`).
* **Testing Directive:** Fix runtime errors found in testing immediately without asking for confirmation; always pass all **23** mandatory `/usr/bin/python3` QA suites before pushing to `master`.

### 🎯 NEXT PRIORITIZED CHECKLIST (POST-WAVE-2 STATUS)
- [x] **Wave 2 Swarm Sprint (Passes H, J, K, L, M, N):** Shipped & verified at `4244c66` (`8/8` Python QA suites, 0 errors).
- [x] **Priority 1 (`f4cff1c`) — Wave B & C 100% Original-IP GBA-SRW Art Sprint (Gate 5 Audit + Showcase):**
  * **Zero Gundam/Zaku tropes** verified across all 23/23 Wave B+C idle + 21/21 `_back_idle` `160×160` sprites (`TH-C02 Centurion`, `OC-A01 Aether Striker`, `RS-H12 Hyena`, `Martian Seeker` + all 19 Era 1–4 rival suits) and `docs/art_showcase/<faction>/` `2×` GIF/PNG exports.
  * **Stage 2B Tier-3/4 Leader & Ace Portraits:** `spr_portrait_briggs`, `spr_portrait_zhao`, `spr_portrait_jackal`, and `spr_portrait_jin` upgraded (`200×200`, Gate 5 audited) and wired in `characters_roster.json` & `scr_nemesis_system.gml`.
- [x] **Priority 2 (`cd9a6da`) — Audio Hook & Metadata Verification (No Synthesis):**
  * Verified all 6 `sounds/bgm_*/*.yy` (`compression: 3`, `preload: false`), added `case "audience_faction_f":` & `audio_exists()` guards in `scr_audio_manager.gml`.
  * *External User Drop-In Remaining:* Replace `sounds/bgm_defeat_somber/bgm_defeat_somber.wav` with externally generated **`bgm_defeat_somber.ogg`** (`78 BPM`, C minor, `compression: 3`, `preload: false`) to reach **6/6 core BGM** (+ optional 5 `bgm_faction_*` tracks per `docs/68`).
- [x] **Priority 3 (`a5e0c24`) — Live Proton/GMS2 LTS 2026 Playtest & Windows `.exe` Export Smoke Test:**
  * Compiled cleanly with `GMAssetCompiler.exe` (`COMPILE_EXIT=0`), completed live multi-turn Wave 2 `Runner.exe` playtest & Blind-Tester audit (`0` Code Errors, clean `boot_log.txt`), rebuilt untracked `MechMakerConcept_1.0_CoDev_Playtest.zip` (`git archive`), and passed standalone `IronVanguard.exe` smoke test.
- [x] **Priority 4 (M4) — Multi-Frame Combat Attack Strips & GML Lookup Fixes:**
  * Upgraded all 21 4-frame `160×160` `_fire*` / `_attack_*` / `_hit_kinetic` combat strips across the 3 PMC Lineages (`Aegis Visor`, `Colossus Forge`, `Stratos Vector`) + Wave B Core 4 (`TH-C02 Centurion`, `OC-A01 Aether Striker`, `RS-H12 Hyena`, `Martian Seeker`), polished Stratos Vector's Gate 5 crest, registered `spr_ms_pmc_stratos_vector_hit_kinetic` & `spr_ms_martian_seeker_attack_melee` in `MechMakerConcept.yyp`, and fixed combat lookup / `_has_bespoke_fire_spr` / `obj_DebugManager` hit-sprite wiring.

> [!NOTE]
> **Multi-Machine Agents & Automations Registry (`docs/71`):**
> Switching machines or running unattended background automations across both PCs? See **`docs/71_multi_machine_agents_and_automations_registry.md`** for the complete catalog of all **23 `.agents/rules/*.md` personas** (including Gate 5 IP Originality), all **10 scheduled Antigravity automations**, and the **`[Machine-A]` vs. `[Machine-B]` concurrent sync & git rebase rules** so both PCs can run without push collisions.

> [!NOTE]
> **Standing User Commitments (Preserve Across All Sessions):**
> - **Quota Check:** After completing each module/component, commit & push cleanly to `origin/master`, update `docs/65` & `docs/69`, and include a brief **Quota Check** prompt so the user can check their credit meter before starting the next chunk.
> - **Auto-Fix Runtime/QA Errors:** Fix any compile, runtime, or QA errors immediately without asking for confirmation.
> - **NEVER Commit Playtest Archives:** NEVER `git add` or commit `MechMakerConcept_1.0_CoDev_Playtest.zip`, `MechMakerConcept_1.0_CoDev_Playtest/`, or any compiled build artifacts.
> - **Live Playtest Battle Fixes Already Locked (`d879ad4`..`a4c76a8`):** Player sprites face 3/4 FRONT-RIGHT, Era 0 enemies use conventional vehicles (`veh_*`) until reverse-engineered (`>=100%`) or Era 2+, Prologue is in Space theater (`load_map(10)`), Battle hex grid flushes `pr_trianglelist`/`pr_linelist` **per column** (prevents GM ~1,000-vertex cutoff), and `obj_BattleManager` locks GUI to `1366×768` with responsive `_gw`/`_gh` anchoring.

### 🛠️ Mandatory 23-Suite QA Command (Run Before Every Push to `master`)
```bash
/usr/bin/python3 tools/validate_project.py && \
/usr/bin/python3 tools/test_phase4_validation.py && \
/usr/bin/python3 tools/test_debug_mech_builder_and_mining.py && \
/usr/bin/python3 tools/test_sortie_flow.py && \
/usr/bin/python3 tools/test_onboarding_tutorial_pipeline.py && \
/usr/bin/python3 tools/test_refined_combat_system.py && \
/usr/bin/python3 tools/test_main_gameplay_loop.py && \
/usr/bin/python3 tools/test_release_readiness.py && \
/usr/bin/python3 tools/audit_sprites.py && \
/usr/bin/python3 tools/test_martian_consensus_pipeline.py && \
/usr/bin/python3 tools/test_flagship_siege_mechanic.py && \
/usr/bin/python3 tools/test_flagship_endgame_progression.py && \
/usr/bin/python3 tools/test_goal_g_exhaustive.py && \
/usr/bin/python3 tools/test_milestone_53_dramatis_personae_and_bible.py && \
/usr/bin/python3 tools/sim_difficulty_balance.py && \
/usr/bin/python3 tools/test_competitor_rd_timeline_and_events.py && \
/usr/bin/python3 tools/sim_economy_pacing.py && \
/usr/bin/python3 tools/test_rc2_gate2_regressions.py && \
/usr/bin/python3 tools/sim_competitor_ai.py && \
/usr/bin/python3 tools/test_competitor_ai_antagonist.py && \
/usr/bin/python3 tools/test_goal_e_exhaustive.py && \
/usr/bin/python3 tools/test_background_upgrades.py && \
/usr/bin/python3 tools/test_playtest_15_fixes.py
```
*(23/23 suites: 15 baseline suites + 6 RC2/Competitor AI suites including `test_competitor_ai_antagonist.py` and `test_goal_e_exhaustive.py` + `test_background_upgrades.py` + `test_playtest_15_fixes.py`. For repeatable live Proton `DISPLAY=:0` verification of Map 24 Flagship Siege, Campaign Horizon, War-Map Rollouts, and Unified Victory save/load, run `/usr/bin/python3 tools/qa_live_proton_flagship_siege_and_horizon.py` against the compiled `MechMakerConcept.win`.)*

---

## 1. Quick-Start: How to Resume on Another Machine

> [!IMPORTANT]
> **Why Chat History Doesn't Transfer Across Machines:**
> Antigravity conversation threads and scratchpad brains are stored locally on each physical machine (`~/.gemini/antigravity/brain/...`). When you pull `origin/master` on another PC, all code, sprites, sounds, and docs transfer via git, while chat history starts fresh.

### Step 1 — Pull Latest `master` & Check Clean Working Tree
```bash
git pull origin master
git status
```
*Confirm `HEAD` is at `c8e0418` (or newer) and `MechMakerConcept_1.0_CoDev_Playtest.zip` / `MechMakerConcept_1.0_CoDev_Playtest/` are NOT tracked or staged. If setting up or syncing scheduled automations on your secondary PC (`[Machine-B]`), consult **`docs/71_multi_machine_agents_and_automations_registry.md`** for exact sidecar specs and `git pull --rebase origin master` concurrency rules.*

### Step 2 — Run the Mandatory 8-Suite QA Baseline
```bash
python3 tools/validate_project.py && python3 tools/test_phase4_validation.py && python3 tools/test_debug_mech_builder_and_mining.py && python3 tools/test_sortie_flow.py && python3 tools/test_onboarding_tutorial_pipeline.py && python3 tools/test_refined_combat_system.py && python3 tools/test_main_gameplay_loop.py && python3 tools/test_release_readiness.py
```
All 8 suites should print `0` errors before making any new changes.

### Step 3 — Pick Up Priority 1–4 (or Paste the 1-Step AI Resume Prompt)
1. **Priority 1:** Wave B & C 100% Original-IP GBA-SRW Art Sprint (`TH-C02 Centurion`, `OC-A01 Aether Striker`, `RS-H12 Hyena`, `Martian Seeker`, Era 1–4 rivals, Stage 2B portrait audit/polish for `spr_portrait_briggs`/`zhao`/`jackal`/`jin` & remaining Tier-3/4 portraits) + Gate 5 audit + `docs/art_showcase/<faction>/` 2× GIF/PNG exports.
2. **Priority 2:** Replace `sounds/bgm_defeat_somber/bgm_defeat_somber.wav` with full-length `bgm_defeat_somber.ogg` (6/6 core BGM) + optional 5 `bgm_faction_*` tracks.
3. **Priority 3:** Open `MechMakerConcept.yyp` in GameMaker LTS 2026, live-playtest Wave 2 (`c8e0418`) end-to-end, export Windows `IronVanguard.exe` smoke test, and rebuild untracked `MechMakerConcept_1.0_CoDev_Playtest.zip` (`git archive --format=zip --output=MechMakerConcept_1.0_CoDev_Playtest.zip HEAD`).
4. **Priority 4:** Optional 3–4 frame attack/melee/hit strips once Wave B/C idle rosters finish.

**1-Step Prompt to Resume in Any New AI Chat:**
```text
Please read docs/65_session_refresher_active_work_and_migration_handover.md, docs/69_automation_run_log.md, and docs/71_multi_machine_agents_and_automations_registry.md to get up to speed on our shipped Wave 2 + Gate 2 baseline (HEAD c8e0418), locked design decisions, Priority 1–4 checklist, and multi-machine agent/automation registry, then resume where we left off.
```

---

## 2. Core Game Vision & Gameplay Pillars

### The High-Concept Elevator Pitch
> *"You are an indebted asteroid scrapper who stumbled into the holy grail of mechanized warfare: a lost pre-war automated mobile suit foundry (`USN-X Hephaestus`). Can you turn a rusted ghost ship into a sovereign military-industrial empire before the four superpowers tear you—and the solar system—apart?"*

### Primary Systems Architecture
1. **Turn-Based Daily HQ Loop**: `obj_HQTerminal` drives strategic research, crucible metallurgy, pilot cantina recruitment, and procurement fly-off trials.
2. **2:1 Axonometric Isometric Combat**: `obj_BattleManager` handles 160x160 retro 16-bit mecha tactical skirmishes with localized limb destruction, elevation, facings, and cover.
3. **Modular Mech Builder & Forge**: `obj_DebugManager` (Tab 1) features a full Front Mission / Gundam hangar deck with live 3D-feel isometric previewing, alloy tinting, quality tiers, and weapon outfitting.
4. **4 Factions in Systemic Cold War**: Terran Hegemony, Jovian Coalition, Colony Alliance, and Obsidian Syndicate competing for planetary nodes and purchasing player-designed mechs.

---

## 3. Major Recent Architectural Decisions (What We Pivoted & Finalized)

### A. Scrapping Micro-Modularity in Favor of Curated Chassis & Alloy Metallics
* **Previous Approach**: Arbitrary 7-limb mix-and-match paperdoll modularity produced massive asset bloat, visual clipping, floating boxes, and incoherent mecha silhouettes.
* **Finalized Direction**: Streamlined into **3 Curated Foundry Base Templates** combined with **10 Sintered Crucible Alloys** and **4 Quality Grades (C, B, A, S)**.
* **Result**: Generates **50 visually distinct looks** across player platforms, 200 factory-certified specs, and 76,800 playable builds without visual clipping or programmer art.

### B. The 3 Grounded Foundry Starting Templates
When starting a campaign, the player chooses one of 3 base chassis lines that establishes the design philosophy of their foundry:

```
+----------------------------------------------------------------------------------------------------+
|                                THE 3 FOUNDATIONAL STARTER TEMPLATES                                |
+----------------------------------------------------------------------------------------------------+
| TEMPLATE 1: AEGIS VISOR DOCTRINE (Medium Balanced Wanzer)                                          |
| • Role: Balanced All-Rounder / Mil-Spec Contractor Mainstay.                                       |
| • Visuals: Recessed horizontal panoramic amber/cyan visor bar, squared modular pauldrons with       |
|   universal weapon rail clamps, interlocking hexagonal ceramic chest plates, fusion core.          |
| • Baseline Stats: 880 HP | 38 Armor | 60 Tonnes | 42 MW Core | 55 km/h.                              |
+----------------------------------------------------------------------------------------------------+
| TEMPLATE 2: COLOSSUS HEAVY FORGE DOCTRINE (Heavy Industrial Dreadnought)                           |
| • Role: Frontline Siege Brawler / Cast-Iron Breaker.                                               |
| • Visuals: Sloped wedge-shaped armored blast-hood with asymmetric amber lens cluster, monolithic   |
|   cast-steel torso with heavy weld seams, dual vertical exhaust chimneys venting heat haze,        |
|   exposed hydraulic leg pistons, rectangular stomper boots with anti-recoil ground spades.         |
| • Anti-Infringement Gate: 100% Zaku II traits purged (no green paint, no snout hoses, no dome).    |
| • Baseline Stats: 980 HP | 44 Armor | 78 Tonnes | 38 MW Core | 40 km/h.                              |
+----------------------------------------------------------------------------------------------------+
| TEMPLATE 3: STRATOS VECTOR DOCTRINE (Light Agile Recon Skirmisher)                                 |
| • Role: High-Mobility Aerospace Scout / Evasive E/W Skirmisher.                                    |
| • Visuals: Grounded military spec (NOT alien/god-tech). Chiseled titanium cowlings, tapered       |
|   waist, twin binocular sensor optics with low-profile crest, exposed vernier micro-thrusters.     |
| • Baseline Stats: 650 HP | 24 Armor | 42 Tonnes | 48 MW Core | 90 km/h.                              |
+----------------------------------------------------------------------------------------------------+
```

### C. Unarmed Base Chassis & Starter Weapon Kit
* **Unarmed Presentation**: All 3 templates are presented in their raw, naked state—completely unequipped with empty mechanical manipulators/gauntlets and visible modular hardpoint rails.
* **Standard Military Starter Kit**: Immediately upon selecting a template, the PMC foundry outfits the mech with:
  1. **Primary Weapon**: `wp_starter_mg_90` — **Type-90 90mm Kinetic Machine Gun** (180 Ballistic DMG, 8T, 2 MW).
  2. **Melee Weapon**: `wp_heat_hawk` — **Type-1 Tactical Combat Heat Axe** (235 Thermal DMG, 8T, 3 MW).
  3. **Shield Defense**: `sld_ballistic_buckler` — **Type-1 Ballistic Deflector Buckler** (+90 Shield HP, 4T, 0 MW).

### D. The 10 Sintered Crucible Alloys & 4 Quality Tiers
* **10 Sintered Alloys**:
  1. `alloy_vanguard_comp`: Gunmetal / Navy with cyan trim (Default Mil-Spec)
  2. `alloy_hyperion_matrix`: Deep cobalt with superconducting cyan glow
  3. `alloy_aerosteel_flux`: Satin chrome-white with gold vernier cowlings
  4. `alloy_adamantine_carbide`: Blackened charred tungsten with bronze joints
  5. `alloy_chobham_reactive`: Desert sand composite absorbing shaped charges
  6. `alloy_scrapper_slag`: Oxidized pitted iron with rust-orange trim
  7. `alloy_carbon_nanoweave`: Charcoal matte graphite with carbon-fiber weave
  8. `alloy_solar_crimson`: Anodized copper and deep crimson red with heat fins
  9. `alloy_depleted_actinide`: Toxic lead-slate gray with hazardous radioactive amber
  10. `alloy_tachyon_superalloy`: Midnight iridescent violet with Cherenkov radiation
* **4 Quality Grades**:
  * **C-Grade**: Industrial Standard (1.0x baseline stats)
  * **B-Grade**: Refined Mil-Spec (1.10x stats, combat hardened)
  * **A-Grade**: Ace Custom Prototype (1.20x stats, vernier tuning)
  * **S-Grade**: Singularity Masterwork (1.35x stats, radiant metallic sheen)

---

## 4. Key Source Code Files & Directory Architecture

| Path | Purpose | Key Variables / Functions |
| :--- | :--- | :--- |
| `objects/obj_DebugManager/Create_0.gml` | Mech Builder state & databases | `builder_lineage_idx`, `builder_lineage_names`, `builder_weapons_db`, `builder_alloys`, `builder_quality_mults`, `calculate_builder_telemetry()`, `deploy_builder_mech_to_combat()` |
| `objects/obj_DebugManager/Draw_64.gml` | Builder Hangar GUI & metallurgy | Lineage toggle bar (`_lin_str`), 2x5 sintered alloy grid with live color swatches, dynamic palette tinting (`_ad.tint_color`), weapon loadouts |
| `objects/obj_DebugManager/Step_0.gml` | Interactive builder navigation | Hotkey `L` cycles Foundry Lineages, `T` toggles platform catalogs, `1`-`4` switches subtabs |
| `objects/obj_BattleManager/` | *Gihren's Greed* Hex Tactical Combat Engine | Top-down flat-top hex grid (`scr_isometric_math.gml`), hex stack counters, 6-slot Vanguard/Support rows, side-by-side Battle Clash (`start_battle_cinematic`), unified HP bar |
| `objects/obj_HQTerminal/` | Strategic HQ command hub | Top-bar Save/Load/SFX, Foundry Variant Builder, R&D Tech Tree, Sintering Crucible, Procurement Fly-Off Trials, 3-Tier Faction Liaisons, Pilot Cantina |
| `scripts/scr_isometric_math/scr_isometric_math.gml` | Top-down flat-top hex projection | Odd-q hex `iso_to_screen_*`, nearest-center `screen_to_iso_*`, and `draw_hex_polygon(...)` |
| `tools/test_debug_mech_builder_and_mining.py` | Automated testing harness | Validates 50 visual looks, 10 alloys, 4 quality tiers, and 3 lineages |
| `tools/audit_sprites.py` & `tools/clean_legacy_sprite_audit.py` | Art Asset QA & automated cleanup | Audits all 264 sprites for missing layers, pinholes, white halos, and frozen frames |

---

## 5. How to Run Automated Verification Tests

Before committing or pushing any new code, always run the full **22-suite mandatory `/usr/bin/python3` QA command** in Section 0 (or the core 8-suite subset + sprite audit during fast iteration):
```bash
/usr/bin/python3 tools/validate_project.py && /usr/bin/python3 tools/test_phase4_validation.py && /usr/bin/python3 tools/test_debug_mech_builder_and_mining.py && /usr/bin/python3 tools/test_sortie_flow.py && /usr/bin/python3 tools/test_onboarding_tutorial_pipeline.py && /usr/bin/python3 tools/test_refined_combat_system.py && /usr/bin/python3 tools/test_main_gameplay_loop.py && /usr/bin/python3 tools/test_release_readiness.py && /usr/bin/python3 tools/audit_sprites.py && /usr/bin/python3 tools/test_martian_consensus_pipeline.py && /usr/bin/python3 tools/test_flagship_siege_mechanic.py && /usr/bin/python3 tools/test_flagship_endgame_progression.py && /usr/bin/python3 tools/test_goal_g_exhaustive.py && /usr/bin/python3 tools/test_milestone_53_dramatis_personae_and_bible.py && /usr/bin/python3 tools/sim_difficulty_balance.py && /usr/bin/python3 tools/test_competitor_rd_timeline_and_events.py && /usr/bin/python3 tools/sim_economy_pacing.py && /usr/bin/python3 tools/test_rc2_gate2_regressions.py && /usr/bin/python3 tools/sim_competitor_ai.py && /usr/bin/python3 tools/test_competitor_ai_antagonist.py && /usr/bin/python3 tools/test_goal_e_exhaustive.py && /usr/bin/python3 tools/test_background_upgrades.py
```

---

## 6. Recently Completed & Verified Live (Synced to `master`)

1. **Option A — True *Gihren's Greed* Top-Down Hex Tactical Map (`rm_combat`)**:
   * Replaced the legacy 2:1 isometric diamond grid and overlapping world-map mechs with a clean **top-down flat-top hex grid** (`scr_isometric_math.gml`, `obj_BattleManager/Draw_0.gml`) featuring terrain hexes (`BASE`, `COVER`, `E+1`/`E+2` ridges, roads, canals), glowing cyan movement hexes (`[M] MARCH`), amber/crimson attack range hexes (`[A] ATTACK`), and crisp **hexagonal unit stack counters** (`[ACE]`, `[x3]`, unified HP bars).
   * Wired `spawn_combat_projectile(...)` so every player and AI engagement launches our full-screen **side-by-side *Gihren's Greed* Battle Clash** cut-in (`start_battle_cinematic`).
2. **Full In-Game Vertical-Slice QA — 6 Fatal Runtime Crashes Fixed Live**:
   * Fixed `scr_territory_simulate_faction_clash` undefined crash (`scr_territory_war_system.gml`).
   * Fixed Spacebar leaking through active VN cutscenes & narrative event modals (`obj_HQTerminal/Step_0.gml`).
   * Fixed Contract accept/fulfill out-of-bounds array shrink crash (`obj_HQTerminal/Draw_64.gml`).
   * Fixed `obj_BattleManager.add_log` initialization order and uninitialized `show_settings_modal` crash (`obj_BattleManager/Create_0.gml`).
   * Fixed `spawn_combat_projectile` missing during AI/player attacks (`obj_BattleManager/Create_0.gml`).
   * Fixed `M`-key mute `obj_GameManager.show_toast` crash (`obj_BattleManager/Step_0.gml`) and rebound combat mute to `V`.
3. **Unified HQ Systems, VN & Art Pipeline**:
   * Wired HQ top-bar `[SAVE]`/`[LOAD]`/`[SFX]`, Lineage-locked HQ Variant Builder (`C/B/A/S` tuning + `2x` mass production), Tiered Alloy & Mining Node CR gates, 3-Tier Faction Liaisons + `[SPEC]`/`[MASS]` procurement roles, and `ep_syndicate_standdown` VN episode.
   * Imported approved **GHA-07 Ironclad FN FAL 6-state suite**, cleaned **61 legacy sprites (232 frames)**, and imported **6 of 9 Batch 3 PMC animation strips** (`pmc_aegis_visor` complete: `boost`/`hit_kinetic`/`destroyed`; `pmc_colossus_forge`: `boost`/`hit_kinetic`; `pmc_stratos_vector`: `boost`).

---

## 7. Next Milestones & Missing Features Roadmap

### ✅ Milestone 3 — UI/HUD Polish (Code Complete; Ready for Live Playtest)
* **HQ & Combat HUD Overlap Cleanup (Done)**:
  * Suppressed `GALACTIC INTEL WIRE` ticker during `intro_active || show_commander_modal || scr_vn_is_active()` so it never overlaps `< SITUATION BRIEFING` / `NEXT QUESTION >>` (`obj_HQTerminal/Draw_64.gml`).
  * Dynamically computed `[PROMETHEUS-NULL // DIRECTIVE ...]` badge width and auto-scaled faction short name + `[CRIT +100%]` tags on Tab 4.
  * Auto-scaled long unit callsigns/subtitles clear of the AP bar and right-panel `[DETACH]` / `[W:AUTO]` buttons (`obj_BattleManager/Draw_64.gml`).
  * Blocked background HQ top-bar & tab clicks while `title_screen_active || intro_active || show_commander_modal || show_settings_modal || scr_vn_is_active()`.
* **Remaining**: Live in-engine multi-turn hex battle playtest through Side-by-Side Battle Clash -> Victory AAR -> Salvage -> Post-Battle Field Repair Bay -> Save/Load.

### ✅ Milestone 4 — True *Gihren's Greed* Hex Mechanics & Pre-Clash Command Menu (Code Complete)
* **True 6-Neighbor Hex Math (Done)**: Upgraded `iso_distance` + added `hex_get_neighbors` in `scr_isometric_math.gml`, wired `calculate_distance` and 6-neighbor odd-q hex Dijkstra/BFS in `recalculate_moves` (`obj_BattleManager/Create_0.gml`).
* **Pre-Clash Tactical Command Menu (Done)**: Added `COMBAT_STATE.CLASH_PROMPT` (`[1] CHARGE`, `[2] VOLLEY`, `[3] DEFEND`, `[4] RETREAT`) wired directly into `start_battle_cinematic` hit/damage/counter multipliers (`obj_BattleManager/Create_0.gml`, `Step_0.gml`, `Draw_64.gml`).
* **Supply Lines & Base Capture (Done)**: Added `grid_base_owner`, `check_base_capture` (+250 CR + colored `BASE [PMC]`/`BASE [FOE]` hex markers), `is_unit_in_supply` (7-hex supply radius, `-10%` ACC / `+5` Heat when cut off), and `process_turn_supply` (+15% HP / -25 Heat on friendly bases).

### ✅ Milestone 5 & 6 — Art Production Queue, Campaign Arc & Release Prep *(Code Complete; Post-Wave-2 Polish Tracked in Section 0)*
* **Base Art Production Queue (Done):** `0` unchecked items remain in `docs/production_queue.md`, Wave A (`12/12`) GBA-SRW sprites are complete (`f476c83`), and Wave B has begun with `ZX-M03 Muramasa` (`d534a15`). Ongoing Wave B/C rival suits & Stage 2B portrait Gate 5 polish are tracked in **Section 0 — Priority 1**.
* **Main Menu & Title Screen Flow (Done):** Dedicated `title_screen_active` overlay (`NEW CAMPAIGN`, `CONTINUE / LOAD`, `SYSTEM SETTINGS & AUDIO`, `4 COMBINABLE MUTATORS`, `QUIT TO DESKTOP`) in `obj_HQTerminal`, with `dev_fast_boot_to_war_map = false` active for full cold boot.
* **Era II–IV Escalation, Wave 2 Endgame & 4 Grand Victory Endings (Done):** `ep_era2_industrial_escalation`, `ep_era3_total_strategic_war`, `ep_era4_apex_crisis`, 4 Grand Victory endings (`MONOPOLIST`, `WARLORD`, `ARCHEOTECH`, `CRISIS_SAVIOR`), plus Wave 2 (`4244c66`) Counter-Hegemony Bloc, Sol Peace & Partition Conference, Victory-Path Endless Ops, and Power-Fantasy `legacy_vault.json` NG+.
* **Audio Architecture (Verified):** `scr_audio_manager.gml` provides BGM crossfading, sidechain ducking, pitch-randomized Foley SFX, and `bgm_defeat_somber` fallback readiness (`5/6` full `.ogg` BGM + `25/25` SFX live; `bgm_defeat_somber.ogg` drop-in tracked in **Section 0 — Priority 2**).
* **Remaining Post-Wave-2 Actions:** Tracked cleanly in **Section 0 — Priority 1–4** (Wave B/C GBA-SRW Art + Gate 5, `bgm_defeat_somber.ogg`, Live GameMaker LTS 2026 Playtest + `IronVanguard.exe` export smoke test, and optional multi-frame attack strips).

---

*Authored by the Lead Developer for MechMakerConcept.*

