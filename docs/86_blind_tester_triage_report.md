# Document 86: Hourly Live Blind-Tester Triage Report (For User `/grill-me` Review)
**Owner:** `[Machine-A-Playtest]` (Hourly `:50` ET Muted Live Proton Playtest)
**Workflow Rule:** Do **NOT** auto-queue unreviewed tickets into `docs/73`. Log all newly discovered issues here with exact repro steps so the user can review and `/grill-me` triage them into `docs/73` (or dismiss them).

## Primary Stress-Test Focus (User-Requested)
1. **Forge, Alloy Crucible & Economy Exploits:** Infinite ore/credit loops, Purge/Re-cook/Repeat-Cook exploits, War Bonds & Collapse Shorts abuse, Blueprint Licensing & Royalty loopholes, Mining Extraction double-dips, and Fabrication Bay cap bypasses.
2. **General Headless/Static/Sim Playtest Checks:** Runtime/QA regressions, UI overlaps/clipping (`sim_ui_layout_audit.py --strict`), ESC/modal click-throughs, Save/Load state leaks, and sprite/socket audits (live Proton `Runner.exe` playtests are handled interactively on the workbench).

> **Triage Status (`2026-12-31 18:52 ET`):** All 14 findings below from runs `aba6f6af` & `0034baf5` have been `/grill-me` reviewed and queued into `docs/73_autonomous_polish_backlog.md` as **`A-211` (P1)**, **`A-212` (P1)**, **`A-213` (P1)**, and **`A-214` (P2)** (`colossus` Wave 5 sockets already cleared in `A-207`). Future `:50` runs: do NOT re-log these 14 triaged items; append only **newly discovered** issues below.

---

## [CRASHES & RUNTIME ERRORS]
- **`[P1]` `tools/test_playtest_15_fixes.py:183` Assertion Drift After `A-052` Hopper UI Update (`fix_5`):**
  - **Observed:** `/usr/bin/python3 tools/test_playtest_15_fixes.py` fails with `AssertionError` on `assert 'var _io_str = "IN:" + string(_m_loaded) + " | OWN:" + string(_m_owned);' in hq_d`.
  - **Root Cause:** `objects/obj_HQTerminal/Draw_64.gml:4587` was updated to `var _io_str = "IN:" + string(_rm.loaded) + " | OWN:" + _io_own_s;` during the 4-Category Owned-Metals Rack refactor, leaving the older acceptance check stale.
  - **Suggested Severity:** `P1` (QA Suite Regression).
- **`[BLOCKED]` Live Proton `Igor.exe` (`runtime-2026.1.1.30`) & Muted `Runner.exe` Execution (`2026-12-31 17:45 ET` & `17:50 ET`):**
  - **Observed:** Clean-compile (`Igor.exe -- Windows Compile`) and muted `Runner.exe` could not execute in this automated session because Proton writes (`dist.lock` / compatdata) are blocked inside the sandbox (`OSError: [Errno 30] Read-only file system: '.../dist.lock'`) and unsandboxed `BypassSandbox` invocations for Proton `Igor.exe` were denied by the permission gate. As a result, `boot_log.txt` runtime execution & live `Runner.exe` screenshots were not captured in this run; all triage findings below come from static/headless QA suites (`validate_project.py`, `test_main_gameplay_loop.py`, `test_release_readiness.py`, `audit_sprites.py`, `sim_ui_layout_audit.py --strict`, `import_srw_sprint_assets.py --check-yyp`, 4 headless sims, and 7 regression suites) plus direct GML source audit at `master` (`23d371f1`).
- **Run `2026-12-31 19:50 ET` (`HEAD: 5f3db4a2`) — No New Runtime Crashes Found:**
  - **Observed:** `validate_project.py` (`0` errors), `test_main_gameplay_loop.py` (`0` issues), `test_release_readiness.py` (`100% PASS`), `audit_sprites.py` (`524/524`, `0` issues), `import_srw_sprint_assets.py --check-yyp` (`524/524`), `sim_ui_layout_audit.py --strict` (`0` findings), `sim_economy_pacing.py`, `sim_difficulty_balance.py`, `sim_competitor_ai.py`, `sim_parts_fabrication.py`, and 11 regression suites all exit `0` (only the already-triaged `A-213` `test_playtest_15_fixes.py:183` Hopper assertion drift fails; live Proton skipped per workbench rule).

