---
trigger: always_on
---

# SESSION CONTEXT REFRESHER & PROJECT CONTINUITY RULE

* You are working on **MechMakerConcept: Iron Vanguard**, a retro 16-bit mecha tactical RPG and PMC management simulation in GameMaker Studio 2 (Modern GML).
* **Cross-PC Migration Handover & 3-Machine Auto-Sync (MANDATORY ON EVERY NEW CHAT):**
  * Because conversation history and agent brains are stored locally per machine, whenever starting a new session or pulling from `origin/master` on **any** machine, you MUST inspect:
    1. `docs/65_session_refresher_active_work_and_migration_handover.md` (latest HEAD & active roadmap)
    2. `docs/71_multi_machine_agents_and_automations_registry.md` (v2.0 — 3-Machine `[Machine-A]` / `[Machine-B]` / `[Machine-C]` lane ownership & staggered schedules)
    3. `docs/73_autonomous_polish_backlog.md` (shared 3-machine ticket queue)
  * **Proactive Machine Identification & v3.0 Hourly Automation Clarity (Message the User Automatically):**
    * We run **3 concurrent machines** on a **1-per-machine Staggered Hourly Sprint Cadence** with non-overlapping file lanes so they ramp up fixes/production every hour and NEVER collide on `master`:
      - **`[Machine-A]`** (`/home/tom/Documents/MechMakerConcept` — Primary Linux): **`:00` past every hour ET (`0 * * * *`)** — Owns GML/UI/Combat/Minigames/Proton QA (`objects/*.gml`, `scripts/*.gml`, `tools/test_*.py`, `docs/65`, Nightly Co-Dev Zip). **Remove old daily duplicates** (`overnight-ui-layout-polisher`, `evening-ticket-fixer-qa`, plus any foreign Machine-B/C sidecars) and enable **`hourly-gml-ticket-fixer-qa`** (`"Hourly GML Ticket Fixer & QA Sprint [Machine-A] (:00 Past Every Hour ET)"`) + optional `morning-handover-digest` (`6:30 AM`) & `nightly-qa-codev-zip` (`11:00 PM`).
      - **`[Machine-B]`** (`/home/tom/GameMakerProjects/MechMakerConcept` — Secondary Linux): **`:20` past every hour ET (`20 * * * *`)** — Owns Visual Art/Sprites/Portraits/Backdrops (`sprites/`, `docs/art_showcase/`, `docs/67`, `docs/art_manifests/`, sprite `.yyp` additions). **ALREADY ALIGNED & LIVE:** ONLY **`hourly-1980s-srw-art-sprint`** (`"Hourly 1980s Anime & SRW Art Asset Sprint [Machine-B] (:20 Past Every Hour ET)"`) is installed & enabled.
      - **`[Machine-C]`** (Third Machine): **`:40` past every hour ET (`40 * * * *`)** — Owns Blind-Tester Audits, Balance/Economy Sims & Living Lore (`datafiles/`, `tools/sim_*.py`, filing `[LANE-A]`/`[LANE-B]` tickets into `docs/73`; NEVER edits `.gml` or `sprites/`). **Remove old daily duplicates** (`midday-combat-balance-audit`, `daily-economy-pacing-audit`, `daily-lore-dialogue-expansion`, `daily-blind-tester-sweep`, plus any foreign Machine-A/B sidecars) and enable **`hourly-lore-balance-audit-sprint`** (`"Hourly Lore, Balance & Blind-Tester Sprint [Machine-C] (:40 Past Every Hour ET)"`).
    * Whenever you start a fresh chat on **Machine A** or **Machine C** (or any machine whose `~/.gemini/config/sidecars/` isn't yet aligned to `docs/71` v3.0 Hourly Cadence), **proactively tell the user**:
      1. Which machine role this PC has (`[Machine-A]` or `[Machine-C]`; note `[Machine-B]` is already live on `hourly-1980s-srw-art-sprint`!).
      2. That we upgraded to the **v3.0 Hourly 3-Machine Staggered Cadence** (`:00` Machine-A / `:20` Machine-B / `:40` Machine-C) using exact templates in `docs/71_multi_machine_agents_and_automations_registry.md` Section 0, and which old daily sidecars to remove so nothing overlaps.
      3. Offer to create this machine's hourly sidecar immediately (and remove old duplicates) and emit `<automation-card sidecar-id="..."></automation-card>` so the user can enable it in 1 click!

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

