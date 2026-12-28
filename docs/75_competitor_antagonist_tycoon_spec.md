# Document 75: Railroad Tycoon Competitor AI Antagonist System -- Production Engineering & `[Machine-A]` GML Implementation Spec

**Version:** 1.0.0  
**Target Workspace:** `MechMakerConcept: Iron Vanguard`  
**Authored By:** `[Machine-C]` (System Architecture, Headless Balance Sims & Narrative Data Lane)  
**Target Implementer:** `[Machine-A]` (GML Gameplay, UI, Combat & Proton QA Lane)  
**Companion Deliverables:**
- Headless Simulation: `tools/sim_competitor_ai.py`
- Lore & Comms Tables: `datafiles/competitor_ai_lore.json`, `datafiles/narrative_events.json` (`narrative_events.json` mirror)
- Backlog Tickets: `docs/73_autonomous_polish_backlog.md` (`A-029..A-033`, `C-005`)

---

## 0. Executive Overview & Non-Negotiable Architecture Rules

This specification upgrades the 4 rival megacorporations (`corp_vhi`, `corp_aod`, `corp_rust`, `corp_hats`) from passive stock tickers into active, Railroad Tycoon-style strategic antagonists competing against both the player's PMC and each other across Sol System mining deposits, faction tenders, industrial espionage, and capital markets.

### 0.1 High-Level Per-Turn Loop Diagram

```text
  [obj_GameManager.end_turn()]
       |
       +--> 1. Normalize / Assert 100% Zero-Sum Sol Market Share Pool
       +--> 2. Tick Player & Corp Espionage Timers (setbacks, freezes, market_edge_vs)
       +--> 3. Advance nodes[] Extraction (player ACTIVE_MINING + corp CORP_CONTROLLED)
       +--> 4. Compute Resource Scarcity & Denial Surcharges (Tungsten/Tritium/Silica/Flux)
       +--> 5. Run evaluate_rival_corporations_turn() [Pillar 1]
       |         |
       |         +-- For each active corp (!is_eliminated):
       |               a. Compute alpha_player(turn, difficulty)
       |               b. Score 5 stances across eligible targets (corps + player):
       |                    [CLAIM_NODE | UNDERCUT_TENDER | STEAL_TECH | ROLLOUT_MS | SABOTAGE_RIVAL]
       |               c. Pick highest-utility valid stance (with diversity/cooldown guard)
       |               d. Resolve stance -> update nodes[], market_share_pct, RE %, leaks, cash_cr
       |
       +--> 6. Recalculate Share Prices (era_mult * share_mult * scandal_mult * node_distress_mult)
       +--> 7. Check Path A (51%/100% Hostile Takeover) & Path B (Nodes=0 + HQ Strike -> Destroyed)
       +--> 8. Run evaluate_corporate_espionage_turn() in obj_NemesisManager (mapped faction_a..d)
       +--> 9. Evaluate sol_monopoly_achieved & evaluate_campaign_victory() [MONOPOLIST]
```

### 0.2 Hard Invariants (Must Never Break)

1. **Zero-Sum Market Pool (`100%`):** At the end of every turn and every share redistribution, `pmc_market_share_pct + sum(c.market_share_pct for active c)` MUST equal `100` (integers in GML; `<= 1e-6` tolerance in float sims).
2. **`nodes[].status == "ACTIVE_MINING"` Preserved:** Player-operated active mining nodes MUST keep `status == "ACTIVE_MINING"` so `end_turn()`, `deploy_to_node()`, `recall_from_node()`, `obj_NemesisManager`, and `obj_DebugManager` remain 100% compatible. Corporate ownership uses a separate `owner_id` field (`"unclaimed" | "player" | "corp_vhi" | "corp_aod" | "corp_rust" | "corp_hats"`).
3. **Non-Destructive 3-Way Espionage:** Tech/alloy theft NEVER deletes `certified_blueprints[]` or `alloy_catalog` entries from the victim. It grants a leaked copy + temporary R&D/royalty setback + temporary `market_edge_vs` bonus.
4. **Unified Elimination Gate (`!(is_acquired || is_destroyed)`):** Both Path A (`is_acquired = true`) and Path B (`is_destroyed = true`) set `is_eliminated = true` on both `rival_corporations.<cid>` and `competitor_catalog.<cid>`. Every trading, dividend, espionage, sabotage, AI turn, UI, and victory check MUST gate on `!is_eliminated`.
5. **No Instant Hostile-Buyout Game-Over for Player:** Rivals can apply tender undercuts, scarcity surcharges, market-share erosion down to a `5%` floor, and HQ/node raids, but can NEVER buy out Iron Ridge PMC or force an instant economic game-over.
6. **Backward-Compatible Existing Tests:** Existing `test_competitor_rd_timeline_and_events.py`, `test_corporate_stock_and_faction_support.py`, `test_goal_e_exhaustive.py`, `test_main_gameplay_loop.py`, and `test_release_readiness.py` assertions MUST continue to pass.

---

## 1. Grounded Baseline Inventory & Normalization

### 1.1 The 4 Rival Megacorporations (`objects/obj_GameManager/Create_0.gml:1901-1983`)

| Corp ID | Name | Ticker | Aligned Faction | Base Share Price | Total Shares | HQ Location | Normalized Start Share (100% Pool) |
|---|---|---|---|---:|---:|---|---:|
| `corp_vhi` | Valkyrie Heavy Industries | `VHI` | `faction_a` (Terran) | `120 Cr` | `100,000` | Geneva Orbital Ring (Earth) | `32%` (raw baseline `34%`) |
| `corp_aod` | Astraea Orbital Dynamics | `AOD` | `faction_b` (Colonies) | `135 Cr` | `100,000` | Galileo Aerospace Hub (Ganymede) | `27%` (raw baseline `28%`) |
| `corp_rust` | Rustworks Salvage Cartel | `RUST` | `faction_c` (Syndicates) | `45 Cr` | `100,000` | Asteroid 433 Eros / Rust-Pike | `17%` (raw baseline `18%`) |
| `corp_hats` | Hyperion Advanced Tactical Systems | `HATS` | `faction_d` (Zaibatsu) | `95 Cr` | `100,000` | Neo-Tokyo Orbital Silo (Mars) | `19%` (raw baseline `20%`) |
| `pmc` | Iron Ridge Dynamics (Player) | `PMC` | Independent | N/A | N/A | USN-X Hephaestus | `5%` |