## [EXPLOITS & BREAKABLE FEATURES — FORGE / CRUCIBLE / ECONOMY]
- **`[P0]` Infinite Credits Printer via Trial Decline / `[ESC]` Telemetry Bonus (`+25,000 Cr` / `+15,000 Cr`, 0 Cooldown):**
  - **Files:** `objects/obj_HQTerminal/Step_0.gml:731-746`, `objects/obj_HQTerminal/Draw_64.gml:16845-16850`.
  - **Repro:** Submit any non-starter mech to a Faction Trial (`trial_showcase.active = true`), advance to Stage 4 (`verdict_timer >= 6`), and click `DECLINE & KEEP PRIVATE FOR PMC` or press `[ESC]`. `obj_GameManager.add_funds(25000)` (or `15000` on loss) pays out immediately with **zero cooldown**, **zero resource/fuel cost**, and **zero exclusivity lock**. Re-submit the exact same suit on the same turn and repeat indefinitely for unlimited Credits.
  - **Suggested Severity:** `P0` (Critical Economy Exploit).
- **`[P1]` Infinite Rare `mat_syn_flux` Alchemy Loop via 1-Silica Fracture -> 2 Slag -> Free `[PURIFY]` (`0 Cr`):**
  - **Files:** `scripts/scr_alloy_discovery_codex/scr_alloy_discovery_codex.gml:120, 190-192`, `objects/obj_HQTerminal/Create_0.gml:1526-1536, 1647-1654, 1723-1731`.
  - **Repro:** In `[3. R&D FORGE]`, load `1x mat_silica_carb` (`_carbon_ratio = 0.65 > 0.40`), leave pressure at default `14.7 PSI` (`< 1500 PSI`), and click `[COOK & QUENCH ALLOY]`. `scr_alloy_discovery_analyze` hits `"BRITTLE FRACTURE"` (`is_failure = true`) and awards `2x item_slag` (`Create_0.gml:1536`). Open `[+ ADVANCED OPS]` -> `[PURIFY]` (`centrifuge_start_purge()`, `0 Cr`) and hit Green: `Create_0.gml:1726-1728` converts `1 item_slag -> 1 mat_syn_flux` (Rare Synthetic Flux) + `1.30x` purity at 2:1 output from common Silica for free.
  - **Suggested Severity:** `P1` (Infinite Rare Ore / Purity Exploit).
- **`[P1]` Risk-Free `COLLAPSE_SHORT` (`2.4x`) Pre-Capitulation Spam & Missing Conflict-of-Interest Check:**
  - **Files:** `objects/obj_GameManager/Create_0.gml:8567-8689`, `objects/obj_HQTerminal/Draw_64.gml:17568-17581, 18130-18155`.
  - **Repro:** Right before invading a faction's final sector, open War Ledger or Diplomatic Audience Room and spam-click `[30k Cr COLLAPSE SHORT 2.4x]` (`buy_war_bond(_fid, "COLLAPSE_SHORT", 30000)` — **no portfolio or per-faction cap**). Then conquer/capitulate that faction on the same turn. `flag_bond_conflict_of_interest()` (`Create_0.gml:8615`) only checks `_b.kind == "WAR_BOND"`, ignoring `"COLLAPSE_SHORT"`, so `tick_war_bonds()` pays `72,000 Cr` (`2.4x`) per short (`+42,000 Cr` net profit per click) with zero penalty.
  - **Suggested Severity:** `P1` (Economy / Geopolitics Exploit).
