# Document 83: Hybrid AP-Tactics & GBA SRW OG2 Battle Stage Spec
**Version:** 1.0.0 (2026-12-30 — `/grill-me` LOCKED by User)
**Priority:** `P0` (TOP PRIORITY for `[Machine-A-Temp]` — supersedes `docs/82` Weapon-Picker & Enemy-Phase blocking popups)
**Backlog Tickets:** `[LANE-A]` **`A-148`** (`[TOP P0]`) | `[LANE-B]` **`B-027`** (`[TOP P0]`)

---

## 0. Core Philosophy
*Iron Vanguard* is a PMC mech-engineering game where each Mobile Suit fields a crisp **1–2 ranged + 1 melee** loadout. Full SRW Weapon-Picker popups and blocking Enemy-Phase forecast modals add unnecessary clicks and slow combat down. This hybrid spec combines **snappy, zero-modal AP tactical freedom on the hex map** with the **100% full-screen GBA *Super Robot Taisen OG2* 2D anime battle stage**.

---

## 1. Zero-Modal Smart-Context Attack Flow (`A-148` Part 1)
1. **Inline Map Preview on Hover (No Blocking Forecast Modal):**
   - Hovering any enemy in attack range displays a crisp inline floating telemetry card next to the enemy: **`WEAPON NAME | HIT % | EXPECTED DMG | KILL!`** (plus counter warning if in range).
2. **1-Click Smart-Context Execution:**
   - Clicking an enemy at **Range 1 (Adjacent)** automatically attacks with **Melee** (e.g., Heat Axe / Plasma Saber / Gladius).
   - Clicking an enemy at **Range 2+** automatically attacks with **Primary Ranged** (e.g., 90mm MG / 120mm Battle Rifle / Beam Carbine).
   - **Compact Bottom-Bar Override Pills:** Keep `[1] RANGED`, `[2] MELEE`, and `[3] SPECIAL / OVERDRIVE` pills directly on the bottom command ribbon so the player can explicitly override at any time with 1 key or click — **no blocking Weapon Picker modal popup**!

---

## 2. Classic Snappy AP Economy + `[Z] UNDO MOVE` (`A-148` Part 2)
1. **Free AP Spending (`1 AP/hex` Move, `3 AP` Ranged, `2 AP` Melee):**
   - Players spend AP freely per turn (e.g., Move 3 hexes + Shoot, Move + Melee + Move to cover, or stand still and **Double-Attack**!).
   - Keep flat **`1 AP/hex`** movement cost in open ground and space (zero space lockout trap; `2 AP` for rough cover/elevation).
   - **Remove `has_acted` single-attack hard lockout** so players can spend remaining AP to fire again or reposition!
2. **`[Z] UNDO MOVE`:**
   - Keep `[Z] UNDO` (hotkey `Z` and clickable `[Z]UNDO` HUD pill) active anytime before the unit fires an attack, snapping back to its turn-start hex and refunding all spent movement AP.
3. **Streamlined Unit Meters:**
   - Keep **HP** (unified single hull bar), **AP** (green pip bar), **SP** (Spirit Commands), and **EN / Will** strictly for **Special Attacks & Ace Overdrive** (remove per-weapon Ammo depletion micromanagement so standard weapons never run dry mid-sortie).
   - Re-tune weapon damage cleanly for multi-attack AP (~`1.4x–1.6x` base, balanced so a full AP bar cleanly eliminates 1–2 Era-0 raiders per turn without feeling spongey or trivial).

---

## 3. Fast Auto-Counter Enemy Phase (`A-148` Part 3)
- **Zero Blocking Enemy-Phase Popups:** When enemies attack on Enemy Phase, launch directly into combat (respecting `duel_mode`) without pausing on a blocking forecast modal.
- **Smart Auto-Counter:** Defending allied units automatically counterattack using **Melee at Range 1** or **Primary Ranged at Range 2+**—unless the player toggled **`[B] DEFEND / GUARD`** on their turn (which halves incoming damage and triggers the Shield Guard animation instead of countering).

---

## 4. 100% Full-Screen GBA *SRW OG2* 2D Clash + Distinct Weapon VFX (`A-148` Part 4 + `B-027`)
- **Keep the 100% Full-Screen `1366x768` 2D SRW Battle Stage:**
  - Player on **RIGHT facing LEFT (`xscale = -1`)**, Enemy on **LEFT facing RIGHT (`xscale = +1`)**.
  - Top Weapon Name + Phase banner, Bottom dual HP/EN/Will bars + centered `200x200` Portrait & Subtitle bar, Silent Protagonist telemetry-only header for the Player, and full Attacker → Whip-Pan → Defender Evade (`MISS!`) / Shield Guard / Hit-Stop & Explosion → Auto-Counter choreography.
- **Distinct GML Weapon VFX Over Solid SD Sprites (`B-027`):**
  - `[Machine-B]` supplies solid zero-seam GBA *SRW OG2* SD sprites (`_idle`, `_fire`, `_melee`, `_guard`, `_evade`), while GML differentiates weapon classes via distinct muzzle/projectile/impact VFX:
    - **Kinetic / MG / Autocannon:** Rapid amber tracer bursts, brass shell casings, cel starburst muzzle flashes.
    - **Beam / Energy / Railgun:** High-contrast cyan/magenta beam lances with charge rings and plasma scatter sparks.
    - **Missiles / Rockets / Torpedoes:** Curved contrail micro-missile swarms with multi-burst cel smoke clouds.
    - **Melee (Heat Axe / Plasma Saber / Gladius):** Fast dash-in afterimages with glowing thermal/plasma crescent cleave arcs and hit-stop freeze frames.
