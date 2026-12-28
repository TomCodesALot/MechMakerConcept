# Document 74: Iron Vanguard 1.0 RC2 — `[Machine-A]` Implementation Specification & `C-004` Re-Audit Rubric

**Target Wave:** Operation Clean Crucible & Iron Vanguard 1.0 RC2 (`A-003..A-024`, `C-004`)  
**Baseline HEAD:** `94091e9` (`[Machine-C] sim: Turn 1-30 & NG+ economy pacing audit (A-025..A-028)`)  
**Authored By:** `[Machine-C]` (Spec, Data Parity & Simulation Lane)  
**Target Implementer:** `[Machine-A]` (GML / UI / Combat / QA Lane)  
**Companion Backlog:** [`docs/73_autonomous_polish_backlog.md`](./73_autonomous_polish_backlog.md)

---

## 0. `[Machine-C]` Pre-Flight Deliverables (Milestones 1 & 2 Completed)

Before `[Machine-A]` begins GML edits, `[Machine-C]` has stabilized the data and simulation baselines without touching any `.gml`, `sprites/`, `.yy/.yyp`, or `tools/test_*.py` files:

1. **Milestone 1 (`narrative_events.json` & `datafiles/narrative_events.json`):**
   - **Mirror & Encoding Parity:** Both mirrors are byte-identical (`21,688` bytes, SHA-256 `5557b0357bebe10f6e26d4cb7ecde63cc8a161812fecb7d8bc0ca2ce49f17ec2`) and **100% pure ASCII** (`0` `\uXXXX` escapes — `\u2014` em-dashes replaced with `--`).
   - **Defensive Pilot Schema Enrichment:** `event_ace_recruitment` (`pilot_event_ronin_drake`) and `event_defector_ace_mech` (`pilot_event_null_09`) now carry `id`, `character_id`, `xp`, `level`, `hp`, `max_hp`, `gunnery`, `reflex`, `resolve`, `rank`, `is_alive`, and `status`.
   - **MANDATORY `[Machine-A]` Boundary:** JSON enrichment alone does **NOT** populate `rank_idx`, `is_ace`, `ace_perk`, `home_faction`, `brig_loyalty`, `combat_stat`, `tactics_stat`, `kills`, or `sorties`. `[Machine-A]` **MUST** still call `scr_pilot_ensure_stats(_choice.pilot)` inside `obj_HQTerminal/Draw_64.gml:10529` (see `A-009`).

2. **Milestone 2 (`tools/sim_difficulty_balance.py` & `tools/sim_economy_pacing.py`):**
   - **`verify_rc2_combat_fixes()` (`[RC2 CHECK]` in `tools/sim_difficulty_balance.py`):** Pre-fix `HEAD 94091e9` baseline reports **all 10 boolean checks `False`**:
     - `a005_beam_amp_fractional=False` (`[15.0, 20.0]`)
     - `a006_sensor_acc_wired=False`, `a006_evade_bonus_wired=False`
     - `a007_impact_veh_parity=False`, `a007_impact_ricochet_parity=False`, `a007_impact_wpn_bonus_parity=False`
     - `a010_wingman_ap_checked=False`, `a010_wingman_cost_deducted=False`, `a010_twin_mult=1.65`
     - `a011_siege_wave_gated=False`
   - **Twin Attack Counterfactual (`simulate_rc2_twin_counterfactual()`):** 2-unit PairBurst vs. 2 solo units:
     - **E2 Rival MS `[STANDARD]` (`6 AP`):** Current (`0 AP, 1.65x`) `+47.3%` (`1211/822`) | **Opt A1** (`2 AP+50%H, 1.65x`) `+30.7%` (`1074/822`) | **Opt A2** (`1 AP+H+10 SP, 1.65x`) `+30.7%` (`1074/822`) | **Opt A3** (`0 AP, 1.45x`) `+39.3%` (`1145/822`).
     - **E3 Rival MS `[STANDARD]` (`7 AP`):** Current `+48.7%` (`1374/924`) | **Opt A1** `+32.0%` (`1220/924`) | **Opt A2** `+48.7%` (`1374/924`, odd `7 AP` leaves `6 AP` -> 3 shots) | **Opt A3** `+40.5%` (`1298/924`).
     - **E4 Ouroboros `[STANDARD]` (`8 AP`):** Current `+42.7%` (`1769/1240`, single-hit spike `+120.6%`: `684` vs `310`) | **Opt A1/A2** `+30.2%` (`1614/1240`) | **Opt A3** `+35.6%` (`1681/1240`, single-hit spike `+92.3%`: `596` vs `310`).
   - **Flagship Siege Counterfactual (`simulate_rc2_flagship_siege_counterfactual()`):**
     - `CURRENT_0AP`: `12/12` wins, `AvgTurns=4.33`, `AvgPeakHostiles=3.17`, `AvgSurvHP=61.5%`; E1 `IRONMAN` `WIN` at `T=6`, `PeakH=4`, `SurvHP=10.3%`.
     - `RC2_GATED_0AP` / `RC2_GRACE_0AP` / `RC2_GATED_2AP` / `RC2_GRACE_2AP`: `11/12` wins, `AvgTurns=4.58`, `AvgPeakHostiles=3.00`, `AvgSurvHP=58.3%`. Gating eliminates 4+ hostile dogpiles (`PeakH` drops `4 -> 3`), **but extending E1 `IRONMAN` from T6 to T7 hits `0.0%` SurvHP (`LOSS`)** unless paired with an E1 siege / PD-flak cushion (see `A-008` / `A-011`).
   - **`verify_rc2_onboarding_and_event_guards()` (`[RC2 AUDIT]` in `tools/sim_economy_pacing.py`):** All 15 `a009_*`, `a022_*`, and `a014_*` checks currently report `False` on pre-fix `.gml`.

---

## Phase 1 — P0 Combat, Event & Persistence Hotfixes

### `[A-005]` P0 — Fix `BEAM_AMPLIFIER` `wpn_dmg_bonus` Unit Mismatch (`+20`/`+15` vs `+0.20`/`+0.15`)
- **Files & Lines:** `objects/obj_BattleManager/Create_0.gml` (`L2770`, `L2969`, `L6481-6483`)
- **Root Cause:** `L2770` (hostile licensed alloy trait) adds `+ 15` and `L2969` (player Crucible trait) adds `+ 20` as integer percentages, whereas `L6482` computes `floor(_raw_dmg * (1.0 + _atk.wpn_dmg_bonus))` (and `L5966` writes `+ 0.35`). This multiplies damage by `16.0x` (hostile) and `21.0x` (allied) instead of `1.15x` / `1.20x`.
- **GML Fix Spec:**
  ```gml
  // obj_BattleManager/Create_0.gml:2770 (licensed_faction_alloy_traits)
  else if (_ltr == "BEAM_AMPLIFIER") units[_lu].wpn_dmg_bonus = (variable_struct_get(units[_lu], "wpn_dmg_bonus") ?? 0.0) + 0.15;

  // obj_BattleManager/Create_0.gml:2969 (player alloy_catalog trait)
  } else if (_tr == "BEAM_AMPLIFIER") {
      _au.wpn_dmg_bonus = (variable_struct_get(_au, "wpn_dmg_bonus") ?? 0.0) + 0.20;
      add_log("[CUSTOM ALLOY] " + _au.callsign + " BEAM AMPLIFIER (+20% Energy/Weapon DMG!)");
  }
  ```
  *(Optional design guard at `L6481-6483`: if `BEAM_AMPLIFIER` is intended strictly for energy/beam weapons rather than all weapons, split `beam_dmg_bonus` from `wpn_dmg_bonus` — keep `wpn_dmg_bonus` fractional `+0.15`/`+0.20` so `[RC2 CHECK]` passes cleanly.)*
- **Verify:** `python tools/sim_difficulty_balance.py` -> `[RC2 CHECK] a005_beam_amp_fractional: True`.

---

### `[A-006]` P1 — Wire `sensor_acc_bonus` & `evade_bonus` into `calculate_hit_chance()`
- **Files & Lines:** `objects/obj_BattleManager/Create_0.gml` (`L4588-4738`, `L5961`, `L5968`, `L5974`)
- **Root Cause:** Unit init writes `sensor_acc_bonus` (`+12` Cyber Pilots at `L5961`; `-15` Scraping the Barrel conscription at `L5974`) and `evade_bonus` (`+25` Cyber Vanguard at `L5968`), but `calculate_hit_chance()` never reads either struct key.
- **GML Fix Spec:** Inside `calculate_hit_chance()` immediately after `_base` and `_eva` initialization (`L4595-4597`):
  ```gml
  _base += (_atk[$ "sensor_acc_bonus"] ?? 0);
  _eva  += (_def[$ "evade_bonus"] ?? 0);
  ```