*Normalization Note:* In baseline `obj_GameManager/Create_0.gml:1907-1982`, raw shares sum to `34 + 28 + 18 + 20 + 5 = 105%`. On initialization (and inside `ensure_rival_tycoon_state()` for legacy saves where sum != `100`), normalize the 4 rival shares proportionally around `100 - pmc_market_share_pct` (`32 + 27 + 17 + 19 + 5 = 100%`).

### 1.2 Baseline GML Integration Seams

| Subsystem | Existing File & Lines | Current Gap / Defect | Required Upgrade |
|---|---|---|---|
| Corp state & exchange | `obj_GameManager/Create_0.gml:1901-2152` | No AI turn loop; only checks `is_acquired`; raw share sum `105%` | Add AI fields, `evaluate_rival_corporations_turn()`, `is_destroyed`/`is_eliminated`, distress multiplier |
| Sabotage & Flagship | `obj_GameManager/Create_0.gml:5100-5205` | `launch_corporate_sabotage` lacks `!is_eliminated` check; `turn_count` bug at `L5171` (`A-025`) | Gate on `!is_eliminated`; add Counter-Espionage Raid & HQ Strike triggers |
| Mining `nodes[]` | `obj_GameManager/Create_0.gml:2455-2507, 4392-4444, 4878-4920` | 20 nodes have no `owner_id`, `node_hp`, `garrison_cr`, or corp mining | Add `owner_id`, `"CORP_CONTROLLED"`, `"DESTROYED"`, scarcity surcharges, node combat |
| Victory & Endgame | `obj_GameManager/Create_0.gml:3637-3665` | `MONOPOLIST` checks `player_equity_pct >= 51.0` only | Count `(player_equity_pct >= 51.0 || is_eliminated)` and allow `sol_monopoly_achieved` via mixed A+B |
| Nemesis Espionage | `obj_NemesisManager/Create_0.gml:282-417` | Queries `mass_production_contracts` with `faction_terran` instead of `faction_a`; checks `is_acquired` only | Map `faction_terran..zaibatsu` -> `faction_a..d`; gate on `!(is_acquired || is_destroyed)` |
| UI Rendering | `obj_HQTerminal/Draw_64.gml:9380-9625` | Only renders `[100% OWNED SUBSIDIARY]` vs active card | Render `[LIQUIDATED // HQ DESTROYED]`, stance telemetry, leak alerts, scarcity & HQ Strike CTA |
| Save/Load | `scripts/scr_save_system/scr_save_system.gml` | Does NOT persist `rival_corporations`, `pmc_market_share_pct`, `sol_monopoly_achieved`, or player espionage fields! | Persist all rival tycoon & player espionage fields with safe defaults for legacy saves |

---

## 2. Pillar 1: Per-Turn Corporate AI Decision Loop & 5 Stances (`A-029`)

### 2.1 Extended `rival_corporations.<corp_id>` Schema

In `obj_GameManager/Create_0.gml`, `ensure_rival_tycoon_state()` initializes these extension fields on each struct in `rival_corporations` if missing (so both new campaigns and loaded legacy saves migrate cleanly):

```gml
// Extension fields attached to each rival_corporations.<corp_id> struct
{
    // Existing fields preserved:
    // id, name, ticker, alignment, market_share_pct, hostility_pct, specialty,
    // flagship_chassis, ceo, hq_location, base_share_price, share_price_cr,
    // total_shares, player_shares, player_equity_pct, dividend_per_turn,
    // is_acquired, controlling_interest

    aligned_faction_id: "faction_a", // faction_a..d
    cash_cr: 420000,                 // VHI=420000, AOD=380000, RUST=220000, HATS=350000
    mineral_stock: { tungsten: 10, tritium: 6, silica: 12, flux: 4 },
    controlled_node_ids: [],         // array of node ids currently held by this corp
    starting_node_count: 2,          // baseline peak nodes for Path B collapse threshold
    hq_hp: 1200,                     // VHI=1400, AOD=1200, RUST=1000, HATS=1200
    hq_max_hp: 1200,
    hq_defense_rating: 75,           // VHI=82, AOD=76, RUST=64, HATS=78 (reducible via node loss/sabotage)
    corp_security_tier: 2,           // 1..4 counter-intel rating used in 3-way espionage defense
    is_destroyed: false,
    is_eliminated: false,            // invariant: is_acquired || is_destroyed
    elimination_path: "",            // "" | "ECONOMIC_TAKEOVER" | "MILITARY_DESTRUCTION"
    last_stance: "",                 // last executed stance string
    stance_history: [],              // bounded last 10 stances for telemetry & diversity
    undercut_active_turns: 0,
    undercut_target_id: "",
    royalty_setback_turns: 0,        // while > 0, corp cash income & share momentum suffer -20%
    rd_freeze_turns: 0,              // while > 0, reverse_engineering_progress gain pauses
    stolen_blueprints: [],           // array of { blueprint_id, source_id, turn_acquired }
    leaked_alloys: [],               // array of { alloy_id, trait, source_id, turn_acquired }
    owned_blueprints: [],            // corp active specs (never deleted on theft)
    owned_alloys: [],                // corp proprietary alloy specs (never deleted on theft)
    market_edge_vs: {},              // struct: { target_id: { bonus_pts: 8, turns_left: 4 } }
    hostility_matrix: {              // directional tension 0..100 toward player & other corps
        player: 15,
        corp_vhi: 15,
        corp_aod: 25,
        corp_rust: 30,
        corp_hats: 20
    }
}
```

### 2.2 Corporate Personalities & Initial Resource Seeding

Each megacorp has distinct strategic weights (`personality_bias`) and starting `cash_cr` / `hq_max_hp` / `corp_security_tier`:

