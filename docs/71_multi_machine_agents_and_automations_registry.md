# Document 71: Multi-Machine Agent Personas, Scheduled Automations & 3-Machine Concurrent Sync Registry
**Document Version:** 2.1.0 (Updated 2026-12-29 — Active Branch: `milestone/active` | Confirmed Baseline: `master` @ `e0d6bb82`)  
**Scope:** Complete inventory of all **23** `.agents/rules/*.md` personas, all Antigravity scheduled sidecars (`~/.gemini/config/sidecars/*/sidecar.json`), sanitized recreation templates, the **3-Machine Concurrent Autonomous Polish Architecture** (`[Machine-A]` Gameplay/UI/QA vs. `[Machine-B]` Visual Art/Sprites vs. `[Machine-C]` Blind-Tester Audits, Balance Sims & Living Lore) coordinated via **`docs/73_autonomous_polish_backlog.md`**, and the **Git Milestone Branching, Snapshot Tagging, `master` Promotion, Rollback & GitHub Protection Workflow** (Section 4).  
**Cross-References:**  
- Shared 3-Machine Ticket Queue: [`docs/73_autonomous_polish_backlog.md`](./73_autonomous_polish_backlog.md)  
- Handover & Priority Checklist: [`docs/65_session_refresher_active_work_and_migration_handover.md`](./65_session_refresher_active_work_and_migration_handover.md)  
- Progress Scale & Run Ledger: [`docs/69_automation_run_log.md`](./69_automation_run_log.md)  
- Locked Mecha & Character Visual Spec: [`docs/67_master_visual_godprint_mechs_and_characters.md`](./67_master_visual_godprint_mechs_and_characters.md)  
- Locked SNES Music Spec: [`docs/68_iwatsuki_snes_soundtrack_direction.md`](./68_iwatsuki_snes_soundtrack_direction.md)

---

## 1. Project Agent Rule Personas (All 23 `.agents/rules/*.md` Files)

All 23 persona files live inside the git-tracked `.agents/rules/` directory, so **any machine pulling `origin/milestone/active` receives them automatically**.  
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
| 18 | `playtest-qa-automator.md` | `on-demand` | **Playtest QA & Regression Automation Engineer** | Maintain and expand the deterministic Python/GML validation suites in `tools/`. | Write static/simulation assertions for brace balance, undeclared locals, save/load round-trips, and combat states; **never approve a push to `milestone/active` or promotion to `master` if any of the 23 validation gates fails**. |
| 19 | `session-context-refresher.md` | `always_on` | **Session Context Refresher & Project Continuity Rule** | Preserve cross-PC continuity by mandating inspection of `docs/65`, `docs/71` (v2.1), & `docs/73` and `milestone/active` cutover detection on every new session/machine. | Protects locked directives: 3 unarmed Foundry Templates (*Aegis Visor*, *Colossus Heavy Forge* [strict zero-Gundam/Zaku], *Stratos Vector*), Starter Trio (`wp_starter_mg_90`, `wp_heat_hawk`, `sld_ballistic_buckler`), `10 × 5 = 50` looks, 4 Quality Tiers (`C 1.0×`–`S 1.35×`), `160×160` origin `(80, 145)`, and `test_debug_mech_builder_and_mining.py`. |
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
                                      └─▶ gamemaker-qa + playtest-qa-automator (23/23 `/usr/bin/python3` QA)