- **Verify:** `python tools/sim_difficulty_balance.py` -> `a006_sensor_acc_wired: True`, `a006_evade_bonus_wired: True`.

---

### `[A-007]` P1 — Bring `resolve_combat_impact()` to Parity with `start_battle_cinematic()`
- **Files & Lines:** `objects/obj_BattleManager/Create_0.gml` (`L5073-5179` vs `L6470-6557`)
- **Root Cause:** `AUTO_SIM` and `duels_enabled = false` (`legacy_spawn_combat_projectile()` -> `resolve_combat_impact()`) omit Era-0 `veh_` `1.85x`/`0.40x` supremacy scaling, `KINETIC_RICOCHET` deflect (`ricochet_bonus` / elite armor), `wpn_dmg_bonus`, `alloy_id` elemental passives, `munition_id`, and `spirit_valor`.
- **GML Fix Spec:**
  1. Port weapon/alloy/munition/buff multipliers from `L6471-6494` into `resolve_combat_impact()` (`L5112-5125`) — gated cleanly when `_raw_dmg_override < 0` so pre-calculated Twin/Duel overrides are not double-multiplied:
     ```gml
     if (_raw_dmg_override < 0) {
         var _r_alloy = variable_struct_get(_atk, "alloy_id") ?? "";
         if ((_r_alloy == "alloy_hyperion_matrix" || _r_alloy == "alloy_tachyon_superalloy") && _r_is_beam) _raw_dmg = floor(_raw_dmg * 1.15);
         else if ((_r_alloy == "alloy_depleted_actinide" || _r_alloy == "alloy_solar_crimson") && !_r_is_beam) _raw_dmg = floor(_raw_dmg * 1.15);
         var _r_mun = variable_struct_get(_atk, "munition_id") ?? "STD";
         if (_r_mun != "STD") _raw_dmg = floor(_raw_dmg * scr_loadout_get_def(scr_loadout_get_munitions(), _r_mun).dmg_mult);
         if ((_atk[$ "wpn_dmg_bonus"] ?? 0) > 0) _raw_dmg = floor(_raw_dmg * (1.0 + _atk.wpn_dmg_bonus));
         if ((_atk[$ "skill_dmg_buff"] ?? 0) > 0) _raw_dmg = floor(_raw_dmg * (1.0 + _atk.skill_dmg_buff));
         if (_atk[$ "spirit_valor"] ?? false) { _raw_dmg = floor(_raw_dmg * 1.50); _atk.spirit_valor = false; }
         if ((_atk[$ "will"] ?? 100) >= 130) _raw_dmg = floor(_raw_dmg * 1.15);
     }
     ```
  2. Port Era-0 `veh_` supremacy & `KINETIC_RICOCHET` deflect (`L6527-6548`) into `resolve_combat_impact()` before `_mitigated_dmg`:
     ```gml
     var _r_atk_veh = (string_copy(string(variable_struct_get(_atk, "mech_type") ?? ""), 1, 4) == "veh_");
     var _r_def_veh = (string_copy(string(variable_struct_get(_def, "mech_type") ?? ""), 1, 4) == "veh_");
     var _r_rico = false;
     if (!_r_atk_veh && _r_def_veh) {
         _raw_dmg = floor(_raw_dmg * 1.85);
     } else if (_r_atk_veh && !_r_def_veh) {
         var _r_elite = (variable_struct_get(_def, "is_masterwork") ?? false) || (_def.components.torso.max >= 650);
         var _r_rb = variable_struct_get(_def, "ricochet_bonus") ?? 0;
         if ((_r_elite || _r_rb > 0) && irandom(99) < min(85, (_r_elite ? 55 : 0) + _r_rb)) {
             _r_rico = true; _raw_dmg = 0;
         } else {
             _raw_dmg = max(12, floor(_raw_dmg * 0.40));
         }
     } else if (!_r_def_veh && (_r_wtype == "BALLISTIC" || _r_wtype == "ORDNANCE" || _r_wtype == "KINETIC")) {
         var _r_ms_rb = variable_struct_get(_def, "ricochet_bonus") ?? 0;
         if (_r_ms_rb > 0 && irandom(99) < _r_ms_rb) { _r_rico = true; _raw_dmg = 0; }
     }
     if (_r_rico) {
         add_floating_text(_def_sx, _def_sy - 30, "RICOCHET!", make_color_rgb(180, 235, 255));
         scr_audio_play_impact("kinetic", false);
         exit;
     }
     ```
- **Verify:** `python tools/sim_difficulty_balance.py` -> `a007_impact_veh_parity: True`, `a007_impact_ricochet_parity: True`, `a007_impact_wpn_bonus_parity: True`.

---

### `[A-009]` P0 — Fix `active_event_popup` Modal Leakage, Event Pilot Crash & Resource Costs
- **Files & Lines:** `objects/obj_HQTerminal/Draw_64.gml` (`L15-17`, `L10491-10539`), `objects/obj_GameManager/Create_0.gml` (`L113`), `datafiles/narrative_events.json` (`L10-16`, `L76-96`, `L186-217`)
- **Root Cause:**
  1. `active_event_popup` is omitted from `_modal_blocking` (`Draw_64.gml:17`) and lacks Title/Siege/GameOver/VN suppression (`L10491`), allowing clicks to bleed into the War Map behind it or render over Title/Siege/GameOver.
  2. `L10529` does raw `array_push(obj_GameManager.facilities.roster_pilots, _choice.pilot)` without calling `scr_pilot_ensure_stats()`, risking crashes in `pilot_add_xp()` (`obj_GameManager/Create_0.gml:118`). (`[Machine-C]` M1 added base fields in `narrative_events.json`, **but `[Machine-A]` MUST still call `scr_pilot_ensure_stats()`**).
  3. `event_tritium_embargo` (`req_material: "mat_tritium"`, `req_amount: 5`), `event_hazard_pay_strike` (`morale_delta`), `event_syndicate_black_ops_espionage` (`standing_syndicate`), and `event_competitor_leak` (`flyoff_bonus_pts`) are ignored by `L10525-10532`.
- **GML Fix Spec:**
  1. Add `(instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_event_popup") && !is_undefined(obj_GameManager.active_event_popup))` to `_modal_blocking` (`Draw_64.gml:17`) and `_hq_modal_blocked` (`Step_0.gml:483-504`).
  2. Gate `Draw_64.gml:10491` with `!title_screen_active && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal && !scr_vn_is_active()` and use `_raw_click` for choice selection (checking affordability before executing):
     ```gml
     var _can_afford = true;
     if (variable_struct_exists(_choice, "req_material") && variable_struct_exists(_choice, "req_amount")) {
         _can_afford = (obj_GameManager.get_raw_material_count(_choice.req_material) >= _choice.req_amount);
     }
     if (_chov && _raw_click) {
         if (!_can_afford) {
             show_toast("INSUFFICIENT STOCK: Need " + string(_choice.req_amount) + "x " + string(_choice.req_material) + "!", c_red);
             scr_audio_play_ui("cancel");
         } else {
             if (variable_struct_exists(_choice, "req_material") && variable_struct_exists(_choice, "req_amount")) {
                 obj_GameManager.spend_raw_material(_choice.req_material, _choice.req_amount);
             }
             if (variable_struct_exists(_choice, "credits_delta")) obj_GameManager.funds += _choice.credits_delta;
             if (variable_struct_exists(_choice, "standing_terran") && instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_a", _choice.standing_terran);
             if (variable_struct_exists(_choice, "standing_colony") && instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_b", _choice.standing_colony);
             if (variable_struct_exists(_choice, "standing_syndicate") && instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_c", _choice.standing_syndicate);
             if (variable_struct_exists(_choice, "morale_delta")) {
                 for (var _mpi = 0; _mpi < array_length(obj_GameManager.facilities.roster_pilots); _mpi++) {
                     var _mp = obj_GameManager.facilities.roster_pilots[_mpi];
                     _mp.morale = clamp((_mp[$ "morale"] ?? 70) + _choice.morale_delta, 0, 100);
                     _mp.resolve = _mp.morale;
                 }
             }
             if (variable_struct_exists(_choice, "pilot") && is_struct(_choice.pilot)) {
                 var _np = json_parse(json_stringify(_choice.pilot));
                 if (!variable_struct_exists(_np, "id") || _np.id == "") _np.id = "pilot_event_" + string(obj_GameManager.current_turn) + "_" + string(irandom(9999));
                 if (!variable_struct_exists(_np, "character_id") || _np.character_id == "") _np.character_id = _np.id;
                 scr_pilot_ensure_stats(_np);
                 array_push(obj_GameManager.facilities.roster_pilots, _np);
             }
             if (variable_struct_exists(_choice, "flyoff_bonus_pts")) {
                 obj_GameManager.event_flyoff_bonus_pts = (variable_instance_exists(obj_GameManager, "event_flyoff_bonus_pts") ? obj_GameManager.event_flyoff_bonus_pts : 0) + _choice.flyoff_bonus_pts;
             }
             if (variable_struct_exists(_choice, "market_share_delta")) {
                 obj_GameManager.pmc_market_share_pct = min(100, obj_GameManager.pmc_market_share_pct + _choice.market_share_delta);
             }
             obj_GameManager.active_event_popup = undefined;
             break;
         }
     }
     ```
  3. Also guard `pilot_add_xp()` (`obj_GameManager/Create_0.gml:118`) with `((_plt[$ "id"] ?? "") == _pilot_id || (_plt[$ "character_id"] ?? "") == _pilot_id)` so no legacy save pilot can ever crash XP gain.
