# Document 70: Next-Wave Feature Roadmap & Design Brief (Wave 2: Passes H–N)

**Document Version:** 1.0.0  
**Target Codebase Baseline:** *MechMakerConcept: Iron Vanguard* — Beta (`97%` Readiness, `master` @ `ad67cc6`, GMS2 LTS 2026)  
**Authors:** Lead Game Designer (GDD) & Lead Narrative Designer  
**Baseline References:** `docs/65_session_refresher_active_work_and_migration_handover.md`, `docs/67_master_visual_godprint_mechs_and_characters.md`, `docs/68_iwatsuki_snes_soundtrack_direction.md`, `docs/69_automation_run_log.md`  
**Grounded Live Schemas:** `objects/obj_GameManager/Create_0.gml`, `objects/obj_FactionManager/Create_0.gml`, `objects/obj_NemesisManager/Create_0.gml`, `objects/obj_BattleManager/Create_0.gml`, `scripts/scr_save_system/scr_save_system.gml`, `scripts/scr_nemesis_system/scr_nemesis_system.gml`

---

## 1. Executive Summary & Non-Duplication Baseline Audit

The *Iron Vanguard* Beta (1.0 Release Candidate) already delivers the complete core loop: the 5-Beat Salvager Opening Arc, Alloy Crucible & 118-Element Dopant Alchemy, Hangar 3.0 Unified Mech Builder, Animated 4-Stage Military Adoption Trials, movable `USN-X Hephaestus` War Map, 4-Doctrine Hex Combat with SRW Spirit Commands/Cut-Ins, 6 Last-Stand Faction Crises, and 4 Grand Campaign Victory Paths.

To avoid re-proposing completed work, Wave 2 builds **strictly on top of** the already-shipped Beta feature passes:

| Shipped Beta Pass | Live System Already in Codebase (DO NOT DUPLICATE) | Wave 2 Extension Hook |
| :--- | :--- | :--- |
| **Pass B** | `mech_bonds` (3+ sorties -> `[ACE CUSTOM]`), 5 `named_rivals` (`Era 0..4` chassis escalation & scarred retreats), Home-Faction Loyalty protests (`-8 Morale`), `[FORMER RIVAL]` Brig retention (`+12% DMG`). | Pass K adds **Wingman Support Defense** using `mech_bonds`/`wingman_id`; Pass L ties witness/survival trauma to `resolve` & `combat_trauma_mode`. |
| **Pass C** | `obj_FactionManager.arms_race_state` (`index 0..100`, `embargo`, `ultimatum_turns`), `lift_faction_embargo()`, `obj_GameManager.salvaged_ace_parts`. | Pass H integrates `salvaged_ace_parts` into **Black-Market Auctions**; Pass J adds **Supply-Chain Interdiction & Smuggling** around active `embargo` states. |
| **Pass E** | `obj_HQTerminal.audience_faction_id` 5-Faction Diplomatic Audience Rooms & `bgm_faction_*` audio hooks. | Passes H & J surface **War Bond desks**, **Sub-Contracting Cartels**, and **Foundry Audit tribunals** directly inside existing Audience Rooms. |
| **Pass F & G** | Spread-Pressure Fair-Play AI, Adjacent Wingman Support Fire (`+25% DMG`, `support_fire_used`), 3 Tile Hazards (`1=DEBRIS`, `2=CRATER`, `3=ION`), `USN-X Hephaestus` Vector Trails. | Pass K adds **Squadron Formations & Carrier Overwatch**; Pass L adds **EW Sensor Lock-On, `ECM_CHAFE_CLOUD` (`4`) & Destructible Cover**. |
| **Pass I** | Compact `[?]` Field Guide modal (`obj_HQTerminal.field_guide_open`). | Wave 2 passes add concise 1-line glossary entries to the existing Field Guide rather than creating new standalone help modals. |

---

## 2. Prioritized Wave 2 Roadmap Matrix

Wave 2 is organized into **6 focused, modular passes** balanced equally across the **3 core pillars** (2 passes per pillar) and sequenced into **3 target milestones (`W2-M1`, `W2-M2`, `W2-M3`)**:

| Pass ID | Title | Priority | Pillar | Target Milestone | Primary Dependencies |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Pass H** | **Wartime Bond Markets, Sub-Contracting Cartels & Black-Market Salvage Auctions** | **`P0`** | Pillar 1: PMC Politics & Economy | `W2-M1` | `mass_production_contracts`, `war_demographics`, `command_feed`, `salvaged_ace_parts` |
| **Pass K** | **Squadron Formations, Wingman Support Defense & Carrier Overwatch** | **`P0`** | Pillar 2: Tactical Combat & Pilots | `W2-M1` | `units[]`, `support_fire_used`, `orbital_support_in_range`, `srw_cutin`, `mech_bonds` |
| **Pass M** | **Multi-Polar Endgame Escalation, Peace Summits & Post-War Reconstruction** | **`P0`** | Pillar 3: Endgame & Replayability | `W2-M2` | `evaluate_campaign_victory()`, `pending_peace_settlement`, `campaign_endless_mode` |
| **Pass J** | **Supply-Chain Interdiction, Embargo Smuggling & Foundry Compliance Audits** | **`P1`** | Pillar 1: PMC Politics & Economy | `W2-M2` | `arms_race_state`, `territory_database`, `certified_blueprints`, `flagship` |
| **Pass L** | **Electronic Warfare (Lock-On), Destructible Cover & Pilot Trauma/Cyber-Rehab** | **`P1`** | Pillar 2: Tactical Combat & Pilots | `W2-M3` | `grid_hazards`, `grid_cover`, `facilities.roster_pilots`, `combat_trauma_mode` |
| **Pass N** | **New Game+ Foundry Legacy Vault, Dynamic Campaign Mutators & Ironman Scoring** | **`P1`** | Pillar 3: Endgame & Replayability | `W2-M3` | `hall_of_fame.json`, `retire_career()`, `campaign_difficulty`, `certified_blueprints` |

*(Sequencing rationale: `W2-M1` delivers immediate mid-game economic agency and tactical depth; `W2-M2` closes geopolitical escalation and post-victory stagnation; `W2-M3` layers advanced tactical EW/trauma counterplay and infinite NG+ replayability.)*

---

## 3. Detailed Design Briefs by Pass

---

