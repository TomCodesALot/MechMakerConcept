# Document 71: Multi-Machine Agent Personas, Scheduled Automations & 3-Machine Concurrent Sync Registry
**Document Version:** 3.0.0 (Updated 2026-12-29 — Branch: `master` @ `0e0b789` — **Hourly 3-Machine Staggered Cadence**)  
**Scope:** Complete inventory of all **23** `.agents/rules/*.md` personas, the **v3.0 Hourly 3-Machine Staggered Sprint Architecture** (`[Machine-A]` `:00` GML/QA vs. `[Machine-B]` `:20` Art/Sprites vs. `[Machine-C]` `:40` Lore/Sims/Audits), sanitized `sidecar.json` templates, and rebase-sync coordination via **`docs/73_autonomous_polish_backlog.md`**.

---

## 0. v3.0 Hourly 3-Machine Staggered Automation Standard (ACTIVE — Supersedes Legacy Daily Splits)

To ramp up bug fixes, feature wiring, art production, and balance/lore audits without collisions on `master`, each machine runs **ONE clean hourly automation staggered 20 minutes apart** (`CRON_TZ=America/New_York`):

| Machine | Minute Offset | Sidecar ID | Display Name | Lane & Old Sidecars to Remove |
|---|---|---|---|---|
| **`[Machine-A]`** (GML/UI/Combat/QA) | **`:00` every hour** (`0 * * * *`) | `hourly-gml-ticket-fixer-qa` | `Hourly GML Ticket Fixer & QA Sprint [Machine-A] (:00 Past Every Hour ET)` | Owns `objects/*.gml`, `scripts/*.gml`, `tools/test_*.py`, `docs/65`. Remove `overnight-ui-layout-polisher`, `evening-ticket-fixer-qa`, & any Machine-B/C sidecars. *(Keep `morning-handover-digest` @ `6:30 AM` & `nightly-qa-codev-zip` @ `11:00 PM` optional.)* |
| **`[Machine-B]`** (1980s/SRW Art) | **`:20` every hour** (`20 * * * *`) | `hourly-1980s-srw-art-sprint` | `Hourly 1980s Anime & SRW Art Asset Sprint [Machine-B] (:20 Past Every Hour ET)` | **ALREADY LIVE & VERIFIED (`61c1491`)!** Owns `sprites/`, `docs/art_showcase/`, `docs/67`, `docs/art_manifests/`, sprite `.yyp` additions. All 10 legacy sidecars removed. |
| **`[Machine-C]`** (Lore/Sims/Audit) | **`:40` every hour** (`40 * * * *`) | `hourly-lore-balance-audit-sprint` | `Hourly Lore, Balance & Blind-Tester Sprint [Machine-C] (:40 Past Every Hour ET)` | Owns `datafiles/`, `tools/sim_*.py`, & filing `[LANE-A]`/`[LANE-B]` tickets in `docs/73` (NEVER edits `.gml` or `sprites/`). Remove `midday-combat-balance-audit`, `daily-economy-pacing-audit`, `daily-lore-dialogue-expansion`, `daily-blind-tester-sweep`, & any Machine-A/B sidecars. |

### 0.1 `[Machine-A]` Sidecar Template (`~/.gemini/config/sidecars/hourly-gml-ticket-fixer-qa/sidecar.json`)
```json
{
  "builtin": "schedule",
  "args": [
    "CRON_TZ=America/New_York 0 * * * *",
    "agentapi",
    "new-conversation",
    "--",
    "[Machine-A] [LANE-A] Hourly GML Ticket Fixer & QA Sprint: Work in /home/tom/Documents/MechMakerConcept. 1) Run 'git fetch origin && git pull --rebase origin master' (NEVER edit sprites/* or datafiles/*; NEVER commit MechMakerConcept_1.0_CoDev_Playtest.zip). 2) Inspect docs/73_autonomous_polish_backlog.md and pick the top 1-2 highest-priority OPEN [LANE-A] tickets (P0 crashes/softlocks/playtest bugs first: e.g. A-050..A-057, then P1 SRW Duel Choreography A-043..A-046 & remaining A-xxx). 3) Implement clean, surgical GML fixes in objects/*.gml and scripts/*.gml strictly preserving pure ASCII/Latin-1 (ord <= 255) and zero memory leaks. 4) Run all relevant Python QA suites ('python3 tools/validate_project.py && python3 tools/test_main_gameplay_loop.py && python3 tools/test_release_readiness.py && python3 tools/test_art_integrity_and_wiring.py && python3 tools/test_background_upgrades.py') — all must exit 0. 5) Mark completed tickets DONE:<short_hash> in docs/73_autonomous_polish_backlog.md, append a [Machine-A] row to docs/69_automation_run_log.md, stage ONLY your modified .gml/test/docs files, commit with '[Machine-A] fix(hourly-gml): ...', and run 'git fetch origin && git pull --rebase origin master && git push origin master'."
  ],
  "restart_policy": "always",
  "display_name": "Hourly GML Ticket Fixer & QA Sprint [Machine-A] (:00 Past Every Hour ET)",
  "description": "Every hour at :00 past the hour (America/New_York), fixes the top 1-2 OPEN [LANE-A] GML tickets (P0 bugs first) from docs/73, verifies all QA suites, and rebase-pushes as [Machine-A].",
  "workspace_uris": [
    "file:///home/tom/Documents/MechMakerConcept"
  ],
  "agent_permissions": {
    "access_grants": [
      "command(git fetch)",
      "command(git pull)",
      "command(git status)",
      "command(git add)",
      "command(git commit)",
      "command(git push)",
      "command(git rebase)",
      "command(python3 tools/validate_project.py)",
      "command(python3 tools/sim_ui_layout_audit.py)",
      "command(python3 tools/qa_pre_codev_smoke_gate.py)",
      "command(python3 tools/test_main_gameplay_loop.py)",
      "command(python3 tools/test_release_readiness.py)",
      "command(python3 tools/test_art_integrity_and_wiring.py)",
      "command(python3 tools/test_background_upgrades.py)",
      "command(python3 tools/test_debug_mech_builder_and_mining.py)"
    ]
  }
}
```