- **`[P1]` Live Proving Grounds Override & Blowout Spy Counter-Bid Bypass Procurement Cooldown & Empty Treasury (`50,000 Cr` Floor):**
  - **Files:** `objects/obj_HQTerminal/Draw_64.gml:9821-9847, 16800-16836`, `objects/obj_BattleManager/Draw_64.gml:1600-1610`, `objects/obj_FactionManager/Create_0.gml:3312-3448`.
  - **Repro:** (1) On `[4] CONTRACTS -> [2. PROCUREMENT FLY-OFF TRIALS]`, after a rejected bid (`trial_last_result.passed == false`), click `[PROVE IN LIVE TRIAL]` (`Draw_64.gml:9826`, which skips `get_procurement_eligibility()` and `can_allocate_fab_bays()`). Winning in `rm_combat` calls `award_procurement_contract()` directly (`BattleManager/Draw_64.gml:1608`), bypassing `adoption_cooldown_turns` and paying `min(_bounty, max(50000, _ftreas))` (`FactionManager:3447`) even when `treasury_cr == 0`. (2) In `trial_showcase` Stage 4 with `blowout_active == true`, clicking `* SPY BID` (`Draw_64.gml:16803`) only checks `_spy_locked` and never checks `get_procurement_eligibility(_ts.spy_fac_id, "LICENSE")`, bypassing the spy faction's cooldown and treasury budget.
  - **Suggested Severity:** `P1` (Contract Cooldown / Treasury Bypass).
- **`[P2]` `[FLAGSHIP - NO TRIALS]` Label in Hangar Still Allows Trial Submission:**
  - **Files:** `objects/obj_HQTerminal/Draw_64.gml:7071-7105`.
  - **Repro:** Select the Commander's Flagship (`is_commander_flagship == true`) in `[2] HANGAR -> [1. MY FLEET & REFIT]`. Line `7073` displays `[FLAGSHIP - NO TRIALS]:`, but `_ft_can` (`L7088`) and the click handler (`L7089-7104`) omit `_sel_is_flagship`, allowing `[TERRAN]` / `[COLONY]` / `[ZAIBATSU]` clicks to launch `start_military_trial_showcase()`.
  - **Suggested Severity:** `P2` (Rule / UI Mismatch).
- **`[P0]` Uncapped `[DRILL ORE -250Cr]` Infinite Ore, Rare Dopant & Credits Printer (`0` Daily/Turn Limit):**
  - **Files:** `objects/obj_HQTerminal/Create_0.gml:1634-1721`, `objects/obj_HQTerminal/Draw_64.gml:4509-4512`.
  - **Repro:** In `[3. R&D FORGE]`, click `[DRILL ORE -250Cr]` (`drill_start_extraction()`). Each pulse costs only `250 Cr` with **zero daily cap or turn cost**, awards `+2W +2C +1 Rare (Tritium/SynFlux) + 1 Local Material` plus a `20%` (Earth) / `45%` (Rich Orbit) chance at a Rare Periodic Element Dopant (`Co`, `Ti`, `Nd`, `Y`, `Os`, `He`) on green (`L1694-1702`), and even off-resonance (`L1717`) yields `+1 item_slag` (refinable to `mat_syn_flux` via `[PURIFY]`). Selling extracted ores in Trade Exchange nets `~1,000-2,000+ Cr` per `250 Cr` drill on Turn 1 indefinitely, bypassing Mining Node progression.
  - **Suggested Severity:** `P0` (Critical Economy & Mining Bypass Exploit).
- **`[P1]` Interstellar Trade Exchange Infinite Stock, Cross-Faction Arbitrage, Embargo/Dormant Bypass & `+1 Standing` Spam:**
  - **Files:** `objects/obj_FactionManager/Create_0.gml:3833-4055`, `objects/obj_HQTerminal/Draw_64.gml:9915-10069`.
  - **Repro:** In `[4] CONTRACTS -> [3. TRADE EXCHANGE]`: (1) `execute_trade_sell()` (`L4049`) calls `modify_standing(_faction_id, 1)` on every sale click, so selling `1x mat_silica_carb` (`~150 Cr`) repeatedly grinds any faction from `-100` to `+100` Standing in one turn; (2) `stock_faction` (`L3856-3967`) is never checked or decremented by `execute_trade_buy()`, enabling unlimited cross-faction arbitrage at Standing `>= 30` (e.g. `mat_tritium` buys at `1,020 Cr` from `faction_a` and sells at `1,449 Cr` to `faction_b` for `+429 Cr/unit` profit); (3) neither `execute_trade_buy()` nor `execute_trade_sell()` checks `is_faction_embargoed()`, `capitulated`, or `is_dormant`.
  - **Suggested Severity:** `P1` (Economy & Diplomacy Exploit).