### PASS H (`P0`) — Wartime Bond Markets, Sub-Contracting Cartels & Black-Market Salvage Auctions
* **Pillar:** Pillar 1 — PMC Politics & Economy
* **Target Milestone:** `W2-M1`
* **Dependencies on Beta Systems:** `obj_FactionManager.war_demographics`, `obj_FactionManager.mass_production_contracts`, `obj_FactionManager.arms_race_state`, `obj_GameManager.facilities.active_fabrications`, `obj_GameManager.foundry_batch_queue`, `obj_GameManager.command_feed`, `obj_GameManager.salvaged_ace_parts`, `obj_HQTerminal.audience_faction_id`.

#### A. Core Gameplay Mechanics & Explicit Balancing Formulas
1. **Sovereign War Bonds & Shorting Hedging:**
   - Inside any unlocked Faction Diplomatic Audience (`audience_faction_id != ""`) or the `[WAR LEDGER]`, the player can purchase **5-Turn War Bonds** (`25,000 Cr` / `50,000 Cr` / `100,000 Cr` tranches) or **Collapse Short Contracts** (`30,000 Cr` stake) tied to `war_demographics[fid]`.
   - **Per-Turn Coupon Payout:**
     $$\text{Coupon}_{turn} = \left\lfloor \text{Principal} \times \left(0.04 + 0.002 \times \text{war\_score}_{fid}\right) \times \left(1.0 - 0.35 \times \frac{\text{war\_exhaustion}_{fid}}{100}\right) \right\rfloor$$
   - **Maturity & Conflict-of-Interest Threshold:** On Turn `maturity_turn`, if `!capitulated`, the player recovers `100%` of `principal`. Attacking a sector controlled by a faction in which you hold active bonds voids that turn's coupon and applies `-12` Standing (`"BOND DEFAULT: CONFLICT OF INTEREST"`).
   - **Collapse Short Payout:** If `war_demographics[fid].capitulated == true` before maturity, the short contract pays `2.40x` stake (`72,000 Cr` on `30k` stake); if the faction survives past 6 turns, the short expires worthless (`0 Cr` return).
2. **Allied Sub-Contracting Cartels (Assembly Bottleneck Relief):**
   - When `array_length(facilities.active_fabrications) >= facilities.assembly_lines` or `foundry_batch_queue` is active, the player may outsource a `certified_blueprints` fabrication order to a friendly faction (`standing >= 15` and `!is_faction_embargoed(fid)`) or Syndicate cartel (`faction_c`).
   - **Economy & Build Speed Formula:**
     - Upfront cost: $\text{SubcontractCost} = \lfloor \text{bp.cost\_cr} \times 1.22 \rfloor$ (using `certified_blueprints[].cost_cr` or `foundry_variants[].cost_cr`) + standard `alloy_cost` (`certified_blueprints[].alloy_req` or `foundry_variants[].alloys_req` ingots delivered upfront, or `obj_BlueprintManager.alloy_cost` material struct) + `integrity` audit lock (`deployable_mechs[].current_condition_pct = 1.0`, `armor_rating` `-5%` cartel tolerance penalty unless `standing >= 40`).
     - Fabrication time: $\text{Days} = \max(2, \lceil \text{base\_days} \times 0.50 \rceil)$, where `base_days` reads `foundry_variants[].days` or `facilities.active_fabrications[].total_days` (default `base_days = 4`, so `2` turns for instant-blueprint `certified_blueprints[]` outsourcing without consuming `facilities.assembly_lines`).
     - **Industrial Espionage Risk:** Each outsourced turn adds `+8` to `obj_FactionManager.arms_race_state[fid].index` and rolls a `12%` chance of leaking the blueprint into `obj_GameManager.blueprint_weakness_bonuses` (`+15%` Crit / `+20%` AP against your own exported frame).
3. **Black-Market Salvage Auctions (Every 4 Turns):**
   - Spawns an auction card in `command_feed` lasting `2` turns for one lot: (a) a unique Ace weapon (`salvaged_ace_parts` pool), (b) a rare periodic dopant bundle (`2x mat_076_os` / `mat_002_he` / `mat_060_nd`), or (c) an `archeotech_core` module (`+15` `power_output` / `net_power`, `[NEW]` `+12` `heat_dispersion`, `[NEW]` `alloy_cost: 4` ingots to install).
   - **AI Rival Bidding Ceiling:** Each non-embargoed superpower computes an automated counter-bid:
     $$\text{AI\_MaxBid}_f = \text{base\_reserve} \times \left(1.05 + \frac{\text{arms\_race\_state}[f].\text{index}}{140} - 0.30 \times \frac{\text{war\_exhaustion}_f}{100}\right)$$
   - Player wins by outbidding `current_high_bid` (`+10,000 Cr` increment) before `turns_left == 0`; outbidding a superpower by `>= 40%` above reserve drops their standing by `-5` (`"OUTBID AT SHADOW AUCTION"`).

#### B. Concrete GML / JSON Struct Schemas
```gml
// Added to obj_GameManager/Create_0.gml
war_bond_portfolio = [
    /* {
        bond_id: "bond_faction_a_t12",
        faction_id: "faction_a",
        kind: "WAR_BOND",            // "WAR_BOND" | "COLLAPSE_SHORT"
        principal_cr: 50000,
        coupon_rate_base: 0.04,
        issued_turn: 12,
        maturity_turn: 17,
        turns_remaining: 5,
        status: "ACTIVE"             // "ACTIVE" | "MATURED" | "DEFAULTED"
    } */
];

subcontract_orders = [
    /* {
        order_id: "sub_t12_01",       // [NEW] All subcontract_orders fields below are Wave 2 extensions
        faction_id: "faction_d",
        blueprint_id: "bp_cert_1",    // Maps to certified_blueprints[].id or foundry_variants[].id
        unit_name: "Aegis Mk-II [CARTEL]",
        days_remaining: 2,
        cost_paid_cr: 146400,         // Derived from bp.cost_cr * 1.22
        alloy_id: "alloy_vanguard_comp",
        alloy_req: 4,                 // Maps to certified_blueprints[].alloy_req (or foundry_variants[].alloys_req)
        integrity_penalty_pct: 0.05,  // Reduces resulting deployable_mechs[].armor_rating by 5% unless standing >= 40
        net_power: 16,                // Maps to certified_blueprints[].net_power (written to deployable_mechs[].power_output)
        heat_dispersion: 34.0,        // [NEW] Derived from alloy_catalog[alloy_id].thermal_rate / heat_dispersion_rate
        leak_risk_pct: 12
    } */
];

black_market_auction = undefined;
/* [NEW] Struct when active:
{
    auction_id: "auc_t12",
    lot_type: "ACE_PART",           // "ACE_PART" | "RARE_DOPANT" | "ARCHEOTECH_CORE"
    lot_name: "Osmium-Lined Rail Barrel",
    stats_hook: { armor_bonus: 120, power_output: 0, heat_dispersion: 6.0, alloy_cost: 3 }, // [NEW] heat_dispersion & alloy_cost; armor_bonus/power_output map to deployable_mechs
    base_reserve_cr: 35000,
    current_bid_cr: 45000,
    high_bidder: "faction_d",       // "pmc" | "faction_a..d"
    turns_left: 2
}
*/
```
*`scr_save_system.gml` Integration:* Serialize `war_bond_portfolio`, `subcontract_orders`, and `black_market_auction` inside `_save_data.game_state` and restore with `is_array()` / `is_struct()` guards on load.