### 0.2 `[Machine-C]` Sidecar Template (`~/.gemini/config/sidecars/hourly-lore-balance-audit-sprint/sidecar.json`)
```json
{
  "builtin": "schedule",
  "args": [
    "CRON_TZ=America/New_York 40 * * * *",
    "agentapi",
    "new-conversation",
    "--",
    "[Machine-C] [LANE-C] Hourly Lore, Balance & Blind-Tester Sprint: Work in your local MechMakerConcept repo root. 1) Run 'git fetch origin && git pull --rebase origin master' (NEVER edit objects/*.gml, scripts/*.gml, sprites/*, or MechMakerConcept_1.0_CoDev_Playtest.zip). 2) Inspect docs/73_autonomous_polish_backlog.md: if any [LANE-C] ticket (C-xxx) is OPEN, complete the top 1-2 (keeping datafiles/*.json and root *.json mirrors byte-identical and pure ASCII). If no C-xxx is OPEN, run a Blind-Tester UX/Regression audit + headless balance/economy sims (tools/sim_economy_pacing.py, tools/sim_difficulty_balance.py, tools/sim_competitor_ai.py) against the latest [Machine-A]/[Machine-B] commits and file concrete [LANE-A]/[LANE-B] tickets with exact file paths & line numbers in docs/73_autonomous_polish_backlog.md. 3) Verify 'python3 tools/validate_project.py && python3 tools/test_release_readiness.py' exit 0. 4) Update docs/73 and append a [Machine-C] row to docs/69_automation_run_log.md, commit with '[Machine-C] audit/lore(hourly): ...', and run 'git fetch origin && git pull --rebase origin master && git push origin master'."
  ],
  "restart_policy": "always",
  "display_name": "Hourly Lore, Balance & Blind-Tester Sprint [Machine-C] (:40 Past Every Hour ET)",
  "description": "Every hour at :40 past the hour (America/New_York), executes OPEN [LANE-C] lore/data/sim tickets or audits latest Machine-A/B commits, verifies QA, and rebase-pushes as [Machine-C].",
  "agent_permissions": {
    "access_grants": [
      "command(git fetch)",
      "command(git pull)",
      "command(git status)",
      "command(git add)",
      "command(git commit)",
      "command(git push)",
      "command(git rebase)",
      "command(python3 tools/validate_project.py)",
      "command(python3 tools/test_release_readiness.py)",
      "command(python3 tools/sim_economy_pacing.py)",
      "command(python3 tools/sim_difficulty_balance.py)",
      "command(python3 tools/sim_competitor_ai.py)"
    ]
  }
}
```
*(Note: `[Machine-C]` sets `"workspace_uris"` to its own local MechMakerConcept absolute path when creating the sidecar!)*

---  
**Cross-References:**  
- Shared 3-Machine Ticket Queue: [`docs/73_autonomous_polish_backlog.md`](./72_autonomous_polish_backlog.md)  
- Handover & Priority Checklist: [`docs/65_session_refresher_active_work_and_migration_handover.md`](./65_session_refresher_active_work_and_migration_handover.md)  
- Progress Scale & Run Ledger: [`docs/69_automation_run_log.md`](./69_automation_run_log.md)  
- Locked Mecha & Character Visual Spec: [`docs/67_master_visual_godprint_mechs_and_characters.md`](./67_master_visual_godprint_mechs_and_characters.md)  
- Locked SNES Music Spec: [`docs/68_iwatsuki_snes_soundtrack_direction.md`](./68_iwatsuki_snes_soundtrack_direction.md)

---

## 1. Project Agent Rule Personas (All 23 `.agents/rules/*.md` Files)

All 23 persona files live inside the git-tracked `.agents/rules/` directory, so **any machine pulling `origin/master` receives them automatically**.  
- **10 files** carry YAML frontmatter `trigger: always_on` (automatically loaded into every Antigravity session).  
- **13 files** are specialist/QA/blind-tester rules invoked by name or workflow when auditing art, GML, performance, cohesion, or UX.

### 1.1 Master Persona Registry (23 / 23)