| Corp ID | Primary Archetype | `cash_cr` | `hq_max_hp` | `hq_defense` | `security_tier` | Stance Utility Biases |
|---|---|---:|---:|---:|---:|---|
| `corp_vhi` | Industrial Heavyweight | `420,000` | `1,400` | `82` | `2` | `CLAIM_NODE +18`, `ROLLOUT_MS +16`, `UNDERCUT_TENDER +8`, `STEAL_TECH +0`, `SABOTAGE_RIVAL +2` |
| `corp_aod` | High-Tech Beam Innovator | `380,000` | `1,200` | `76` | `3` | `STEAL_TECH +16`, `ROLLOUT_MS +18`, `CLAIM_NODE +8`, `UNDERCUT_TENDER +6`, `SABOTAGE_RIVAL +4` |
| `corp_rust` | Opportunist Raider Cartel | `220,000` | `1,000` | `64` | `1` | `SABOTAGE_RIVAL +20`, `CLAIM_NODE +14`, `UNDERCUT_TENDER +10`, `STEAL_TECH +8`, `ROLLOUT_MS +4` |
| `corp_hats` | Cybernetic Market Shark | `350,000` | `1,200` | `78` | `4` | `STEAL_TECH +18`, `UNDERCUT_TENDER +18`, `SABOTAGE_RIVAL +8`, `ROLLOUT_MS +8`, `CLAIM_NODE +2` |

### 2.3 Difficulty-Scaled Player-Targeting Ramp `alpha_player(t, D)`

To prevent frustrating Turn 1-8 dogpiles on `STORY` and `STANDARD` while scaling up mid/late-game and `IRONMAN` pressure, every utility score targeting `"player"` is multiplied by `alpha_player(t, D)`, and early turns grant a rival-vs-rival skirmish bias:

```text
STORY:
  alpha_player(t) = clamp(0.20 + 0.018 * (t - 1) + 0.15 * I[pmc_market_share_pct >= 25], 0.20, 0.75)
  early_rival_boost(t) = (t <= 8) ? +20 : 0

STANDARD:
  alpha_player(t) = clamp(0.40 + 0.022 * (t - 1) + 0.20 * I[pmc_market_share_pct >= 20], 0.40, 1.05)
  early_rival_boost(t) = (t <= 8) ? +10 : 0

IRONMAN:
  alpha_player(t) = clamp(0.65 + 0.025 * (t - 1) + 0.25 * I[pmc_market_share_pct >= 15], 0.65, 1.35)
  early_rival_boost(t) = 0
```

Sample values across Turn 1 -> Turn 30 (with typical PMC share growth):
- `STORY`: `T1 = 0.20`, `T8 = 0.326`, `T15 = 0.452..0.602`, `T30 = 0.75`
- `STANDARD`: `T1 = 0.40`, `T8 = 0.554`, `T15 = 0.708..0.908`, `T30 = 1.05`
- `IRONMAN`: `T1 = 0.65`, `T8 = 0.825`, `T15 = 1.00..1.25`, `T30 = 1.35`

### 2.4 The 5 Mandatory Stances & Exact Utility Formulas

Each active corp evaluates candidate `(stance, target_id)` pairs every turn. Invalid actions (insufficient `cash_cr`, zero eligible nodes, `reverse_engineering_progress < 100` for `ROLLOUT_MS`, or `controlling_interest == true` veto blocking `"player"` targeting on `STEAL_TECH`/`SABOTAGE_RIVAL`) are filtered out before scoring.

1. **`CLAIM_NODE` (Cost: `35,000 Cr` unclaimed, `55,000 Cr` contested)**
   - *Goal:* Secure `UNCLAIMED` or weakly defended `nodes[]` yielding the corp's scarcest mineral (`Tungsten`, `Tritium`, `Silica`, or `Flux`).
   - *Formula:*
     ```text
     scarce_bonus = 24 if node_resource is corp's lowest mineral_stock (< 8) else 10
     contested_penalty = 0 if node.owner_id == "unclaimed" else (12 + 0.10 * node.garrison_cr)
     base_score = 32 + scarce_bonus + 4 * node.yield_rate_primary - contested_penalty + personality_bias["CLAIM_NODE"]
     If target_owner == "player": score = base_score * alpha_player
     Else if target_owner in active_corps: score = base_score + early_rival_boost
     ```
   - *Effect:* If `UNCLAIMED`, corp claims node immediately (`owner_id = corp_id`, `status = "CORP_CONTROLLED"`, `garrison_cr = 120`, `node_hp = 100`). If contested (`CORP_CONTROLLED` or `ACTIVE_MINING`), initiates garrison clash; attacker wins if `corp_attack_power >= node_defense_power` (see Section 3.3).

2. **`UNDERCUT_TENDER` (Cost: `18,000 Cr` margin subsidy)**
   - *Goal:* Dump mobile suits / alloy contracts below cost in an aligned faction market (`faction_a..d`) to steal market share from the top rival or `"player"`.
   - *Formula:*
     ```text
     share_gap = max(0, target.market_share_pct - corp.market_share_pct)
     contract_pressure = 18 if (target == "player" and aligned_faction.replaced) else 0
     base_score = 26 + 0.9 * target.market_share_pct + 0.6 * share_gap + contract_pressure + personality_bias["UNDERCUT_TENDER"]
     If target == "player": score = base_score * alpha_player
     Else: score = base_score + early_rival_boost
     ```
   - *Effect:* Transfers `delta_share = clamp(round(1 + 0.04 * target.market_share_pct), 1, 3)` (if target is `"player"`, respects the `5%` PMC floor: `delta_share = min(delta_share, max(0, pmc_market_share_pct - 5))`). Sets `undercut_active_turns = 2`, `undercut_target_id = target_id`. Applies temporary `-8%` volatility drag on both firms' `scandal_mult` for 1 turn (representing price-war margin compression).