#### C. Narrative Flavor Hooks (JSON-Ready Strings)
```json
{
  "pass_h_cables": {
    "bond_issue_faction_a": "Terran Treasury Attaché: 'Coalition Series-IV Defense Bonds carry the full backing of the Geneva Orbital Mint—provided your mercenaries keep Coalition sectors intact.'",
    "bond_default": "URGENT MARGIN WIRE: 'Your assault on our sovereign perimeter constitutes armed breach of covenant. All Iron Ridge coupons are hereby frozen.'",
    "auction_open": "Crimson Exchange Broker: 'Encrypted lot live on tight-beam. No serials, no customs manifests—credits clear in 48 hours or the core goes to the Zaibatsu.'"
  }
}
```

#### D. Technical, Visual & Audio Brief
- **GML Objects/Scripts:**
  - `objects/obj_GameManager/Create_0.gml`: Add `buy_war_bond()`, `tick_war_bonds()`, `create_subcontract_order()`, `tick_subcontracts()`, `roll_black_market_auction()`, `place_auction_bid()`; invoke tick helpers inside `end_turn()`.
  - `objects/obj_HQTerminal/Draw_64.gml`: Render Bond Desk inside `audience_faction_id` drawer, `[OUTSOURCE]` button on Certified Blueprints in Hangar Subtab 2, and `AUCTION` modal drawer triggered from `command_feed`.
  - `scripts/scr_save_system/scr_save_system.gml`: Round-trip persistence.
- **Visual/Audio (Zero-Image / Future Hooks):** Use existing `scr_draw_snes_panel()` and `scr_draw_snes_button()` with gold/amber ledger accents (`make_color_rgb(245, 200, 75)`) and `scr_audio_play_ui("confirm")` / `snd_ui_stamp`. Future optional hook: 16x16 currency/gavel icon sprites.

#### E. Verifiable Acceptance Criteria
- **Gameplay/Runtime:**
  1. Buying a `50,000 Cr` War Bond deducts `funds`, pays calculated coupon in `last_turn_events` each turn, and returns `50,000 Cr` principal on Turn `+5`.
  2. Attacking a bonded faction cancels the coupon and logs `-12` standing.
  3. Sub-contracting produces a deployable mech in `ceil(days * 0.5)` turns and increments `arms_race_state[fid].index` by `+8`.
  4. Auction expires after `2` turns and awards the lot exclusively to `high_bidder`.
- **Python QA Invariants:** Passes all 8 mandatory suites (`validate_project.py` local-var & brace balance; `test_main_gameplay_loop.py` save/load round-trip includes `war_bond_portfolio` and `subcontract_orders`).

---

### PASS J (`P1`) — Supply-Chain Interdiction, Embargo Smuggling & Foundry Compliance Audits
* **Pillar:** Pillar 1 — PMC Politics & Economy
* **Target Milestone:** `W2-M2`
* **Dependencies on Beta Systems:** `obj_FactionManager.arms_race_state`, `obj_FactionManager.territory_database`, `obj_FactionManager.is_faction_embargoed()`, `obj_GameManager.flagship` (`current_sector_id`, `interception_threat`, `upgrades.sigint_tier`), `obj_GameManager.certified_blueprints`, `obj_GameManager.alloy_patent_royalties`.

#### A. Core Gameplay Mechanics & Explicit Balancing Formulas
1. **Supply Corridor Integrity & Royalty Interdiction:**
   - Every ratified `mass_production_contracts[fid]` (`adoption_stage == "ROLLOUT"` or `"MATURE"`) tracks `corridor_integrity` (`0..100`, starts at `100`).
   - **Turn Drain & Recovery Formula:**
     - If `fid` shares a border (`scr_territory_is_frontline`) with a faction in `"WAR"` state (`diplomatic_relations`), or `arms_race_state[fid].index >= 75`, `corridor_integrity -= 8` per turn.
     - Effective royalty payout scales as:
       $$\text{Royalty}_{eff} = \left\lfloor \text{Royalty}_{calc} \times \text{clamp}\left(\frac{\text{corridor\_integrity}}{100}, 0.35, 1.00\right) \right\rfloor$$
     - Player can assign `USN-X Hephaestus` within `get_hephaestus_hop_dist <= 1` of a `fid` sector (`+20` integrity/turn free) or spend `12,000 Cr` + `1x mat_tritium` for an automated Escort Drone Sweep (`+30` integrity).
2. **Blockade-Running Smuggler Charters (Counterplay to Pass C Embargoes):**
   - When `is_faction_embargoed(fid) == true`, player may activate a `smuggler_charter` via `faction_c` (requires Syndicate standing `>= -10` and `15,000 Cr` / turn).
   - Preserves `70%` of blocked trade inventory & royalty throughput (`0.70x`), but triggers a per-turn blockade check:
     $$\text{CaughtChance} = \text{clamp}\left(28 - 4 \times \text{flagship.upgrades.sigint\_tier} - \text{floor}\left(\frac{\text{faction\_c\_standing}}{10}\right), 8, 40\right)\%$$
   - If caught, `pending_raid` or `pending_sector_defense` stages a **Blockade Customs Intercept** battle in `rm_combat` (`mission_objective = "ESCORT"`).