```

---

## 2. Scheduled Antigravity Automations (All 10 `sidecar.json` Specs)

All 10 scheduled automations are currently stored locally on **Machine A (Primary Linux)** at:  
`/home/tom/.gemini/config/sidecars/<sidecar-id>/sidecar.json`

> **Status & Schema Notes:**
> - None of the 10 `sidecar.json` files define an `"enabled"` or `"status"` boolean field; all 10 set `"restart_policy": "always"` and `"builtin": "schedule"`, meaning all 10 schedules are active on Machine A.
> - **Zero secrets/tokens/credentials** exist in any `sidecar.json` file (only local workspace URIs, CLI permission grants, cron expressions, model flags, and prompt strings).
> - **Minor Upstream Typo Note:** `daily-economy-pacing-audit/sidecar.json` mentions legacy filename `docs/69_daily_economy_and_qa_log.md` in its `"description"` metadata, whereas its actual execution prompt correctly targets `docs/69_automation_run_log.md`.

**Active Branch Note (`v2.1`):** All scheduled automations across `[Machine-A]`, `[Machine-B]`, and `[Machine-C]` operate on **`milestone/active`** (`origin/milestone/active`), NEVER pushing directly to `master`. Whenever `"23/23 QA"` is referenced below, run all 23 `/usr/bin/python3` suites listed in Section 4.6 (upgraded from the legacy 8-suite baseline).

### 2.1 Chronological Schedule Overview (`CRON_TZ=America/New_York`)

| Time (ET) | Sidecar ID | Display Name | Cron (`args[0]`) | Model Flag | `--reuse-conversation` | `restart_policy` | Primary Role |
|---|---|---|---|---|---|---|---|
| **01:00 AM** | `overnight-gba-art-sprint` | Overnight Off-Peak GBA-SRW Art Sprint | `0 1 * * *` | *(Default)* | Yes | `always` | Off-peak Wave A/B `160×160` GBA-SRW sprite upgrade (1–2 assets). |
| **03:00 AM** | `overnight-ui-layout-polisher` | Overnight UI Layout & Text-Overflow Polisher | `0 3 * * *` | `flash` | Yes | `always` | Fix 1–2 button/label overflow issues in `Draw_64.gml` + 23/23 `/usr/bin/python3` QA. |
| **05:00 AM** | `early-morning-gba-art-sprint` | Early-Morning Off-Peak GBA-SRW Art Sprint | `0 5 * * *` | *(Default)* | Yes | `always` | Second off-peak Wave A/B `160×160` GBA-SRW sprite upgrade (1–2 assets). |
| **06:30 AM** | `morning-handover-digest` | Morning Multi-Machine Handover & Dev Digest | `30 6 * * *` | `flash_lite` | Yes | `always` | Recalculate `docs/69` Progress Scale & refresh top summary of `docs/65`. |
| **09:00 AM** | `wave-a-gba-art-retool` | Daily Wave A GBA-SRW Art Retooling | `0 9 * * *` | *(Default)* | Yes | `always` | Morning Wave A/B `160×160` GBA-SRW sprite upgrade (1–2 assets). |
| **11:00 AM** | `midday-combat-balance-audit` | Midday Combat Balance & AI Tactics Auditor | `0 11 * * *` | `flash` | Yes | `always` | Headless Python check of `obj_BattleManager` hit rates, ricochet, Orbital Strike & Era 0→2 power. |
| **01:00 PM** | `daily-economy-pacing-audit` | Daily Economy & Pacing Audit | `0 13 * * *` | `flash` | Yes | `always` | Headless Turn 1→30 economy check across `GameManager`/`FactionManager`/`HQTerminal`. |
| **04:00 PM** | `daily-lore-dialogue-expansion` | Daily Living World Lore & Dialogue Expansion | `0 16 * * *` | `flash` | Yes | `always` | Add 3–5 gritty UC Gundam/Front Mission headlines, shouts, or cables (no math edits). |
| **07:00 PM** | `daily-blind-tester-sweep` | Daily Blind-Tester & Regression Sweep | `0 19 * * *` | `flash` | Yes | `always` | Audit last 24h GML commits for crash/overflow risks, run 23/23 `/usr/bin/python3` QA, auto-fix regressions. |
| **11:00 PM** | `nightly-qa-codev-zip` | Nightly Full QA & Co-Dev Zip Builder | `0 23 * * *` | `flash_lite` | **No** *(fresh each night)* | `always` | Run all 23 `/usr/bin/python3` QA suites; if 0 errors, rebuild untracked `MechMakerConcept_1.0_CoDev_Playtest.zip`. |

### 2.2 Detailed Specification of Each Automation (1–10)

1. **`overnight-gba-art-sprint`** — *Overnight Off-Peak GBA-SRW Art Sprint*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 1 * * *` | **Model:** Default | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git rev-parse`, `git checkout`, `git fetch`, `git pull`, `git status`, `git add`, `git commit`, `git push`, `magick`, `identify`, `cp`, `mkdir`, `rm`, `/usr/bin/python3 tools/validate_project.py`, `/usr/bin/python3 tools/test_main_gameplay_loop.py`, `/usr/bin/python3 tools/audit_sprites.py`
   - **Prompt Summary:** Ensure `milestone/active` & pull `origin/milestone/active` (never touch `.zip`); read `docs/67`; pick next 1–2 unfinished Wave A/B/`[LANE-B]` assets; enforce **Gate 5 IP Safety Law** (100% original IP, zero Gundam/Zaku tropes); generate on `#FF00FF` magenta; key transparency via `magick SRC -alpha set -fuzz 24% -transparent '#FF00FF' -trim +repage -filter Lanczos -resize 144x138 -channel A -threshold 55% +channel`; build `160×160` GameMaker frames matching `.yy` UUIDs + `layers/` PNGs; export `2×` PNG + animated GIF to `docs/art_showcase/<faction>/`; QA via `read_file` against `.agents/rules/art-asset-analyst.md`; run `validate_project.py`, `audit_sprites.py`, & `test_main_gameplay_loop.py`; mark `UPGRADED` in `docs/67`, log to `docs/69`, commit & push to `origin/milestone/active`.

