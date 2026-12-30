# Document 81: Combat Pacing, Ace Salvage, Milestone Era Transitions & Daily Brief Spec
**Version:** 1.0.0 (2026-12-30 — `/grill-me` Locked by User)
**Owners:** `[Machine-A]` / `[Machine-A-Temp]` (`[LANE-A]` GML/UI/Persistence) + `[Machine-C]` (`[LANE-C]` Balance Sim Alignment)
**Backlog Tickets:** `[LANE-A]` **`A-140`**, **`A-141`** (paired with `A-060`)

---

## 1. 3-Mode SRW Duel Toggle (`A-140`)
Keep grunt-vs-grunt turns snappy while showcasing the 3-scene GBA SRW Duel choreography when it matters most:
- **Setting Key (`settings.json`):** Add `duel_mode` (`"ALL"` | `"ACE_BOSS"` | `"OFF"`, default **`"ACE_BOSS"`**), preserving backward compatibility with legacy `duels_enabled` boolean (`false -> "OFF"`, `true -> "ACE_BOSS"` if `duel_mode` absent).
- **UI Toggle:** Expose `[DUELS: ALL / ACE & BOSS / OFF]` in both Title/HQ Settings and the in-battle HUD/Settings modal (`obj_BattleManager`).
- **Trigger Rules when `duel_mode == "ACE_BOSS"`:**
  - **Play full 3-scene SRW Duel cut** whenever the attacker OR defender is:
    1. A **Player-piloted / PMC unit** (`pilot_is_player` or player squad ace),
    2. A **Named Ace / Rival / Hero unit** (`is_ace == true` / `ace_id != ""`),
    3. A **Boss / Flagship Boss** (`is_boss == true`, `BOSS_OUROBOROS`, etc.), OR
    4. A **Twin / Combo Team Attack** (`is_twin_attack == true`).
  - **Fast Hex-Map Resolution** for generic grunt-vs-grunt exchanges (muzzle flash, projectile tracer, damage popup, recoil/shake directly on the tactical grid).

---

## 2. Consolidated 1-Screen Daily Executive Brief (`A-140`)
Reduce turn-start popup fatigue as Fabrication Bays, War Bonds, Material Grants, Rival AI, and Sector Battles all tick per turn:
- **1-Screen Scannable Daily Brief (`show_turn_briefing_modal`):** Group routine turn-start outcomes into 3 clean columns/sections dismissible with a single click (`[ACKNOWLEDGE & CONTINUE]`):
  1. **Foundry & Contracts:** Completed Fabrication Bay batches, War Bond / Short payouts, Eager Faction Material Grants, Exclusivity lockout expirations.
  2. **Sol War Front:** Sector captures, AI skirmish flips, Mining node yields.
  3. **Rival Corp Moves:** Competitor AI stances, market-share shifts, espionage warnings.
- **Separate High-Priority Modals (Unchanged):** True emergencies—**Flagship Siege (`OPERATION FORGE BREACH`)**, **Faction Ultimatums / Last-Stand Crises**, **Foundry Audits**, and **Victory / Game Over**—still pop as dedicated high-priority modals.

---

## 3. Ace & Boss Salvageable Prototype Drops (`A-141`, paired w/ `A-060`)
Make defeating enemy Aces and Bosses tangibly feed the `A-060` inventory-only Hangar refit loop:
- **Drop Trigger:** Defeating a named enemy Ace or Boss in tactical combat awards **1 salvageable prototype part or weapon** into `obj_GameManager.inventory.parts` (tagged `is_salvaged_prototype: true`, `source_ace_name`, and `quality_grade: "A"` or `"S"`), displayed on the AAR / Debrief modal.
- **Hangar Utility:**
  - Can be **equipped directly** onto player Mobile Suits (honoring `A-060` inventory-only refits).
  - Or clicked via **`[SCRAP FOR RARE METALS]`** in the Hangar Parts list to dismantle the salvaged prototype into rare Periodic Table metals (`Titanium`, `Tungsten`, `Niobium`, `Iridium`, `Tritium`, etc. matching the part's tier).
- **Persistence:** `is_salvaged_prototype` and `source_ace_name` persist cleanly via `scr_save_system.gml`.

---

## 4. Milestone-Driven Era Transitions (`A-141`)
Ensure the Mobile Suit arms race feels driven by the player's actual contracts rather than an arbitrary turn clock:
- **Era 0 -> Era 1 (`EARLY MOBILE SUIT ERA`):**
  - Triggers when the player **signs their 1st Superpower Mobile Suit contract** (`any_ms_contract_signed == true`).
  - **Safety Net:** Also advances automatically at **Turn 25** if the player plays pure sandbox without signing any faction contract.
  - **Strict Era-0 Invariant:** Rival corporations stay strictly on conventional Era-0 vehicles until `timeline_era >= 1`.
- **Era 1 -> Era 2 (`ARMS RACE ESCALATION`):**
  - Triggers once **2+ superpowers have adopted Mobile Suits** OR global Arms Race heat reaches `>= 50%` (Safety net: Turn 45).
- **Era 2 -> Era 3 (`ADVANCED / HIGH-MOBILITY ERA`):**
  - Triggers once **3+ superpowers field Mobile Suits** OR global Arms Race heat reaches `>= 75%` (Safety net: Turn 70).
- **Era 3 -> Era 4 (`APEX / OUROBOROS CRISIS`):**
  - Triggers when any faction reaches endgame hegemony threshold or global Arms Race hits `>= 95%` (Safety net: Turn 95).
- **UI Clarity:** Show the active Era Milestone progress line inside the Campaign Horizon / War Ledger panel so the player always sees what triggers the next Era.