- **`[P2]` `[Z] UNDO MOVE` Retains Captured Supply Base Ownership & `+250 Cr` Bonus:**
  - **Files:** `objects/obj_BattleManager/Step_0.gml:725`, `objects/obj_BattleManager/Create_0.gml:1831-1849, 6363-6400`.
  - **Repro:** In `rm_combat`, move an Allied unit onto a neutral/hostile Supply Base (`grid_cover == 2`). `Step_0.gml:725` calls `check_base_capture()`, setting `grid_base_owner[_c][_r] = "ALLIED"` and awarding `+250 Cr`. Pressing `[Z]` (`undo_unit_move()`) restores the unit's prior hex and full AP without reverting `grid_base_owner` or the `+250 Cr` payout.
  - **Suggested Severity:** `P2` (Tactical Combat Undo Exploit).
- **`[P2]` Crucible Hopper Contents (`crucible_batch` / `crucible_dopant_id`) Leak Across `[F9]` Save Loads:**
  - **Files:** `scripts/scr_save_system/scr_save_system.gml:1021-1038`, `objects/obj_HQTerminal/Create_0.gml:1036-1121`.
  - **Repro:** Load up to 8 ores + 1 rare dopant into the Crucible hopper (`crucible_batch` / `crucible_dopant_id`), then press `[F9]` (or load any save slot). `scr_load_game()` resets `quench_active`, `starter_precharged_forge`, and `alloy_spec_modal`, but never calls `crucible_clear_batch()` or clears `crucible_dopant_id`, letting `[PURGE HOPPER]` deposit pre-load ores/dopant into the loaded save's warehouse.
  - **Suggested Severity:** `P2` (Save/Load Resource Duplication).

### Run `2026-12-31 19:50 ET` (`HEAD: 5f3db4a2`) — Newly Discovered (Untriaged)
- **`[P0]` Turn-1 Corporate Liquidation & Campaign Victory via Zero-Cost Unlimited `[DESTROY NODE]` + Auto-Resolve `[HQ STRIKE]`:**
  - **Files:** `objects/obj_GameManager/Create_0.gml:7502-7558, 7795-7803, 7830-7938`; `objects/obj_HQTerminal/Draw_64.gml:869-876, 11429-11441, 18460-18466`.
  - **Repro:** In `[1] WAR MAP -> [MINING (20)]`, `assault_mining_node(_master_idx, true)` (`[DESTROY NODE]` at `Draw_64.gml:873`) has **zero Credit cost, zero AP/turn cap, zero cooldown, and zero mech requirement** (`if (_counted == 0) _ready_cr = 180;` at `GameManager:7524`). Clicking `[DESTROY NODE]` twice (`76` DMG/click vs. `140` HP nodes) shatters any rival corp's node in 1 frame (`+2%` share, `-15` HQ Defense). Once a corp hits `0` nodes, `can_launch_hq_strike()` (`L7795-7803`) unlocks `[HQ STRIKE]` in `[4] CONTRACTS -> [1. STOCK EXCHANGE]`, where `>> AUTO-RESOLVE HQ STRIKE` (`Draw_64.gml:18464` -> `execute_corporate_hq_strike(_hq_cid, true)`) grants a 100% guaranteed win (`+180,000 Cr`, `+15 Tungsten`, `+10 Flux`, `60%` share redistribution) with zero combat. Repeating across all 4 rival corps (`VHI`, `AOD`, `RUST`, `HATS`) on **Turn 1** nets `+720,000 Cr`, `+60 Tungsten`, `+40 Flux`, and triggers `sol_monopoly_achieved = true` / Campaign Victory without building a mech or fighting a battle.
  - **Suggested Severity:** `P0` (Critical Economy & Campaign-Skip Exploit).