3. **`STEAL_TECH` (Cost: `30,000 Cr` covert ops budget)**
   - *Goal:* Steal a blueprint copy and/or alloy formula from a victim with higher tech progress, `certified_blueprints[]`, or proprietary alloys.
   - *Formula:*
     ```text
     tech_delta = max(0, victim_tech_score - corp_tech_score)
     edge_bonus = 14 if victim has alloy or blueprint not yet copied by corp else 0
     base_score = 24 + 0.5 * tech_delta + edge_bonus + personality_bias["STEAL_TECH"]
     If victim == "player": score = base_score * alpha_player
     Else: score = base_score + early_rival_boost
     ```
   - *Effect:* Runs the Pillar 3 3-Way Espionage resolution (`calc_espionage_success_prob`).

4. **`ROLLOUT_MS` (Cost: `60,000 Cr` + `8 Tungsten` + `6 Silica` in `mineral_stock`)**
   - *Precondition:* `(reverse_engineering_progress[corp_id] >= 100.0)` OR `(timeline_era > corp.last_rollout_era && array_length(corp.controlled_node_ids) >= 1)`.
   - *Formula:*
     ```text
     readiness = 40 if (reverse_engineering_progress[corp_id] >= 100.0) else 26
     base_score = readiness + 12 * (timeline_era - corp.last_rollout_era) + personality_bias["ROLLOUT_MS"]
     ```
   - *Effect:* Deploys `competitor_catalog[corp_id].active_line_chassis`, increments `corp.last_rollout_era = timeline_era`, upgrades garrison CR (`+40`) on controlled `nodes[]`, shifts `+3` market share points (up to `+5` if Era >= 3) taken proportionally from the highest non-eliminated competitors (respecting `5%` PMC floor), and grants `+1` turn momentum bonus (`+15%` share price boost).

5. **`SABOTAGE_RIVAL` (Cost: `45,000 Cr` black-ops budget)**
   - *Precondition:* `target.hostility >= 30` or `target` controls `>= 1` active node or `target` is leading in market share.
   - *Formula:*
     ```text
     threat_factor = 0.5 * target_hostility + (12 if array_length(target_nodes) > 0 else 0)
     base_score = 22 + threat_factor + personality_bias["SABOTAGE_RIVAL"]
     If target == "player": score = base_score * alpha_player
     Else: score = base_score + early_rival_boost
     ```
   - *Effect:* Hits target's highest-yield node (`-25` to `-40` `node_hp`, suspends 1 turn extraction) or delays R&D (`-10%` `reverse_engineering_progress` on rival / `rd_freeze_turns = 1` on victim). Has a `35%` exposure probability (`+12` hostility and `-8%` `scandal_mult` on saboteur if caught).

### 2.5 Diversity Guard & Income Loop

- **Passive Corporate Income (Start of Corp Turn):**
  `corp.cash_cr += 18000 + (corp.market_share_pct * 1100) + (array_length(corp.controlled_node_ids) * 9000)` multiplied by `(corp.royalty_setback_turns > 0 ? 0.80 : 1.0)`.
- **Stance Repeat Penalty:** If `stance == corp.last_stance`, apply `-18` utility penalty so corps cycle organically across all 5 stances instead of spamming one action every turn.
- **51% Board Veto Guard:** If `corp.player_equity_pct >= 51.0` (`controlling_interest == true`), the player's board seats block `STEAL_TECH` and `SABOTAGE_RIVAL` from targeting `"player"` (`score = -999`), forcing that corp to target rival corporations or `CLAIM_NODE`/`ROLLOUT_MS` instead.

---

## 3. Pillar 2: `nodes[]` Solar Mining Race & Resource Denial (`A-030`)

### 3.1 Canonical Resource Group Mapping (All 20 `nodes[]`)

The 4 core nodes (`obj_GameManager/Create_0.gml:2455-2507`) plus the 16 planetary nodes (`datafiles/solar_mining_nodes.json`) form the 20-node Solar Mining Network. Every node maps to one primary resource group (`Tungsten`, `Tritium`, `Silica`, `Flux`):

| Resource Group | Raw Material IDs Covered | Mapped Core Nodes (4) | Mapped Bundled Nodes (`solar_mining_nodes.json`, 16) |
|---|---|---|---|
| **Tungsten** | `mat_tungsten`, `mat_074_w`, `mat_026_fe`, `mat_024_cr`, `mat_025_mn` | `node_asteroid_c14` | `node_earth_baikal`, `node_earth_marianas`, `node_ast_vesta`, `node_ast_psyche`, `node_jov_callisto_foundry`, `node_mars_olympus` |
| **Tritium** | `mat_tritium`, `mat_002_he`, `mat_001_h` | `node_gas_giant` | `node_luna_shackleton`, `node_jov_europa_vent`, `node_sat_rings_ice` |
| **Silica** | `mat_silica_carb`, `mat_014_si`, `mat_006_c`, `mat_029_cu` | `node_moon_io4` | `node_mars_marineris`, `node_phobos_depot`, `node_sat_titan_kraken` |
| **Flux** | `mat_syn_flux`, `mat_039_y`, `mat_060_nd`, `mat_072_hf`, `mat_011_na`, `mat_114_fl` | `node_shipyard_omega` | `node_luna_oceanus`, `node_ast_ceres`, `node_jov_io_caldera`, `node_kuiper_sedna` |

### 3.2 Separation of `owner_id` and `status` (Strict Backward Compatibility)

Every node struct in `obj_GameManager.nodes[]` adds:

```gml
{
    // Existing fields preserved: id, name, primary_yield, secondary_yield,
    // yield_rate_primary, yield_rate_secondary, threat_level_pct,
    // current_storage, assigned_mech_id, assigned_pilot_name, status

    resource_group: "Tungsten",    // "Tungsten" | "Tritium" | "Silica" | "Flux"
    owner_id: "unclaimed",         // "unclaimed" | "player" | "corp_vhi" | "corp_aod" | "corp_rust" | "corp_hats"
    node_hp: 100,
    node_max_hp: 100,
    fortification_tier: 0,         // 0..3
    garrison_cr: 80,               // defensive combat rating for contested capture/raids
    contested_turns: 0
}
```

**State Transition Table:**