- **Verify:** `python tools/sim_economy_pacing.py` -> all 5 `a009_*` `[RC2 AUDIT]` flags `True`.

---

### `[A-010]` P0 (+ `[A-008]` Design Options) — Fix `[T] TWIN ATTACK` Weapon Mismatch, Log Bug & Wingman Cost
- **Files & Lines:** `objects/obj_BattleManager/Create_0.gml` (`L4898-4978`, `L6263-6279`, `L6343-6364`), `Step_0.gml` (`L299-317`, `L590-625`), `Draw_64.gml` (`L848-870`)
- **Root Cause:**
  1. **Silent Dead-Click (`Step_0.gml:590-608`):** When `twin_attack_armed` is true (e.g., `selected_weapon == 1` melee `range_max=1`), clicking a distant enemy (`dist=3`) fails the `selected_weapon` range check silently even though weapon `0` (`90mm MG`, `range 1-3`) is in range.
  2. **Broken Error Log (`Create_0.gml:6277`):** When `_twin_chk.eligible == true` (`reason == "READY"`) but `_cur_u.current_ap < _w.ap_cost`, `L6277` logs `"[TWIN ATTACK] Unavailable: READY."` instead of `"Insufficient AP"`.
  3. **Zero Wingman Cost (`Create_0.gml:4940-4973`, `L6343-6364`):** `_wing` never pays AP or Heat, letting an exhausted `0 AP` wingman fire infinitely via Twin Attack.
- **GML Fix Spec (Weapon Auto-Select & Log Fix — Mandatory):**
  - Add helper `find_usable_weapon_for_target(_u, _target)` in `Create_0.gml` returning the highest-damage weapon in `[_u.weapons]` with `_u.current_ap >= _w.ap_cost`, `_dist >= _w.range_min && _dist <= _eff_max`, and valid airborne melee check.
  - In `Step_0.gml:590-608`, if `twin_attack_armed` is true and `_w` is out of range or unaffordable, fall back to `find_usable_weapon_for_target(_cur_u, _target)` (and sync `selected_weapon`) before running range rejection; if none exists, log `"[TWIN ATTACK] No weapon in range / insufficient AP for " + _target.callsign` + `scr_audio_play_ui("cancel")`.
  - In `Create_0.gml:6277`, replace `(_twin_chk.reason != "" ? _twin_chk.reason : "Insufficient AP")` with `(!_twin_chk.eligible ? _twin_chk.reason : "Insufficient AP (" + string(_w.ap_cost) + " AP required)")`.

#### Team Design Options for Wingman Cost (`A-010` / `A-008` — Leave Choice to Team)
| Option | Rule & GML Impact | Sim Counterfactual (`sim_difficulty_balance.py`) | QA / Test-Seam Compatibility |
|---|---|---|---|
| **Option A1 (Balanced Strict)** | `get_twin_attack_partner()` requires `(_wing.current_ap >= 2)` and `!(_wing[$ "is_overheated"] ?? false)`; `start_battle_cinematic()` deducts `2 AP` + `floor(_twin_wpn.heat_cost * 0.5)` from `_twin_wing`. | E2 `[STD]` PairBurst `+30.7%` (vs `+47.3%` cur); E3 `+32.0%` (vs `+48.7%`); E4 Ouroboros `+30.2%` (vs `+42.7%`). Eliminates 0-AP wingman spam cleanly. | 100% compatible with `test_refined_combat_system.py` Section 10 (`1.65`, `0.65`, `"TWIN"` precedence). |
| **Option A2 (Co-Fire Stamina)** | Require `(_wing.current_ap >= 1)`; deduct `1 AP` + full `_twin_wpn.heat_cost` + `10 SP` from `_twin_wing`; keep `1.65x`. | E2 `[STD]` `+30.7%`; E3 (`7 AP`) `+48.7%`; E4 `+30.2%`. Lets a wingman move then still co-fire, gated by Heat & SP. | 100% compatible with `test_refined_combat_system.py` Section 10. |
| **Option A3 (`1.45x` Multiplier / `0 AP` Wingman)** | Keep `0 AP` wingman availability so adjacency (`hex_dist == 1`) is the only puzzle, but lower Twin multiplier `1.65 -> 1.45` (keeping `0.65` armor pierce). | E2 `[STD]` `+39.3%`; E4 Ouroboros `+35.6%` (`+92.3%` single-hit spike vs `+120.6%` cur). | **TEST-SEAM WARNING:** `tools/test_refined_combat_system.py:163` asserts `"1.65" in create_gml`. If Option A3 is chosen, `[Machine-A]` MUST update line `163` (and `tools/sim_difficulty_balance.py` `twin_mult`) in the same commit. |

---

### `[A-011]` P0 (+ `[A-008]` Siege Cushion) — Fix Map 24 Flagship Siege Wave Stacking & Telemetry
- **Files & Lines:** `objects/obj_BattleManager/Create_0.gml` (`L8209-8214`, `L8240-8290`), `Step_0.gml` (`L878-879`, `L1286-1290`), `Draw_64.gml` (`L95-97`, `L111-116`)
- **Root Cause:**
  1. `process_flagship_siege_turn_step()` (`Create_0.gml:8243-8249`) unconditionally spawns Wave 2 at `turn_number >= 2` and Wave 3 at `turn_number >= 3` even when Wave 1/2 hostiles are still alive (`PeakH=4` dogpile).
  2. `AUTO_SIM` (`Step_0.gml:1286-1290`) advances `turn_number` randomly via `if (irandom(5) == 0)` instead of after each full hostile squad turn.
  3. `Draw_64.gml:96` displays `GOAL: REPEL SIEGE (WAVE X/3)` with no next-wave trigger warning and no `PD FLAK` damage readout.
- **Concrete Sim Finding (`simulate_rc2_flagship_siege_counterfactual()`):**
  - Moving from `CURRENT_0AP` (`12/12` wins, `PeakH=4` in E1, `10.3%` SurvHP in E1 `IRONMAN`) to `RC2_GATED` / `RC2_GRACE` (`AvgPeakHostiles=3.00`, zero 4-hostile dogpiles) causes **E1 `IRONMAN` to reach Turn 7 and hit `0.0%` SurvHP (`11/12` wins)** because Wave 1+2 chip damage accumulates over one extra turn when `def_tier == 2` PD Flak is only `34` DMG and player Tier-1 Hephaestus suits have `680 HP`.
  - **Recommended E1 Cushion alongside Wave Gating (`A-008` + `A-011`):** In `is_flagship_siege_battle`, either (a) grant `+10` PD Flak baseline (`28 + _def_tier * 8`, or strike `2` guaranteed hostiles in Wave 1–2) or (b) apply `0.85x` E1-only Wave 1/2 hostile weapon scaling on Map 24 so `RC2_GATED` / `RC2_GRACE` achieves `12/12` wins without E1 `IRONMAN` dropping below ~`18%` HP.