- **`[P1]` Infinite Turn-1 Escort Bonus Ore Loop via `[DEPLOY]` -> `[+1 ESCORT]` -> `[RECALL]` Node Cycling:**
  - **Files:** `objects/obj_GameManager/Create_0.gml:6048-6104, 6145-6167, 6233-6241`; `objects/obj_HQTerminal/Draw_64.gml:807-856`.
  - **Repro:** With a single `READY` mech, open `[1] WAR MAP -> [MINING (20)]`: click `[DEPLOY]` on an unclaimed node in Hephaestus's sphere (`deploy_to_node()`, `0 Cr`), click `[+1 ESCORT]` (`extract_node_storage()`, `L6233-6240`, which awards `floor(yield_rate_primary * 0.50)` bonus ore on empty storage **without incrementing `daily_extractions_used`**), click `[RECALL]` (`recall_from_node()`, returning the mech to `READY`), and repeat across every unclaimed node in the sphere (or all 20 nodes once `tech_ind_autonomous_drones` is unlocked) on the same turn with zero daily extraction cost.
  - **Suggested Severity:** `P1` (Turn-1 Infinite Free Ore / Extraction Cap Bypass).
- **`[P1]` Zero-Escrow Shadow Auction Bidding (`place_auction_bid`) & 4-Faction Counter-Bid Omission:**
  - **Files:** `objects/obj_GameManager/Create_0.gml:8938-9033`.
  - **Repro:** `place_auction_bid()` (`L8938-8961`) checks `if (funds < _next_bid) return false;` without deducting or escrowing `_next_bid`. A player with e.g. `45,000 Cr` can place bids to take `high_bidder = "pmc"` and block/penalize rivals (`-5` Standing at `>= 1.4x` reserve), then spend their entire `funds` balance in Hangar/Research/Bonds before ending turn (forfeiting at `L9000`/`L9032` with zero penalty), or retain 100% liquidity while bidding arbitrarily high. Additionally, `tick_black_market_auction()` (`L8975`) only iterates `faction_a..d`, excluding `faction_e` and `faction_f`.
  - **Suggested Severity:** `P1` (Economy / Auction Escrow Exploit).
- **`[P1]` Exclusive Blueprint (`exclusivity_turns_left > 0`) Lock Bypass via `[OUTSOURCE]` Cartel Subcontracting:**
  - **Files:** `objects/obj_GameManager/Create_0.gml:8693-8766`; `objects/obj_HQTerminal/Draw_64.gml:7661-7667, 18347-18366`.
  - **Repro:** Sign an exclusive Military Adoption Contract on a Certified Blueprint (`exclusivity_turns_left == 8`). In `[2] HANGAR -> [2. MECH BUILDER]`, click `[OUTSOURCE]` (`subcontract_modal_bp_id = bi`). `can_subcontract_order()` (`GameManager:8693-8707`) never checks `exclusivity_turns_left > 0` or `exclusive_faction_id`, allowing the player to outsource an exclusively locked frame to rival powers or Iron Syndicate (`create_subcontract_order()`, including risking `leaked_knockoff_blueprints` leaks).
  - **Suggested Severity:** `P1` (Contract Exclusivity Bypass).
- **`[P2]` `scr_research_cancel()` Drops Spent Alloys (`alloy_amt`) & Leaves `mutually_exclusive_with` Siblings Permanently Locked:**
  - **Files:** `scripts/scr_research_tree_system/scr_research_tree_system.gml:1757-1840`.
  - **Repro:** Start any mutually exclusive or alloy-costing tech (`scr_research_start()` deducts `_tech.alloy_amt` of `_tech.alloy_id` at `L1769` and permanently sets `_sys.abandoned_techs[$ _rid] = true` for each `mutually_exclusive_with` entry at `L1799-1806`), then immediately cancel (`scr_research_cancel()`, `L1817-1840`). Cancellation refunds 50% of `_tech.cost_cr` (`L1829`), never refunds `_slot.alloy_cost` even at `progress_turns == 0`, and never clears `abandoned_techs`, permanently locking out both mutually exclusive branches.
  - **Suggested Severity:** `P2` (Research Material Loss / Soft-Lock).
