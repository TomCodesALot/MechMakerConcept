# Document 82: Authentic GBA Super Robot Taisen (SRW OG / OG2) Combat System Spec
**Version:** 1.0.0 (2026-12-30 — `/grill-me` LOCKED by User)
**Priority:** `P0` (TOP PRIORITY for `[Machine-A-Temp]` and `[Machine-B]`)
**Backlog Tickets:** `[LANE-A]` **`A-142`** (`P0`) | `[LANE-B]` **`B-024`** (`P0`), **`B-026`** (`P0`)

---

## 0. Why This Redesign Is Mandatory
Camera zoom + pan cuts on top of the old hex overlay do **not** replicate *Super Robot Taisen (GBA SRW OG / OG2 / R)*. This spec replaces the 10-AP micro-budget + overlay duel box with the authentic GBA SRW tactical-to-battle loop.

---

## 1. Authentic SRW Turn Economy & Unit Meters (`A-142` Part 1)
1. **1 Move + 1 Action Per Turn (Replaces 10-AP Pool):**
   - Each unit has a **Move Range** (e.g., `5–7` hexes; flat `1` move cost per open/space hex, `2` for rough cover/elevation; zero space-lockout trap).
   - Once moved, the unit can still perform **1 Action**: `ATTACK` (with any **`P` Post-Movement** weapon), `SPIRIT`, `DEFEND`, or `WAIT`.
   - Staying stationary before attacking allows firing **non-`P` heavy / long-range weapons** (e.g., sniper rifles, long-range missile pods, heavy beam cannons).
2. **Classic SRW Unit Meters (Replaces Heat% Bar):**
   - **HP:** Single unified hull HP bar.
   - **EN (Energy):** Spent by beam/plasma/thruster weapons & special attacks; partially regenerates per turn.
   - **Ammo:** Per-weapon shell/missile count for kinetic/ordnance weapons.
   - **Will (`100 -> 150`):** Starts at `100` each battle; increases on kills (`+5`), hits (`+2`), evades (`+1`), and ally kills (`+1`). Scales damage/defense and **unlocks high-tier finisher weapons at `110+` / `120+` Will**.
   - **SP (Spirit Points):** Spent on classic SRW Spirit Commands (`Strike` 100% Hit, `Flash` 100% Evade, `Valor` 2.0x Dmg, `Iron Wall` 0.5x Dmg Taken, `Trust` Heal, `Accelerate` +3 Move).

---

## 2. SRW Weapon Picker & Pre-Battle Forecast Screen (`A-142` Part 2)
1. **Weapon List Menu:**
   - Clicking `[ATTACK]` opens a crisp SRW weapon table showing each equipped weapon's: **Name**, **`[P]` badge** (post-move eligible), **Damage**, **Range (`1-3`, `2-5`, etc.)**, **EN / Ammo cost**, and **Will Req**.
   - Highlight valid targets in red hexes based on the selected weapon's exact min/max range.
2. **Pre-Battle Forecast Screen (Player Phase AND Enemy Phase):**
   - Split screen: **ENEMY UNIT (Left)** vs. **PLAYER UNIT (Right)** (classic SRW layout).
   - Displays both units' **Chosen Weapon**, **Hit %**, **Crit %**, **Expected Damage**, **HP Bar Preview**, and **Terrain/Support bonuses**.
   - **Player Phase:** Confirm `[START BATTLE]` or toggle `[ANIMATION: ON / OFF]` (respecting `duel_mode`).
   - **Enemy Phase Reaction Prompt:** When an enemy initiates combat on Enemy Phase, open the Forecast screen so the player chooses:
     - **`[COUNTER]`** (with weapon selector cycling valid counter weapons in range),
     - **`[EVADE]`** (halves enemy Hit %; triggers Sidestep Evade animation), OR
     - **`[DEFEND]`** (halves damage taken; triggers Shield Guard animation).
   - Include a quick **`[AUTO-COUNTER: ON/OFF]`** toggle on the Battle HUD for players who want fast enemy phases.

---

## 3. True Full-Screen 2D GBA SRW Battle Stage (`A-142` Part 3)
When combat launches with animations ON, the tactical hex map **completely cuts away (100% of `1366x768` screen)** to a dedicated 2D side-view anime stage:
1. **Classic SRW Side Orientation:**
   - **Player Unit on the RIGHT facing LEFT (`xscale = -1`)**.
   - **Enemy Unit on the LEFT facing RIGHT (`xscale = +1`)**.
   - *(All master sprites are authored 3/4 FRONT-RIGHT `xscale = +1`, so no sprite redraws are required for orientation.)*
2. **Full-Screen Parallax Stage & Cinema HUD:**
   - Full-bleed scrolling gouache sky/space/ground parallax background (`spr_bg_duel_*`) with horizontal anime speed-lines during dashes/beams.
   - **Top Cinema Bar:** Centered **Weapon Name Banner** (e.g., `90MM KINETIC MACHINE GUN`, `HEAT AXE // THERMAL CLEAVE`) + Phase tag.
   - **Bottom Cinema HUD:**
     - Left & Right compact **HP / EN / Will bars** for Enemy (Left) and Player (Right).
     - Centered **Pilot Portrait (`200x200` scaled) + Subtitle Bar**.
     - **Silent Protagonist Rule:** When the Player attacks or defends, show the Player's portrait + tactical weapon telemetry header (`[WEAPONS HOT // 90MM KINETIC MG]`) with **zero spoken player dialogue**. Hired Wingmen, Enemy Pilots, Aces, and `HEPHAESTUS OS` deliver full SRW anime battle cries and `spr_cutin_*` slash-banners.
3. **Full Choreography Sequence (Attacker -> Whip-Pan -> Defender -> Counterattack):**
   - **Phase A (Attacker Stage):** Attacker enters/braces, draws equipped weapon (`Layer 7` on modular paper-doll or bespoke `_fire`/`_melee`/`_attack_ace` strip), optional Ace Cut-In, fires salvo / charges forward with muzzle flash & recoil.
   - **Phase B (Full-Screen Whip-Pan):** Camera whip-pans smoothly across the full-screen parallax stage tracking tracers, beam lances, missiles, or melee dash trails.
   - **Phase C (Defender Stage):** Defender visibly executes one of 3 distinct outcomes:
     - **Evade:** `_evade` vernier sidestep + cyan afterimages + crisp `MISS!` callout.
     - **Guard:** `_guard` shield-raised block + spark shower + `GUARD!` + reduced damage.
     - **Hit / Kill:** Hit-stop (`4-6` frames) + `_hit_kinetic` recoil stagger + damage number + animated HP bar drain; if HP reaches `0`, dramatic multi-burst cel explosion + falling debris!
   - **Phase D (Defender Counterattack):** If the Defender survived and chose `COUNTER`, smoothly flip to Defender's full weapon sequence back at the Attacker, then cut cleanly back to the hex map.

---

## 4. Minute-1 Visual Priority (`[Machine-B]` Top of `P0`)
So the player sees authentic GBA SRW art from **Minute 1** of a new campaign:
1. **`B-024` (`P0` #1):** Player **Aegis Visor** unarmed-idle modular paper-doll starter kit + swappable weapons/shield + assembled proof sheet (`docs/79`).
2. **`B-026` (`P0` #2):** Overhaul the **Prologue Pirate Raider Craft** (`spr_veh_syndicate_chopper`, `spr_veh_syndicate_technical`, and their `_fire` strips) to 1980s Okawara Cel + GBA SRW quality so the very first tutorial battle showcases upgraded art on BOTH sides.