- **GML Fix Spec:**
  1. **Wave Gating (`Create_0.gml:8243-8249`):** Count living hostiles (`_living_pre = 0`) before spawning, and gate Wave 2/3 on either `_living_pre == 0` OR a `+1T` grace cap (`turn_number >= 3` for W2, `turn_number >= 5` for W3):
     ```gml
     var _living_pre = 0;
     for (var _lpi = 0; _lpi < array_length(units); _lpi++) {
         if (units[_lpi].team == "HOSTILE" && !units[_lpi].is_destroyed) _living_pre++;
     }
     if (siege_wave == 1 && (_living_pre == 0 || turn_number >= 3)) {
         siege_wave = 2;
         spawn_flagship_siege_wave(2);
     } else if (siege_wave == 2 && (_living_pre == 0 || turn_number >= 5)) {
         siege_wave = 3;
         spawn_flagship_siege_wave(3);
     }
     ```
     *(Preserve `check_combat_resolution()` `L8209-8214` so clearing a wave early still immediately advances to the next wave as required by `test_flagship_siege_mechanic.py`.)*
  2. **Deterministic `AUTO_SIM` Turn Step (`Step_0.gml:1286-1290`):** Track `auto_sim_round_actions` (incrementing once per hostile unit cycle) and advance `turn_number++` + `process_flagship_siege_turn_step()` deterministically once per full round instead of `irandom(5) == 0`.
  3. **Map 24 HUD Telemetry (`Draw_64.gml:95-97`):** Keep `"GOAL: REPEL SIEGE (WAVE " + string(siege_wave) + "/3)"` (test-asserted!) and append `" | NEXT WAVE: CLEAR OR T" + string(siege_wave == 1 ? 3 : 5) + " | PD FLAK: " + string(_flak_dmg) + "x1-2/T"` when `siege_wave < 3` (or `" | FINAL WAVE | PD FLAK: " + string(_flak_dmg) + "x1-2/T"` at Wave 3).
- **Verify:** `python tools/sim_difficulty_balance.py` -> `a011_siege_wave_gated: True`, plus `python tools/test_flagship_siege_mechanic.py`.

---

### `[A-013]` P1 — Guard `pending_poaching_offer` & Persist/Reset Modals in `scr_save_system.gml`
- **Files & Lines:** `objects/obj_HQTerminal/Draw_64.gml` (`L15-17`, `L10640`), `objects/obj_HQTerminal/Step_0.gml` (`L483-504`), `scripts/scr_save_system/scr_save_system.gml` (`L25-115`, `L340-465`)
- **Root Cause:**
  1. `pending_poaching_offer` (`Draw_64.gml:10640`), `pending_ultimatum`, `show_turn_briefing_modal`, and `active_tutorial_modal` are not included in `_modal_blocking` (`L17`), and `L10640` renders even over `title_screen_active`, `_siege_modal_open`, `_game_over_open`, or `scr_vn_is_active()`.
  2. `scr_save_game()` / `scr_load_game()` omit `story_episodes_seen` and leave transient modals (`pending_ultimatum`, `pending_poaching_offer`, `pending_sector_defense`, `pending_raid`, `active_event_popup`) untouched on slot load, causing cross-slot leakage.
- **GML Fix Spec:**
  1. Add `pending_poaching_offer`, `pending_ultimatum`, `show_turn_briefing_modal`, and `active_tutorial_modal != ""` to `_modal_blocking` (`Draw_64.gml:17`) and `_hq_modal_blocked` (`Step_0.gml:483-504`), and guard `L10640` with `!title_screen_active && !_siege_modal_open && !_game_over_open && !showing_victory_modal && !showing_retire_modal && !scr_vn_is_active()`.
  2. In `scr_save_game()`, persist `story_episodes_seen` (if exists) and `pending_poaching_offer` / `pending_ultimatum` / `active_event_popup` (or explicitly clear them on `scr_load_game()` via `else` / reset defaults: `obj_GameManager.pending_poaching_offer = undefined; obj_GameManager.pending_ultimatum = undefined; obj_GameManager.pending_sector_defense = undefined; obj_GameManager.pending_raid = undefined; obj_GameManager.active_event_popup = undefined;`).
- **Verify:** `python tools/test_main_gameplay_loop.py` & `python tools/test_release_readiness.py`.

---

### `[A-014]` P1 — Fix `>> NEW CAMPAIGN <<` State Leakage After Game Over / Mid-Session
- **Files & Lines:** `objects/obj_HQTerminal/Draw_64.gml` (`L12320-12377`, `L15793-15806`)
- **Root Cause:** Clicking `>> NEW CAMPAIGN <<` resets `deployable_mechs`, victory flags, and `offensive_broken_turns`, but leaks `current_turn`, `timeline_era`, `obj_FactionManager.territory_database`, `faction_standing`, `mass_production_contracts`, `certified_blueprints`, `active_faction_crisis`, research unlocks (`scr_research_init()`), and transient modals from the prior run.
- **TEST-SEAM WARNING:**
  - `tools/test_flagship_siege_mechanic.py:130-133` slices `obj_HQTerminal/Draw_64.gml` using `slice_between(hq_draw, "apply_ng_plus_legacy()", "active_tab = 0;")` and asserts literal inline presence of:
    1. `obj_GameManager.flagship_captured_game_over = false;`
    2. `obj_GameManager.flagship.under_siege = false;`
    3. `_rf_s.offensive_broken_turns = 0;`
  - `[Machine-A]` MUST keep those inline statements/anchors between `apply_ng_plus_legacy()` and `active_tab = 0;` (or update `test_flagship_siege_mechanic.py` in the same commit).
- **GML Fix Spec:**
  Add `reset_campaign_state()` on `obj_GameManager` and `reset_faction_campaign_state()` on `obj_FactionManager` (or call `scr_research_init()` + reinitialize turn/era/standings/contracts/territory_database/blueprints/crises/nodes/roster/modals) right BEFORE `apply_campaign_difficulty(...)`, `apply_campaign_mutators(...)`, and `apply_ng_plus_legacy()` inside `if (_tb.id == "NEW")` (`Draw_64.gml:12320-12377`), and ensure `territory_database` is rebuilt + `scr_territory_recalculate_control_percentages()` is called so `current_turn == 1`, `timeline_era == 0` (or `1`), and `certified_blueprints == []`.
  - Keep `obj_GameManager.flagship_captured_game_over = false;`, `obj_GameManager.flagship.under_siege = false;`, and `_rf_s.offensive_broken_turns = 0;` inline between `apply_ng_plus_legacy()` and `active_tab = 0;`.
- **Verify:** `python tools/sim_economy_pacing.py` -> all 4 `a014_new_campaign_resets_*` `[RC2 AUDIT]` flags `True`, plus `python tools/test_flagship_siege_mechanic.py`.

---

## Phase 2 — First-10-Min, Crucible/Calibration & Quick-Controls UX

### `[A-003]` P2 — Title / Load Modal Slot Metadata Polish
- **Files & Lines:** `objects/obj_HQTerminal/Draw_64.gml` (`L12789`, `L13243-13316`), `scripts/scr_save_system/scr_save_system.gml` (`L642-691`)
- **Root Cause:** `scr_save_get_slot_meta()` and `save_modal_mode` (`L13283`) already render `commander | Turn X (Era Y) | Z Cr | [Difficulty]`, so core metadata is present; remaining gaps are un-surfaced `timestamp` / fleet count in `save_modal_mode`, and stale hardcoded `"A saved campaign (Slot 1)"` in `show_boot_continue_modal` (`L12789`, if retained rather than retired by `A-023`).
- **GML Fix Spec:**
  1. In `scr_save_get_slot_meta()` (`scr_save_system.gml:665-675`), include `fleet_count: (is_struct(_gs) && variable_struct_exists(_gs, "inventory") && is_struct(_gs.inventory) && is_array(_gs.inventory[$ "deployable_mechs"])) ? array_length(_gs.inventory.deployable_mechs) : 0`.
  2. In `Draw_64.gml:13283`, append `" | Fleet: " + string(_meta[$ "fleet_count"] ?? 0) + (_meta.timestamp != "" ? (" | " + string(_meta.timestamp)) : "")` and format `funds` cleanly.
  3. On Title Screen `[CONTINUE]` button (`L12302`), optionally show compact last-played metadata from `save_slot_cache[0]` (Autosave) or most recent slot.
- **Verify:** `python tools/test_main_gameplay_loop.py` & `python tools/test_release_readiness.py`.

---