3. **Foundry Compliance Audits (Every 8 Turns):**
   - Client superpowers with active contracts audit your `obj_GameManager.certified_blueprints` and `obj_GameManager.facilities.crucible_tier` against `mass_production_contracts[fid]` baselines:
     - **Integrity:** `bp.armor_rating >= contract.req_armor * 6` (on `certified_blueprints[]` / `deployable_mechs[]`).
     - **Power Output:** `bp.net_power >= contract.req_power` (on `certified_blueprints[]`, or `power_output` on `foundry_variants[]` / `deployable_mechs[]`).
     - **Heat Dispersion (`[NEW]` derived audit metric):** `scr_blueprint_calc_heat_dispersion(bp) >= 25.0` (resolved from `obj_BlueprintManager` `heat_dispersion_rate` or `obj_GameManager.alloy_catalog[bp.alloy_id].thermal_rate`, since `certified_blueprints` does not store a direct heat field).
     - **Alloy Cost & Tier Verification:** `bp.alloy_req` (`certified_blueprints[]`, or `foundry_variants[].alloys_req`) verified against `obj_GameManager.is_alloy_unlocked(bp.alloy_id)` and `obj_GameManager.facilities.crucible_tier`.
   - **Pass:** Grants `"ISO-MIL SPEC CERTIFIED"` status (`+10%` royalty multiplier for `5` turns, `+6` standing).
   - **Fail / Falsify:** Failing structural specs imposes a `65,000 Cr` recall penalty and `-18` standing; players with `obj_GameManager.flagship.upgrades.sigint_tier >= 3` can attempt `"FALSIFY TELEMETRY"` (`65% + sigint_tier * 5%` success; failure doubles fine to `130,000 Cr` and triggers an `arms_race_state` Ultimatum).

#### B. Concrete GML / JSON Struct Schemas
```gml
// [NEW] Added per contract inside obj_FactionManager.mass_production_contracts[fid]
corridor_integrity: 100,       // [NEW] 0..100% trade lane safety
smuggler_charter_active: false,// [NEW]
audit_cert_turns_left: 0,      // [NEW] +10% royalty buff timer when > 0
last_audit_turn: 0,            // [NEW]

// [NEW] Added to obj_GameManager/Create_0.gml
pending_foundry_audit = undefined;
/* [NEW] Audit ticket struct derived from mass_production_contracts[fid] & certified_blueprints[]:
{
    faction_id: "faction_a",
    faction_name: "The Terran Coalition",
    blueprint_name: "Aegis Mk-II",
    req_armor_integrity: 1080,     // [NEW] Derived from contract.req_armor * 6 vs bp.armor_rating
    req_net_power: 12,             // [NEW] Derived from contract.req_power vs bp.net_power
    req_heat_dispersion: 25.0,     // [NEW] Derived vs scr_blueprint_calc_heat_dispersion(bp)
    req_alloy_req: 3,              // [NEW] Derived vs bp.alloy_req
    passed_spec: true,
    fine_cr: 65000
}
*/
```

#### C. Narrative Flavor Hooks (JSON-Ready Strings)
```json
{
  "pass_j_audits": {
    "terran_pass": "Lt. Col. Henrik Vance: 'Metallurgy coupons match Geneva tensile logs to the third decimal. Continue uninterrupted shipment, Contractor.'",
    "zaibatsu_fail": "VP Reiko Takahashi: 'Micro-fractures in your sub-frame alloys violate Clause 9. Remit recall damages immediately—or our auditors will seize your orbital slips.'",
    "smuggler_intercept": "Enforcer 'Ratchet' Kael: 'Coalition cutters lit up our transponder near L5! Dump the alloy crates or fight through the cordon!'"
  }
}
```

#### D. Technical, Visual & Audio Brief
- **GML Objects/Scripts:** `obj_FactionManager/Create_0.gml` (`tick_supply_corridors()`, `toggle_smuggler_charter()`), `obj_GameManager/Create_0.gml` (`evaluate_foundry_audit()`, `resolve_foundry_audit()`), `obj_HQTerminal/Draw_64.gml` (corridor health bar in `[WAR LEDGER]` + Audit Modal).
- **Visual/Audio (Zero-Image / Future Hooks):** Pure GML dashed amber/red corridor warning lines on War Map (`Draw_64.gml`), `snd_alarm_critical` on intercept/audit fail.

#### E. Verifiable Acceptance Criteria
- **Gameplay/Runtime:**
  1. `corridor_integrity` drops by `-8` when bordered by an active `WAR` pair and scales royalty payout down to a minimum `0.35x` floor.
  2. `smuggler_charter_active = true` restores `70%` royalty flow under embargo and triggers an `"ESCORT"` combat intercept on a failed stealth roll.
  3. Audit modal enforces `armor_rating` (`req_armor_integrity`), `net_power` (`req_net_power`), derived `heat_dispersion` (`req_heat_dispersion`), and `alloy_req` (`req_alloy_req`) thresholds accurately and clears cleanly on choice.
- **Python QA Invariants:** Passes all 8 suites; `scr_save_system.gml` preserves `corridor_integrity`, `smuggler_charter_active`, and `audit_cert_turns_left`.

---

### PASS K (`P0`) — Squadron Formations, Wingman Support Defense & Carrier Overwatch
* **Pillar:** Pillar 2 — Tactical Combat & Pilots
* **Target Milestone:** `W2-M1`
* **Dependencies on Beta Systems:** `obj_BattleManager` (`units[]`, `support_fire_used`, `orbital_support_in_range`, `orbital_charges_left`, `trigger_srw_cutin()`, `clash_prompt`), `scripts/scr_nemesis_system.gml` (`scr_pilot_get_mech_bond()`, `wingman_id`), `obj_HQTerminal.squad_slot_roles`.

#### A. Core Gameplay Mechanics & Explicit Balancing Formulas
1. **Wingman Support Defense (Completing the Pass F Support Pair):**
   - Complements Pass F's adjacent Wingman Support Fire (`+25%` follow-up DMG). Any allied unit (`_guard`) adjacent (`calculate_distance <= 1`) to an attacked ally (`_target`) with `support_def_used == false`, `!is_overheated`, and either `bond_rank >= 1` (`scr_pilot_get_mech_bond`) or matching `wingman_id` can automatically **Support Defend** if:
     - Incoming predicted damage would reduce `_target.components.torso.cur` below `20%` of `max` OR destroy `_target`.
   - **Damage & Morale Formula:**
     - `_guard` intercepts the hit using `_guard`'s `braced` armor (`incoming_dmg * 0.65`, reduced further to `0.50` if `_guard.alloy_trait == "KINETIC_RICOCHET"`).
     - Grants `+8 Will` (`will = min(150, will + 8)`) to both `_guard` and `_target`, sets `_guard.support_def_used = true`, and fires `trigger_srw_cutin(_guard, "WINGMAN // SUPPORT GUARD", ...)`.