| Event | `owner_id` | `status` | Notes |
|---|---|---|---|
| Boot (`node_asteroid_c14`) | `"player"` | `"ACTIVE_MINING"` | Preserves starter extraction on Turn 1 |
| Boot (other 19 nodes) | `"unclaimed"` | `"UNCLAIMED"` | Open for player or corp claiming |
| Player `deploy_to_node()` | `"player"` | `"ACTIVE_MINING"` | Never rename `"ACTIVE_MINING"` |
| Player `recall_from_node()` | `"unclaimed"` | `"UNCLAIMED"` | Resets `assigned_mech_id = "Unassigned"` |
| Corp `CLAIM_NODE` success | `<corp_id>` | `"CORP_CONTROLLED"` | Extracts minerals into `corp.mineral_stock` |
| Player Assault / Capture (`claim_mode = CAPTURE`) | `"player"` | `"ACTIVE_MINING"` (if mech assigned) or `"UNCLAIMED"` | Transfers claim & clears corp control |
| Node Destroyed (`node_hp <= 0`) | `"unclaimed"` | `"DESTROYED"` | Extraction halted for 6 turns or until rebuilt |

*Initial Seed Allocation (Turn 1):* To give the Solar System immediate corporate footprints without stealing `node_asteroid_c14`, each of the 4 megacorps starts owning 1 territorial node aligned with its home sphere (`corp_vhi` -> `node_earth_baikal`, `corp_aod` -> `node_luna_shackleton`, `corp_rust` -> `node_mars_marineris`, `corp_hats` -> `node_jov_callisto_foundry`), leaving `15` nodes `UNCLAIMED` and `1` (`node_asteroid_c14`) `ACTIVE_MINING` for the player.

### 3.3 Contested Capture & Garrison Clash Rules

When a corp executes `CLAIM_NODE` on a node owned by another corp or the player, or when the player attacks a `CORP_CONTROLLED` node:
- **Corp Attack Power:** `corp_attack_power = 110 + (timeline_era * 35) + (reverse_engineering_progress[corp] * 0.45)`.
- **Node Defense Power:** `node_defense_power = node.garrison_cr + (node.fortification_tier * 35) + (node.owner_id == "player" ? 45 : 0)`.
- **Resolution:**
  - If `attacker_power >= defense_power * 1.15`: Clean capture (`owner_id` flips to attacker; if defender was player, assigned mech/pilot safely evacuates to Hangar at `65%` condition, never permadeleted silently).
  - Else if `attacker_power >= defense_power * 0.85`: Contested clash (`node.node_hp -= 35`; if `node.node_hp <= 0`, node transitions to `"DESTROYED"`).
  - Else: Repelled (`attacker` loses `25,000 Cr` and `+10` hostility toward defender).

### 3.4 Resource Denial Scarcity Surcharge Formula & Anti-Softlock Safeguard

At the start of each turn (and whenever node ownership changes), compute scarcity per resource group `R in {Tungsten, Tritium, Silica, Flux}`:

```text
active_R_nodes   = count(nodes where resource_group == R and status != "DESTROYED")
rival_R_nodes    = count(nodes where resource_group == R and status == "CORP_CONTROLLED")
player_R_nodes   = count(nodes where resource_group == R and owner_id == "player" and status == "ACTIVE_MINING")

rival_share_R    = rival_R_nodes / max(1, active_R_nodes)

If (player_R_nodes == 0) AND (rival_share_R >= 0.60):
    raw_surcharge_R = clamp(0.20 + 0.35 * (rival_share_R - 0.60), 0.20, 0.35)
    // Anti-softlock & Flagship counterplay bypass:
    If (flagship.upgrades.mining_tier >= 3):
        surcharge_R = 0.0   // Deep-space siphon refinery breaks corporate cartel
    Else:
        surcharge_R = raw_surcharge_R
Else:
    surcharge_R = 0.0
```

- **Where `surcharge_R` Applies:** Multiplies raw-material market procurement / repair material cost for resource `R` (`Tungsten` -> chassis/armor forging, `Tritium` -> fuel purchases & emergency resupply, `Silica` -> optics/sensors, `Flux` -> crucible advanced alloys).
- **Anti-Softlock Guarantee:** Surcharges are strictly capped at `+35%`, NEVER lock out building a starter/reserve frame, and immediately clear to `0%` once the player captures/activates 1 node of group `R` or reaches Flagship `mining_tier >= 3`.

### 3.5 Node Destruction Effects (Feeds Path B)

When a player sortie or sabotage reduces a `CORP_CONTROLLED` node to `node_hp <= 0`:
1. `node.status = "DESTROYED"`, `node.owner_id = "unclaimed"`, `node.node_hp = 0`.
2. Remove `node.id` from `corp.controlled_node_ids`.
3. Transfer `min(corp.market_share_pct, 2)` percentage points from `corp.market_share_pct` to `pmc_market_share_pct` (100% conserved).
4. Set `corp.hq_defense_rating = max(15, corp.hq_defense_rating - 15)`.
5. Apply `-12%` distress impact via `node_distress_mult` in `calculate_rival_share_price()` (Section 5.1).

---

## 4. Pillar 3: 3-Way Tech Espionage & Counterplay (`A-031`)

### 4.1 3-Way Directional Paths & Scope

Tech espionage supports all three directions and covers **both Blueprints and Alloys**:
1. **`Rival -> Player`:** Executed via `STEAL_TECH` stance or `obj_NemesisManager.evaluate_corporate_espionage_turn()`.
2. **`Player -> Rival`:** Executed from the Stock Exchange / Espionage Desk (`launch_player_espionage(_corp_id, _target_kind)` where `_target_kind` is `"BLUEPRINT"` or `"ALLOY"`, costing `35,000 Cr`).
3. **`Rival <-> Rival`:** Executed when a corp selects `STEAL_TECH` against another active corp.

### 4.2 Player-Side State Fields (`obj_GameManager/Create_0.gml`)

```gml
player_stolen_blueprints    = []; // array of { blueprint_id, name, source_corp_id, turn_acquired }
player_leaked_alloys        = []; // array of { alloy_id, name, trait, source_corp_id, turn_acquired }
player_royalty_setback_turns = 0; // while > 0, alloy_patent_royalties & mass_production royalties * 0.80
player_rd_freeze_turns       = 0; // while > 0, scr_research_advance_turn() pauses slot progress
player_market_edge_vs        = {}; // struct: { corp_id: { bonus_pts: 8, turns_left: 4 } }
```