- **`[P2]` Tactical `[B] DEFEND` (`0 AP`, `has_acted = true`) Bypassed by Spirit `[6] ACCELERATE` (`+3 AP`):**
  - **Files:** `objects/obj_BattleManager/Step_0.gml:424-433, 576-592`; `objects/obj_BattleManager/Create_0.gml:11344-11351`.
  - **Repro:** In `rm_combat`, press `[B]` on an Allied unit (`Step_0.gml:576-588`: sets `braced = true`, `has_acted = true`, `current_ap = 0`, grants `+20% EN` and `0.50x DMG` shield guard), then press `[K]` -> `[6]` (`cast_spirit_command(_u, "ACCELERATE")`, `Create_0.gml:11344-11350`). Neither `Step_0.gml:424-433` nor `cast_spirit_command()` checks `!braced`, granting `+3 AP` so the unit can still attack after gaining `+20% EN` while retaining `braced = true` until next turn.
  - **Suggested Severity:** `P2` (Combat Action-Economy Bypass).

## [UI / LAYOUT / INPUT ISSUES]
- **`[P1]` `pending_peace_settlement` Fullscreen Modal Leaks Clicks, Hotkeys & Persists Across Save Loads:**
  - **Files:** `objects/obj_HQTerminal/Draw_64.gml:18-19, 17615`, `objects/obj_HQTerminal/Step_0.gml:564-594, 839-872`, `scripts/scr_save_system/scr_save_system.gml:820`.
  - **Repro:** Trigger a faction capitulation (`pending_peace_settlement` non-undefined). The modal draws a 90% black overlay at `Draw_64.gml:17615`, but `pending_peace_settlement` is absent from `_quench_overlay_blocked` (`Draw_64.gml:18`), `_modal_blocking` (`Draw_64.gml:19`), `_high_prio_modal` (`Step_0.gml:564`), and `_hq_modal_blocked` (`Step_0.gml:839`). Pressing `[1-6]`, `[Q/E]`, `[O]`, `[L]`, `[F5/F9]`, or `[S/C]` still acts behind the modal, and clicking outside the Peace Conference buttons leaks `_click` to the HQ screen underneath. Additionally, `scr_load_game()` (`scr_save_system.gml:820`) lacks an `else obj_FactionManager.pending_peace_settlement = undefined;` reset, so loading an older save leaves the modal stuck open.
  - **Suggested Severity:** `P1` (Modal Click-Through / Hotkey & Save State Leak).
- **`[P2]` `scr_load_game()` Fails to Reset Active HQ Overlay Flags (`war_ledger_open`, `field_guide_open`, `audience_faction_id`, `debrief_modal_open`, etc.):**
  - **Files:** `scripts/scr_save_system/scr_save_system.gml:1021-1038`.
  - **Repro:** Open `[WAR LEDGER]`, `[?] FIELD GUIDE`, `[SHADOW AUCTION]`, or a Diplomatic Audience Room and press `[F9]` (or load via Settings -> `[LOAD SAVE]`). `scr_load_game()` clears `weld_active`, `quench_active`, `trial_showcase.active`, `show_turn_briefing_modal`, and `extraction_result_modal`, but leaves `war_ledger_open`, `field_guide_open`, `audience_faction_id`, `auction_drawer_open`, `subcontract_modal_bp_id`, `debrief_modal_open`, `stronghold_defeat_modal_open`, and `forge_lineage_intro_modal` open over the loaded save.
  - **Suggested Severity:** `P2` (Save/Load UI State Leak).
- **`[P1]` `trial_showcase.active` Missing from `_hq_modal_blocked` Leaks `[1-6]`, `[Q/E]`, `[S/C]` & `[K]` Combat Sortie Hotkeys:**
  - **Files:** `objects/obj_HQTerminal/Step_0.gml:566, 839-939`.
  - **Repro:** Launch any Military Adoption Trial Showcase (`trial_showcase.active == true`). While `trial_showcase` is listed in `_high_prio_modal` (`L566`), it is absent from `_hq_modal_blocked` (`L839-872`). Pressing `[1]`-`[6]` or `[Q]`/`[E]` switches tabs behind the fullscreen trial, and pressing `[S]`/`[C]` (with `active_tab == 3` and an in-range sector selected) or `[K]` (when a crisis is active) immediately calls `room_goto(rm_combat)` mid-trial.
  - **Suggested Severity:** `P1` (Fullscreen Modal Hotkey / Room-Transition Leak).