2. **3 Tactical Squadron Formations (Pre-Sortie & Toggleable in `[+ TACTICS]` for `2 AP`):**
   - `SPEARHEAD_WEDGE`: Slot 0 Vanguard gains `+12% WPN DMG`, `+15% Crit`, `-10% Evasion`, and `+4 Heat/turn` reactor load (offset by `heat_dispersion`); Slots 1–3 gain `+1 AP` on Turn 1.
   - `AEGIS_PHALANX`: Adjacent allied units (`dist <= 1`) gain `+12% Armor` (`integrity` reduction) and `-15% Incoming Stack Splash Damage` (mitigating the Beta 55% stack splash), at `-1` Move Range (`power_output >= 10` required to maintain shield sync).
   - `SKIRMISH_ECW`: All allies gain `+10% Evasion` and `+1 Sensor Lock Range`, at `-8%` Kinetic Damage.
3. **USN-X Hephaestus Carrier Overwatch (`CIWS Point-Defense`):**
   - When `orbital_support_in_range == true` and `flagship.upgrades.defense_tier >= 2`, the player may toggle `[OVERWATCH CIWS]` in `[+ TACTICS]` (spends `1` `orbital_charges_left`, mutually exclusive with firing the `600mm Orbital Strike` with that charge).
   - While active for 2 turns: intercepts hostile `MICRO_MISSILE` volleys (`-45%` missile damage) and fires flak at any `NEMESIS_INCURSION` drop-pod (`-20%` arrival torso HP on landing).

#### B. Concrete GML / JSON Struct Schemas
```gml
// Added to obj_BattleManager/Create_0.gml
active_squad_formation = "NONE"; // "NONE" | "SPEARHEAD_WEDGE" | "AEGIS_PHALANX" | "SKIRMISH_ECW"
carrier_overwatch_turns = 0;     // > 0 activates CIWS missile/pod interception

// Added per unit struct in obj_BattleManager
support_def_used: false,         // Reset to false at start of each ALLIED turn alongside support_fire_used
formation_role_idx: 0,           // 0=Vanguard Lead, 1..3=Wingmen
```

#### C. Narrative Flavor Hooks (JSON-Ready Strings)
```json
{
  "pass_k_barks": {
    "support_defend": [
      "I've got your six—putting my shields in the firing lane!",
      "Don't you dare eject on my watch! Taking the hit!",
      "Hephaestus formation locked—absorbing the salvo!"
    ],
    "carrier_ciws": "Hephaestus Tactical AI: 'Orbital CIWS batteries tracking inbound micro-missiles. Flak curtain deployed over Sector grid.'"
  }
}
```

#### D. Technical, Visual & Audio Brief
- **GML Objects/Scripts:**
  - `objects/obj_BattleManager/Create_0.gml`: Initialize `active_squad_formation`, `carrier_overwatch_turns`, `support_def_used`, `apply_formation_modifiers()`, and intercept logic inside `start_battle_cinematic()` / direct attack damage resolution.
  - `objects/obj_BattleManager/Step_0.gml`: Reset `support_def_used = false` and decrement `carrier_overwatch_turns` on turn rollover; intercept `MICRO_MISSILE` & `NEMESIS_INCURSION`.
  - `objects/obj_BattleManager/Draw_64.gml`: Add Formation badge + `[OVERWATCH CIWS]` button inside `combat_tactics_open` tray (`+ TACTICS`).
  - `objects/obj_HQTerminal/Draw_64.gml`: Formation pre-selector pill in Hangar Squad Strip.
- **Visual/Audio (Zero-Image / Future Hooks):** Pure GML cyan shield-arc (`draw_circle` + `bm_add`) between defending wingman and ally during Clash/Direct hit; rapid white flak tracer lines for CIWS; `scr_audio_play_cutin(true)` + `snd_weapon_vulcan`.

#### E. Verifiable Acceptance Criteria
- **Gameplay/Runtime:**
  1. Adjacent bonded ally with `support_def_used == false` intercepts a lethal hit, reducing damage by `35%`, setting `support_def_used = true`, and adding `+8 Will` to both units.
  2. Each of the 3 formations applies its exact stat/heat/splash modifiers and respects `power_output` / `heat_dispersion`.
  3. `carrier_overwatch_turns > 0` reduces hostile `MICRO_MISSILE` damage by `45%` and damages Nemesis drop-pods by `20%`.
- **Python QA Invariants:** Passes `validate_project.py` (all local `_vars` declared before use), `test_refined_combat_system.py`, and `test_sortie_flow.py`.

---

### PASS L (`P1`) — Electronic Warfare (Lock-On), Destructible Cover & Pilot Trauma/Cyber-Rehab
* **Pillar:** Pillar 2 — Tactical Combat & Pilots
* **Target Milestone:** `W2-M3`
* **Dependencies on Beta Systems:** `obj_BattleManager` (`grid_hazards`, `grid_cover`, `units[]`), `obj_GameManager` (`facilities.roster_pilots`, `flagship.upgrades.pilot_suite_tier`, `cyber_vanguard_active`), `scripts/scr_nemesis_system.gml` (`combat_trauma_mode`, `mutated_traits`).

#### A. Core Gameplay Mechanics & Explicit Balancing Formulas
1. **Electronic Warfare: Sensor Lock-On & ECM Chaff Cloud (`grid_hazards = 4`):**
   - Units equipped with recon/EW heads (`hd_aether_02`, `hd_sniper_03`, `STEALTH_RAM` alloy, or `Stratos Vector` lineage) gain `[EW PING]` (`2 AP`, `+10 Heat`, Range `1..6`):
     - **Hostile Target -> Sensor Lock-On (`ew_lock_stacks` `0..2`):** Each stack grants `+15%` Accuracy and `+10%` Crit Chance for *all* allied attackers against that target. At `2` stacks, ignores `DEBRIS` (`grid_hazards == 1`) evasion bonus. Decays by `1` stack per turn.
     - **Hex Target -> ECM Chaff Cloud (`grid_hazards = 4`, `2` turns):** Reduces ranged Hit Chance into/out of that hex by `-20%` and penalizes beam `heat_dispersion` by `-6` while inside the cloud.