### `[A-004]` P2 — In-Battle Quick-Controls Overlay (`[F1]` / `[?]` Button)
- **Files & Lines:** `objects/obj_BattleManager/Create_0.gml`, `Step_0.gml` (`L210-415`), `Draw_64.gml` (`L120-165`), `objects/obj_HQTerminal/Step_0.gml` (`L329-340`)
- **Root Cause:** `obj_HQTerminal` opens `PMC_MANUAL` on `[F1]`/`[H]`, whereas in `obj_BattleManager/Step_0.gml:392`, `[H]` is already bound to `deployment_deck_active` and `[F1]` does nothing; players have no 1-key in-battle reference card outside Settings Tab 1 (`[F2]`).
- **GML Fix Spec:**
  1. Initialize `show_controls_help_modal = false;` in `obj_BattleManager/Create_0.gml`.
  2. In `obj_BattleManager/Step_0.gml` (before `switch (state)`), bind `if (keyboard_check_pressed(vk_f1)) { show_controls_help_modal = !show_controls_help_modal; scr_audio_play_ui("click"); }` and allow `vk_escape` to close `show_controls_help_modal` cleanly. Include `show_controls_help_modal` in `_hud_modal_open` (`Draw_64.gml`) and `_hud_blocked` (`Step_0.gml`).
  3. Add a compact `[F1] ?` chip on the BattleManager top-right bar (`Draw_64.gml`, left of `[C] DUELS` or beside `[GEAR]`, zero overlap at `1366x768`) and render the Quick-Controls modal summarizing Combat hotkeys (`[M]` Move, `[1-4]` Weapons, `[T]` Twin Attack, `[X]` Stance, `[B]` Brace, `[K]` Pilot Skill, `[O]` Orbital Strike, `[U]` Auto-Battle, `[C]` Duels, `[V]` Mute, `[ESC]` Cancel/Close), Flagship Siege rules, and HQ deck keys (`[1-6]`, `[F1/H]`, `[SPACE]`). *(Never rebind `[H]` in `BattleManager` so Deployment Deck stays intact.)*
- **Verify:** `python tools/test_refined_combat_system.py` & `python tools/test_release_readiness.py`.

---

### `[A-008]` P2 — Early-Era Flagship Siege Cushion & Twin Attack Balance
- **Files & Lines:** `objects/obj_BattleManager/Create_0.gml` (`L4898-4979`, `L5663-5667`, `L8243-8249`)
- **Spec:** Fully governed by the `[A-010]` Twin Attack options (`A1`/`A2`/`A3`) and `[A-011]` Map 24 wave gating + E1 `IRONMAN` PD-Flak/hostile cushion (`28 + _def_tier * 8` PD Flak or E1 Wave 1/2 `0.85x` hull-breach skirmisher scaling) documented in Phase 1.

---

### `[A-015]` P1 — Fix Stale `PMC_MANUAL` (`[F1]`/`[H]`) Tab & Button Copy
- **Files & Lines:** `objects/obj_HQTerminal/Draw_64.gml` (`L181-195`, `L266-277`, `L10840-10867`)
- **Root Cause:** `PMC_MANUAL` instructs players to press `[>> ADVANCE TURN <<]` and lists obsolete `[TAB 0] R&D LAB`, `[TAB 1] ASSEMBLY`, `[TAB 2] MINING & LOGISTICS`, `[TAB 3] WAR THEATER` instead of the live top-bar tabs (`[1] WAR MAP`, `[2] HANGAR`, `[3] R&D FORGE`, `[4] CONTRACTS`, `[5] FLAGSHIP`, `[6] PILOTS`, `NEXT DAY >`).
- **GML Fix Spec:** Rewrite `Draw_64.gml:10848-10867` verbatim to match live controls:
  - Turn advance: `[SPACE] or click [NEXT DAY >] on the top-right bar`.
  - Pillars: `[1] WAR MAP`, `[2] HANGAR`, `[3] R&D FORGE`, `[4] CONTRACTS`, `[5] FLAGSHIP`, `[6] PILOTS`.
  - Shortcuts: `[1-6] Switch Decks | [Q]/[E] Subtabs | [SPACE] Next Day | [L] Turn Log | [F1/H] Field Manual | [O] Settings | [M] Mute | [F5/F9] Save/Load | [ESC] Close`.
- **Verify:** `python tools/test_onboarding_tutorial_pipeline.py` & manual `[F1]` inspection.

---

### `[A-016]` P1 — Decouple Crucible Quench Bath vs. Advanced Ops & Surface Starter Target Hint
- **Files & Lines:** `objects/obj_HQTerminal/Create_0.gml` (`L790-791`), `Draw_64.gml` (`L3450-3888`, `L4131-4200`)
- **Root Cause:**
  1. Primary quench bar (`OIL_QUENCH`/`CRYO_LN2`/`PLASMA_ANNEAL`/`MAGNETIC_PULSE` at `Draw_64.gml:3837-3840`) and `[+ ADVANCED OPS]` bar (`ARC_SMELT`/`VACUUM_INDUCTION`/`PLASMA_SINTERING`/`CRYO_QUENCH` at `L3891-3894`) both overwrite `crucible_process_method`, and `crucible_resolve_quench()` (`Create_0.gml:789`) only recognizes `"OIL_QUENCH"` and `"CRYO_LN2"` (so `"CRYO_QUENCH"` never triggers Cryo LN2 timing).
  2. Undiscovered starter alloy cards (`Draw_64.gml:4185-4200`) hide `2200-2500C, <1200 PSI` behind `??? UNDISCOVERED` unless hovered/clicked.
- **GML Fix Spec:**
  1. Introduce `crucible_quench_bath = "OIL_QUENCH";` (`Create_0.gml`) for the 4 primary quench baths (`OIL_QUENCH`, `CRYO_LN2`, `PLASMA_ANNEAL`, `MAGNETIC_PULSE`) while keeping `crucible_process_method` (`ARC_SMELT`, `VACUUM_INDUCTION`, `PLASMA_SINTERING`, `CRYO_QUENCH`) dedicated to `[+ ADVANCED OPS]`. Update `crucible_resolve_quench()` (`Create_0.gml:789-791`) to check `crucible_quench_bath` (and give `CRYO_QUENCH` a clean secondary bonus if desired).
  2. Render a 1-line inline starter hint (`"STARTER RECIPE: 2x Tungsten (W) + 1x Silica (C) @ 2200-2500C, <1200 PSI"`) above `[COOK & QUENCH]` whenever `!discovered_master_alloys.vanguard_comp`.
- **Verify:** `python tools/test_debug_mech_builder_and_mining.py`.

---

### `[A-017]` P1 — Clarify 4-Stage Mech Calibration Rules & Fix Stage 4 Hold Lag
- **Files & Lines:** `objects/obj_HQTerminal/Draw_64.gml` (`L6531-6681`), `Step_0.gml` (`L128-223`)
- **Root Cause:**
  1. Stage 1 (`Draw_64.gml:6543`, `6568`): shows `Score: X/8` instead of `Weld X/4` and restricts clicks to `_mw_x + 120..560`.
  2. Stage 2 (`L6570-6620`): hides the `-9%` same-leg repeat penalty, so pressing `[A]` twice drops torque silently.
  3. Stage 3 (`L6622-6664`): fails to tell mouse users they can only click an **adjacent** tile (`_is_adj`), making non-adjacent clicks feel broken.
  4. Stage 4 (`L6678` vs `Step_0.gml:213-223`): `build_mg_react_charging = true` on mouse press is set in `Draw_64.gml` (after `Step_0.gml` already ran), causing a 1-frame charge lag / missed tap.
- **GML Fix Spec:**
  1. Stage 1: display `"WELD SEAMS: " + string(build_mg_weld_idx) + "/4  |  SCORE: " + string(build_mg_weld_score) + "/8"` and expand the click box to the full modal interior.
  2. Stage 2: change footer instruction (`L6620`) to `"MANDATORY: ALTERNATE [A] & [D] (repeating a leg drops -9%!) -- Hold GREEN 62-84%, avoid RED 92%+!"`.
  3. Stage 3: update header (`L6623`) to `"LOCKS: " + string(build_mg_locks) + "/4 -- Move 1 ADJACENT tile at a time (WASD / Arrows / Click highlighted tile)!"`.
  4. Stage 4: move mouse-hold detection into `obj_HQTerminal/Step_0.gml:213` using `point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), ...)` on `mouse_check_button_pressed(mb_left)` so `build_mg_react_charging = true` activates immediately in `Step_0.gml`, removing the mutation from `Draw_64.gml:6678`.