- **`[P2]` `obj_BattleManager` Combat Hotkeys (`[X]`, `[Z]`, `[T]`, `[G]`, Spirit `[1-7]`) Leak Through Modals:**
  - **Files:** `objects/obj_BattleManager/Step_0.gml:355-433`.
  - **Repro:** In `rm_combat` during `PLAYER_PHASE`, open `[ESC]` Settings, `[F1]` Help, `[H]` Deployment Deck, or `BATTLE_FORECAST`. `[X]` (`L355`) lacks `!show_settings_modal && !show_help_modal && !deployment_deck_active`; `[Z]` (`L362`), `[T]` (`L374`), and `[G]` (`L410`) lack `!deployment_deck_active`; and `spirit_tray_open` `[1-7]` (`L424-433`) lacks all modal guards, firing SP Spirit Commands behind active overlays.
  - **Suggested Severity:** `P2` (Combat Modal Hotkey Leak).
- **`[P2]` Proving Grounds AAR `SIGN CONTRACT` & Metallurgy Codex `[LICENSED *]` Click Edge Cases:**
  - **Files:** `objects/obj_BattleManager/Draw_64.gml:1441-1481`, `objects/obj_HQTerminal/Draw_64.gml:5396-5401`.
  - **Repro:** (1) On winning a Live Proving Grounds Trial in `VICTORY_AAR`, `SIGN CONTRACT` (`L1441`) and `[KEEP FOR PMC SQUAD]` (`L1473`) omit `!aar_rewards_applied`, and `SIGN CONTRACT` mutates `mass_production_contracts` without calling `apply_suit_exclusivity_lock`, `can_allocate_fab_bays`, or checking embargo/capitulation. (2) In the Metallurgy Codex (`Draw_64.gml:5396-5401`), once `_is_lic == true`, `_lc_hov` becomes false so clicking the `[LICENSED *]` badge falls through `_cdx_card_hov && !_lc_hov` and unexpectedly triggers `crucible_load_codex_recipe()` (`[RE-COOK]`).
  - **Suggested Severity:** `P2` (AAR / Codex Button Edge Case).

### Run `2026-12-31 19:50 ET` (`HEAD: 5f3db4a2`) — Newly Discovered (Untriaged)
- **`[P1]` `subcontract_modal_bp_id` & `hq_strike_modal_corp_id` Modals Leak `_raw_click` & Ignore Title/Settings/Save/FieldGuide Guards:**
  - **Files:** `objects/obj_HQTerminal/Draw_64.gml:18320-18476`.
  - **Repro:** Open `[OUTSOURCE]` (`subcontract_modal_bp_id >= 0`, `L18320-18378`) or `[HQ STRIKE]` (`hq_strike_modal_corp_id != ""`, `L18383-18476`). Neither modal checks `!title_screen_active && !show_settings_modal && save_modal_mode == "" && !field_guide_open && !scr_vn_is_active()`, and neither consumes `_raw_click = false; _click = false;`. Clicking any button or backdrop area on either modal leaks `_raw_click` through to downstream overlays (`auction_drawer_open`, `pending_foundry_audit`, `pending_sol_peace_conference`, `field_guide_open`).
  - **Suggested Severity:** `P1` (Modal Click-Through / Z-Order Guard Leak).