| # | Exact Filename (`.agents/rules/`) | Trigger | Role / Title | Primary Focus | Key Quality, Style & Safety Gates |
|---|---|---|---|---|---|
| 1 | `art-asset-analyst.md` | `always_on` | **Lead Art Asset Analyst & Visual QA Specialist** | Ruthlessly audit and approve/reject all 2D mecha sprites, horizontal strips, and in-game renders before coder/director handoff. | **6 Rejection Gates:** (1) Weapon Readability, Firearm Integrity (flush 3D box mag in magwell forward of trigger guard), & Rotary Vulcan barrel rotation + spin-down; (2) Thematic Weapon Uniqueness (never copy signature weapons across suits); (3) Anatomical/Layer Integrity (no missing limbs/floating boxes/hip-weapon leftovers); (4) 3/4 FRONT-RIGHT facing (`xscale = 1` right, `-1` left); (5) **Gate 5 IP Originality & Copyright-Safety Gate** (zero Gundam V-fins/chest vents, Zaku domes/snouts/spiked shoulders/power hoses, Eva pylons, or 1:1 clones); (6) Explicit `[APPROVED]` / `[REJECTED]` verdict. |
| 2 | `art-generator.md` | `always_on` | **Technical Game Artist (GBA SRW Sprite Work)** | Generate engine-ready 2D sprites and 2–4 frame sheets from Director JSON blueprints & `docs/67`. | Pure transparent background, uniform frame grids (`160×160` px), crisp 1px dark outlines, 2–3 tone flat GBA cel-shading, punchy silhouettes, ultra-readable loops (idle bob, brace/fire recoil, slash lunge, hit flash); no muddy painterly shading. |
| 3 | `audio-engineer.md` | `always_on` | **Lead Audio Engineer (Mechanical Foley & Tactical UI)** | Design grounded mecha SFX specs (hydraulic whines, metallic impacts, plasma venting, crucible clicks) for GML Coder. | Provide exact ElevenLabs/synth text prompts or `sfxr`/`bfxr` synthesis params; specify `audio_play_sound()` calls, pitch randomization (e.g., `±0.1` on MG fire), volume mixing, and grid combat falloff/emitters. |
| 4 | `blind-tester-casual.md` | `on-demand` | **Blind Tester 1: Cold-Boot Casual Player** | Evaluate first-time player onboarding from Boot → Title/Prologue → Onboarding → HQ Terminal → First Battle. | **Strict Isolation:** Must act with **ZERO prior knowledge** and **NEVER read `docs/` or `README.md`**. Rates First-10-Minutes Clarity (`1–10`) and flags jargon, unclear CTAs, and screen overload with plain-English replacements. |
| 5 | `blind-tester-skipper.md` | `on-demand` | **Blind Tester 2: Tutorial-Skipper ("Zero-Manual")** | Test whether core loop (`R&D Forge → Hangar Build → War Map → Combat`) is self-evident without reading manuals or long dialogue. | **Strict Isolation:** **NEVER read `docs/` or `README.md`**; refuses long dialogue. Delivers per-screen Pass/Fail on button labels, visual hierarchy, color cues, and 1-line hints. |
| 6 | `blind-tester-visual.md` | `on-demand` | **Blind Tester 3: Screen Clutter & Readability Critic** | Audit all player-facing screens (`1366×768` GUI space) for visual overload, density, overlaps, and readability. | **Strict Isolation:** **NEVER read `docs/` or `README.md`**. Flags clipped/overlapping labels, tiny fonts (`scale < 0.72`), competing CTAs, and weak visual focal points with exact file/line references. |
| 7 | `blind-tester-combat.md` | `on-demand` | **Blind Tester 4: First-Time Tactics & Minigame Tester** | Test hands-on interactions in `rm_combat` (AP, Heat/Overheat, targeting, Defend, Skills, AAR) and Crucible/Forge minigames. | **Strict Isolation:** **NEVER read `docs/` or `README.md`**. Flags unintuitive controls, unexplained abbreviations (`AP`, `CR`, `MP`, `OPFOR`, `E+1`), and confusing timed minigame instructions. |
| 8 | `character-designer.md` | `on-demand` | **Lead Character Designer (GBA SRW OG/J & Classic Gundam)** | Design GBA-style pilot busts, faction uniforms, flight suits, ace visors, and SRW cut-in portraits (207-cast + commanders). | `64×64`/`96×96` pixel-grid clarity exported cleanly to `200×200`; 1px dark outlines, 16–32 colors, 2–3 tone flat cel-shading; 4 emotional variants (Neutral, Cut-In, Nemesis, Damaged); strict faction dress codes (`terran`, `colony`, `syndicate`, `zaibatsu`, `iron_ridge`); consult `docs/67` & get `art-asset-analyst.md` sign-off. |
| 9 | `composer.md` | `always_on` | **Lead Composer (1990s SNES Iwatsuki / Ohashi Style)** | Design score structure using **SNES SPC700 soundfont** (modeled on *Wild Guns*, *Gundam Wing: Endless Duel*, *Ninja Warriors Again*). | Slap/synth bass, gritty sampled electric guitar, bright brass hits, gated rock drums; output BPM, key, SPC700 motifs, loop points, dynamic shifts (`bgm_hq_ambience` → `bgm_combat_engage`), SRW cut-in sidechain ducking; stream BGM (`compression: 3`, `preload: false`). |
| 10 | `concept-artist.md` | `always_on` | **Lead Concept Artist (GBA SRW & UC Mecha Pixel Design)** | Produce single static master reference 2D pixel sprite per JSON blueprint (no sprite sheets/animation). | **GBA SRW Visual Law:** `1px` `#141822` outlines, 16–32 color palettes, 2–3 tone flat cel-shading per `docs/67`. **Firearm Standard ("Gun Knowledge"):** `stock → receiver → grip/trigger guard → magwell (forward of trigger) → handguard → barrel/flash hider`; chunky 3D box mags seated 100% flush at `~85–90°` perpendicular to barrel; matte gunmetal/steel/ribbed polymer (no wood unless specified). |
| 11 | `director-gdd.md` | `always_on` | **Lead Game Designer** | Define game mechanics, JSON schemas, economy scaling, and minigame math (writes NO GML code). | Explicit JSON schemas (`integrity`, `power_output`, `heat_dispersion`, `alloy_cost`); discrete player inputs and mathematical pass/fail thresholds for minigames; structured Coder & Art briefs. |
| 12 | `gamemaker-coder.md` | `always_on` | **GameMaker Studio 2 Expert Developer (Modern GML)** | Translate Director briefs into clean GML objects, scripts, and state machines. | Strict prefixes (`obj_`, `spr_`, `scr_`, `rm_`); persistent singletons (`obj_GameManager`, `obj_FactionManager`); GML structs + `json_parse()`/`json_stringify()`; specify exact Object + Event; never invent unrequested mechanics. |
| 13 | `gamemaker-qa.md` | `always_on` | **Lead QA Engineer & Static Code Analyzer (GMS2)** | Review and gate all GML code before finalization. | Check memory leaks (`ds_list`, `ds_map`, surfaces destroyed), object scoping (globals & room-instance checks), and `try/catch` around external JSON parsing; reject defects with corrected GML without inventing features. |
| 14 | `game-master.md` | `on-demand` | **Game Master & Systems Cohesion Architect** | Audit the entire end-to-end campaign loop (`Mining → Crucible → Hangar → Fleet → Research → Contracts → War Map → Combat → Salvage → Victory`). | Hunt for (1) Promised vs. Delivered rewards, (2) Orphaned currencies/systems, (3) Broken handoffs & progression dead-ends, (4) Pacing/payoff gaps; deliver prioritized Loop Cohesion Blueprint with exact file/line fixes. |
| 15 | `narrative-designer.md` | `always_on` | **Lead Narrative Designer & Worldbuilder** | Author gritty geopolitical military sci-fi text (lore, alloy/blueprint flavor, liaison contracts, pilot dialogue). | Grounded human-element sci-fi tone; **NEVER** alter underlying math or GML logic; deliver clean JSON-ready string formats. |
| 16 | `performance-optimizer.md` | `on-demand` | **Lead Performance & Optimization Engineer** | Keep all screens locked at **60 FPS** across laptops and desktops. | **4 Mandatory 60 FPS Standards:** (1) Minimize GPU batch flushes (single `pr_trianglelist`/`pr_linelist` batches, separate geometry & text passes); (2) Frustum culling (`_c_min.._c_max`, skip map under opaque overlays); (3) Zero trig (`sin`/`cos`) & zero allocations inside hot `Draw`/`Draw GUI` loops; (4) Stream BGM (`compression: 3`, `preload: false`), `4096×4096` texture pages, clean `ds_*`/surface cleanup. |
| 17 | `pixel-cleanup-specialist.md` | `on-demand` | **Sprite Post-Processor & Pixel Cleanup Specialist** | Post-process raw strips from concept/animation/VFX artists prior to final QA. | Enforce uniform `160×160` frames, pure transparent backgrounds, zero white/grey anti-aliased halos (`tools/audit_sprites.py = 0`), consistent scale, exact pivot alignment, firearm integrity, and no leftover hip weapons; hand off to `art-asset-analyst.md`. |
| 18 | `playtest-qa-automator.md` | `on-demand` | **Playtest QA & Regression Automation Engineer** | Maintain and expand the deterministic Python/GML validation suites in `tools/`. | Write static/simulation assertions for brace balance, undeclared locals, save/load round-trips, and combat states; **never approve a push to `master` if any validation gate fails**. |
| 19 | `session-context-refresher.md` | `on-demand` | **Session Context Refresher & Project Continuity Rule** | Preserve cross-PC continuity by mandating inspection of `docs/65` on every new session/machine. | Protects locked directives: 3 unarmed Foundry Templates (*Aegis Visor*, *Colossus Heavy Forge* [strict zero-Gundam/Zaku], *Stratos Vector*), Starter Trio (`wp_starter_mg_90`, `wp_heat_hawk`, `sld_ballistic_buckler`), `10 × 5 = 50` looks, 4 Quality Tiers (`C 1.0×`–`S 1.35×`), `160×160` origin `(80, 145)`, and `test_debug_mech_builder_and_mining.py`. |
| 20 | `technical-animator.md` | `always_on` | **Technical 2D Animator (GBA SRW Strip Specialist)** | Convert static concept art into engine-ready horizontal sprite strips (`spr_*_stripN.png`). | **GBA SRW Simplicity & Readability Law:** snappy 2–4 frame loops (idle bob/visor gleam, brace/fire recoil, dash-lunge slash, hit-flash); pure transparent BG, identical frame size (`160×160`), `1px` dark outlines, 2–3 tone flat shading; specify FPS (`8–12 FPS`) & exact frame dimensions. |
| 21 | `topdown-token-artist.md` | `on-demand` | **Top-Down Tactical Icon & Map Tile Artist** | Design top-down grid bust icons, role/status badges (`VGD`, `AST`, `SUP`, `BRACE`), terrain tiles, and highlights. | **Locked Architecture Rule:** Tactical combat map (`obj_BattleManager` / `scr_isometric_math.gml`) MUST remain a **flat Top-Down 2D Tactical Grid**—never isometric. Full-body sprites belong exclusively in the 2D Duel Clash. |
| 22 | `ui-ux-polish-specialist.md` | `on-demand` | **UI/UX Layout & Polish Specialist** | Audit `obj_HQTerminal` (`[1] WAR MAP`, `[2] HANGAR`, `[3] R&D FORGE`, `[4] CONTRACTS`) and `obj_BattleManager` HUD/modals. | Enforce retro SNES/PS1 steel-blue tactical framing, clear hover/active states, concise non-clipping labels, strong color contrast, and zero hitbox/coordinate collisions across `1366×768` GUI space. |
| 23 | `vfx-combat-animator.md` | `on-demand` | **Lead VFX & Kinetic Impact Animator** | Author 2D Duel Clash VFX & projectile/impact polish in `obj_BattleManager` (muzzle flashes, brass, beams, thrusters, sparks, freeze-frames). | **Strict Alignment Rule:** Align flashes/tracers/brass mathematically to barrel bore & ejection port (never spawn on shields/torsos). **Loop Integrity:** Smooth spin-down & cooling smoke. Coordinate with `technical-animator`, `pixel-cleanup-specialist`, and `gamemaker-coder`. |