2. **Destructible Cover & Battlefield Craterization:**
   - Track `grid_cover_hp[c][r]` (`100` for Light Cover `1`, `220` for Heavy Cover `2`).
   - Any `KINETIC_CANNON`, `MICRO_MISSILE`, `RAILGUN_SLUG`, or `600mm Orbital Strike` hitting a unit on a cover tile deals `50%` of raw damage to `grid_cover_hp[c][r]` (`100%` for Orbital Strike).
   - **Degradation Thresholds:**
     - Heavy Cover (`2`) drops to Light Cover (`1`) at `<= 100` HP.
     - At `<= 0` HP, cover collapses (`grid_cover = 0`) and converts the tile into `grid_hazards = 2` (`CRATER`), visibly opening new sightlines and flanking routes.
3. **Pilot Psychological Trauma & Cybernetic Rehab Clinic:**
   - When a pilot survives an ICU ejection (`scr_pilot_resolve_destruction` outcome `"ICU"`) with `overkill_ratio >= 0.15` or witnesses a `wingman_id` KIA in the same sortie, they roll vs. `resolve` (`chance = clamp(65 - resolve * 0.5, 10, 50)%`) to acquire a `combat_trauma_mode`:
     - `SHELL_SHOCK`: `-10 Gunnery`, `-10 Resolve` until treated.
     - `HYPER_VIGILANCE`: `+10 Reflex`, `+15 Fatigue` per sortie.
     - `PHANTOM_PAIN`: `-1 AP` on Turn 1.
   - **HQ Medbay Treatment Options (`obj_HQTerminal` Pilot/Medbay Panel):**
     - **Neuro-Counseling & Rest (`8,000 Cr`, `2` turns):** Removes trauma cleanly, `+10 Morale`.
     - **Cybernetic Neural Splice (`28,000 Cr`, requires `pilot_suite_tier >= 3` or Zaibatsu standing `>= 20`):** Immediately purges trauma and permanently converts it to trait `CYBER_REFLEX_SPLICE` (`+8 Gunnery`, `-15 Max Will`, `-10%` future KIA survival roll).

#### B. Concrete GML / JSON Struct Schemas
```gml
// Added to obj_BattleManager/Create_0.gml
grid_cover_hp = array_create(grid_cols); // Parallel 2D array: 0, 100 (Light), 220 (Heavy)
grid_hazard_timers = array_create(grid_cols); // [NEW] Decay turns for temporary ECM_CHAFE_CLOUD (hazard == 4)

// Added per unit struct in obj_BattleManager
ew_lock_stacks: 0,               // 0..2 hostile sensor painting stacks

// Pilot schema extension (obj_NemesisManager & facilities.roster_pilots)
combat_trauma_mode: "",          // "" | "SHELL_SHOCK" | "HYPER_VIGILANCE" | "PHANTOM_PAIN"
trauma_rehab_turns: 0,
has_cyber_splice: false
```

#### C. Narrative Flavor Hooks (JSON-Ready Strings)
```json
{
  "pass_l_medbay": {
    "trauma_acquired": "Medbay Chief: 'Telemetry shows severe synaptic recoil after the cockpit breach—pilot's hands won't stop shaking on the stick.'",
    "counseling_done": "Medbay Chief: 'Two cycles off the launch catapult did the trick. Flight clearance restored.'",
    "cyber_splice": "Zaibatsu Bio-Tech: 'Cortical shunt online. Fear responses dampened by 82%. They'll fly faster than human nerves allow—just don't let them flatline.'"
  }
}
```

#### D. Technical, Visual & Audio Brief
- **GML Objects/Scripts:**
  - `objects/obj_BattleManager/Create_0.gml` & `Draw_0.gml`: Add `grid_cover_hp`, `grid_hazard_timers`, `apply_ew_ping()`, `damage_tile_cover()`, and render amber target-lock brackets + cyan/silver drifting chaff dots on `grid_hazards == 4`.
  - `scripts/scr_nemesis_system/scr_nemesis_system.gml`: Trauma roll in `scr_pilot_resolve_destruction()`.
  - `objects/obj_GameManager/Create_0.gml`: `treat_pilot_trauma(_pilot_idx, _mode)` (`"COUNSEL"` | `"CYBER_SPLICE"`).
  - `objects/obj_HQTerminal/Draw_64.gml`: `[COUNSEL 8k]` and `[CYBER SPLICE 28k]` buttons on injured/traumatized pilots in Medbay/Pilots tab.
- **Visual/Audio (Zero-Image / Future Hooks):** Pure GML pulsing diamond lock-on reticle on painted units; `snd_alarm_critical` / `snd_ui_hover` radar ping SFX.

#### E. Verifiable Acceptance Criteria
- **Gameplay/Runtime:**
  1. `ew_lock_stacks == 2` adds `+30%` accuracy, `+20%` crit, and negates `DEBRIS` `+15%` evasion; `grid_hazards == 4` expires cleanly after 2 turns.
  2. Cumulative blast damage `>= 220` degrades Heavy Cover (`2`) -> Light (`1`) -> Crater (`0` cover + `grid_hazards == 2`).
  3. Both Medbay treatment paths clear `combat_trauma_mode` and persist across `scr_save_game` / `scr_load_game`.
- **Python QA Invariants:** Passes all 8 suites with zero undeclared `_local` vars and zero unbalanced braces.

---

### PASS M (`P0`) — Multi-Polar Endgame Escalation, Peace Summits & Post-War Reconstruction
* **Pillar:** Pillar 3 — Endgame & Replayability
* **Target Milestone:** `W2-M2`
* **Dependencies on Beta Systems:** `obj_GameManager.evaluate_campaign_victory()`, `obj_GameManager.pending_sector_defense`, `obj_FactionManager.war_demographics`, `obj_FactionManager.diplomatic_relations`, `obj_FactionManager.pending_peace_settlement`, `obj_HQTerminal.campaign_endless_mode`.

#### A. Core Gameplay Mechanics & Explicit Balancing Formulas
1. **Multi-Polar Counter-Hegemony Bloc (Mid-to-Late Act Escalation):**
   - Prevents late-game snowballing from becoming trivial once `obj_FactionManager.territory_control.pmc_pct >= 38%` OR `factions_replaced >= 2`.
   - Remaining non-allied superpowers (`standing < 25` and `!capitulated`) accumulate `bloc_cohesion` (`0..100`, `+10/turn` when `obj_FactionManager.territory_control.pmc_pct >= 38%`).
   - **Thresholds:**
     - `bloc_cohesion >= 50`: Bloc members pool R&D (`obj_GameManager.reverse_engineering_progress` gains `+2.0%/turn` bonus).
     - `bloc_cohesion >= 80`: Launches synchronized **Dual-Theater Counter-Offensive** (queues `obj_GameManager.pending_sector_defense` + boosts hostile sector `defense_rating` by `+10`) and unlocks the **Sol Peace & Partition Conference** modal if `obj_FactionManager.pmc_war_contribution >= 50%`.
