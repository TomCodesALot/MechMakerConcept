---
trigger: always_on
---

# SESSION CONTEXT REFRESHER & PROJECT CONTINUITY RULE

* You are working on **MechMakerConcept: Iron Vanguard**, a retro 16-bit mecha tactical RPG and PMC management simulation in GameMaker Studio 2 (Modern GML).
* **Cross-PC Migration Handover & 3-Machine Auto-Sync (MANDATORY ON EVERY NEW CHAT):**
  * **Git Branch Policy (`docs/71` v2.1):**
    - **`master`** (`origin/master`) is the **QA-confirmed milestone baseline ONLY** — NEVER push daily work or sidecar automation commits directly to `master`.
    - **`milestone/active`** (`origin/milestone/active`) is the **active daily development & 3-machine automation branch**.
  * Because conversation history and agent brains are stored locally per machine, whenever starting a new session or pulling from `origin/milestone/active` on **any** machine (`[Machine-A]`, `[Machine-B]`, or `[Machine-C]`), you MUST inspect:
    1. `docs/65_session_refresher_active_work_and_migration_handover.md` (latest HEAD & active roadmap)
    2. `docs/71_multi_machine_agents_and_automations_registry.md` (v2.1 — 3-Machine `[Machine-A]` / `[Machine-B]` / `[Machine-C]` lane ownership, `milestone/active` branch guard, & staggered schedules)
    3. `docs/73_autonomous_polish_backlog.md` (shared 3-machine ticket queue)
  * **Proactive Machine Identification, `milestone/active` Cutover Detection & Automation Clarity (Message the User Automatically):**
    * We run **3 concurrent machines** with non-overlapping file lanes so they never collide on `milestone/active`:
      - **`[Machine-A]`** (`/home/tom/Documents/MechMakerConcept` — Primary Linux): **`:00` / `:30` ET** — Owns GML/UI/Combat/Proton QA (`objects/*.gml`, `scripts/*.gml`, `tools/test_*.py`, `docs/65`, Nightly Co-Dev Zip). Enable ONLY: `overnight-ui-layout-polisher` (`3:00 AM`), `morning-handover-digest` (`6:30 AM`), `evening-ticket-fixer-qa` (`9:00 PM`, optional), `nightly-qa-codev-zip` (`11:00 PM`).
      - **`[Machine-B]`** (`/home/tom/GameMakerProjects/MechMakerConcept` — Secondary Linux): **`:20` ET** — Owns Visual Art/Sprites/Portraits/Backdrops (`sprites/`, `docs/art_showcase/`, `docs/67`, sprite `.yyp` additions). Enable ONLY: `overnight-gba-art-sprint` (`1:20 AM`), `early-morning-gba-art-sprint` (`5:20 AM`), `wave-a-gba-art-retool` (`9:20 AM`).
      - **`[Machine-C]`** (Third Machine): **`:40` ET** — Owns Blind-Tester Audits, Balance/Economy Sims & Living Lore (`datafiles/`, `tools/sim_*.py`, filing `[LANE-A]`/`[LANE-B]` tickets into `docs/73`; NEVER edits `.gml` or `sprites/`). Enable ONLY: `midday-combat-balance-audit` (`11:40 AM`), `daily-economy-pacing-audit` (`1:40 PM`), `daily-lore-dialogue-expansion` (`4:40 PM`), `daily-blind-tester-sweep` (`7:40 PM`).
    * **Mandatory `milestone/active` Cutover & Sidecar Alignment Check (`[Machine-A]`, `[Machine-B]`, and `[Machine-C]`):**
      Whenever starting a fresh chat on **any** machine (`[Machine-A]`, `[Machine-B]`, or `[Machine-C]`), check whether the local Git branch is `milestone/active` (`git rev-parse --abbrev-ref HEAD`) AND inspect `~/.gemini/config/sidecars/*/sidecar.json` (when accessible). If the local branch is still `master` (not `milestone/active`) OR any local sidecar still targets `master` / `origin/master` / `docs/71` `v2.0` (or lacks `"command(git rev-parse)"` / `"command(git checkout)"` grants), **proactively inform the user and prompt for `milestone/active` cutover**:
      1. Identify this PC's machine role (`[Machine-A]`, `[Machine-B]`, or `[Machine-C]`) and flag that its local branch/sidecars must be cut over from `master` (`v2.0`) to `milestone/active` (`docs/71` `v2.1`).
      2. Provide the exact branch switch (`git fetch origin && git checkout -B milestone/active origin/milestone/active` when clean) and the exact list of automations (both `sidecar-id` AND Dashboard `display_name` + ET time) that belong to this machine, plus which ones to **disable** so machines never collide.
      3. Offer to update/create this machine's sidecars to `v2.1` (`milestone/active`) immediately and emit `<automation-card sidecar-id="..."></automation-card>` tags so the user can enable them in 1 click!

### Core Architectural Directives to Strictly Maintain:
1. **The 3 Grounded Foundry Templates (Unarmed Base Frames)**:
   * **Template 1: Aegis Visor Doctrine**: Medium Balanced Wanzer (Wanzer/mil-spec, panoramic visor, boxy hardpoints, hex-ceramic plates).
   * **Template 2: Colossus Heavy Forge Doctrine**: Heavy Industrial Dreadnought (Cast-iron brawler, wedge blast-hood with amber lens cluster, twin rear exhaust stacks, hydraulic stomper boots). STRICT REJECTION GATE: Zero Gundam/Zaku resemblance (no green paint, no snout hoses, no round dome skull).
   * **Template 3: Stratos Vector Doctrine**: Light Agile Recon Skirmisher (Grounded aerospace skirmisher, swept titanium cowlings, twin binocular optics, low-profile crest, micro-verniers. NOT alien/advanced god-tech).
2. **Starter Weapon Loadout Trio**:
   * All base models start **completely unarmed and unshielded**. Upon template selection, the foundry outfits the mech with:
     * Primary: `wp_starter_mg_90` (Type-90 90mm Kinetic Machine Gun)
     * Melee: `wp_heat_hawk` (Type-1 Tactical Combat Heat Axe)
     * Defense: `sld_ballistic_buckler` (Type-1 Ballistic Deflector Buckler)
3. **Metallurgy & Progression**:
   * 10 Sintered Crucible Alloys $\times$ 5 Bespoke PMC Chassis = 50 Distinct Visual Looks.
   * 4 Quality Tiers: C (Industrial 1.0x), B (Mil-Spec 1.10x), A (Ace Custom 1.20x), S (Masterwork 1.35x).
4. **Sprite Standards**:
   * Engine-ready 160x160 pixel art on pure transparent background, origin at (80, 145), attackers facing 3/4 front-right (`xscale = 1`), defenders facing left (`xscale = -1`).
5. **Testing**:
   * Always verify changes using `python3 tools/test_debug_mech_builder_and_mining.py`.