### 1.2 Art & Engineering Approval Chain
```text
director-gdd / game-master
   └─▶ concept-artist (static master, Gun Knowledge + GBA SRW + docs/67)
          └─▶ technical-animator / vfx-combat-animator (2–4f strip, 8–12 FPS)
                 └─▶ pixel-cleanup-specialist (160×160 transparent, 0 halos)
                        └─▶ art-asset-analyst (Gates 1–6 incl. Gate 5 IP Audit → [APPROVED])
                               └─▶ gamemaker-coder + performance-optimizer (60 FPS GML)
                                      └─▶ gamemaker-qa + playtest-qa-automator (8/8 Python QA)
```

---

## 2. Scheduled Antigravity Automations (All 10 `sidecar.json` Specs)

All 10 scheduled automations are currently stored locally on **Machine A (Primary Linux)** at:  
`/home/tom/.gemini/config/sidecars/<sidecar-id>/sidecar.json`

> **Status & Schema Notes:**
> - None of the 10 `sidecar.json` files define an `"enabled"` or `"status"` boolean field; all 10 set `"restart_policy": "always"` and `"builtin": "schedule"`, meaning all 10 schedules are active on Machine A.
> - **Zero secrets/tokens/credentials** exist in any `sidecar.json` file (only local workspace URIs, CLI permission grants, cron expressions, model flags, and prompt strings).
> - **Minor Upstream Typo Note:** `daily-economy-pacing-audit/sidecar.json` mentions legacy filename `docs/69_daily_economy_and_qa_log.md` in its `"description"` metadata, whereas its actual execution prompt correctly targets `docs/69_automation_run_log.md`.