2. **Sol Peace & Partition Conference (Interactive Geopolitical Climax):**
   - Expands `pending_peace_settlement` into a multi-faction summit with 3 binding resolutions:
     - `SOL_CHARTER_FEDERATION`: Freezes superpower-vs-PMC wars for `8` turns, awards `+25` standing with Bloc signers, locks `obj_FactionManager.territory_control.pmc_pct` gains to peaceful annexations only.
     - `PARTITION_TREATY`: Redraws `3` frontline sectors into PMC control (`+3` sectors, `-35` standing with losing powers, `+15` `bloc_cohesion`).
     - `TOTAL_LIQUIDATION`: Rejects peace (`+15` Pilot `resolve`, `2.0x` sortie salvage, immediate Era-4 elite counter-attacks).
3. **True Post-Victory Endless Loop (`campaign_endless_mode == true`):**
   - Replaces the current passive post-victory Sandbox with **Victory-Path-Specific Endless Contracts** in `command_feed`:
     - **`WARLORD` Post-War Reconstruction:** Rebel Insurgency cells spawn in outer sectors (`defense_rating 75`, Era-4 elites); pacifying awards `220,000 Cr` + `4` rare `alloy_cost` ingots for frontier rebuilding.
     - **`MONOPOLIST` Antitrust & Nationalization Defense:** Client superpowers attempt forced nationalization every `6` turns (`-1` royalty tier unless settled via `120,000 Cr` lobbying or won in corporate proxy trial).
     - **`ARCHEOTECH` / `CRISIS_SAVIOR` Deep-Void Anomalies:** Spawns repeatable **Ouroboros Remnant** boss sorties (`boss_phase` 1–3) dropping Tier-5 `periodic_table_materials` dopants (`Os`, `Ir`, `He-3`, `Nd`).

#### B. Concrete GML / JSON Struct Schemas
```gml
// Added to obj_FactionManager/Create_0.gml
counter_hegemony_bloc = {
    active: false,
    cohesion: 0,                  // 0..100
    member_factions: [],          // e.g., ["faction_a", "faction_d"]
    peace_truce_turns_left: 0,
    summit_resolved: false
};

// Added to obj_GameManager/Create_0.gml
post_victory_contract_mode = "";  // "" | "RECONSTRUCTION" | "ANTITRUST_DEFENSE" | "VOID_ANOMALY"
```

#### C. Narrative Flavor Hooks (JSON-Ready Strings)
```json
{
  "pass_m_summit": {
    "bloc_formed": "INTEL FLASH: Terran and Zaibatsu high commands have signed an emergency non-aggression pact—explicitly naming Iron Ridge PMC as a 'destabilizing hegemon'.",
    "warlord_endless": "Reconstruction Wire: 'The superpowers surrendered, Commander, but Mars Rift insurgents are using stockpiled surplus frames. Keep the peace—for a fee.'",
    "monopolist_endless": "Market Wire: 'Terran antitrust marshals moved to seize our Orbital Assembly Slips. Bribe the committee or demonstrate why nobody audits an armed monopoly.'"
  }
}
```

#### D. Technical, Visual & Audio Brief
- **GML Objects/Scripts:** `obj_FactionManager/Create_0.gml` (`evaluate_counter_hegemony_bloc()`, `resolve_sol_peace_summit()`), `obj_GameManager/Create_0.gml` (wire endless contract generation into `generate_command_card()` when `campaign_victory_claimed && obj_HQTerminal.campaign_endless_mode`), `scripts/scr_save_system.gml` persistence.
- **Visual/Audio (Zero-Image / Future Hooks):** Reuse existing Sol Peace Conference modal layout in `obj_HQTerminal/Draw_64.gml` (`L13270+`) and `bgm_hq_ambience` / `bgm_combat_engage`.

#### E. Verifiable Acceptance Criteria
- **Gameplay/Runtime:**
  1. `counter_hegemony_bloc.active` triggers automatically at `obj_FactionManager.territory_control.pmc_pct >= 38` and boosts rival `reverse_engineering_progress` at `cohesion >= 50`.
  2. `campaign_victory_claimed == true` with `campaign_endless_mode == true` generates path-matched endless contracts in `command_feed`.
  3. All new bloc and endless state fields round-trip cleanly through `scr_save_game()` / `scr_load_game()`.
- **Python QA Invariants:** Passes all 8 suites; preserves `campaign_endless_mode` and `campaign_victory_shown` checks in `test_main_gameplay_loop.py`.

---

### PASS N (`P1`) — New Game+ Foundry Legacy Vault, Dynamic Campaign Mutators & Ironman Scoring
* **Pillar:** Pillar 3 — Endgame & Replayability
* **Target Milestone:** `W2-M3`
* **Dependencies on Beta Systems:** `obj_GameManager.save_hall_of_fame_entry()`, `obj_GameManager.retire_career()`, `obj_GameManager.campaign_difficulty`, `obj_GameManager.certified_blueprints`, `obj_HQTerminal` Title Screen (`NEW CAMPAIGN` & Difficulty Picker).

#### A. Core Gameplay Mechanics & Explicit Balancing Formulas
1. **New Game+ Foundry Legacy Vault (`legacy_vault.json`):**
   - Whenever `evaluate_campaign_victory()` triggers OR `retire_career()` completes with `total_score >= 4000`, the player unlocks a persistent **Foundry Legacy Seal** written to `legacy_vault.json` (independent of individual save slots).
   - Starting a `NEW CAMPAIGN` when `legacy_vault.json` exists offers a compact **"NG+ LEGACY INHERITANCE"** toggle (choose **1** heirloom):
     - **Ancestral Blueprint:** Imports 1 saved `obj_GameManager.certified_blueprints` entry as an Era-1 `"ANCESTRAL"` prototype scaled to `0.75x` legacy stats until `obj_GameManager.facilities.crucible_tier >= 2` (retaining full `alloy_req` and `net_power` identity).
     - **Veteran Callsign Mentorship:** Starting commander gains `+5` `gunnery`, `+5` `reflex`, and starts with `1` Ace Perk (`"Quick Draw"` or `"Deadeye"`).
     - **Sintered Codex Heirlooms:** Carries over `2` unlocked custom alloy formulas into `obj_BlueprintManager.discovered_alloy_codex` (and re-bridges them into `obj_GameManager.alloy_catalog` just like `scr_save_system.gml`, requiring raw ore mining to cook with zero free ingots).