- **`[P2]` Stronghold Tactical Hotkeys (`[SPACE]`, `[E]`, `[G]`, `[F]`) & `[F5]`/`[F9]`/`[O]` Leak Through Open Modals (`PMC_MANUAL` / `STRONGHOLD`):**
  - **Files:** `objects/obj_HQTerminal/Step_0.gml:564-643, 1056-1086`.
  - **Repro:** (1) `active_tutorial_modal != ""` (`PMC_MANUAL` opened via `[F1]`/`[H]`) is missing from `_high_prio_modal` (`L564-594`), so pressing `[F5]`, `[F9]` (`L596-603`), or `[O]` (`L639`) saves/loads or opens Settings behind the manual; `title_screen_active` is also absent from `_high_prio_modal`, allowing `[O]` on Title Screen. (2) `if (earth_view_mode == "STRONGHOLD")` (`L1056-1086`) has zero modal guards (`!_hq_modal_blocked`, `!show_settings_modal`, `!war_ledger_open`, `!field_guide_open`), so pressing `[SPACE]`, `[E]`, `[G]`, or `[F]` advances Stronghold hex turns (`scr_stronghold_advance_turn()`) behind open overlays.
  - **Suggested Severity:** `P2` (Modal Hotkey Leak).

## [ART / ANIMATION GLITCHES]
- **`[P2]` `upgrade_adoption_block_iii()` Free Ace Unit Missing `sprite_asset`, `mech_type` & `weapons`:**
  - **Files:** `objects/obj_FactionManager/Create_0.gml:3795-3820`.
  - **Repro:** Ratify a Block III Modernization upgrade (`upgrade_adoption_block_iii()`). `_new_ace_unit` pushed to `inventory.deployable_mechs` omits `sprite_asset`, `mech_type`, `weapons`, `alloy_id`, `quality_grade`, and `is_player_custom`, causing Hangar and Combat to fall back to generic defaults rather than the upgraded Block III custom frame.
  - **Suggested Severity:** `P2` (Missing Unit Visual/Loadout Wiring).
- **`[P2]` 4 Newly Added Colossus SD Variants (`cbad0185`) Lack Explicit `scr_get_mech_barrel_socket()` Entries & Combat Strips:**
  - **Files:** `sprites/spr_ms_colossus_{sniper,mk4_spec_ops,mk3_high_mobility,mk2_officer}/`, `scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml`.
  - **Visual Inspection:** Visually inspected all 4 new `160x160` PNGs from `cbad0185` via `read_file` — all 4 pass Banpresto GBA *SRW OG2* SD (~3.2-head) proportions, 3/4 FRONT-RIGHT orientation, flush 3D box magazines, zero magenta/halos, and Gate 5 IP originality (`audit_sprites.py`: `516/516`, `0` issues). However, `scr_get_mech_barrel_socket()` has no variant-specific entries for `colossus_sniper`, `colossus_mk4_spec_ops`, `colossus_mk3_high_mobility`, or `colossus_mk2_officer` (falling back to generic `colossus` `(39, -44)` — now also tracked as `A-207` in `docs/73` by `[Machine-C]` @ `23d371f1`), and their `_fire`/`_attack_melee`/`_hit_kinetic` strips await `[Machine-B]`'s follow-up sprite pass.
  - **Suggested Severity:** `P2` (Muzzle Socket Alignment & Pending Action Strips).

### Run `2026-12-31 19:50 ET` (`HEAD: 5f3db4a2`) — Newly Discovered (Untriaged)
- **`[P1]` All 32 `spr_ms_aegis_*` SD Variants Share Legacy `(50, -72)` Barrel Socket (`42–48px` Off-Axis on Sniper/Cannon/Ordnance Suits):**
  - **Files:** `scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml:157-158`; `sprites/spr_ms_aegis_{sniper,cannon,era5_singularity,...}/`.
  - **Visual Inspection & Repro:** `scr_get_mech_barrel_socket()` (`L157`) matches `string_pos("aegis", _sid) > 0` for all 32 `B-030` `spr_ms_aegis_*` SD variants, locking every variant to `_mx_off = 50; _my_off = -72; _ex_off = 18; _ey_off = -76;`. Visually inspected `spr_ms_aegis_sniper.png` (rifle barrel tip at `~(+53, -30)` — `42px` below `-72`) and `spr_ms_aegis_cannon.png` (shoulder cannon muzzle at `~(+38, -120)` — `48px` above `-72`): muzzle flashes, tracers, and ejected casings spawn far off-barrel (unlike `colossus_`, which has a dedicated 25-entry `_col_socks` table at `L171-206`).
  - **Suggested Severity:** `P1` (Muzzle Socket / VFX Alignment Glitch across 32 SD Variants).