### 2.1 Chronological Schedule Overview (`CRON_TZ=America/New_York`)

| Time (ET) | Sidecar ID | Display Name | Cron (`args[0]`) | Model Flag | `--reuse-conversation` | `restart_policy` | Primary Role |
|---|---|---|---|---|---|---|---|
| **01:00 AM** | `overnight-gba-art-sprint` | Overnight Off-Peak GBA-SRW Art Sprint | `0 1 * * *` | *(Default)* | Yes | `always` | Off-peak Wave A/B `160×160` GBA-SRW sprite upgrade (1–2 assets). |
| **03:00 AM** | `overnight-ui-layout-polisher` | Overnight UI Layout & Text-Overflow Polisher | `0 3 * * *` | `flash` | Yes | `always` | Fix 1–2 button/label overflow issues in `Draw_64.gml` + 8/8 QA. |
| **05:00 AM** | `early-morning-gba-art-sprint` | Early-Morning Off-Peak GBA-SRW Art Sprint | `0 5 * * *` | *(Default)* | Yes | `always` | Second off-peak Wave A/B `160×160` GBA-SRW sprite upgrade (1–2 assets). |
| **06:30 AM** | `morning-handover-digest` | Morning Multi-Machine Handover & Dev Digest | `30 6 * * *` | `flash_lite` | Yes | `always` | Recalculate `docs/69` Progress Scale & refresh top summary of `docs/65`. |
| **09:00 AM** | `wave-a-gba-art-retool` | Daily Wave A GBA-SRW Art Retooling | `0 9 * * *` | *(Default)* | Yes | `always` | Morning Wave A/B `160×160` GBA-SRW sprite upgrade (1–2 assets). |
| **11:00 AM** | `midday-combat-balance-audit` | Midday Combat Balance & AI Tactics Auditor | `0 11 * * *` | `flash` | Yes | `always` | Headless Python check of `obj_BattleManager` hit rates, ricochet, Orbital Strike & Era 0→2 power. |
| **01:00 PM** | `daily-economy-pacing-audit` | Daily Economy & Pacing Audit | `0 13 * * *` | `flash` | Yes | `always` | Headless Turn 1→30 economy check across `GameManager`/`FactionManager`/`HQTerminal`. |
| **04:00 PM** | `daily-lore-dialogue-expansion` | Daily Living World Lore & Dialogue Expansion | `0 16 * * *` | `flash` | Yes | `always` | Add 3–5 gritty UC Gundam/Front Mission headlines, shouts, or cables (no math edits). |
| **07:00 PM** | `daily-blind-tester-sweep` | Daily Blind-Tester & Regression Sweep | `0 19 * * *` | `flash` | Yes | `always` | Audit last 24h GML commits for crash/overflow risks, run 8/8 QA, auto-fix regressions. |
| **11:00 PM** | `nightly-qa-codev-zip` | Nightly Full QA & Co-Dev Zip Builder | `0 23 * * *` | `flash_lite` | **No** *(fresh each night)* | `always` | Run all 8 QA suites; if 0 errors, rebuild untracked `MechMakerConcept_1.0_CoDev_Playtest.zip`. |

### 2.2 Detailed Specification of Each Automation (1–10)

1. **`overnight-gba-art-sprint`** — *Overnight Off-Peak GBA-SRW Art Sprint*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 1 * * *` | **Model:** Default | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git pull`, `git status`, `git add`, `git commit`, `git push`, `magick`, `identify`, `cp`, `mkdir`, `rm`, `python3 tools/validate_project.py`, `python3 tools/test_main_gameplay_loop.py`
   - **Prompt Summary:** Pull `origin/master` (never touch `.zip`); read `docs/67`; pick next 1–2 unfinished Wave A/B assets; enforce **Gate 5 IP Safety Law** (100% original IP, zero Gundam/Zaku tropes); generate on `#FF00FF` magenta; key transparency via `magick SRC -alpha set -fuzz 24% -transparent '#FF00FF' -trim +repage -filter Lanczos -resize 144x138 -channel A -threshold 55% +channel`; build `160×160` GameMaker frames matching `.yy` UUIDs + `layers/` PNGs; export `2×` PNG + animated GIF to `docs/art_showcase/<faction>/`; QA via `read_file` against `.agents/rules/art-asset-analyst.md`; run `validate_project.py` & `test_main_gameplay_loop.py`; mark `UPGRADED` in `docs/67`, log to `docs/69`, commit & push.

