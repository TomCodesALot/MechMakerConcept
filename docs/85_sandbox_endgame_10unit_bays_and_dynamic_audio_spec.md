# Document 85: Pure Sandbox Endgame, 10-Unit Launch Bays, Economy Sinks & Dynamic Boss Audio Spec
**Version:** 1.0.0 (2026-12-31 — `/grill-me` LOCKED by User)
**Owners:** `[Machine-A]` / `[Machine-A-Temp]` (`[LANE-A]` GML/UI/Audio/Persistence) + `[Machine-C]` (`[LANE-C]` Economy & Balance Sims)
**Backlog Tickets:** `[LANE-A]` **`A-197`** (`P1`)

---

## 1. Pure Sandbox Victory & Hidden Deep-Mars Exploration Anomalies
- **Sandbox Victory Paths:** Campaign victory is strictly player-driven sandbox conquest (**Sol War Map Control / Superpower Hegemony / Economic Monopoly**)—never railroaded by forced story cutscenes or mandatory boss walls.
- **Hidden Optional Side-Bosses (Red Mars & `BOSS_OUROBOROS`):**
  - Neither Red Mars nor `BOSS_OUROBOROS` interrupts or forces a game-over on a sandbox run.
  - Instead, **mining or scouting deep Mars sectors** can uncover **Hidden Exploration Anomalies** (e.g., *Tharsis Caldera Vault*, *Deep-Core Signal Zero*), revealing optional high-risk boss encounters on the Mars map.
  - Challenging and defeating these optional bosses rewards rare Periodic Table exotics, huge standing/bounty payouts, and **Era-5 Forbidden Singularity** salvage/unlocks.

---

## 2. 8–10 Unit SRW-Scale Deployments & Flagship Launch Bays
- **Flagship Launch Bay Upgrade Progression (`USN-X Hephaestus`):**
  - **Prologue:** `1` unit (Player only).
  - **Base Launch Bay (Lv.1):** `4` deployed player Mobile Suits.
  - **Launch Bay Lv.2:** `6` deployed player Mobile Suits (Credit + Tungsten/Titanium upgrade sink).
  - **Launch Bay Lv.3:** `8` deployed player Mobile Suits (Credit + Refractory/Rare Metal sink).
  - **Launch Bay Lv.4 (Max):** `10` deployed player Mobile Suits (Late-game Apex Flagship upgrade sink).
- **Pre-Sortie Deployment Picker & 10-Unit Spawn Safety:**
  - Before launching non-prologue battles, show a clean **Deployment Picker** listing up to `launch_bay_cap` squad slots with each unit's **SD Variant sprite**, **Pilot**, and **Wingman Duo link**.
  - Guarantee all tactical hex maps (`obj_BattleManager`) provide at least **10 valid allied spawn hexes** (falling back to adjacent open hexes if a map defines fewer explicit spawn points).
- **Optional `[AUTO-WINGMEN]` Battle Toggle:**
  - Add an **`[AUTO-WINGMEN: ON / OFF]`** toggle on the Battle HUD so players in large 8–10 unit battles can directly command their **Player + Named Ace** units while letting standard wingmen auto-advance/attack (or toggle OFF to command all 10 manually anytime).

---

## 3. Balanced Arms-Dealer Mid-to-Late-Game Economy Curve
- Keep mid/late-game contracts, War Bonds, and deep-space mining meaningful without punishing smart players:
  - Meaningful late-game sinks: **Launch Bay Lv.2–4**, **Fabrication Bay Quantity/Quality upgrades**, **Era-4/5 R&D nodes**, and **rare Periodic Table alloys** required for Apex / Era-5 Singularity frames.
  - Successful PMCs still feel wealthy and dominant in Era-5 while having exciting high-ticket Flagship & R&D goals to spend their war chest on.

---

## 4. Dynamic Ace & Boss Combat Music Shifts
- In `obj_BattleManager` + `scripts/scr_audio_manager/scr_audio_manager.gml`:
  - Dynamically transition battle BGM (smooth crossfade via `scr_audio_play_bgm`) to a high-energy **Ace / Boss Theme** (`bgm_nemesis_incursion` or `bgm_boss_ouroboros` with `asset_get_index` + `audio_exists()` fallback) whenever a **Named Ace**, **Red Mars Boss**, or **Era-5 Singularity** unit engages in combat.
  - Preserve the **6 unique faction themes (`bgm_faction_*`)** for Civ-Style Leader Offices and Military Adoption Trials (`docs/80`).