### 4.3 Exact Success Probability Formula

```text
// Attacker Modifier:
If attacker == "player":
    atk_mod = (flagship.upgrades.sigint_tier * 8) + (flagship.specialization_protocol == "shadow_panopticon" ? 12 : 0)
Else:
    atk_mod = (attacker.corp_security_tier * 4) + (attacker.id == "corp_hats" ? 8 : 0)

// Victim Counter-Intel Defense:
If victim == "player":
    def_mod = (flagship.upgrades.sigint_tier * 10) + (flagship.specialization_protocol == "shadow_panopticon" ? 15 : 0)
Else:
    def_mod = victim.corp_security_tier * 8

success_prob = clamp(0.52 + (atk_mod - def_mod) / 100.0, 0.15, 0.88)
```

### 4.4 Non-Destructive Leak Resolution & Temporary Setback

When `roll < success_prob`:

1. **Determine Leak Payload (`BLUEPRINT` or `ALLOY`):**
   - *Blueprint Leak:* Copy victim's active blueprint (`certified_blueprints[0]` if victim is player, or `competitor_catalog[victim].active_line_chassis` if victim is corp) with suffix `_LEAK` into thief's `stolen_blueprints[]` (or `player_stolen_blueprints[]` for player).
   - *Alloy Leak:* Copy victim's top unlocked/custom alloy (`alloy_catalog` / `discovered_alloy_codex` entry if victim is player, or corp proprietary alloy trait if victim is corp) into thief's `leaked_alloys[]` (or `player_leaked_alloys[]` for player). If thief is player, also credit `+2` alloy sample ingots into `inventory.alloys`.
2. **Thief Gains:**
   - `+14%` `reverse_engineering_progress` (clamped `<= 100%`) if thief is corp; or `+120 rd_points` if thief is player.
   - `thief.market_edge_vs[victim] = { bonus_pts: 8, turns_left: 4 }` (adds `+8` Fly-Off / Tender score edge against `victim` for 4 turns).
3. **Victim Setback (Temporary Only -- ZERO Blueprint/Alloy Deletion):**
   - `victim.royalty_setback_turns = max(victim.royalty_setback_turns, 3)` (`-20%` royalty income while `> 0`).
   - `victim.rd_freeze_turns = max(victim.rd_freeze_turns, 2)` (pauses `scr_research_advance_turn()` for player when `player_rd_freeze_turns > 0`, or halves RE tick and deducts `-12%` clamped `>= 0%` R&D progress on rival corp).
   - **HARD INVARIANT:** `victim.certified_blueprints[]`, `victim.alloy_catalog`, and `victim.owned_blueprints[]` are NEVER deleted or mutated.

When `roll >= success_prob` (Caught / Foiled):
- Thief loses `15,000 Cr` cover expense and gains `+15` hostility with victim; if victim is `"player"`, spawns an espionage intercept / brig prisoner (`add_prisoner()`).

### 4.5 Player Counterplay Actions

1. **SIGINT Sweep / Poaching Counter (`resolve_poaching_offer("sigint_sweep")`):** Already grants `+1,500` shares & `+45,000 Cr` and incarcerates spy.
2. **Brig Interrogation (`interrogate_corporate_secrets()`):** Extracts `+2,000` shares & `+125,000 Cr` (must gate on `!_rc.is_eliminated`).
3. **`launch_corporate_sabotage(_corp_id)`:** Costs `50,000 Cr`, shifts `min(market_share_pct, 4)` to PMC, `+15%` hostility, and clears `corp.market_edge_vs["player"]` if active.
4. **NEW `execute_counter_espionage_raid(_corp_id)` (Counter-Espionage Node/Lab Raid):**
   - *Cost:* `35,000 Cr`.
   - *Effect:* Purges any active `_corp.market_edge_vs["player"]`, imposes `-15%` share-price scandal (`_corp.hostility_pct = min(100, _corp.hostility_pct + 20)` + `scandal_mult` dip), grants `+1,500` insider shares (or `+45,000 Cr` if player already owns `100%`), and reduces `player_rd_freeze_turns` / `player_royalty_setback_turns` by `1`.

### 4.6 Mandatory Fix: `obj_NemesisManager` Faction Key Mapping (`L288-308`)

In `objects/obj_NemesisManager/Create_0.gml:288-291`, `_corps` currently defines `faction: "faction_terran" | "faction_colony" | "faction_syndicate" | "faction_zaibatsu"`, while `L306` looks up `obj_FactionManager.mass_production_contracts` which is keyed by `faction_a | faction_b | faction_c | faction_d`! Because of this mismatch, `_mp_f` at `L306` is ALWAYS `undefined` and replaced contracts never add `+35` corporate tension.

**Required GML Fix (`A-031`):**
- Add `contract_faction: "faction_a" | "faction_b" | "faction_c" | "faction_d"` (or normalize via helper `scr_map_roster_faction_to_id(_f)`) on each entry in `_corps` at `L288-291` and query `_corp.contract_faction` at `L306`.
- Keep `faction_terran/colony/syndicate/zaibatsu` ONLY where chassis/character strings expect it (`L395`), or map cleanly so `test_goal_e_exhaustive.py` passes untouched.
- Update `L297` from `if (is_undefined(_rc) || _rc.is_acquired) continue;` to `if (is_undefined(_rc) || _rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false)) continue;`.

---

## 5. Pillar 4: Market Undercutting, Share Price & Dual Elimination Paths (`A-032`)

### 5.1 Share Price Formula with `node_distress_mult` & `scandal_mult`

Update `calculate_rival_share_price(_corp_id)` (`obj_GameManager/Create_0.gml:1986-2000`):