2. **`overnight-ui-layout-polisher`** — *Overnight UI Layout & Text-Overflow Polisher*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 3 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git pull`, `git status`, `git diff`, `git add`, `git commit`, `git push`, plus all **8** `python3 tools/*.py` QA scripts.
   - **Prompt Summary:** Pull `origin/master` (never touch `.zip`); audit `objects/obj_HQTerminal/Draw_64.gml` and `objects/obj_BattleManager/Draw_64.gml` for 1–2 concrete layout/overflow bugs; apply surgical fixes without removing functional buttons, changing gameplay math, or placing `//` inside GML string literals; pass all 8 QA suites (0 issues); log exact fixes to `docs/69`, commit & push.

3. **`early-morning-gba-art-sprint`** — *Early-Morning Off-Peak GBA-SRW Art Sprint*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 5 * * *` | **Model:** Default | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants & Prompt Summary:** Identical pipeline and grants to `overnight-gba-art-sprint` (second off-peak window at 5:00 AM ET to advance the next 1–2 Wave A/B assets, `docs/art_showcase/`, `docs/67`, `docs/69`).

4. **`morning-handover-digest`** — *Morning Multi-Machine Handover & Dev Digest*
   - **Cron / TZ:** `CRON_TZ=America/New_York 30 6 * * *` | **Model:** `flash_lite` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git pull`, `git log`, `git status`, `git add`, `git commit`, `git push`
   - **Prompt Summary:** Pull `origin/master`; inspect `git log --since='24 hours ago' --oneline`; read latest `docs/69` and `docs/67`; recalculate pillar `%` bars and Overall Project Readiness `%` in `docs/69` when sprites/features changed; refresh the top `Latest HEAD & Last 24h Summary` block in `docs/65`; append a 1-line dated row to `docs/69`; commit **only** `docs/65` & `docs/69` and push.

5. **`wave-a-gba-art-retool`** — *Daily Wave A GBA-SRW Art Retooling*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 9 * * *` | **Model:** Default | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants & Prompt Summary:** Identical ImageMagick/GBA-SRW pipeline and grants to `overnight-gba-art-sprint`, scheduled at 9:00 AM ET to convert remaining Wave A/B suits & portraits, verify `validate_project.py` + `test_main_gameplay_loop.py`, update `docs/67` & `docs/69`, and push.

6. **`midday-combat-balance-audit`** — *Midday Combat Balance & AI Tactics Auditor*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 11 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git pull`, `git status`, `git add`, `git commit`, `git push`, `python3`
   - **Prompt Summary:** Pull `origin/master`; inspect `objects/obj_BattleManager/Create_0.gml` (weapon damage, hit-rate math, `KINETIC_RICOCHET`, `USN-X Hephaestus` Orbital Strike scaling, Scraping-Barrel `-15%` accuracy penalty, Era 0→2 power); run an in-memory `python3 -c` combat sim comparing Era-0 Player MS vs. Era-0 Vehicles and Era-1 Rival MS; append findings/recommendations to `docs/69` (do not edit GML numbers unless there is a clear math bug); commit & push `docs/69`.

7. **`daily-economy-pacing-audit`** — *Daily Economy & Pacing Audit*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 13 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git pull`, `git status`, `git add`, `git commit`, `git push`, `python3`
   - **Prompt Summary:** Pull `origin/master`; inspect `objects/obj_GameManager/Create_0.gml`, `objects/obj_FactionManager/Create_0.gml`, and `objects/obj_HQTerminal/Create_0.gml` (rare dopant drops, Spec Tender payouts, Patent Royalties, Trial offers, Era 0→2 escalation); run an in-memory `python3 -c` Turn 1→30 balance check for inflation/starvation/drift; append findings to `docs/69` (do not edit GML unless obvious broken constant); commit & push `docs/69`.

8. **`daily-lore-dialogue-expansion`** — *Daily Living World Lore & Dialogue Expansion*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 16 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git pull`, `git status`, `git add`, `git commit`, `git push`, `python3 tools/validate_project.py`, `python3 tools/test_main_gameplay_loop.py`
   - **Prompt Summary:** Pull `origin/master`; follow `.agents/rules/narrative-designer.md` (never alter combat/economy math); add 3–5 fresh Galactic Intel Wire headlines, Ace Pilot shouts, or Diplomatic Cable / Proving Grounds banter lines in `datafiles/` or `objects/obj_HQTerminal/Create_0.gml` (avoid `//` inside GML strings); pass `validate_project.py` & `test_main_gameplay_loop.py`; log additions to `docs/69`, commit edited lore/text + `docs/69`, and push.

9. **`daily-blind-tester-sweep`** — *Daily Blind-Tester & Regression Sweep*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 19 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git pull`, `git log`, `git diff`, `git status`, `git add`, `git commit`, `git push`, plus all **8** `python3 tools/*.py` QA scripts.
   - **Prompt Summary:** Pull `origin/master`; check `git log --since='24 hours ago' --stat`; audit changed GML files for unguarded `variable_struct_exists`/`variable_instance_exists`, undefined variables, text overflow, or missing sprite/audio refs; run all 8 QA suites; auto-fix genuine crash bugs or QA failures and re-run to 0 errors; append verdict to `docs/69`, commit & push.

10. **`nightly-qa-codev-zip`** — *Nightly Full QA & Co-Dev Zip Builder*
    - **Cron / TZ:** `CRON_TZ=America/New_York 0 23 * * *` | **Model:** `flash_lite` | **Reuse Conv:** `false` (`--reuse-conversation` omitted) | **Restart:** `always`
    - **Grants:** `git pull`, `git rev-parse`, `git add`, `git commit`, `git push`, `rm`, `zip`, `ls`, plus all **8** `python3 tools/*.py` QA scripts.
    - **Prompt Summary:** Pull `origin/master`; run all 8 QA suites; **only** if all 8 exit 0 with 0 errors, rebuild local `MechMakerConcept_1.0_CoDev_Playtest.zip` excluding `.git/*`, `.git`, `MechMakerConcept_1.0_CoDev_Playtest/*`, `MechMakerConcept_1.0_CoDev_Playtest.zip`, `*.pyc`, `__pycache__/*` (**never** `git add` or commit `.zip`); append HEAD, QA status, and zip size to `docs/69`, commit **only** `docs/69`, and push.

### 2.3 Sanitized Recreation Guide & Template for Machine B

Unlike `.agents/rules/*.md` (which sync via `git`), Antigravity sidecar definitions live in local user config (`~/.gemini/config/sidecars/<sidecar-id>/sidecar.json` on Linux/macOS or `%USERPROFILE%\.gemini\config\sidecars\<sidecar-id>\sidecar.json` on Windows).

**To mirror any automation on Machine B cleanly:**
1. Replace `<REPO_ROOT>` with Machine B's local repo path (e.g., `/home/<user>/Documents/MechMakerConcept` or `C:/Users/<user>/Documents/MechMakerConcept`), and `<REPO_URI>` with `file:///<REPO_ROOT>` (using forward slashes).
2. Add the **Pre-Run & Pre-Push Git Sync + `[Machine-B]` tag** from Section 3 into the prompt.
3. Only mirror art sprints on Machine B if ImageMagick (`magick`, `identify`) is installed on Machine B's `PATH`, and only mirror `nightly-qa-codev-zip` if `zip` is available (or disable those specific folders on Machine B per Section 3.3).

```json
{
  "builtin": "schedule",
  "args": [
    "CRON_TZ=America/New_York <STAGGERED_MIN> <HOUR> * * *",
    "--reuse-conversation",
    "agentapi",
    "new-conversation",
    "--model=<MODEL_OR_OMIT_FOR_DEFAULT>",
    "--",
    "[Machine-B] <AUTOMATION_PROMPT_WITH_<REPO_ROOT>_AND_PRE_RUN_PRE_PUSH_REBASE_SYNC>"
  ],
  "restart_policy": "always",
  "display_name": "<DISPLAY_NAME> (Machine B)",
  "description": "<DESCRIPTION>",
  "workspace_uris": [
    "<REPO_URI>"
  ],
  "agent_permissions": {
    "access_grants": [
      "command(git fetch)",
      "command(git pull)",
      "command(git status)",
      "command(git diff)",
      "command(git log)",
      "command(git add)",
      "command(git commit)",
      "command(git push)",
      "command(python3 tools/validate_project.py)",
      "command(python3 tools/test_main_gameplay_loop.py)"
    ]
  }
}
```
> **Note on `args` & `access_grants`:** Omit `"--reuse-conversation"` for stateless nightly QA sweeps (matching `nightly-qa-codev-zip`), omit `"--model=..."` for art sprints that use the default high-capability model, and include `"command(git fetch)"` + any needed `"command(python3 tools/test_*.py)"` / `"command(magick)"` / `"command(zip)"` grants matching the specific sidecar in Section 2.2.

---

## 3. 3-Machine Concurrent Autonomous Polish Architecture (`[Machine-A]` / `[Machine-B]` / `[Machine-C]`)

### 3.1 Strict 3-Lane File Ownership Matrix (Zero Merge Conflicts)
To run **all 3 machines 24/7 hands-off** on `master` without colliding on shared hot-files (`objects/obj_HQTerminal/Draw_64.gml`, `objects/obj_BattleManager/*.gml`, `MechMakerConcept.yyp`), each machine owns an **exclusive file lane** and communicates asynchronously via **`docs/73_autonomous_polish_backlog.md`**:

| Machine | Exclusive File Lane (ONLY Owner) | Stagger Minute (ET) | Autonomous Responsibilities |
|---|---|---|---|
| **`[Machine-A]`** *(Gameplay, UI & Builds)* | `objects/*.gml`, `scripts/*.gml`, `tools/test_*.py`, `docs/65` | **`:00` / `:30`** | Pulls top `OPEN` `[LANE-A]` tickets from `docs/73`, fixes GML/UI/combat bugs, runs live Proton + `15/15` QA, updates morning `docs/65` digest, rebuilds local Co-Dev `.zip`. |
| **`[Machine-B]`** *(Visual Art & Sprites)* | `sprites/`, `docs/art_showcase/`, `docs/67`, sprite `.yyp` entries | **`:20`** | Pulls top `OPEN` `[LANE-B]` tickets from `docs/73` (`spr_veh_*_back_idle`, `spr_inf_*`, Tier-3/4 portraits, backdrops), runs Gate 5 IP audit + `audit_sprites.py` (`0` issues), exports `2×` showcases. |
| **`[Machine-C]`** *(QA Audits, Sims & Lore)* | `datafiles/`, `tools/sim_*.py`, filing tickets in `docs/73` | **`:40`** | Runs Blind-Tester static/UX audits (`casual`/`skipper`/`visual`/`combat`) on recent commits, runs Turn 1→Era 4→NG+ economy & combat balance sims, files concrete `[LANE-A]`/`[LANE-B]` tickets into `docs/73`, and expands `datafiles/` lore/dialogue/banter. **NEVER edits `.gml` or `sprites/`.** |

### 3.2 Mandatory Pre-Run & Pre-Push Git Sync Protocol (Every Run, Every Machine)

To eliminate non-fast-forward `git push` failures and accidental overwrites when all 3 machines run unattended:

1. **Pre-Run Sync (Before editing any file or claiming any ticket):**
   ```bash
   git fetch origin
   git pull --rebase origin master
   ```
   - **Never discard user WIP:** If `git status --porcelain` shows unexpected tracked modifications from a live user session, abort cleanly and log `SKIPPED (dirty tree)` rather than touching active user work.
   - **Playtest Archive Exclusion (Absolute Rule):** NEVER `git add`, `git commit`, `git rm`, or `git clean` `MechMakerConcept_1.0_CoDev_Playtest.zip` or `MechMakerConcept_1.0_CoDev_Playtest/`.

2. **Scoped Staging & Pre-Push Rebase Retry (Before pushing):**
   - Stage **explicit file paths inside your own lane only** (`git add ...`) — **never** `git add -A` or `git add .`.
   - Verify `git diff --cached --name-only` contains zero `.zip` or out-of-lane files.
   - Commit with the mandatory machine tag prefix (`[Machine-A]`, `[Machine-B]`, or `[Machine-C]`).
   - Immediately before pushing, run:
     ```bash
     git fetch origin && git pull --rebase origin master && git push origin master
     ```
   - **Append-Only Ledger / Backlog Conflict Rule (`docs/69` & `docs/73`):** If another machine pushed a ledger row or ticket update while a run was executing, keep **all** rows/tickets and preserve every `DONE:<hash>` status, run `git add docs/69_automation_run_log.md docs/73_autonomous_polish_backlog.md && git rebase --continue`, and retry `git push origin master` (up to 3 attempts; **never** `git push --force`).

### 3.3 3-Machine Staggered Schedule (Mode 3 — All 3 Machines Active 24/7)

Enable **ONLY** the sidecars belonging to each machine's column below (leave all other sidecars disabled on that machine):

| Time (ET) | Owner | Sidecar ID | Model | Lane & Job |
|---|---|---|---|---|
| **01:20 AM** | **`[Machine-B]`** | `overnight-gba-art-sprint` | Default | `[LANE-B]` Art Sprint #1: next `OPEN` `B-xxx` ticket (`spr_veh_*_back_idle`, `spr_inf_*`, portraits). |
| **03:00 AM** | **`[Machine-A]`** | `overnight-ui-layout-polisher` | `flash` | `[LANE-A]` Pull top `OPEN` `A-xxx` UI/GML ticket from `docs/73`, fix & pass `15/15` QA. |
| **05:20 AM** | **`[Machine-B]`** | `early-morning-gba-art-sprint` | Default | `[LANE-B]` Art Sprint #2: next `OPEN` `B-xxx` ticket + `docs/art_showcase/` export. |
| **06:30 AM** | **`[Machine-A]`** | `morning-handover-digest` | `flash_lite` | `[LANE-A]` Recalculate `docs/69` Progress Scale & refresh top summary of `docs/65`. |
| **09:20 AM** | **`[Machine-B]`** | `wave-a-gba-art-retool` | Default | `[LANE-B]` Art Sprint #3: next `OPEN` `B-xxx` ticket + Gate 5 audit + `audit_sprites.py`. |
| **11:40 AM** | **`[Machine-C]`** | `midday-combat-balance-audit` | `flash` | `[LANE-C]` Headless combat & Flagship Siege balance sim -> log `docs/69`, file `A-xxx` tickets in `docs/73`. |
| **01:40 PM** | **`[Machine-C]`** | `daily-economy-pacing-audit` | `flash` | `[LANE-C]` Headless Turn 1→Era 4→NG+ economy sim -> log `docs/69`, file `A-xxx` tickets in `docs/73`. |
| **04:40 PM** | **`[Machine-C]`** | `daily-lore-dialogue-expansion` | `flash` | `[LANE-C]` Expand `datafiles/` lore/headlines/banter (`C-xxx` tickets), validate JSON & `validate_project.py`. |
| **07:40 PM** | **`[Machine-C]`** | `daily-blind-tester-sweep` | `flash` | `[LANE-C]` Blind-Tester audit (`casual`/`skipper`/`visual`/`combat`) on last 24h commits -> file exact file/line `A-xxx` / `B-xxx` tickets in `docs/73` (read-only on `.gml`/`sprites/`). |
| **09:00 PM** | **`[Machine-A]`** | `evening-ticket-fixer-qa` *(optional)* | `flash` | `[LANE-A]` Pull top `OPEN` `A-xxx` bug/regression tickets filed by Machine-C at 7:40 PM, fix, run Proton + `15/15` QA. |
| **11:00 PM** | **`[Machine-A]`** | `nightly-qa-codev-zip` | `flash_lite` | `[LANE-A]` Stateless nightly full `15/15` QA + rebuild local untracked `MechMakerConcept_1.0_CoDev_Playtest.zip`. |

### 3.4 1-Step Onboarding Prompt for Machine A & Machine C

Paste this exact prompt on **Machine C** (or **Machine A**) after `git pull origin master`:

```text
Please read docs/71_multi_machine_agents_and_automations_registry.md (v2.0) and docs/73_autonomous_polish_backlog.md. This is [Machine-C] (or [Machine-A]). Configure ONLY my machine's scheduled automations in ~/.gemini/config/sidecars/ per Section 3.3 using my local repo path, with [Machine-C] (or [Machine-A]) tagging, strict lane file ownership, and pre-run/pre-push git pull --rebase origin master sync. Leave other machines' sidecars disabled/uninstalled and present the automation cards so I can enable them.
```

### 3.5 Mandatory `[Machine-A]` / `[Machine-B]` / `[Machine-C]` Tag Convention

Every automated or manual handover entry appended to `docs/69_automation_run_log.md` and every automated commit message MUST carry an explicit machine tag:

- **In `docs/69_automation_run_log.md` (`Completed Runs Ledger`):**
  ```markdown
  | `2026-12-28 05:20 ET` | `[Machine-B]` `early-morning-gba-art-sprint` | `DONE (15/15 QA PASS)` | `<hash>` | Completed `B-001`: upgraded Terran vehicle `_back_idle` strips (`audit_sprites.py = 0`). |
  | `2026-12-28 19:40 ET` | `[Machine-C]` `daily-blind-tester-sweep` | `DONE` | `<hash>` | Audited last 24h commits across 4 Blind-Tester personas; filed `A-005` & `B-007` in `docs/73`. |
  ```
- **In `git commit` messages:**
  ```text
  [Machine-A] fix(ui): resolve A-001 Flagship Siege HUD overlap
  [Machine-B] art: complete B-001 Terran vehicle back_idle GBA-SRW strips
  [Machine-C] audit: blind-tester sweep & lore expansion (docs/72, datafiles)
  ```