- **Verify:** `python tools/test_main_gameplay_loop.py`.

---

### `[A-018]` P1 — Fix HQ/Battle Hotkey Collisions & `COMBAT_STATE.CLASH_PROMPT` Disposition
- **Files & Lines:** `objects/obj_HQTerminal/Step_0.gml` (`L548-555`), `objects/obj_BattleManager/Step_0.gml` (`L216-218`, `L397`, `L610-621`), `Create_0.gml` (`L339-340`), `Draw_64.gml` (`L432`, `L767-769`, `L1843-1896`)
- **Root Cause:**
  1. `HQTerminal/Step_0.gml:548-555` launches `rm_combat` on `[S]` or `[C]` from **any** HQ tab without checking `active_tab == 3` or sector validity.
  2. `BattleManager/Step_0.gml:220-222` binds `[R]` to Reset Camera, colliding with `[R]` `reorganize_stack()` at `L397` (both execute on the same frame!).
  3. `COMBAT_STATE.CLASH_PROMPT` (`Draw_64.gml:1843-1896`) is unreachable in live play because `Step_0.gml:610-621` calls `open_clash_prompt()` and immediately calls `resolve_clash_prompt()` on the same frame.
- **GML Fix Spec (Hotkeys — Mandatory):**
  1. Guard `HQTerminal/Step_0.gml:548` with `if (active_tab == 3 && earth_view_mode == "GLOBAL" && selected_territory_id != "")` and validate hostility/range (matching top-bar Quick Battle logic) before calling `room_goto(rm_combat)` — or route to `active_tab = 3` with a toast if no hostile target is selected.
  2. Move `BattleManager` Camera Reset (`Step_0.gml:220-222`) from `[R]` to `[Home]` (or `[G]` / `[F2]`) so `[R]` belongs exclusively to `[R] REORDER` (`reorganize_stack`) as labeled in `Draw_64.gml:768`.

#### Team Design Options for `COMBAT_STATE.CLASH_PROMPT` (`A-018` — Leave Choice to Team)
| Option | Rule & GML Impact | UX & Gameplay Tradeoff | QA / Test Compatibility |
|---|---|---|---|
| **Option B1 (Opt-In Prompt Toggle)** | Add `clash_prompt_enabled = false` (persisted or toggled via `[P]` / Settings Tab 1 / top-bar `[P] CLASH`). In `Step_0.gml:610-621`, if `clash_prompt_enabled` and not `twin_attack_armed`, call `open_clash_prompt(...)`, set `clash_prompt.just_opened = true`, and leave `state = COMBAT_STATE.CLASH_PROMPT` open instead of calling `resolve_clash_prompt()` synchronously. | Preserves fast 1-click `[X]` combat by default while restoring access to the 5-option Pre-Clash forecast menu (`CHARGE`/`VOLLEY`/`DEFEND`/`RETREAT`/`TWIN`) for tactical players. | Fully preserves `COMBAT_STATE.CLASH_PROMPT` & `resolve_clash_prompt()` checks in `test_refined_combat_system.py` / `test_goal_f_exhaustive.py`. |
| **Option B2 (Retire Modal, Keep Helper)** | Keep `open_clash_prompt()` + `resolve_clash_prompt()` as the internal dispatcher called synchronously by `Step_0.gml:610-621` and `execute_next_queued_order()` (`Create_0.gml:339-340`), remove/retire the unreachable interactive `CLASH_PROMPT` draw modal (`Draw_64.gml:1843-1896`), and surface `[X] STANCE` prominently in the bottom HUD. | Zero modal clutter and zero dead UI branch; permanently removes the per-clash forecast menu. | Must preserve `resolve_clash_prompt()` `"TWIN"` before `_friendly_stack` precedence (`test_refined_combat_system.py:167-172`). |

---

## Phase 3 — Intel Wire, `1366x768` HUD/Modal Polish & QA Hygiene

### `[A-012]` P1 — Wire `galactic_intel_wire` from `datafiles/narrative_events.json` into HQ Ticker
- **Files & Lines:** `objects/obj_HQTerminal/Create_0.gml` (`L346-353`), `objects/obj_GameManager/Create_0.gml` (`L2514-2525`), `datafiles/narrative_events.json` (`L376-413`)
- **Root Cause:** `obj_HQTerminal/Create_0.gml:346-353` initializes `alerts_feed` with 4 static hardcoded strings instead of reading `galactic_intel_wire` (and `events`) loaded from `narrative_events.json`.
- **GML Fix Spec:**
  1. In `obj_GameManager/Create_0.gml:2514-2525` (`load_narrative_events()`), store `galactic_intel_wire = is_array(variable_struct_get(_data, "galactic_intel_wire")) ? _data.galactic_intel_wire : [];`.
  2. Add a pure-ASCII/Latin-1 sanitizer helper or strip non-ASCII on ingest (`scr_sanitize_ascii(_s)`), and in `obj_HQTerminal/Create_0.gml:346-353` populate `alerts_feed` dynamically from `obj_GameManager.galactic_intel_wire` (pushing `headline` strings, filtered optionally by `faction_scope` or era) with the 4 static lines kept only as an empty-array fallback.
- **Verify:** `python tools/test_competitor_rd_timeline_and_events.py` (once `A-024` synced) & `python tools/test_release_readiness.py`.

---

### `[A-019]` P1 — Fix `1366x768` Combat Top-Ribbon & Retreat Toast Collisions
- **Files & Lines:** `objects/obj_BattleManager/Draw_64.gml` (`L113-125`, `L216-220`, `L897-909`)
- **Root Cause:**
  1. At `1366x768`, `_obj_full` draws at `x = _gw * 0.34` (`464px`) with max width `0.32 * _gw` (`437px`, right edge `901px`), overlapping `_cd_x = _gw - 545` (`821px`) by up to `80px`.
  2. `siege_retreat_toast_timer` (`L897-909`) draws at `y = 86..118`, directly colliding with the Active Unit Status HUD (`_stat_y = 78..128`, `L216-220`).
- **GML Fix Spec:**
  1. Clamp `_obj_max_w = max(180, _cd_x - floor(_gw * 0.34) - 12);` and compute `_obj_sc = min(0.76, _obj_max_w / max(1, string_width(_obj_full)));` (elide with `"..."` if `_obj_sc < 0.72`).
  2. Relocate `siege_retreat_toast_timer` (`L899`) below the Active Unit Status HUD (`_st_y = (_has_top_ribbon ? 136 : 112);`) or centered above the bottom action bar (`_st_y = _gh - 180;`) so it never touches `y = 78..128`.
- **Verify:** Live `1366x768` visual inspection under `C-004` + `python tools/test_flagship_siege_mechanic.py`.

---

### `[A-020]` P1 — Fix AAR, Rival Dossier & Audience Room Text Overflows
- **Files & Lines:** `objects/obj_BattleManager/Draw_64.gml` (`L977-985`, `L1095-1116`), `objects/obj_HQTerminal/Draw_64.gml` (`L9121-9155`, `L15342-15371`)
- **Root Cause:**
  1. `BattleManager/Draw_64.gml:1095, 1103, 1113, 1115` use unclamped `draw_text` inside `_mw_w = 680`.
  2. `HQTerminal/Draw_64.gml:9139-9154` hardcodes `70px` quote boxes (`+26..+96`, `+101..+171`) in Rival Dossier Rivalry Wire.
  3. `HQTerminal/Draw_64.gml:15344-15371` hardcodes `_aud_qb_h = 110` (`y = _ay + 142..252`) above `[1] OFFER TRADE TRIBUTE` (`_ab_y0 = _ay + 266`).
- **GML Fix Spec:**
  1. Wrap or width-clamp (`draw_text_ext(..., 18, _mw_w - 60)` / `min(0.95, (_mw_w - 60) / max(1, string_width(_txt)))`) all lines at `BattleManager/Draw_64.gml:1095-1116`, advancing `_y` dynamically via `string_height_ext` before `_banter_y`.
  2. In `HQTerminal/Draw_64.gml:9139-9154`, compute `_q1_h = max(48, ceil(string_height_ext(..., 17, floor((_rd_body_w - 28) / 0.74)) * 0.74) + 26)` and `_q2_h` dynamically, expanding `_rd_body_h` or clipping cleanly with `10px` padding.
  3. In `HQTerminal/Draw_64.gml:15344-15371`, compute `_aud_txt_h = ceil(string_height_ext(_aud_cur_q.body, 16, floor((_aud_qb_w - 24) / 0.72)) * 0.72)`, set `_aud_qb_h = max(110, 46 + _aud_txt_h)`, and set `_ab_y0 = _aud_qb_y + _aud_qb_h + 14;` so there is always `>= 12px` clearance above `[1] OFFER TRADE TRIBUTE`.