```gml
if (_rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false)) {
    _rc.share_price_cr = 0;
    _rc.dividend_per_turn = 0;
    return 0;
}
var _era_mult    = 1.0 + max(0, timeline_era - 1) * 0.35;
var _share_mult  = _rc.market_share_pct / 25.0;
var _scandal_mult = ((_rc.hostility_pct > 60) ? 0.75 : 1.0)
                  * (((variable_struct_get(_rc, "undercut_active_turns") ?? 0) > 0) ? 0.92 : 1.0);
var _start_nodes = max(1, variable_struct_get(_rc, "starting_node_count") ?? 1);
var _cur_nodes   = array_length(variable_struct_get(_rc, "controlled_node_ids") ?? []);
var _loss_ratio  = clamp((_start_nodes - _cur_nodes) / _start_nodes, 0.0, 1.0);
var _node_distress_mult = clamp(1.0 - 0.45 * _loss_ratio, 0.55, 1.00);
var _rollout_mult = ((variable_struct_get(_rc, "rollout_momentum_turns") ?? 0) > 0) ? 1.15 : 1.0;

_rc.share_price_cr = clamp(
    round(_rc.base_share_price * _share_mult * _era_mult * _scandal_mult * _node_distress_mult * _rollout_mult),
    15, 650
);
_rc.dividend_per_turn = floor(_rc.player_shares * (_rc.share_price_cr * 0.002));
```

- *Gameplay Synergy:* Undercutting + destroying a rival's mining nodes cuts `_node_distress_mult` down to `0.55` and `_share_mult` proportionally, crashing its stock price so the player can affordably execute a 51%->100% hostile takeover (Path A) OR press forward to destroy its HQ (Path B).

### 5.2 Path A -- Economic Monopoly (`51%` Majority -> `100%` Hostile Takeover)

1. **`51%` Majority Control (`player_equity_pct >= 51.0`):**
   - Sets `controlling_interest = true`.
   - Grants `floor(market_share_pct * 850)` majority royalty per turn (`end_turn` `L2751`).
   - Grants `-15 PTS` trial veto against that corp in Procurement Fly-Offs and blocks `STEAL_TECH` / `SABOTAGE_RIVAL` from targeting `"player"`.
   - Unlocks tender buyout (`execute_hostile_takeover(_corp_id)`).
2. **`100%` Hostile Takeover (`execute_hostile_takeover(_corp_id)`):**
   - Sets `is_acquired = true`, `is_eliminated = true`, `elimination_path = "ECONOMIC_TAKEOVER"`, `competitor_catalog[_corp_id].is_eliminated = true`.
   - Absorbs 100% of `_rc.market_share_pct` into `pmc_market_share_pct`, sets `_rc.market_share_pct = 0` (`100%` conserved).
   - Transfers all `_rc.controlled_node_ids` to `owner_id = "player"` (`status = "UNCLAIMED"` ready for free deployment, or `"ACTIVE_MINING"` if a ready mech is assigned).
   - Grants `+1` assembly line (max `4`) and absorbs `active_line_chassis` + `rare_x_chassis` into `deployable_mechs`.

### 5.3 Path B -- PMC Military Destruction (Node Collapse + Corporate HQ Strike)

1. **HQ Strike Prerequisite (`can_launch_hq_strike(_corp_id)`):**
   - Corp is active (`!is_eliminated`), AND EITHER:
     - `array_length(corp.controlled_node_ids) == 0` (all active nodes destroyed/captured), OR
     - `corp.hq_defense_rating <= 40` (weakened via node losses & sabotage).
2. **Corporate HQ Strike Execution (`execute_corporate_hq_strike(_corp_id, _combat_won)`):**
   - Launches tactical HQ Strike battle (or auto-resolve assault against `corp.hq_defense_rating`).
   - On victory: reduces `corp.hq_hp = 0`, sets:
     - `corp.is_destroyed = true`
     - `corp.is_eliminated = true`
     - `competitor_catalog[_corp_id].is_eliminated = true`
     - `corp.elimination_path = "MILITARY_DESTRUCTION"`
     - `corp.share_price_cr = 0`, `corp.player_shares = 0`, `corp.player_equity_pct = 0.0`, `corp.dividend_per_turn = 0`, `corp.controlling_interest = false`
   - **Frees all remaining nodes:** Any node with `owner_id == _corp_id` resets to `owner_id = "unclaimed"`, `status = "UNCLAIMED"`.
   - **Awards War Salvage:** `+180,000 Cr`, `+15` `mat_tungsten`, `+10` `mat_syn_flux`, and transfers surviving `active_line_chassis` blueprint into `player_stolen_blueprints[]` (or `deployable_mechs` salvage frame).
   - **Strict 60% / 40% Zero-Sum Market Share Redistribution:**
     ```text
     lost_share = corp.market_share_pct
     corp.market_share_pct = 0
     active_survivors = [c for c in rival_corporations if not c.is_eliminated]

     If len(active_survivors) == 0:
         pmc_market_share_pct += lost_share
     Else:
         pmc_gain = floor(lost_share * 0.60)
         rival_pool = lost_share - pmc_gain
         total_surv_share = sum(s.market_share_pct for s in active_survivors)
         distributed = 0
         For each survivor s:
             if total_surv_share > 0:
                 add_s = floor(rival_pool * (s.market_share_pct / total_surv_share))
             else:
                 add_s = floor(rival_pool / len(active_survivors))
             s.market_share_pct += add_s
             distributed += add_s
         // Give any integer rounding remainder to PMC so sum == 100 exactly
         pmc_market_share_pct += pmc_gain + (rival_pool - distributed)
     ```

### 5.4 Unified `!is_eliminated` (`!(is_acquired || is_destroyed)`) Gating Matrix

