# MechMakerConcept — External Tester Quick-Start Guide

## 1. Launching the Game
1. Open `MechMakerConcept.yyp` in **GameMaker** (IDE 2024.11+).
2. Press **`F5`** (Run) to launch into `rm_hq` (Command Deck).
3. On the Title Screen, choose **NEW CAMPAIGN** (or **CONTINUE** if a `save_slot_1.json` exists).
   - You can skip the opening VN prologue at any time via **`[ESC]`** or the **SKIP** button.

---

## 2. Core Campaign Loop (3-Deck Command Flow)

### Deck 1: `[3] R&D FORGE` — Metallurgy, Mining & HOI4 Tech Tree
- **Mining & Logistics:** Extract raw ores (`Mat_Tritium`, `Mat_Titanium`, `Mat_Adamant`) and refine alloys in the Crucible Quench minigame.
- **HOI4 Research Tree:** Browse **5 branches / 44 nodes** (`KINETIC` -> Railgun, `BEAM` -> Beam MG / Tachyon Lance, `ARMOR`, `INDUSTRY`, `SHIP & OPS`).
- Unlocked technologies automatically feed into Hangar **Ammo (`AMMO:`)**, **Subsystems (`MOD:`)**, **Mining Yield**, **Crucible Purity**, **Repair Discounts**, and **Carrier/Medbay** bonuses.

### Deck 2: `[2] HANGAR` — 5-Stage Fantasy-Forge Builder & Loadouts
- **5-Stage Fantasy-Forge Assembly Minigame:**
  1. **Stage 1 — Alloy Fitting:** Click the 3 glowing armor weld seams before the timer expires.
  2. **Stage 2 — Twin-Leg Actuators:** Alternate `A` and `D` rapidly to pump both hydraulic legs to target pressure.
  3. **Stage 3 — Eye Sensors (5x4 Optic Grid):** Navigate the reticle (`WASD` / Arrow keys) to hit targets in rapid succession.
  4. **Stage 4 — Reactor Core:** Hold and release `SPACE` inside the green harmonic band.
  5. **Stage 5 — Weapon Bore Calibration:** Repeat the 4-key sequence (`1`–`4`).
  - Completing assembly displays the **Rollout Performance Results Screen** and permanently stamps `+MOV`, `+ACC%`, `+AP`, and `+DMG%` bonuses onto the Mobile Suit (`ASSEMBLY:` line on its Hangar card).
- **Unit Loadouts & Reverse-Engineering:**
  - Cycle unlocked **`AMMO:`** and **`MOD:`** per unit, repair battle damage, or reverse-engineer salvaged enemy chassis in the Hangar Blueprint Registry.

### Deck 3: `[1] WAR MAP` — Strategic Operations & Combat Sortie
- Select any contested sector on the War Map:
  - **`RECON` (8,000 Cr):** Reveals enemy forces & grants tactical accuracy/initiative edge in `rm_combat`.
  - **`SABOTAGE` (12,000 Cr):** Weakens enemy supply & starting integrity in `rm_combat`.
  - **`DEPLOY` / `SORTIE!`:** Launches your 4-suit squad into `rm_combat` (top-down tactical grid).

---

## 3. Controls & Hotkeys

| Context | Key / Button | Action |
| :--- | :--- | :--- |
| **HQ Command Deck** | `SPACE` / `>> DAY [SPC]` | Advance 1 strategic day (logistics, research, faction AI) |
| **HQ Top Bar** | `SAVE` / `LOAD` | Save or load campaign progress (`save_slot_1.json`) |
| **HQ Top Bar** | `[SFX]` / `[MUTE]` | Toggle master audio mute |
| **HQ Top Bar** | `[CFG]` / `O` | Open Audio & Settings modal |
| **HQ Top Bar** | `[DBG]` / `F7` | Toggle PMC Debug Hub & QA Proving Lab |
| **Global** | `ESC` | Close active modal / skip VN dialogue |
| **Tactical Combat (`rm_combat`)** | Left-Click | Select unit / move / target enemy |
| **Tactical Combat (`rm_combat`)** | `B` / `K` | Brace (+35% Evasion, vent Heat) / Pilot Active Skill (`OVERDRIVE`, `PINPOINT LOCK`, `ECM SMOKE`, `FIELD PATCH`) |
| **Tactical Combat (`rm_combat`)** | `C` / `V` | Camera / tactical view controls |

---

## 4. Combat Heat & Mission Objectives
- **Active Heat & Overheat:** Firing weapons builds reactor heat; exceeding `100%` triggers **`[OVERHEAT!]`** (`-20%` Accuracy and counter-fire locked) until cooled via turn dissipation or **`[B] BRACE`**.
- **Mission Objectives:** Sorties rotate between **Eliminate OPFOR**, **Hold the Line** (survive 4 turns), **Demolition** (destroy marked Supply Depots), and **Escort** (protect VIP unit for 4 turns).

---

## 4. `[F7]` Debug Hub & QA Shortcuts
Press **`F7`** (or click **`[DBG]`** in the top-right bar) to jump straight to any subsystem for isolated testing:
- **`1. COMBAT PROVING LAB`:** Spawn custom test skirmishes in `rm_combat` immediately.
- **`2. MECH BUILDER & FORGE`:** Inspect every chassis, sprite stance, socket, and lineage.
- **`3. ASTEROID MINING` / `4. CAMPAIGN CHEATS`:** One-click **`QA:DRILL`**, **`QA:QUENCH`**, **`QA:PROTO`**, and **`QA:3-STAGE`** (5-Stage Assembly) triggers, plus funds/alloy grants.