- **Verify:** `python tools/test_release_readiness.py` & `1366x768` `C-004` visual sweep.

---

### `[A-021]` P1 — Fix `[OD]` Indicator, `[OD: XT]` Timer, Top-Level Overdrive Button & `twin_ui_hovered` Lag
- **Files & Lines:** `objects/obj_BattleManager/Create_0.gml` (`L4091-4104`, `L4395-4408`), `Step_0.gml` (`L285-286`), `Draw_64.gml` (`L290-311`, `L759-776`, `L847-858`)
- **Root Cause:**
  1. `Draw_64.gml:306` appends `(_u_will >= 130 ? "[OD]" : "")` to **any** unit (even non-Aces or spent Aces whose `ace_skill_used == true`).
  2. Active `ace_overdrive_turns > 0` has no countdown tag (`[OD: XT]`) on the HUD.
  3. `[ACE OVERDRIVE]` is buried inside `[+ TACTICS]` (`L765`).
  4. `twin_ui_hovered` (`L847-858`) is written in `Draw_64.gml`, which runs **after** `Step_0.gml:285-286` (`_hud_blocked`), causing 1-frame click-through onto the hex map behind the Twin button.
- **GML Fix Spec:**
  1. Replace `(_u_will >= 130 ? "[OD]" : "")` (`L306`) with:
     ```gml
     var _od_tag = ((_cur_u[$ "ace_overdrive_turns"] ?? 0) > 0)
         ? ("[OD:" + string(_cur_u.ace_overdrive_turns) + "T]")
         : (is_ace_overdrive_ready(_cur_u) ? "[ACE READY]" : "");
     ```
  2. Surface a compact `[K/ACE] OVERDRIVE` chip beside `[+ TACTICS]` (or above `_help_y` alongside `[T] TWIN ATTACK`) whenever `is_ace_overdrive_ready(_cur_u)` is true.
  3. Compute Twin button bounds (`_tw_btn_x`, `_tw_btn_y`, `_tw_btn_w`, `_tw_btn_h`) inside `Step_0.gml:285` (or share a single `get_twin_button_rect()` helper called by both `Step_0.gml` and `Draw_64.gml`) so `_hud_blocked` blocks hex clicks on the exact frame the cursor enters the button.
- **Verify:** `python tools/test_refined_combat_system.py`.

---

### `[A-022]` P2 — First-10-Min Clarity, Plain-English Title Screen, Contracts Surface & `skip_tutorial()` Schema
- **Files & Lines:** `rooms/rm_init/RoomCreationCode.gml` (`L1`), `objects/obj_AudioManager/Create_0.gml` (`L11`, `L35`), `objects/obj_HQTerminal/Draw_64.gml` (`L181-190`, `L12232-12286`, `L12500`, `L14474-14500`), `objects/obj_GameManager/Create_0.gml` (`L950-975`)
- **Root Cause:**
  1. Title Screen uses opaque abbreviations (`+8T/+4Tri`, `KIA`, `SCARCITY`, `ARMS RACE`, `LETHAL KIA`, `SOL SHUFFLE`) with no plain-English explanation.
  2. 3-slide intro (`L14474-14500`) lacks a persistent 1-line bottom CTA telling new players what to do next (`[SPACE / CLICK TO CONTINUE]`).
  3. `[4] CONTRACTS` (`L181-190`) is hidden inside `[+MORE]`, hiding early income/missions.
  4. `skip_tutorial()` (`obj_GameManager/Create_0.gml:950-975`) creates `ms_salvager_starter_01` without `chassis_id`, `mech_type`, `power_output`, `speed`, `part_composition`, or calling `sync_sortie_ids()`.
  5. Cold boot launches muted (`rm_init:1`, `obj_AudioManager/Create_0.gml:11`) with no Title Screen sound cue.
- **GML Fix Spec (Mandatory Items):**
  1. **Title Screen Copy (`HQTerminal/Draw_64.gml:12234-12267`):** Expand difficulty descriptions to plain English (`"175k Cr, +8 Tungsten/+4 Tritium | +35% Pay & Salvage | -25% Enemy DMG | Pilot Permadeath OFF"`), and render a 1-line hover/active mutator subtitle (`SCARCITY: +40% Salvage, tighter credits`, `ARMS RACE: Faster rival R&D`, `LETHAL KIA: Permadeath ON`, `SOL SHUFFLE: Randomized theater`).
  2. **3-Slide Intro CTA (`L14500+`):** Add centered bottom prompt `"PRESS [SPACE] OR CLICK [NEXT SLIDE >>] TO CONTINUE  |  [SKIP INTRO] AVAILABLE"`.
  3. **Surface `[4] CONTRACTS` (`L181-195`):** Move `{ id: 2, name: "[4] CONTRACTS" }` into `_core_decks` (`[1] WAR MAP`, `[2] HANGAR`, `[3] R&D FORGE`, `[4] CONTRACTS`) and keep `[5] FLAGSHIP`, `[6] PILOTS` in `_adv_decks` behind `[+MORE]` (adjusting `_d_w` from `108` to `88` so `4 * (88 + 3) = 364px`, `426 + 364 + 66 = 856 < 934`).
  4. **`skip_tutorial()` Full Schema (`obj_GameManager/Create_0.gml:950-975`):** Add `chassis_id: "pmc_aegis_visor"`, `mech_type: "pmc_aegis_visor"`, `power_output: 12`, `speed: 62`, `part_composition: { head: { id: "hd_aegis_sensor", name: "Aegis Panoramic Visor" }, core: { id: "cr_vanguard", name: "Hephaestus Standard Core" }, weapon: { id: "wp_starter_mg_90", name: "90mm Machine Gun", damage: 75 } }`, and invoke `sync_sortie_ids();` right after `selected_sortie_indices = [0];`.

#### Team Design Options for Cold-Boot Audio (`A-022` — Leave Choice to Team)
| Option | Rule & GML Impact | First-10-Min UX & Test Tradeoff | QA / Test Compatibility |
|---|---|---|---|
| **Option C1 (Safe Muted Boot + Hero Unmute CTA)** | Keep `master_muted = true` at boot (`rm_init:1`, `obj_AudioManager/Create_0.gml:11`, `scr_get_default_settings()`), and draw a pulsing `[SOUND: MUTED -- CLICK OR PRESS (M) TO UNMUTE]` button prominently on Title Screen (`Draw_64.gml:12290`) + a 1-time boot toast. | Respects desktop/workplace expectations for silent launch while making audio activation unmissable. | Zero risk to `test_release_readiness.py` Check 19 or `test_settings_and_mute.py`. |
| **Option C2 (Comfortable Default Gain + Instant Mute)** | Set `master_muted = false`, `master_volume = 0.65`, `bgm_volume = 0.42` in `scr_get_default_settings()` (`scr_save_system.gml`) & `obj_AudioManager/Create_0.gml:6-11`, remove `audio_master_gain(0.0);` from `rm_init/RoomCreationCode.gml:1`, and place `[SOUND: ON (M)]` on Title Screen. | Immediate Iwatsuki SNES soundtrack hook on cold boot; eliminates "is my audio broken?" confusion completely. | Verify `test_release_readiness.py` Check 19 (`scr_get_default_settings` keeps all 9 keys) and `test_settings_and_mute.py`. |

- **Verify:** `python tools/sim_economy_pacing.py` -> all 6 `a022_skip_tutorial_*` `[RC2 AUDIT]` flags `True`.

---

