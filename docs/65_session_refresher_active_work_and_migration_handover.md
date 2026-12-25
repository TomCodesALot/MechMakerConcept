# Document 65: Master Session Refresher, Cross-PC Migration Handover, & Active State
**Document Version:** 3.2.0 (Updated 2026-12-25 — Branch: `master`)  
**Role:** Lead Game Developer, Game Master & Technical Systems Architect  
**Target Engine:** GameMaker Studio 2 (Modern GML — LTS 2026)  
**System Integrations:** `obj_GameManager`, `obj_HQTerminal`, `obj_BattleManager`, `obj_FactionManager`, `obj_NemesisManager`, `obj_BlueprintManager`, `obj_AudioManager`  
**Purpose:** Single source of truth so ANY AI instance on ANY machine pulling `origin/master` immediately knows what is built, what design decisions are locked, and what to work on next.

---

## 0. LIVE STATUS & NEXT PRIORITIZED ROADMAP (READ THIS FIRST!)

### ✅ Completed & Pushed on `origin/master` (Latest Milestone: 5-Beat Salvager Opening Arc, Full Cold Boot & Save/Load Persistence)
1. **5-Beat *"Lone Salvager & USN-X Hephaestus"* Opening Arc & Persistence (`obj_HQTerminal`, `obj_GameManager`, `obj_BattleManager`, `scr_save_system`):**
   * **Full Cold Boot (`dev_fast_boot_to_war_map = false`):** Opens on the Title Screen (`NEW CAMPAIGN` / `CONTINUE` / `SETTINGS` / `QUIT`). Clicking `NEW CAMPAIGN` launches a punchy **3-Slide *Mule-09 / USN-X Hephaestus* Discovery Intro** guided by the stark pre-war **HEPHAESTUS FORGE OS** AI (with `[SKIP TO SANDBOX]` anytime).
   * **True Zero-to-Hero (`0` Starting Mobile Suits):** Starts with `0` Mobile Suits until Beat 1 (Cold-Start Crucible → smelt Lot-01 alloy) and Beat 2 (assemble humanity's very first Mobile Suit in Bay 1).
   * **Beat 3 — Solo Maiden Boarding Defense:** 1-click `[>> REPEL BOARDERS <<]` on the bottom **FORGE OS** bar deploys your solo prototype against **3 Era-0 Syndicate Conventional Units** (`2× Rustfang Technical + 1× Buzzsaw Chopper`), tuned for unstoppable MS supremacy.
   * **Beat 4 — Player Picks First Superpower Patron:** Winning leaks your combat footage across Sol; the **FORGE OS** bar offers 1-click `[TERRAN]` / `[COLONY]` / `[ZAIBATSU]` Era-0 Proving Grounds summons — completing your first trial unlocks the full Sandbox & MS Arms Race!
   * **Save/Load & Frontline Rollout Fixes:** `scr_save_system.gml` now persists `discovered_master_alloys`, `alloy_patent_royalties`, `licensed_faction_alloy_traits`, `alloy_spec_tenders`, and `command_feed` (plus full custom alloy traits on Codex re-bridge); fixed `galactic_sectors` → `obj_FactionManager.territory_database` so post-Tooling garrison rollouts update War Map sectors cleanly.
2. **Alloy Crucible Alchemy & Metallurgy Overhaul (`scr_alloy_discovery_codex`, `obj_HQTerminal`, `obj_GameManager`, `obj_BattleManager`):**
   * **Pure Discovery Puzzle + Codex `[RE-COOK]`:** Undiscovered Master formulas show as `??? UNDISCOVERED` with metallurgy hints (no auto-dial cheats); once cracked by hand, they unlock permanently for 1-click `[RE-COOK]`.
   * **4 Primary Quench Baths + Strictly Mining-Gated Dopant Slot (`0` Start):** Promoted **Oil Quench (`+ARM`)**, **Cryo-LN2 (`-WT`)**, **Plasma-Anneal (`+HT`)**, and **Magnetic-Pulse (`+RAM`)** onto the main furnace with unique green-zone widths & Quench Bath FX (smoke / frost / plasma arc / magnetic pulse), plus a **Rare Element Dopant Socket** fed directly from `[3. ELEMENTS (118)]` (`[LOAD AS DOPANT]`). Planetary Mining Outposts + `20%` rare drop chance on `[DRILL ORE]` and combat victories supply trace rare elements (`Os`, `Ir`, `He-3`, `Co`, `Nd`, `Y`, `Ti`).
   * **Stat-Threshold Active Trait Synthesizer Wired to Trials & Combat:** Synthesizes active traits (`KINETIC_RICOCHET`, `FEATHERWEIGHT_VERNIER`, `BEAM_AMPLIFIER`, `THERMAL_SINK`, `STEALTH_RAM`) that visibly boost **Military Adoption Trials** AND grant real combat passives in **`rm_combat`**.
   * **Foundry Juice, Custom Naming, Patent Licensing & 3 Spec Tenders:** Live molten alloy hex + **Isometric Crystal Lattice Preview**, Live Pre-Cook Delta Preview, **Breakthrough / S-Grade Metallurgical Spec Card Modal** (glowing ingot with diagonal specular sheen, inline `[RENAME ALLOY]`, `[PATENT -10k Cr]` for `+4k/Turn`), Codex **`[LICENSE +85k+]`** Arms-Dealer Risk/Reward (pays cash + `+8k/Turn` royalties AND grants enemy factions your alloy's combat trait!), and **3 Rotating Spec-Driven Faction Metallurgy Tenders** (`TERRAN` / `COLONY` / `ZAIBATSU`).
2. **Animated 4-Stage Per-Faction Military Adoption Trial Showcase (`obj_HQTerminal`, Passes 1–3):**
   * **Pass 3 (Era-Accurate Competitors, VS Lineup, Test Pilots, Bidding Wars & Frontline Rollout):**
     * **Era-Accurate Competitors:** Era 0 (before any superpower adopts an MS) pits your prototype against flagship **conventional war machines** (`T-720 Mammoth Tank`, `V-88 Valkyrie Gunship`, `Kurogane Cyber-Tank`); signing your first MS contract OR hitting Era 1+ sparks the MS Arms Race and brings rival corps' competing Mobile Suits (`GHA-07 Ironclad`, `AET-01 Aether`, `ZAI-03 Muramasa` → Era 2+ `TH-C02 Centurion`, `AET-02 Aether Custom`, `ZAI-05 Muramasa Kai`) onto the proving grounds!
     * **Pre-Trial VS Lineup Card & Test Pilot Picker (`stage = -1`):** Shows your prototype vs. the actual competitor sprite & rival builder trash-talk, with `[< PREV]`/`[NEXT >]` Test Pilot cycling (`+0..+8` Showmanship bonus by rank + `+40 XP` awarded on Verdict with zero fatigue!).
     * **Live Competitor PiP Telemetry Feed:** Top-left PiP during Stages 0, 2, 3 displaying the competitor sprite and live `[OUTCLASSED!]` / `[TRAILING!]` status.
     * **Blowout Bidding War (High-Stakes Betrayal):** Crushing a competitor by `+15+` points triggers a rival superpower's `+25%` Spy Counter-Bid on Verdict (`-30 Rep` & public humiliation cable for the jilted host!).
     * **Full Frontline Rollout (`obj_GameManager` + `obj_BattleManager`):** When 2-turn `TOOLING` completes, War Map sector garrisons swap to your adopted MS name, a Breaking Intel Wire flashes, and `rm_combat` hostile spawns visibly deploy your adopted Mobile Suit sprite & designation!
   * **Pass 1 & Pass 2 (Theater, FX, Doctrines & 3-Way Negotiation):** 3 faction-unique backdrops, auto-resolved `_boost`/`_fire_rifle`/`_hit_kinetic` strips, 4-frame hitstop + ricochet shells + speedometer + oscilloscope + lock-on + 3-burst chain explosion, 3-beat Observer + Range Officer banter, Soft-Weighted Faction Doctrines, Head-to-Head Rival Fly-Off (must beat rival or receive rejection + `+15k Cr` telemetry), 3-Way Negotiation (`Exclusive` / `Open Export` / `Keep Private`), and 1-click `[SUBMIT TO TRIAL]` from `[1. MY FLEET & REFIT]`.
2. **Alloy Crucible Overhaul & 3-Tier Sensor System (`90cac4a`..`1e24555`):**
   * Retired orphaned R&D Prototyping Minigames subtab; added persistent `LAST FORGE RESULT` card, `OWN: X` recipe stock, post-pour Temp/PSI/Volatility reset, fixed procedural alloy code collisions and `alloy_catalog` lookup, and added **3-Tier Crucible Sensors** (`T1` Hot/Cold Hints → `T2` Band `25k Cr` → `T3` Exact + `[AUTO-TUNE]` `60k Cr`).
3. **Cohesive Heartbeat Pass, Snappy Direct Combat & GBA SRW / Iwatsuki SNES Lock (`bad8c0e`..`8f096df`):**
   * Live 3-card Command Feed (`SORTIE`, `MECH_ORDER`, `FLASHPOINT`), compact frontline combat with 1-click direct attacks + 55% hex-stack splash + MS Supremacy vs Era-0 vehicles + darkened 0-AP units (`DONE`), GBA SRW Wave 1b portraits & Era-0 vehicle upgrades (`347` sprites total), and Hiroyuki Iwatsuki / Haruo Ohashi SNES SPC700 music lock (`docs/68_iwatsuki_snes_soundtrack_direction.md`).
   * **Note for 1.0 Release:** `dev_fast_boot_to_war_map = true;` in `obj_HQTerminal/Create_0.gml` currently fast-boots past Title/Intro/Prologue for rapid playtesting — flip to `false` for 1.0 release.
4. **UI Redesign Passes 3–5, Living Pilots, Brig & Hangar 3.0 (`c2f8260`..`a07ba08`):**
   * Simplified Combat HUD (5 core buttons + `[+ TACTICS]` tray), War Map (1 primary CTA + `[+ SECTOR OPS]` drawer), Crucible (clickable recipe cards), global button auto-scaling (`scr_draw_snes_button`), and cleaned up Flagship Divisions, Rival Arms Conglomerates (no Era 0 `[MISSING SPRITE]`), and Brig panels.
2. **Game Master 6-Step Wiring & Cohesion Passes (`aa59398`, `f321145`, `c78da23`):**
   * Wired `scr_research_advance_turn()` into `end_turn()`, fixed `"EARTH"/"SPACE"/"MARS"` counter-offensives, wired Sortie Contracts end-to-end, honest Combat AAR, Territory ore/Tritium deliveries, sortie-only Tritium fuel burn, and all Research Tree combat bonuses.
3. **Living Pilots, Rank-to-Ace Progression, Merciful Permadeath & *Dragon Force* Brig (`8cf3c86`, `1fe8e06`, `2f8b720`):**
   * All 207 relational characters (`obj_NemesisManager`) + PMC roster have **3 Core Stats** (`Gunnery`, `Reflex`, `Resolve`), **5 Ranks** (`Rookie → Regular → Veteran → Elite → ACE` at `800 XP & 5 kills` unlocking signature **Ace Perks**), and **Living Galaxy** off-screen AI faction clashes.
   * **Merciful-First Permadeath:** Healthy normal destruction → ICU (player) or POW Capture/Escape (enemy); destruction while injured/exhausted or `>30%` overkill rolls `Resolve` vs. Permanent KIA (Memorial Wall + Nemesis kinship vendettas).
   * ***Dragon Force* Flagship Brig:** `[RECRUIT (%)]` (loyalty/turns/kinship/faction-weakness persuasion with refusal reasons), `[RELEASE (+HONOR)]`, `[EXECUTE (KIA)]`, plus per-turn Prison Break escape rolls.
   * **Galactic Ace Leaderboard & Memorial Wall** in `[+MORE] → [6] PILOTS → [4. GALACTIC ACES & MEMORIAL]`, full Save/Load persistence (`nemesis_pilot_states` + `pmc_memorial_wall`), and bespoke audio stingers.
4. **Hangar 3.0 — Unified Mech Builder (`8e18931`, `dfd2858`, `2505c2a`):**
   * Unified Hangar into **3 clean subtabs**: **`[1. MY FLEET & REFIT]`** (Post-Build `WPN / MEL / PAINT / RENAME` Refit Bar, 1-click `SWAP PILOT`, `AUTO-ASSIGN BEST PILOTS`, `REPAIR ALL`), **`[2. MECH BUILDER]`** (Direct Unlock & Pay-on-Build 6-part designer, 1-click `BALANCED / HEAVY / INTERCEPTOR` presets, 5 Silhouettes, 8 Paint Schemes, live Stat Deltas, **First-Time 5-Stage Prototype Minigame → Certified Blueprints → Instant Mass Production**), and **`[3. PILOTS & HIRING]`**.
   * **Pilot-Earned `[ACE CUSTOM]` Bond:** Assigning any **ACE-rank pilot** to *any* mech tunes it into an **`[ACE CUSTOM]`** (`+15% HP/DMG` + gold badge + Ace Perk), stacking with the Blueprint's locked `C / B / A / S` grade.
5. **Art Production Queue 100% Complete & Permanent Specialist Agents (`2f8b720`, `9448917`):**
   * Completed final unchecked art item (`spr_ms_cassian_custom_hit_kinetic`, `340` sprites total, `0` unchecked items in `docs/production_queue.md`).
   * Added permanent rules in `.agents/rules/`: 4 Blind Playtesters (`blind-tester-*.md`), `game-master.md`, and `character-designer.md` (**Super Robot Taisen & Classic UC Gundam** style).

### 🔒 Locked User `/grill-me` Design Decisions (DO NOT REVERT)
* **Hangar Architecture:** 3 subtabs (`[1. MY FLEET & REFIT]`, `[2. MECH BUILDER]`, `[3. PILOTS & HIRING]`). Direct Unlock & Pay-on-Build (no separate Forge Parts middleman).
* **Prototype Minigame:** First-Time Prototype Only (locks `C/B/A/S` grade on a Certified Blueprint); subsequent copies build instantly at that locked grade.
* **Ace Custom Rule:** Pilot-Earned Bond — seating an ACE-rank pilot turns any mech into `[ACE CUSTOM]` (`+15% HP/DMG`).
* **Economy & Fuel:** Mercenary Standard (Chassis Permadeath ON with Emergency Reserve Frame fallback; Tritium fuel burns ONLY on Battle/Sortie launch, not idle HQ days).
* **Permadeath Rule:** Merciful Injury First (healthy normal loss → ICU/POW; injured/exhausted or `>30%` overkill → `Resolve` roll vs. Permanent KIA).
* **Brig Rule:** *Dragon Force*-style (`RECRUIT` with refusal/persuasion conditions, `RELEASE`, `EXECUTE`, plus Escape risk).
* **Character Art Style:** **GBA Super Robot Taisen (SRW: Original Generation 1 & 2 / SRW J)** + **Classic UC Gundam** — crisp GBA pixel art with 1px dark outlines, punchy saturated 16–32 color palettes, and clean 2–3 tone flat anime cel-shading (no muddy painterly shading) for fast, consistent art production. **Full catalog & hex palettes locked in `docs/67_master_visual_godprint_mechs_and_characters.md`.**
* **Testing Directive:** Fix runtime errors found in testing immediately without asking for confirmation; always pass all 7 Python QA suites before pushing to `master`.

### 🎯 NEXT PRIORITIZED STAGES (WORK IN THIS EXACT ORDER)
- [x] **Stage 1 — Hangar 3.0 Compile & Boot Smoke-Check:** Verified clean compile/boot (`2505c2a`, 0 errors).
- [x] **Stage 2A — SRW Combat Cut-In Flash Engine & Wave 1 Ace Portraits (Part 1):**
  * Built animated **Super Robot Taisen Combat Cut-In Flash Banner** (`srw_cutin` / `trigger_srw_cutin`) in `obj_BattleManager` (speed-lines, 112×112 composite bust, Ace Perk badge, battle shout, SFX stinger).
  * Generated, QA-approved, imported (`200×200`), and wired 3 SRW/UC Gundam Ace portraits: **`spr_portrait_torval`** (Captain 'Wreckage' Torval), **`spr_portrait_kuroda`** (Senior Board Member Kuroda), and **`spr_portrait_elysium`** (Ace-01 Elysium).
- [ ] **Stage 2B — Character Designer Portrait Wave 1b *(When Image Quota Resets)*:**
  * Generate & import **`spr_portrait_briggs`** (General Gregory Briggs — queued on 429 cooldown) + next 4–5 named Aces/Commanders (e.g., *Admiral Helmut Zhao*, *Jin Takahashi-Chen*, *Lt. Marcus Vance Custom*).
- [x] **Stage 3 — Campaign Pacing, Economy & Era 0→4 Balance Pass:**
  * Compressed Era 0→4 escalation to a punchy 45-turn war curve (**Era 2 @ Turn 12 / 24% control**, **Era 3 @ Turn 26 / 42%**, **Era 4 @ Turn 42 / 60%**) and bumped Rival Reverse-Engineering to `3.6%–5.0%/turn` (~Turn 20–25 rival MS rollouts).
  * Scaled Victory payouts (`120k → 180k → 260k → 360k Cr`), salvage (`3x → 6x` Alloy), enemy combat HP/Armor/DMG/Acc/Elite AP across Eras 0–4, territory-scaled daily retainers (`1,200 + pmc_pct * 450 Cr`), and faster AI Faction War shifts (every 4 turns).
- [x] **Stage 4 — Blind Playtester Round 3 Cold-Boot Audit & P0/P1 Polish:**
  * Ran all 4 Blind Playtester agents over Hangar 3.0, Living Pilots, Brig, SRW Cut-Ins, and Stage 3 Balance; resolved every P0/P1 finding:
    * **HQ / Hangar / Brig:** Modal click-through & Stage 5 hotkey guards, `[ABORT]` button on Prototype Minigame, exact Refit upgrade prices & affordability tints, locked alloy names + Col 1/Col 2 width clamps, human-readable alloy names in error toasts, plain-English Brig labels + 2-click `CONFIRM KIA?` safety confirm + `[3. MEDBAY & BRIG]` shortcut.
    * **Combat (`obj_BattleManager`):** Fixed Prologue defeat falsely awarding victory payout/salvage, fixed `[ACE CUSTOM]` / `Iron Will` free-heal exploit (now scales `torso.cur` proportionally), applied Era 3+ Enemy Ace `+1 AP` after `obj_NemesisManager` pilot sync, prevented duplicate fallback pilot seating, fixed `AUTO_SIM` hostile attacker selection + empty-weapon guards, and polished SRW Cut-In (suppressed overlapping radio intercom, gated behind `clash_prompt`, fixed `_tag_sc` width & portrait fade alpha).
- [x] **Stage 5A — Audio Mix, Streamed BGM & Standalone Export Hardening:**
  * Converted all 6 `bgm_*` tracks to compressed streamed audio (`compression: 3`, `preload: false`) per Lead Composer memory rules; balanced default `bgm_volume = 0.48` under `sfx_volume = 0.85`.
  * Added `audio_prefs.json` persistence (`save_audio_prefs` / `load_audio_prefs` in `obj_AudioManager`), fixed `scr_audio_play_weapon()` operator precedence so Beam Sabers / Plasma Blades play `snd_weapon_plasma_blade`, and wired dedicated `scr_audio_play_cutin(_is_allied)` into SRW Ace Cut-Ins.
  * Hardened `options/windows/options_windows.yy` & `options/main/options_main.yy` for standalone release (`IronVanguard.exe`, `interpolate_pixels: false` for crisp pixel art, `resize_window: true`, `allow_fullscreen_switching: true`, `4096x4096` texture pages) and added `tools/test_release_readiness.py`.
- [x] **Module 1 (1.0) — Arms-Dealer & Mass-Production Fly-Off Loop:**
  * Bridged Hangar 3.0 **Certified Blueprints (`[CERT] S/A/B/C`)** directly into the Faction Procurement Fly-Off Arena with locked grade score bonuses (`+12 / +8 / +4 / +0 pts`).
  * Added **`[PROVE IN LIVE TRIAL]`** combat override button on Phase 4 rejection — winning the Proving Grounds battle in `rm_combat` overrides rejection and awards the contract + signing bounty.
  * Upgraded per-turn royalties to scale by **live Faction Territory Control %** (`0.55x–1.85x`) × **Exported Blueprint Grade** (`1.0x–1.65x`), plus an **18%/turn Arms-Dealer Diplomatic Scandal** risk when arming both sides of an active war.
  * Fixed combat `mass_production_contracts` key mapping (`faction_a/b/c/d`): hostile factions now deploy **your actual exported custom mech** (exported sprite, faction livery tint, grade-scaled hull, and `blueprint_exploited` Arms-Dealer Paradox bonus) in tactical combat!
- [x] **Module 2 (1.0) — Era 2–4 Story Arc, Faction Ultimatums & Campaign Hall of Fame:**
  * Upgraded all 3 Era escalation VN briefings (`ep_era2_industrial_escalation`, `ep_era3_total_strategic_war`, `ep_era4_apex_crisis`) with faction-leader portraits (`Vance`, `Cassian`, `Node 0-Prime`) and 3-way modern-economy strategic choices.
  * Added **Interactive Faction Leader Diplomatic Ultimatum Modal** (`pending_ultimatum` / `resolve_ultimatum` in `obj_GameManager` & `obj_HQTerminal/Draw_64.gml`) triggering when a superpower hits `<= -35` standing (or `<= -25` while arming their rival) with `[PAY TRIBUTE]`, `[DEFY THEM!]`, and `[BRIBE LIAISON]`.
  * Built the **Full SRW Campaign Hall of Fame & Grand Victory Modal** covering all 4 victory paths (`MONOPOLIST`, `WARLORD`, `ARCHEOTECH`, `CRISIS_SAVIOR`), honoring Top Surviving Aces, Fallen Memorial Wall, Certified Blueprint Legacy, persistent `hall_of_fame.json`, and `[CONTINUE ENDLESS SANDBOX]`.
- [x] **Module 3 (1.0) — Combat Mission Variety, 4 Faction AI Doctrines & 3-Phase Crisis Boss:**
  * Added `scr_territory_get_mission_type()` advertising sector-driven mission archetypes (`DEMOLITION`, `ESCORT`, `HOLD_LINE`, `ELIMINATE`) upfront on the War Map with a `+30,000 Cr` tactical bonus on non-standard mission victories.
  * Implemented **4 Distinct Faction AI Doctrines** (`TERRAN PHALANX` braces <55% HP, `COLONY FLANKERS` focus-fire lowest HP, `SYNDICATE SWARM` never braces/point-blank rush, `ZAIBATSU SNIPERS` prioritize Support/Aces & hold range) displayed live in the Combat HUD.
  * Built **3-Phase Era 4 Apex Crisis Boss (`BOSS_OUROBOROS`)** escalation: Phase 2 (<66% HP: SRW Cut-In, `+1 AP`, spawns 2 Archeotech Interceptor Drones), Phase 3 (<33% HP: SRW Cut-In, `+25%` weapon damage), and defeating it triggers the `CRISIS_SAVIOR` Grand Victory Hall of Fame!
- [x] **Module 5 (1.0) — 3 Save Slots + Autosave & 3 Difficulty Presets:**
  * Added **3 Manual Save Slots (`pmc_save_slot_1..3.json`) + Automatic End-of-Turn Autosave (`pmc_autosave.json`)** with a zero-disk-lag cached **Save/Load Archive Picker Modal** showing Commander, Turn, Era, Credits & Difficulty.
  * Added **3 Title-Screen Difficulty Presets**: **`STORY (EASY)`** (`+50%` Start Cr, `-20%` Enemy DMG, Pilot Permadeath OFF), **`MERCENARY (STANDARD)`** (balanced default + Merciful Permadeath), and **`ACE IRONMAN`** (`+20%` Enemy HP/DMG, `-15` Resolve KIA penalty, Autosave-only).
- [x] **Module 4A (1.0) — Visual/Perf Polish Bundle:**
  * Fixed smooth SRW Cut-In portrait fade-out alpha (`draw_get_alpha()` respected in `scr_draw_composite_portrait`), batched Global War Map 5-hex territory clusters into 1 `pr_trianglelist` call per node, turn-cached the Galactic Ace Leaderboard (zero per-frame 207-character sort), wired `vk_escape` close into `scr_vn_draw()`, and cleaned up the `SKIP GUIDE` button label.
- [x] **Top 3 Enhancement Pack — Tactile Juice, SRW Pilot Will & Spirit Commands, "Ghosts of the Hangar":**
  * **Pillar 1 (Tactile Juice):** Dynamic BGM sidechain ducking (`scr_audio_duck_bgm` / `obj_AudioManager`) on SRW Cut-Ins & critical hits with 350ms recovery; edge-triggered console hover ticks + corner LED flares on `scr_draw_snes_button()`; Battle Clash 3-frame (normal) / 6-frame (crit/kill) hitstop freeze + additive white hit-flash silhouette; Hangar 3.0 weapon/paint refit mechanical Foley & weld sparks.
  * **Pillar 2 (SRW Pilot Will & Spirit Commands):** Every combat unit tracks `Will` (`50–150`, `+10` on kill, `+5` on dodge, `130+` Overdrive = `+15% DMG` & guaranteed Ace Cut-In) and `SP` (`40–100` by Rank) via the `[K] SPIRIT` 5-button tray (`[1] BULLSEYE` 100% Hit, `[2] MIRAGE` Auto-Dodge, `[3] VALOR` 1.5× DMG, `[4] COOLANT` -40 Heat & +2 AP, `[5] Signature Skill`).
  * **Pillar 3 ("Ghosts of the Hangar"):** Fatal player KIA records rank-voiced Cockpit Last Words onto `pmc_memorial_wall`, stamps the surviving mech as a `[LEGACY CHASSIS]` (`+10 Starting Will` & gold Hangar plaque for successor pilots), and triggers a skippable 2-node Hangar Wake VN (`scr_vn_start_memorial_wake`) on return to HQ for Veterans/Elites/Aces.
- [x] **Module 4B (Part 1 — Wave 1b GBA SRW Portraits + Universal GBA SRW Art & Iwatsuki SNES Music Lock):**
  * Generated, QA-approved, imported (`200×200`), and wired all 4 Wave 1b GBA SRW portraits: **`spr_portrait_briggs`** (General Gregory Briggs), **`spr_portrait_zhao`** (Admiral Helmut Zhao), **`spr_portrait_jackal`** (Jax 'Jackal' Vance), and **`spr_portrait_jin`** (Jin Takahashi-Chen).
  * Locked **GBA Super Robot Taisen (`SRW: OG / OG2 / J`)** as the universal art & simple-readable 2–4 frame animation standard across `.agents/rules/concept-artist.md`, `technical-animator.md`, `art-generator.md`, and `docs/67_master_visual_godprint_mechs_and_characters.md`.
  * Locked **Hiroyuki Iwatsuki & Haruo Ohashi (Natsume SNES: *Wild Guns* / *Gundam Wing: Endless Duel*)** as the official SPC700 music direction in `.agents/rules/composer.md` and `docs/68_iwatsuki_snes_soundtrack_direction.md` (with ready-to-use generator/tracker prompts for all 6 BGM tracks).
- [x] **Module 4B (Part 2 — Era 0 Signature Conventional Vehicles GBA SRW Pixel-Art Pass):**
  * Upgraded all 4 faction flagship Era 0 conventional vehicles (`spr_veh_syndicate_technical`, `spr_veh_terran_mammoth`, `spr_veh_colony_gunship`, `spr_veh_zaibatsu_kurogane`) to authentic GBA Super Robot Taisen `160×160` transparent pixel art with crisp 4-frame `_idle` bob and `_fire` recoil + muzzle flash loops.
  * *(Optional future polish: remaining 8 secondary Era-0 craft — Syndicate Chopper/Bomber, Terran Skyhammer/Sabre, Colony Stiletto/Dart, Zaibatsu Rotor/Drone Jet.)*
- [x] **Cohesive Heartbeat Pass (Fun-First HQ/War Map Loop & Snappy 1-Click Combat):**
  * Added **Live Command Feed (`command_feed`)** in `obj_GameManager` & along the bottom of the Global War Map (`y: 662..730`): 3 live, expiring Opportunity Cards (**Urgent Sortie**, **Custom Mech Rush Order**, and **Flashpoint Salvage Lead**) that tick down every turn and connect War Map ↔ Hangar Mech Builder ↔ Crucible ↔ Combat in 1 click.
  * Pinned the active **Custom Mech Rush Order** banner directly across the top of Hangar 3.0's Mech Builder with a 1-click `[DELIVER ORDER NOW!]` payout button.
  * Upgraded `obj_BattleManager` to **Snappy 1-Click Direct Combat + Simple Unified Hull HP + Hex-Stack Splash Damage (`55%`) + MS Supremacy vs. Era-0 Vehicles**: compact frontline spawns (max 6/hex), 0-AP unit dimming (`DONE`), capped conventional vehicle evasion (`<=28`), and `scr_research_add_eureka`.
  * **Alloy Crucible & Military Adoption Trial Loop:** Overhauled Alloy Crucible (persistent `LAST FORGE RESULT` card, `OWN: X` stock, auto-dial Temp/PSI + volatility stabilize, post-pour chamber reset, unique procedural alloy codes & `alloy_catalog` instance bridge, Codex/WarMap UI overflow fixes), retired orphaned legacy R&D minigames tab, upgraded Hangar Rollout Report to a **Full Engineering Spec Sheet vs. Terran Tank Benchmark + Live Military Buyer Appraisal**, and built **Live Military Adoption Trials** (`OBSERVERS: BRIGGS / ZHAO / KURODA`, real-time 0–100 Trial Scoreboard, and competing Faction Contract Bids on Victory AAR!).
- [ ] **Co-Dev Playtest Package Refresh (Immediate Priority #2 — On Request):**
  * Rebuild untracked `MechMakerConcept_1.0_CoDev_Playtest.zip` via `git archive --format=zip --output=MechMakerConcept_1.0_CoDev_Playtest.zip HEAD` whenever the user wants to share a fresh snapshot with their co-dev (**NEVER `git add` the `.zip` file!**).
- [ ] **Upcoming Feature Wave 2 (Next High-Impact Gameplay & Polish Pillars — Run `/grill-me` Before Coding Each):**
  1. **SRW Wingman Bonds — Support Attack & Support Defense:** Pilots who sortie together accumulate Bond Affinity (`0–100`). Adjacent bonded allies unlock **Support Attack** (bonus follow-up volley on enemy target) and **Support Defense** (step in to block a lethal hit for a wingman) with bespoke cockpit radio callouts.
  2. **Black Market Salvage Auctions & Rival Foundry Heists:** Periodic high-stakes War Map events where the player can bid against AI superpowers for captured Ace chassis / Archeotech cores, or launch high-risk extraction contracts against rival R&D facilities.
  3. **Dynamic Sector Hazards & Destructible Cover:** Theater-driven battlefield modifiers (Ion Storms reducing Beam Acc / raising Heat, Asteroid Debris Drift, Slag Venting) plus heavy bastion hexes that visibly crack and degrade under heavy ordnance fire.
  4. **Expanded Memorial Wall & Campaign Telemetry Ledger:** Scrollable Barracks Memorial Wall (supporting >5 fallen heroes with full Cockpit Last Words), per-sortie MVP callouts on Combat AAR, and persistent Ace kill-streak records in `hall_of_fame.json`.
  5. **1.0 Standalone Build & Release Packaging:** Final Windows (`IronVanguard.exe`) & Linux GameMaker export verification, clean fresh-install save/audio-prefs smoke test, and 1.0 launch checklist.

> [!NOTE]
> **Standing User Commitments (Preserve Across All Sessions):**
> - **Quota Check:** After completing each module/component, commit & push cleanly to `origin/master`, update this doc (`docs/65`), and include a brief **Quota Check** prompt so the user can check their Antigravity daily/weekly/monthly credit meter before starting the next chunk.
> - **Auto-Fix Runtime/QA Errors:** Fix any compile, runtime, or QA errors immediately without asking for confirmation.
> - **Never Commit Archives:** Never `git add` `MechMakerConcept_1.0_CoDev_Playtest.zip` or any build artifacts.
> - **Live Playtest Battle Fixes Already Locked (`d879ad4`..`a4c76a8`):** Player sprites face 3/4 FRONT-RIGHT, Era 0 enemies use conventional vehicles (`veh_*`) until reverse-engineered (`>=100%`) or Era 2+, Prologue is in Space theater (`load_map(10)`), Battle hex grid flushes `pr_trianglelist`/`pr_linelist` **per column** (prevents GM ~1,000-vertex cutoff), and `obj_BattleManager` locks GUI to `1366×768` with responsive `_gw`/`_gh` anchoring.

### 🛠️ Mandatory 8-Suite QA Command (Run Before Every Push to `master`)
```bash
python3 tools/validate_project.py && python3 tools/test_phase4_validation.py && python3 tools/test_debug_mech_builder_and_mining.py && python3 tools/test_sortie_flow.py && python3 tools/test_onboarding_tutorial_pipeline.py && python3 tools/test_refined_combat_system.py && python3 tools/test_main_gameplay_loop.py && python3 tools/test_release_readiness.py
```

---

## 1. Quick-Start: How to Resume on a New PC

> [!IMPORTANT]
> **Why Chat History Doesn't Transfer Across Machines**:
> Antigravity conversation threads and scratchpad brains are stored locally on each physical machine (`~/.gemini/antigravity/brain/...`). When you clone or pull the git repository on a new PC, the local code and documents transfer via git, but the local agent's chat history does not.
>
> **The 1-Step Prompt to Resume Anywhere**:
> Whenever you start a new chat on any PC, simply give the agent this exact prompt:
> ```text
> Please read docs/65_session_refresher_active_work_and_migration_handover.md to get up to speed on our architecture, recent design decisions, and active tasks, then resume where we left off.
> ```
> The agent will instantly ingest the full architectural context, current codebase state, and active priorities.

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

Before committing any new code, always run the automated Python test suite:
```bash
# Verify Mech Builder, 50 Distinct Looks, 10 Alloys, and 3 Lineages:
python3 tools/test_debug_mech_builder_and_mining.py

# Verify Master Campaign & Systems Integration:
python3 tools/test_phase4_validation.py

# Audit all 264 sprites for missing layers, pinholes, white halos, and frozen frames:
python3 tools/audit_sprites.py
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

### ⏳ Milestone 5 — Complete Remaining Art & Animation Roster *(Blocked on Image API Quota Reset: 2026-11-20 14:16 UTC)*
* **Finish Final 3 Batch 3 PMC Strips**: `spr_ms_pmc_colossus_forge_destroyed`, `spr_ms_pmc_stratos_vector_hit_kinetic`, and `spr_ms_pmc_stratos_vector_destroyed`.
* **Batch 4 Faction Core Combat Suites**: Fill in missing `boost`, `hit`, and `destroyed` strips for core rival faction mobile suits (Colony, Syndicate, Zaibatsu) and run `SOCKET QA [U]` in `F7`.

### ✅ Milestone 6 — Full Campaign Arc, Title Screen & Release Prep *(Code Complete; Ready for Live Test & Export)*
* **Main Menu & Title Screen Flow (Done)**: Wired dedicated `title_screen_active` overlay (`NEW CAMPAIGN`, `CONTINUE / LOAD SLOT 1`, `SYSTEM SETTINGS & AUDIO`, `QUIT TO DESKTOP`) in `obj_HQTerminal` + cleaned duplicate `research_system` key in `scr_save_system.gml`.
* **Era II–IV Escalation Narrative & 4 Grand Victory Endings (Done)**: Added `ep_era2_industrial_escalation`, `ep_era3_total_strategic_war`, and `ep_era4_apex_crisis` VN episodes in `scr_vn_engine.gml` wired to `timeline_era` transitions in `obj_GameManager/Create_0.gml`; verified all 4 Grand Victory endings (`MONOPOLIST`, `WARLORD`, `ARCHEOTECH`, `CRISIS_SAVIOR`) with Endless Sandbox / Retirement Dossier controls.
* **Audio Architecture (Verified)**: `scr_audio_manager.gml` provides full BGM crossfading, pitch-randomized Foley SFX, and UI feedback across HQ, Title Screen, Pre-Clash Prompt, and Base Capture.
* **Remaining Post-Playtest**: Generate final 3 Batch 3 PMC strips once image quota resets (Milestone 5) and export standalone Windows/Linux builds via GameMaker Igor.

---

*Authored by the Lead Developer for MechMakerConcept.*