| Function / Location | Required Gate |
|---|---|
| `calculate_rival_share_price()` (`obj_GameManager:1989`) | `if (_rc.is_acquired \|\| _rc.is_destroyed) { _rc.share_price_cr = 0; _rc.dividend_per_turn = 0; return 0; }` |
| `buy_rival_shares()` / `sell_rival_shares()` (`L2005, 2039`) | Reject if `_rc.is_acquired \|\| _rc.is_destroyed` |
| `execute_hostile_takeover()` (`L2058`) | Reject if `_rc.is_acquired \|\| _rc.is_destroyed` |
| `launch_corporate_sabotage()` (`L5104`) | Reject if `_corp.is_acquired \|\| _corp.is_destroyed` |
| `end_turn()` dividends & royalties (`L2745`) | Process only `if (!_rcp.is_acquired && !_rcp.is_destroyed)` |
| `evaluate_flagship_turn()` (`L5172-5205`) | Exclude eliminated corps from SIGINT siphon & faction erosion |
| `evaluate_rival_corporations_turn()` | Skip eliminated corps as both actors and targets |
| `sol_monopoly_achieved` check (`L2136` + after Path B) | `true` when all 4 corps have `(_rc.is_acquired \|\| _rc.is_destroyed)` |
| `evaluate_campaign_victory()` `MONOPOLIST` (`L3645`) | Count `(_rc.player_equity_pct >= 51.0 \|\| _rc.is_acquired \|\| _rc.is_destroyed)` |
| `obj_NemesisManager.evaluate_corporate_espionage_turn()` (`L297`) | Skip if `_rc.is_acquired \|\| _rc.is_destroyed` |
| `obj_HQTerminal/Draw_64.gml` (`L9388-9620`) | Count eliminated corps for Monopoly progress; render `[LIQUIDATED // HQ DESTROYED]` seal when `is_destroyed` |

### 5.5 Rival-vs-Player Pressure Rules (Zero Instant Game-Over)

Rivals exert escalating competitive pressure on the player without ever triggering an unfair economic game-over:
- **Market Share Floor:** Rival `UNDERCUT_TENDER` and `ROLLOUT_MS` can erode `pmc_market_share_pct` down to a hard floor of `5%`, never to `0%` or negative.
- **Royalty / Tender Dip:** Rival `UNDERCUT_TENDER` + `STEAL_TECH` setbacks cap total player royalty reduction at `-25%` (`max(0.75, ...)` combined floor).
- **Military Escalation:** At `hostility >= 65` or high `alpha_player`, rivals escalate via `pending_raid` (`CORPORATE_SHADOW_RAID` on `ACTIVE_MINING` nodes) and `obj_NemesisManager` hit contracts, giving the player tactical combat and counter-raid opportunities.

---

## 6. Persistence (`scr_save_system.gml`) & UI Integration (`obj_HQTerminal`)

### 6.1 Save/Load Additions (`scripts/scr_save_system/scr_save_system.gml`)

Inside `scr_save_game()` (`game_state` pack, `L24-112`), serialize:
- `rival_corporations`
- `pmc_market_share_pct`
- `sol_monopoly_achieved`
- `player_stolen_blueprints`
- `player_leaked_alloys`
- `player_royalty_setback_turns`
- `player_rd_freeze_turns`
- `player_market_edge_vs`

Inside `scr_load_game()` (`L230-450`), restore each field with `variable_struct_exists(_gs, ...)` guards and invoke `ensure_rival_tycoon_state()` so pre-tycoon legacy saves initialize missing corporate/node fields cleanly with zero crashes.

### 6.2 `obj_HQTerminal` UI Integration (`A-030`, `A-032`, `A-033`)

- **Flagship Subtab 2 (`obj_HQTerminal/Draw_64.gml:9380-9625`):**
  - Update Sol Market Share & Monopoly progress banner (`L9388-9393`) to count `(_rc.is_acquired || _rc.is_destroyed)`.
  - On each corp card, display latest AI stance badge (`[CLAIM_NODE]`, `[UNDERCUT]`, `[ESPIONAGE]`, `[MS ROLLOUT]`, `[SABOTAGE]`), controlled node count, and `HQ HP` / `HQ Defense` bar.
  - Add `[COUNTER-RAID -35k]` espionage button and `[HQ STRIKE ASSAULT]` button (enabled when `can_launch_hq_strike(_cid)` is true).
  - When `_cp.is_destroyed` is true, render a `[LIQUIDATED // HQ DESTROYED]` seal (matching the style of `_cp.is_acquired` at `L9494-9509`) with trading buttons disabled.
  - Load and surface `datafiles/competitor_ai_lore.json` stance comms barks & elimination chronicles into `alerts_feed` and corporate card tooltips.

---

## 7. Ticket & Verification Traceability Matrix

| Ticket ID | Owner | Pillar | Primary Files | Acceptance Gate |
|---|---|---|---|---|
| `A-029` | `[Machine-A]` | Pillar 1 | `objects/obj_GameManager/Create_0.gml`, `scripts/scr_save_system/scr_save_system.gml` | All 5 stances run per turn; `alpha_player(t,D)` scales `STORY < STANDARD < IRONMAN`; full save/load persistence |
| `A-030` | `[Machine-A]` | Pillar 2 | `objects/obj_GameManager/Create_0.gml`, `objects/obj_HQTerminal/Draw_64.gml` | 20 `nodes[]` support `owner_id`, `CORP_CONTROLLED`, `DESTROYED`, `ACTIVE_MINING` preserved, scarcity surcharges, node combat |
| `A-031` | `[Machine-A]` | Pillar 3 | `objects/obj_GameManager/Create_0.gml`, `objects/obj_NemesisManager/Create_0.gml`, `scripts/scr_research_tree_system/scr_research_tree_system.gml` | 3-way blueprint & alloy leaks, non-destructive copy + setback, Counter-Raid, `faction_terran->faction_a` mapping fixed |
| `A-032` | `[Machine-A]` | Pillar 4 | `objects/obj_GameManager/Create_0.gml`, `objects/obj_BattleManager/Create_0.gml`, `objects/obj_HQTerminal/Draw_64.gml` | 100% zero-sum pool, `node_distress_mult`, Path A 51%/100%, Path B HQ Strike + 60%/40% split, unified `!is_eliminated` gates |
| `A-033` | `[Machine-A]` | Lore/UI | `objects/obj_HQTerminal/Draw_64.gml`, `obj_HQTerminal/Create_0.gml` | Wire `datafiles/competitor_ai_lore.json` barks/briefings into alerts & cards; `16/16` tests pass |
| `C-005` | `[Machine-C]` | Audit | `tools/sim_competitor_ai.py`, `docs/69_automation_run_log.md`, `docs/73_autonomous_polish_backlog.md` | Post-implementation audit once `A-029..A-033` land; verify Proton & headless parity |