2. **4 Dynamic Campaign Mutators (Combinable on Title Screen):**
   - Stored in `obj_GameManager.active_mutators[]`:
     - `SCARCITY_PROTOCOL` (`1.35x` Score): `-30%` mining node yields, `+40%` combat salvage payouts, `alloy_cost` becomes primary production gate.
     - `RAPID_ARMS_RACE` (`1.25x` Score): Rival `reverse_engineering_progress` runs at `1.8x` speed (Era II arrives around Turn 8).
     - `LETHAL_COCKPITS` (`1.40x` Score): Lowers `scr_pilot_resolve_destruction()` massive-overkill KIA threshold from `0.30` to `0.15` (`STORY` safety disabled).
     - `SOL_SHUFFLE` (`1.15x` Score): Scrambles initial `territory_database` faction ownership (keeping `space_kepler_haven` as `"pmc"`) and rolls a fresh `roll_playthrough_mass_production_selection()` seed.
3. **Normalized Legacy & Ironman Scoring Formula:**
   - Upgrades `retire_career()` and `save_hall_of_fame_entry()` so Hall of Fame rankings fairly reward Ironman & Mutator runs:
     $$\text{FinalScore} = \left\lfloor \text{BaseScore} \times \text{DiffMult} \times \left(\prod_{m \in \text{Mutators}} \text{Mult}_m\right) \times \text{clamp}\left(1.30 - \frac{\text{current\_turn}}{120.0}, 0.85, 1.30\right) \right\rfloor$$
     Where `DiffMult` = `0.75` (`STORY`), `1.00` (`STANDARD`), `1.50` (`IRONMAN`).

#### B. Concrete GML / JSON Struct Schemas
```json
// Persistent file: legacy_vault.json (appended on Victory or Rank B+ Retirement)
{
  "version": "1.0.0",
  "victories_count": 1,
  "unlocked_paths": ["WARLORD"],
  "heirloom_blueprints": [
    {
      "name": "Aegis Mk-II [LEGACY]",
      "weight_class": "MEDIUM MAINSTAY",
      "grade": "A",
      "alloy_id": "alloy_vanguard_comp",
      "alloy_req": 3,
      "armor_rating": 920,
      "net_power": 14,
      "cost_cr": 65000,
      "heat_dispersion": 32.0
    }
  ],
  "heirloom_alloys": [],
  "best_ironman_score": 14820
}
```
```gml
// Added to obj_GameManager/Create_0.gml
active_mutators = [];            // Array of strings: ["SCARCITY_PROTOCOL", ...]
ng_plus_heirloom_type = "NONE";  // "NONE" | "BLUEPRINT" | "MENTOR" | "ALLOY"
```

#### C. Narrative Flavor Hooks (JSON-Ready Strings)
```json
{
  "pass_n_legacy": {
    "vault_loaded": "HEPHAESTUS FORGE OS: 'Residual black-box schematics recovered from prior timeline sector. Ancestral hull tolerances locked at 75% pending Crucible recalibration.'",
    "scarcity_protocol": "LOGISTICS ADVISORY: 'Deep-belt ore veins depleted across inner Sol. Recover intact scrap from battlefields or watch the assembly bays go cold.'"
  }
}
```

#### D. Technical, Visual & Audio Brief
- **GML Objects/Scripts:**
  - `objects/obj_GameManager/Create_0.gml`: Add `load_legacy_vault()`, `save_legacy_vault()`, `apply_campaign_mutators()`, and update `retire_career()` + `save_hall_of_fame_entry()`. Note: `save_legacy_vault()` / `load_legacy_vault()` read/write `heirloom_alloys` directly from/to `obj_BlueprintManager.discovered_alloy_codex` (bridging custom entries into `obj_GameManager.alloy_catalog`).
  - `objects/obj_HQTerminal/Draw_64.gml`: Add compact 4-checkbox Mutator strip & 1-click Legacy Heirloom selector onto the Title Screen New Campaign card (no extra modal required).
  - `scripts/scr_save_system/scr_save_system.gml`: Persist `active_mutators` and `ng_plus_heirloom_type`.
- **Visual/Audio (Zero-Image / Future Hooks):** Pure GML gold/crimson `[NG+]` & `[IRONMAN]` badges on Hall of Fame rows; `snd_discovery_fanfare` on Legacy Seal unlock.

#### E. Verifiable Acceptance Criteria
- **Gameplay/Runtime:**
  1. Victory writes `legacy_vault.json` safely inside `try/catch` with `if (_fw != -1)` guard.
  2. Importing `"BLUEPRINT"` heirloom scales stats by `0.75x` in Era 1 and unlocks full `1.0x` at `obj_GameManager.facilities.crucible_tier >= 2`; importing `"ALLOY"` populates `obj_BlueprintManager.discovered_alloy_codex` and `obj_GameManager.alloy_catalog`.
  3. `SOL_SHUFFLE` preserves `space_kepler_haven == "pmc"` while redistributing non-PMC sectors.
  4. `retire_career()` calculates `FinalScore` with `DiffMult` (`0.75`/`1.00`/`1.50`) and mutator multipliers accurately.
- **Python QA Invariants:** Passes all 8 suites; `test_release_readiness.py` confirms zero hardcoded absolute paths and valid JSON I/O safety.

---

## 4. Cross-Cutting Engineering & QA Checklist for All Wave 2 Passes

Before any Wave 2 pass is merged to `master`:
1. **File I/O Safety:** Every `file_text_open_*` and `buffer_load` (including `legacy_vault.json`) must check `!= -1` and wrap JSON parsing in `try/catch`.
2. **Save/Load Backward Compatibility:** `scr_save_system.gml` must initialize missing Wave 2 fields with safe defaults (`variable_struct_exists` / `??`) so Beta `1.0` saves load with zero errors.
3. **Zero-Image & Sprite Integrity:** Pure GML primitives (`scr_draw_snes_panel`, `draw_line_width`, `draw_circle`) handle all UI/FX first; any optional future pixel assets must follow `docs/67_master_visual_godprint_mechs_and_characters.md` (`160×160` sprites, `200×200` portraits, `1px` `#141822` outline).
4. **8-Suite QA Gate:** Every pass must add targeted regression assertions to `tools/test_main_gameplay_loop.py` / `tools/test_release_readiness.py` and achieve `0` errors across all 8 Python QA suites.