### `[A-023]` P2 — Unify Duplicate Grand Victory Modals, Fix `[ESC]` Loop, Retire Dead Modal & Raise Sub-`0.72` Scales
- **Files & Lines:** `objects/obj_BattleManager/Draw_64.gml` (`L300-311`), `objects/obj_HQTerminal/Create_0.gml` (`L30`), `Step_0.gml` (`L457-458`), `Draw_64.gml` (`L2165`, `L10987-10988`, `L12773-12780`, `L13073-13077`, `L13144`, `L13300`, `L14664`, `L14720-14722`)
- **Root Cause:**
  1. Two separate Grand Victory modals exist (`showing_victory_modal` `1200x700` at `Draw_64.gml:10987-10988` vs. Module 2 `880x560` at `L13073-13077`); dismissing at `L13300` leaves `showing_victory_modal` active for 1 frame.
  2. Pressing `[ESC]` at `Step_0.gml:457-458` clears `show_campaign_victory_modal = false` without setting `campaign_victory_shown = true`, so it re-opens immediately on the next frame!
  3. `show_boot_continue_modal` (`Create_0.gml:30`, `Draw_64.gml:12773-12780`) is dead code replaced by the Title Screen.
  4. Sub-`0.72` font scales appear at `HQTerminal/Draw_64.gml:2165` (`0.68`), `L14664` (`0.70`), `L14720-14722` (`0.70`), and `BattleManager/Draw_64.gml:300-311` (`0.70` / compact `_tr_full`).
- **TEST-SEAM WARNINGS (CRITICAL — READ BEFORE EDITING):**
  1. **`show_boot_continue_modal` Removal:**
     - `tools/test_main_gameplay_loop.py:254` asserts `"show_boot_continue_modal"` exists in `obj_HQTerminal/Create_0.gml`.
     - `tools/test_flagship_siege_mechanic.py:135` slices `obj_HQTerminal/Draw_64.gml` using `slice_between(hq_draw, "show_boot_continue_modal = false;", ">> CONTINUE SAVED <<")` and checks `flagship_captured_game_over` / `under_siege` / `offensive_broken_turns` inside it.
     - **`[Machine-A]` Action:** Either remove the dead `show_boot_continue_modal` block AND update both `test_main_gameplay_loop.py:254` and `test_flagship_siege_mechanic.py:135` in the **same `[LANE-A]` commit**, OR keep `show_boot_continue_modal = false;` initialized/cleared cleanly while disabling the dead modal render block.
  2. **Grand Victory Modal Unification:**
     - `tools/test_main_gameplay_loop.py:440-467` and `tools/test_release_readiness.py:645-648` assert **BOTH** `showing_victory_modal` **AND** `MODULE 2: SRW CAMPAIGN HALL OF FAME` (`!showing_victory_modal && !showing_retire_modal`, `obj_GameManager.campaign_won = true;`..`pending_victory_modal = false;`).
     - **`[Machine-A]` Action:** When unifying the `1200x700` and `880x560` Grand Victory modals into a single canonical modal (routing `show_campaign_victory_modal` / `pmc_pct >= 75` through `showing_victory_modal` and `campaign_victory_data`), update `test_main_gameplay_loop.py:440-467` and `test_release_readiness.py:645-648` in the **same `[LANE-A]` commit** so the 15/15 QA suite stays green.
- **GML Fix Spec:**
  1. Fix `Step_0.gml:457-458`: when `[ESC]` closes `show_campaign_victory_modal` or `showing_victory_modal`, also set `campaign_victory_shown = true; obj_GameManager.campaign_victory_shown = true;`.
  2. Route Module 2 victory triggers (`_has_grand_vic || _has_dom_vic`) into `showing_victory_modal = true;` with fallback `campaign_victory_data` so only one unified Victory/Hall of Fame modal ever opens, and ensure dismissing sets `showing_victory_modal = false; campaign_victory_shown = true;`.
  3. Raise font scale floors to `>= 0.72` at `HQTerminal/Draw_64.gml:2165` (`0.72`), `L14664` (`0.72`), `L14720-14722` (`0.72`), and compact `_tr_full` / `_ws_sc` at `BattleManager/Draw_64.gml:300-311` (shortening verbose stacked tags like `[ACE PILOT]` -> `[ACE]` / `[CUSTOM]` so `_tr_sc >= 0.72` and `_ws_sc >= 0.72` at `1366x768`).
- **Verify:** `python tools/test_main_gameplay_loop.py`, `python tools/test_release_readiness.py`, `python tools/test_flagship_siege_mechanic.py`.

---

### `[A-024]` P2 — Next-Build QA Hygiene (`test_competitor_rd_timeline_and_events.py`)
- **Files & Lines:** `tools/test_competitor_rd_timeline_and_events.py` (`L130-137`), `objects/obj_HQTerminal/Draw_64.gml`
- **Root Cause:** `tools/test_competitor_rd_timeline_and_events.py:130` asserts `'ACTIVE TIMELINE ERA:' in hq_text`, which fails on `HEAD 94091e9` after Era header labels were updated in `obj_HQTerminal/Draw_64.gml`.
- **Action for `[Machine-A]`:** Update `test_competitor_rd_timeline_and_events.py:130` (or restore the `'ACTIVE TIMELINE ERA:'` label where appropriate) so `python tools/test_competitor_rd_timeline_and_events.py` exits `0` alongside the 15-suite baseline (`16/16` suites).

---

## `C-004` — Post-Fix Blind-Tester Re-Audit Protocol & Acceptance Rubric (`[Machine-C]`)

**Trigger & Dependency:** `C-004` remains **`OPEN`** (`Blocked by: A-005..A-023`, plus `A-024` for legacy timeline QA parity). Once `[Machine-A]` marks `A-005..A-023` `DONE:<hash>` on `master`, `[Machine-C]` executes the 4-lens re-audit:

### 1. Quantitative Re-Audit Acceptance Gates
| Lens | `C-001` Baseline (`07f6f88`) | `C-004` RC2 Pass Gate | Required Evidence |
|---|---|---|---|
| **Casual (First-10-Min)** | `4/10` Clarity | **`>= 8/10`** | Title audio CTA/default gain clear (`A-022`), plain-English mutators/difficulty (`A-022`), `[4] CONTRACTS` visible without `[+MORE]` (`A-022`), 3-slide intro CTA (`A-022`), accurate `PMC_MANUAL` (`A-015`), Crucible recipe hint & uncollided quench (`A-016`), `skip_tutorial()` full schema (`A-022`). |
| **Skipper (State & Modals)** | `2/8` Screens PASS | **`8/8` PASS** | Zero unguarded modals (`active_event_popup` `A-009`, `pending_poaching_offer` `A-013`), zero pilot XP crash (`A-009`), clean Save/Load without cross-slot modal leak (`A-013`), clean `>> NEW CAMPAIGN <<` full reset (`A-014`), `[S]`/`[C]` Tab-3 restricted (`A-018`), unified Victory modal & `[ESC]` fix (`A-023`). |
| **Visual (`1366x768`)** | `6` HUD/Overflow issues | **`0` Overlaps / Overflows** | Zero top-ribbon overlap with `[C] DUELS` (`A-019`), zero `"CANNOT RETREAT"` collision with Active Unit HUD (`A-019`), zero AAR/Rival Dossier/Audience Room quote clipping (`A-020`), zero sub-`0.72` telemetry scales (`A-023`). |
| **Combat (Mechanics & Controls)** | `6` Twin/Siege/Calib issues | **`0` Dead-Clicks & 100% Parity** | `BEAM_AMPLIFIER` fractional (`A-005`), `sensor_acc_bonus`/`evade_bonus` wired (`A-006`), `resolve_combat_impact()` parity (`A-007`), Twin Attack auto-weapon + wingman cost (`A-010`/`A-008`), Map 24 gated waves + HUD telemetry (`A-011`/`A-008`), Calibration Stages 1–4 clear & zero lag (`A-017`), `[R]` hotkey split + `[F1]` Quick-Controls (`A-004`/`A-018`), `[OD]`/`twin_ui_hovered` fixed (`A-021`). |

### 2. Automated Verification Checklist for `C-004` Sign-Off
1. `python tools/sim_difficulty_balance.py` -> Every `[RC2 CHECK]` field reports `True` (matching chosen `A-010` Option A1/A2/A3) and all 12/12 Flagship Siege scenarios + 3/3 Macro Difficulty presets PASS.
2. `python tools/sim_economy_pacing.py` -> All 15 `[RC2 AUDIT]` flags (`a009_*`, `a022_*`, `a014_*`) report `True`.
3. `python` 15/15 mandatory QA suites + `tools/test_competitor_rd_timeline_and_events.py` (`16/16`) exit `0`.
4. JSON mirror parity check (`characters_roster.json`, `materials_periodic_table.json`, `narrative_events.json`, `solar_mining_nodes.json`) confirms 100% pure ASCII and byte-identical `datafiles/` mirrors.
5. Handover to `[Machine-A]` for final Proton `Igor.exe` compile (`IGOR_EXIT=0`) and live `DISPLAY=:0` `Runner.exe` RC2 smoke verification.