2. **`overnight-ui-layout-polisher`** — *Overnight UI Layout & Text-Overflow Polisher*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 3 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git rev-parse`, `git checkout`, `git fetch`, `git pull`, `git status`, `git diff`, `git add`, `git commit`, `git push`, plus all **23** `/usr/bin/python3 tools/*.py` QA scripts (Section 4.6).
   - **Prompt Summary:** Ensure `milestone/active` & pull `origin/milestone/active` (never touch `.zip`); audit `objects/obj_HQTerminal/Draw_64.gml` and `objects/obj_BattleManager/Draw_64.gml` for 1–2 concrete layout/overflow bugs or `[LANE-A]` tickets; apply surgical fixes without removing functional buttons, changing gameplay math, or placing `//` inside GML string literals; pass all 23 `/usr/bin/python3` QA suites (0 issues); log exact fixes to `docs/69`, commit & push to `origin/milestone/active`.

3. **`early-morning-gba-art-sprint`** — *Early-Morning Off-Peak GBA-SRW Art Sprint*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 5 * * *` | **Model:** Default | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants & Prompt Summary:** Identical pipeline and grants to `overnight-gba-art-sprint` (second off-peak window at 5:20 AM ET on `[Machine-B]` to advance the next 1–2 `[LANE-B]` assets, `docs/art_showcase/`, `docs/67`, `docs/69`).

4. **`morning-handover-digest`** — *Morning Multi-Machine Handover & Dev Digest*
   - **Cron / TZ:** `CRON_TZ=America/New_York 30 6 * * *` | **Model:** `flash_lite` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git rev-parse`, `git checkout`, `git fetch`, `git pull`, `git log`, `git status`, `git add`, `git commit`, `git push`, `/usr/bin/python3 tools/update_daily_progress_dashboard.py`
   - **Prompt Summary:** Ensure `milestone/active` & pull `origin/milestone/active`; inspect `git log --since='24 hours ago' --oneline`; run `/usr/bin/python3 tools/update_daily_progress_dashboard.py`; read latest `docs/69` and `docs/67`; recalculate pillar `%` bars and Overall Project Readiness `%` in `docs/69` when sprites/features changed; refresh the top `Latest HEAD & Last 24h Summary` block in `docs/65`; append a 1-line dated row to `docs/69`; commit **only** `docs/65`, `docs/69`, & `docs/76` and push to `origin/milestone/active`.

5. **`wave-a-gba-art-retool`** — *Daily Wave A GBA-SRW Art Retooling*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 9 * * *` | **Model:** Default | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants & Prompt Summary:** Identical ImageMagick/GBA-SRW pipeline and grants to `overnight-gba-art-sprint`, scheduled at 9:20 AM ET on `[Machine-B]` to convert remaining `[LANE-B]` suits & portraits, verify `validate_project.py`, `audit_sprites.py`, & `test_main_gameplay_loop.py`, update `docs/67` & `docs/69`, and push to `origin/milestone/active`.

6. **`midday-combat-balance-audit`** — *Midday Combat Balance & AI Tactics Auditor*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 11 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git rev-parse`, `git checkout`, `git fetch`, `git pull`, `git status`, `git add`, `git commit`, `git push`, `python3`
   - **Prompt Summary:** Ensure `milestone/active` & pull `origin/milestone/active`; inspect `objects/obj_BattleManager/Create_0.gml` (weapon damage, hit-rate math, `KINETIC_RICOCHET`, `USN-X Hephaestus` Orbital Strike scaling, Scraping-Barrel `-15%` accuracy penalty, Era 0→2 power); run an in-memory `python3 -c` combat sim / `tools/sim_difficulty_balance.py`; append findings/recommendations to `docs/69` and file `[LANE-A]` tickets in `docs/73` (do not edit GML directly); commit & push `docs/69`/`docs/73` to `origin/milestone/active`.

7. **`daily-economy-pacing-audit`** — *Daily Economy & Pacing Audit*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 13 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git rev-parse`, `git checkout`, `git fetch`, `git pull`, `git status`, `git add`, `git commit`, `git push`, `python3`
   - **Prompt Summary:** Ensure `milestone/active` & pull `origin/milestone/active`; inspect `objects/obj_GameManager/Create_0.gml`, `objects/obj_FactionManager/Create_0.gml`, and `objects/obj_HQTerminal/Create_0.gml` (rare dopant drops, Spec Tender payouts, Patent Royalties, Trial offers, Era 0→2 escalation); run `tools/sim_economy_pacing.py` Turn 1→30 balance check for inflation/starvation/drift; append findings to `docs/69` and file `[LANE-A]` tickets in `docs/73` (do not edit GML directly); commit & push `docs/69`/`docs/73` to `origin/milestone/active`.

8. **`daily-lore-dialogue-expansion`** — *Daily Living World Lore & Dialogue Expansion*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 16 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git rev-parse`, `git checkout`, `git fetch`, `git pull`, `git status`, `git add`, `git commit`, `git push`, `/usr/bin/python3 tools/validate_project.py`, `/usr/bin/python3 tools/test_main_gameplay_loop.py`
   - **Prompt Summary:** Ensure `milestone/active` & pull `origin/milestone/active`; follow `.agents/rules/narrative-designer.md` (never alter combat/economy math); add 3–5 fresh Galactic Intel Wire headlines, Ace Pilot shouts, or Diplomatic Cable / Proving Grounds banter lines in `datafiles/` (avoid `//` inside strings); pass `validate_project.py` & `test_main_gameplay_loop.py`; log additions to `docs/69`, commit edited `datafiles/` + `docs/69`, and push to `origin/milestone/active`.

9. **`daily-blind-tester-sweep`** — *Daily Blind-Tester & Regression Sweep*
   - **Cron / TZ:** `CRON_TZ=America/New_York 0 19 * * *` | **Model:** `flash` | **Reuse Conv:** `true` | **Restart:** `always`
   - **Grants:** `git rev-parse`, `git checkout`, `git fetch`, `git pull`, `git log`, `git diff`, `git status`, `git add`, `git commit`, `git push`, plus all **23** `/usr/bin/python3 tools/*.py` QA scripts (Section 4.6).
   - **Prompt Summary:** Ensure `milestone/active` & pull `origin/milestone/active`; check `git log --since='24 hours ago' --stat`; audit changed GML files via the 4 Blind-Tester personas for unguarded `variable_struct_exists`/`variable_instance_exists`, undefined variables, text overflow, or missing sprite/audio refs; run all 23 `/usr/bin/python3` QA suites; file exact `[LANE-A]`/`[LANE-B]` tickets in `docs/73` (read-only on `.gml`/`sprites/` on `[Machine-C]`); append verdict to `docs/69`, commit & push to `origin/milestone/active`.

10. **`nightly-qa-codev-zip`** — *Nightly Full QA & Co-Dev Zip Builder*
    - **Cron / TZ:** `CRON_TZ=America/New_York 0 23 * * *` | **Model:** `flash_lite` | **Reuse Conv:** `false` (`--reuse-conversation` omitted) | **Restart:** `always`
    - **Grants:** `git rev-parse`, `git checkout`, `git fetch`, `git pull`, `git add`, `git commit`, `git push`, `rm`, `zip`, `ls`, plus all **23** `/usr/bin/python3 tools/*.py` QA scripts (Section 4.6).
    - **Prompt Summary:** Ensure `milestone/active` & pull `origin/milestone/active`; run all 23 `/usr/bin/python3` QA suites; **only** if all 23 exit 0 with 0 errors, rebuild local `MechMakerConcept_1.0_CoDev_Playtest.zip` excluding `.git/*`, `.git`, `MechMakerConcept_1.0_CoDev_Playtest/*`, `MechMakerConcept_1.0_CoDev_Playtest.zip`, `*.pyc`, `__pycache__/*` (**never** `git add` or commit `.zip`); append HEAD, QA status, and zip size to `docs/69`, commit **only** `docs/69`, and push to `origin/milestone/active`.

### 2.3 Sanitized Recreation & `milestone/active` Cutover Guide for `[Machine-B]` & `[Machine-C]`

Unlike `.agents/rules/*.md` (which sync via `git`), Antigravity sidecar definitions live in local user config (`~/.gemini/config/sidecars/<sidecar-id>/sidecar.json` on Linux/macOS or `%USERPROFILE%\.gemini\config\sidecars\<sidecar-id>\sidecar.json` on Windows).

**To mirror or cut over any automation on `[Machine-B]` or `[Machine-C]` to `milestone/active` (`v2.1`):**
1. Ensure the local checkout is switched to `milestone/active` (`git fetch origin && git checkout -B milestone/active origin/milestone/active`).
2. Replace `<REPO_ROOT>` with the machine's local repo path (e.g., `/home/<user>/GameMakerProjects/MechMakerConcept` on `[Machine-B]` or your `[Machine-C]` path), and `<REPO_URI>` with `file:///<REPO_ROOT>` (using forward slashes).
3. Update the prompt's git guard and sync steps to target **`milestone/active`** (`git rev-parse --abbrev-ref HEAD == milestone/active`, `git fetch origin && git pull --rebase origin milestone/active`, `git push origin milestone/active`) with the machine's `[Machine-B]` or `[Machine-C]` tag and strict lane rules from Section 3.
4. **Required Branch-Guard `access_grants`:** Always include `"command(git rev-parse)"` and `"command(git checkout)"` alongside `"command(git fetch)"` / `"pull"` / `"push"` so the `milestone/active` branch check never fails permissions.
5. Only mirror art sprints on `[Machine-B]` if ImageMagick (`magick`, `identify`) is installed on `PATH`, and only mirror `nightly-qa-codev-zip` on `[Machine-A]` where `zip` and the 23 `/usr/bin/python3` QA suites run.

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
    "[Machine-B] <AUTOMATION_PROMPT_WITH_<REPO_ROOT>_AND_MILESTONE_ACTIVE_REBASE_SYNC>"
  ],
  "restart_policy": "always",
  "display_name": "<DISPLAY_NAME> (Machine B)",
  "description": "<DESCRIPTION>",
  "workspace_uris": [
    "<REPO_URI>"
  ],
  "agent_permissions": {
    "access_grants": [
      "command(git rev-parse)",
      "command(git checkout)",
      "command(git fetch)",
      "command(git pull)",
      "command(git status)",
      "command(git diff)",
      "command(git log)",
      "command(git add)",
      "command(git commit)",
      "command(git push)",
      "command(/usr/bin/python3 tools/validate_project.py)",
      "command(/usr/bin/python3 tools/test_main_gameplay_loop.py)"
    ]
  }
}
```
> **Note on `args` & `access_grants`:** Omit `"--reuse-conversation"` for stateless nightly QA sweeps (matching `nightly-qa-codev-zip`), omit `"--model=..."` for art sprints that use the default high-capability model, keep `"command(git rev-parse)"` and `"command(git checkout)"` in every sidecar, and include all 23 `/usr/bin/python3 tools/*.py` QA grants (plus `"command(magick)"` / `"command(zip)"` where used).

---

## 3. 3-Machine Concurrent Autonomous Polish Architecture (`[Machine-A]` / `[Machine-B]` / `[Machine-C]`)

### 3.1 Strict 3-Lane File Ownership Matrix (Zero Merge Conflicts)
To run **all 3 machines 24/7 hands-off** on `milestone/active` without colliding on shared hot-files (`objects/obj_HQTerminal/Draw_64.gml`, `objects/obj_BattleManager/*.gml`, `MechMakerConcept.yyp`), each machine owns an **exclusive file lane** and communicates asynchronously via **`docs/73_autonomous_polish_backlog.md`** (`master` holds QA-confirmed milestone baselines only):

| Machine | Exclusive File Lane (ONLY Owner) | Stagger Minute (ET) | Autonomous Responsibilities |
|---|---|---|---|
| **`[Machine-A]`** *(Gameplay, UI & Builds)* | `objects/*.gml`, `scripts/*.gml`, `tools/test_*.py`, `docs/65` | **`:00` / `:30`** | Pulls top `OPEN` `[LANE-A]` tickets from `docs/73`, fixes GML/UI/combat bugs, runs live Proton + `23/23` `/usr/bin/python3` QA, regenerates `docs/76`, updates morning `docs/65` digest, rebuilds local Co-Dev `.zip`. |
| **`[Machine-B]`** *(Visual Art & Sprites)* | `sprites/`, `docs/art_showcase/`, `docs/67`, sprite `.yyp` entries | **`:20`** | Pulls top `OPEN` `[LANE-B]` tickets from `docs/73` (`B-007..B-011`, portraits, backdrops), runs Gate 5 IP audit + `audit_sprites.py` (`0` issues), exports `2×` showcases. |
| **`[Machine-C]`** *(QA Audits, Sims & Lore)* | `datafiles/`, `tools/sim_*.py`, filing tickets in `docs/73` | **`:40`** | Runs Blind-Tester static/UX audits (`casual`/`skipper`/`visual`/`combat`) on recent commits, runs Turn 1→Era 4→NG+ economy & combat balance sims, files concrete `[LANE-A]`/`[LANE-B]` tickets into `docs/73`, and expands `datafiles/` lore/dialogue/banter. **NEVER edits `.gml` or `sprites/`.** |

### 3.2 Mandatory Pre-Run & Pre-Push Git Sync Protocol (Every Run, Every Machine)

To eliminate non-fast-forward `git push` failures, accidental `master` pushes, and overwrites when all 3 machines run unattended:

1. **Branch Guard & Pre-Run Sync (Before editing any file or claiming any ticket):**
   ```bash
   # Ensure working branch is milestone/active (never push daily work to master)
   if [ "$(git rev-parse --abbrev-ref HEAD)" != "milestone/active" ]; then
     [ -z "$(git status --porcelain --untracked-files=no)" ] || exit 1
     git fetch origin && git checkout -B milestone/active origin/milestone/active
   fi
   git fetch origin
   git pull --rebase origin milestone/active
   ```
   - **Never discard user WIP:** If `git status --porcelain --untracked-files=no` (or unexpected tracked diffs) shows active local edits from a live user session, abort cleanly and log `SKIPPED (dirty tree)` rather than touching active user work.
   - **Playtest Archive Exclusion (Absolute Rule):** NEVER `git add`, `git commit`, `git rm`, or `git clean` `MechMakerConcept_1.0_CoDev_Playtest.zip` or `MechMakerConcept_1.0_CoDev_Playtest/` (both are ignored in `.gitignore`).

2. **Scoped Staging & Pre-Push Rebase Retry (Before pushing):**
   - Stage **explicit file paths inside your own lane only** (`git add ...`) — **never** `git add -A` or `git add .`.
   - Verify `git diff --cached --name-only` contains zero `.zip` or out-of-lane files.
   - Commit with the mandatory machine tag prefix (`[Machine-A]`, `[Machine-B]`, or `[Machine-C]`).
   - Immediately before pushing, run:
     ```bash
     git fetch origin && git pull --rebase origin milestone/active && git push origin milestone/active
     ```
   - **Never push directly from sidecars to `origin/master`.**
   - **Append-Only Ledger / Backlog Conflict Rule (`docs/69` & `docs/73`):** If another machine pushed a ledger row or ticket update while a run was executing, keep **all** rows/tickets and preserve every `DONE:<hash>` status, run `git add docs/69_automation_run_log.md docs/73_autonomous_polish_backlog.md && git rebase --continue`, and retry `git push origin milestone/active` (up to 3 attempts; **never** `git push --force`).

### 3.3 3-Machine Staggered Schedule (Mode 3 — All 3 Machines Active 24/7 on `milestone/active`)

Enable **ONLY** the sidecars belonging to each machine's column below (leave all other sidecars disabled on that machine):

| Time (ET) | Owner | Sidecar ID | Model | Lane & Job |
|---|---|---|---|---|
| **01:20 AM** | **`[Machine-B]`** | `overnight-gba-art-sprint` | Default | `[LANE-B]` Art Sprint #1: next `OPEN` `B-xxx` ticket (`B-007..B-011`, `spr_veh_*_back_idle`, `spr_inf_*`, portraits). |
| **03:00 AM** | **`[Machine-A]`** | `overnight-ui-layout-polisher` | `flash` | `[LANE-A]` Pull top `OPEN` `A-xxx` UI/GML ticket from `docs/73`, fix & pass `23/23` `/usr/bin/python3` QA. |
| **05:20 AM** | **`[Machine-B]`** | `early-morning-gba-art-sprint` | Default | `[LANE-B]` Art Sprint #2: next `OPEN` `B-xxx` ticket + `docs/art_showcase/` export. |
| **06:30 AM** | **`[Machine-A]`** | `morning-handover-digest` | `flash_lite` | `[LANE-A]` Run `tools/update_daily_progress_dashboard.py`, recalculate `docs/69` Progress Scale & refresh top summary of `docs/65`. |
| **09:20 AM** | **`[Machine-B]`** | `wave-a-gba-art-retool` | Default | `[LANE-B]` Art Sprint #3: next `OPEN` `B-xxx` ticket + Gate 5 audit + `audit_sprites.py`. |
| **11:40 AM** | **`[Machine-C]`** | `midday-combat-balance-audit` | `flash` | `[LANE-C]` Headless combat & Flagship Siege balance sim -> log `docs/69`, file `A-xxx` tickets in `docs/73`. |
| **01:40 PM** | **`[Machine-C]`** | `daily-economy-pacing-audit` | `flash` | `[LANE-C]` Headless Turn 1→Era 4→NG+ economy sim -> log `docs/69`, file `A-xxx` tickets in `docs/73`. |
| **04:40 PM** | **`[Machine-C]`** | `daily-lore-dialogue-expansion` | `flash` | `[LANE-C]` Expand `datafiles/` lore/headlines/banter (`C-xxx` tickets), validate JSON & `validate_project.py`. |
| **07:40 PM** | **`[Machine-C]`** | `daily-blind-tester-sweep` | `flash` | `[LANE-C]` Blind-Tester audit (`casual`/`skipper`/`visual`/`combat`) on last 24h commits -> file exact file/line `A-xxx` / `B-xxx` tickets in `docs/73` (read-only on `.gml`/`sprites/`). |
| **09:00 PM** | **`[Machine-A]`** | `evening-ticket-fixer-qa` *(optional)* | `flash` | `[LANE-A]` Pull top `OPEN` `A-xxx` bug/regression tickets filed by Machine-C at 7:40 PM, fix, run Proton + `23/23` `/usr/bin/python3` QA. |
| **11:00 PM** | **`[Machine-A]`** | `nightly-qa-codev-zip` | `flash_lite` | `[LANE-A]` Stateless nightly full `23/23` `/usr/bin/python3` QA + rebuild local untracked `MechMakerConcept_1.0_CoDev_Playtest.zip`. |

### 3.4 1-Step Cutover & Onboarding Prompt for `[Machine-B]` & `[Machine-C]` (and `[Machine-A]`)

Paste this exact prompt on **`[Machine-B]`** or **`[Machine-C]`** (or **`[Machine-A]`**) to cut over from `master` (`v2.0`) to `milestone/active` (`v2.1`):

```text
Please read docs/71_multi_machine_agents_and_automations_registry.md (v2.1) and docs/73_autonomous_polish_backlog.md. This is [Machine-B] (or [Machine-C] / [Machine-A]). Check my current git branch and cut over to origin/milestone/active (git fetch origin && git checkout -B milestone/active origin/milestone/active when clean). Update ONLY my machine's scheduled automations in ~/.gemini/config/sidecars/ per Section 2.3 & Section 3.3 using my local repo path, with [Machine-B]/[Machine-C]/[Machine-A] tagging, "command(git rev-parse)" + "command(git checkout)" grants, strict lane file ownership, and pre-run/pre-push git pull --rebase origin milestone/active sync. Leave other machines' sidecars disabled/uninstalled and present the automation cards so I can verify/enable them.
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
  [Machine-C] audit: blind-tester sweep & lore expansion (docs/73, datafiles)
  ```

---

## 4. Git Milestone Branching, Snapshot Tagging, `master` Promotion, Rollback & GitHub Protection

### 4.1 Branch & Tag Naming Contract

- **Protected Baseline Branch (`master` / `origin/master`):** Holds **ONLY** QA-confirmed milestone states (initially `e0d6bb82f584916a0e3b4593b23f31c0b88c23af`). Never push daily work or automated sidecar commits directly to `master`.
- **Active Development & 3-Machine Automation Branch (`milestone/active` / `origin/milestone/active`):** Created from `master` (`e0d6bb82`), checked out on `[Machine-A]`, `[Machine-B]`, and `[Machine-C]`. Keeping a single stable active branch name prevents rewriting 11 sidecar configs across 3 machines at every milestone boundary.
- **Historical & Future Milestone Snapshot Tags (`milestone/vX.Y-<slug>`):** Annotated Git tags (`git tag -a ...`) pushed to `origin` after confirmed milestone commits. Note that `refs/tags/milestone/v*` and `refs/heads/milestone/active` live in disjoint Git ref namespaces.
- **`main` / `origin/main` Policy:** `main` points to legacy commit `dcf3ad2f794e3574301a25fb32b016760f73adf8` (247 commits behind `master`). Do **not** force-overwrite or delete `main` via automation; switch GitHub's Default Branch from `main` to `master` manually in GitHub Settings (Section 4.5).

### 4.2 Historical Milestone Snapshot Tags (9 Linear Milestones on `master`)

All 9 historical milestones are verified linear ancestors on `master` (`ebcdc4e4 -> c8e0418a -> f904200d -> 41afc017 -> ae4f587a -> fe1dfbfc -> acf5db7a -> 1fa4c70e -> e0d6bb82`):

| # | Milestone Name | Annotated Tag | Verified Full SHA | Commit Timestamp | Commit Subject |
|---:|---|---|---|---|---|
| 1 | **Wave 1 Core** | `milestone/v0.1-wave1-core` | `ebcdc4e42966f9662b2b7cc37fb4891db40e8ef3` | `2026-12-26 22:05:02 -0500` | `Beta Polish & Wave 2 Roadmap: Salvager arc, UI/modal/trial FX, defeat BGM & release stability` |
| 2 | **Wave 2** | `milestone/v0.2-wave2` | `c8e0418a4b3100e239371cc9317dbe4adebf126c` | `2026-12-26 22:55:52 -0500` | `[Machine-A] Wave 2 Gate 2 Cross-Module Fixes, Stage 8 QA & Handover Sync` |
| 3 | **Live SRW Ace Fantasy** | `milestone/v0.3-live-srw-ace-fantasy` | `f904200dacc7fac1fb42dc8e3bfc39e9eaacde4c` | `2026-12-27 16:31:45 -0500` | `[Machine-A] Wire 16 SRW Ace Fantasy combat skills, 2-hex auras, liveries, cross-banter & fix setup_apex_crisis_boss() init` |
| 4 | **Wave 3 Final** | `milestone/v0.4-wave3-final` | `41afc017342fb2320698672600af7c3312d1ca01` | `2026-12-27 16:48:34 -0500` | `[Machine-B] Wave 3 Final: Live Proton Fixes, Docs Sync (65/67/69) & Co-Dev Verification` |
| 5 | **Flagship Siege + Live Proton Hardening** | `milestone/v0.5-flagship-siege-hardening` | `ae4f587a98d03674a371e5ef787081cb20d8b658` | `2026-12-27 20:18:31 -0500` | `[Machine-A] Live Proton Siege Verification & Hardening: Fix Map 24 closure crash, Unified Victory save softlock, Siegebreaker idle sprite, VN/modal priority, add 4-scenario live harness & sync docs 65/69 (IGOR_EXIT=0, 15/15 QA PASS)` |
| 6 | **RC2** | `milestone/v0.6-rc2` | `fe1dfbfc15b23cc3eec24e14880b31b7b27c4625` | `2026-12-28 18:03:09 -0500` | `[Machine-B] fix(rc2): resolve A-001..A-028 Operation Clean Crucible & Iron Vanguard 1.0 RC2` |
| 7 | **Competitor AI Tycoon** | `milestone/v0.7-competitor-ai-tycoon` | `acf5db7afd21a2eb1b128aa02c834856ebde09ad` | `2026-12-28 18:44:54 -0500` | `[Machine-B] feat(tycoon): implement Competitor AI Antagonist (A-029..A-033, C-005) & C-004 re-audit parity` |
| 8 | **5-Theater Backgrounds** | `milestone/v0.8-5theater-backgrounds` | `1fa4c70e139e127fc8df84a4dd78620747d3c490` | `2026-12-28 21:06:56 -0500` | `[Machine-A] fix: live Proton 5-theater combat/UI polish, mars_unlocked persistence, 22/22 QA & B-007..B-011 backlog` |
| 9 | **Pilot Academy** | `milestone/v0.9-pilot-academy` | `e0d6bb82f584916a0e3b4593b23f31c0b88c23af` | `2026-12-28 23:29:22 -0500` | `[Machine-A] feat(pilots): Pilot Academy 5x3 Doctrine Perks, Explicit Wingman Duo Pairing, PMC Banner/Callsign Studio & docs/76 Planned Feature Checklist framing (23/23 QA, IGOR_EXIT=0)` |

### 4.3 Promoting `milestone/active` -> `master`

1. **Pre-Promotion QA Gate (on `milestone/active`):**
   - Verify clean tracked working tree (`git status --porcelain --untracked-files=no` is empty) and `git fetch origin && git pull --rebase origin milestone/active`.
   - Run all **23** `/usr/bin/python3` QA suites (`0` errors; see Section 4.6) + live Proton compile/smoke test (`IGOR_EXIT=0` + `Runner.exe` on `DISPLAY=:0`) whenever `.gml`, `.yyp`, or `sprites/` changed.
2. **Promote to `master`:**
   - **Option A — Admin CLI Merge (when `master` allows admin bypass or PRs are not enforced):**
     ```bash
     git checkout master
     git pull --ff-only origin master
     git merge --no-ff milestone/active -m "milestone: promote <milestone-name> to master"
     git tag -a milestone/vX.Y-<slug> -m "<Milestone summary + QA verdict>"
     git push origin master milestone/vX.Y-<slug>
     ```
   - **Option B — PR-Only Merge (when `master` enforces Pull Requests for all users):**
     Open a GitHub Pull Request from `milestone/active` -> `master`, verify checks/diff, and merge using **Create a merge commit** (avoid squashing so `[Machine-A]`/`[Machine-B]`/`[Machine-C]` commit history stays intact), then tag locally:
     ```bash
     git checkout master && git pull --ff-only origin master
     git tag -a milestone/vX.Y-<slug> -m "<Milestone summary + QA verdict>"
     git push origin milestone/vX.Y-<slug>
     ```
3. **Resync `milestone/active` After Promotion (Sync before merging — NEVER rebase a merge commit):**
   ```bash
   git checkout milestone/active
   git fetch origin && git pull --rebase origin milestone/active
   git merge master
   git push origin milestone/active
   ```
   *(If `git push origin milestone/active` is rejected because another machine pushed while you merged locally, do **not** rebase the unpushed local merge commit: run `git reset --hard HEAD~1` only on that unpushed local merge commit, then re-run `git fetch origin && git pull --rebase origin milestone/active && git merge master && git push origin milestone/active`.)*

### 4.4 Rollback Procedure (Non-Destructive Inspection & Safe Production Restore)

1. **Non-Destructive Inspection / Playtest of Any Earlier Milestone (`master` & `milestone/active` untouched):**
   - **Preferred (Git Worktree — preserves current workspace & `MechMakerConcept_1.0_CoDev_Playtest*`):**
     ```bash
     git worktree add ../MechMakerConcept_inspect refs/tags/milestone/v0.X-<slug>
     # Inspect, run 23/23 QA, or build from ../MechMakerConcept_inspect
     git worktree remove ../MechMakerConcept_inspect
     ```
   - **Detached Checkout (single-repo, clean tree only):**
     ```bash
     git checkout --detach refs/tags/milestone/v0.X-<slug>
     # Inspect / verify
     git checkout milestone/active
     ```
   - **Hotfix Branch from Historical Tag:**
     ```bash
     git checkout -b hotfix/v0.X-<slug> refs/tags/milestone/v0.X-<slug>
     ```
2. **Safe Production Rollback on `master` (No History Rewrite / No Force Push):**
   - **NEVER** run `git reset --hard` + `git push --force` on `master` or `milestone/active` (all 3 machines share Git history).
   - Instead, create a forward restore commit on a rollback branch and promote/merge it into `master`:
     ```bash
     git checkout -b rollback/to-v0.X master
     git restore --source=refs/tags/milestone/v0.X-<slug> --worktree --staged .
     git commit -m "revert: restore codebase to milestone/v0.X-<slug>"
     # Run 23/23 /usr/bin/python3 QA suites, then merge/PR rollback/to-v0.X -> master
     ```
   - **Re-syncing `milestone/active` after a production rollback (choose explicitly — never silently clobber concurrent `[Machine-B]`/`[Machine-C]` commits):**
     - **Option A (Restore `milestone/active` to the rolled-back baseline):** First inspect `git log master..milestone/active --oneline` to verify no unmerged `[Machine-B]`/`[Machine-C]` commits will be overwritten (back up or cherry-pick them afterward), then on `milestone/active` run `git fetch origin && git pull --rebase origin milestone/active`, run `git restore --source=master --worktree --staged .`, commit `revert: align milestone/active with rolled-back master`, and push `origin milestone/active`.
     - **Option B (Keep `milestone/active` forward-fixed):** Run `git checkout milestone/active && git fetch origin && git pull --rebase origin milestone/active && git merge -s ours master` (or merge & resolve conflicts keeping forward fixes), verify `23/23` QA, and continue working forward on `milestone/active` until ready to re-promote to `master`.

### 4.5 GitHub Branch Protection & Tag Protection (Manual Web UI Checklist)

Because `gh` CLI is not installed and no GitHub PAT (`GITHUB_TOKEN` / `GH_TOKEN`) is configured on `[Machine-A]` (SSH keys authenticate Git transport only, not GitHub REST/GraphQL ruleset APIs), configure protection once in the GitHub Web UI for `TomCodesALot/MechMakerConcept` (public repository):

1. **Switch Default Branch (`main` -> `master`):**
   - Go to **GitHub Repo -> `Settings` -> `Branches` -> `Default branch`**.
   - Click the swap icon next to `main`, select **`master`**, and confirm (`origin/HEAD` and new PRs will now target `master`).
2. **Protect `master` Branch (`Settings` -> `Rules` -> `Rulesets` -> `New branch ruleset`, or `Settings` -> `Branches` -> `Add classic branch protection rule`):**
   - Ruleset Name: `protect-master` | Enforcement Status: `Active` | Target Branches: `master`.
   - Enable **Require a pull request before merging** (`0` required approvals for solo/3-machine owner PR promotion, or `1` if using a secondary reviewer account).
   - Enable **Block force pushes** and **Restrict deletions**.
   - *Admin Bypass Choice:* Leave **Do not allow bypassing the above settings** (or Bypass List for Repo Admin) configured according to your workflow—keeping admin bypass ON lets you run Section 4.3 Option A fast CLI promotions after local QA, whereas strict PR-only forces Section 4.3 Option B.
3. **Protect Milestone Snapshot Tags (`Settings` -> `Rules` -> `Rulesets` -> `New tag ruleset`):**
   - Ruleset Name: `protect-milestone-tags` | Enforcement Status: `Active` | Target Tags: `milestone/*`.
   - Enable **Block force pushes** and **Restrict deletions** so historical (`milestone/v0.1-*`..`v0.9-*`) and future milestone tags cannot be deleted or overwritten on `origin`.
4. *(Optional CLI Automation if a PAT or `gh` auth is configured later):*
   ```bash
   gh api -X PUT repos/TomCodesALot/MechMakerConcept/branches/master/protection \
     -H "Accept: application/vnd.github+json" \
     --input - <<'EOF'
   {
     "required_status_checks": null,
     "enforce_admins": false,
     "required_pull_request_reviews": { "required_approving_review_count": 0 },
     "restrictions": null,
     "allow_force_pushes": false,
     "allow_deletions": false
   }
   EOF
   ```

### 4.6 Canonical 23-Suite `/usr/bin/python3` QA Gate

All 23 suites must exit `0` before pushing significant changes to `milestone/active` or promoting to `master`:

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
/usr/bin/python3 tools/test_pilot_academy_wingman_and_pmc.py
```
