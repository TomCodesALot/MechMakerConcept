# Document 84: SD Variant Research Tree Overhaul & Chassis Evolution Spec
**Version:** 1.0.0 (2026-12-31 — `/grill-me` LOCKED by User)
**Priority:** `P0` (`[TOP P0]` for `[Machine-A-Temp]`)
**Backlog Tickets:** `[LANE-A]` **`A-184`** (`[TOP P0]`), **`A-187`** (`[TOP P0]`) | `[LANE-B]` **`B-029`**, **`B-030`**

---

## 1. Era-Column Tech Tree Grid UI (`[3. TECH RESEARCH TREE]` — `A-187`)
Replace the cramped flat list with a **HOI4 / Civ-style Era-Column Tech Tree Grid** (`Era 1 -> Era 2 -> Era 3 -> Era 4 -> Era 5`) inside `1366x768`:
1. **6 Clean Top Category Tabs:**
   - **`ARMAMENTS & MELEE`:** Pure-Melee Claw-Hand branch (Era 1–4), Shock-Lancer / Beam Lance branch, Shotgun / Breaching branch, CQC Heavy Axe branch.
   - **`HEAVY & ORDNANCE`:** Artillery / Heavy Cannon branch, Missile / Rotary branch, Sniper / Railgun branch, Directed-Energy / Beam branch.
   - **`CHASSIS & MOBILITY`:** Explicit **Chassis Evolution Milestone Nodes** (`Mk-II Refit`, `Mk-III Modernization [GM III Leap]`, `Mk-IV Apex Frame`), Stealth / Recon EW branch, Zero-G Orbital Mobility & Vernier branch.
   - **`REACTORS & FORGE`:** Tokamak / Fusion Cores, Alloy Crucible Tiers, Heat & Shielding subsystems.
   - **`FABRICATION`:** Existing Ship Fabrication Bay Quantity & Quality upgrade tree (`USN-X Hephaestus`).
   - **`ERA-5 SINGULARITY` (Player-Only Forbidden Future):** Deep late-game power-fantasy branch gated by **Forge Lv.4 + Story/AI milestone + rare Singularity alloys** (`Singularity Funnel Array`, `Nova Particle Obliterator`, `Tachyon Phase-Wings`, `Hephaestus Prime Gravity Drive`).
2. **Dependency Lines & Live SD Sprite Preview Panel (Right Side):**
   - Draw crisp orthogonal/stepped dependency connector lines between prerequisite Era columns (`green` = unlocked, `amber` = researching/available, `slate` = locked).
   - Clicking any tech node displays its **Right-Hand Engineering Dossier** with:
     - **Live SD Variant Sprite Preview:** Renders the exact `spr_ms_{lineage}_{variant}` sprite unlocked by that node (matching the player's chosen cosmetic lineage; gracefully falling back to `spr_ms_aegis_*` or base lineage sprite while `B-030` Colossus/Stratos Wave 2 sprites finish).
     - **Before / After Evolution Preview:** On Chassis Evolution milestone nodes (`Mk-II`, `Mk-III`, `Mk-IV`, `Era-5`), render **Before -> After** SD sprites side by side so the generational visual leap is unmistakable!
     - **Stats, Cost (Cr / RP), Turn Duration, Prerequisites, and `[START RESEARCH]` button**.

---

## 2. Tight, Replayable Research Pacing (`A-187`)
- **Single Active Research Slot:** Strictly **1 active research project at a time** so players make meaningful doctrine choices each campaign (e.g., Claw/Breacher rush vs. Artillery/Railgun vs. Stealth/Beam) with strong replayability.
- **Fast 2–3 Turn Duration:** Keep standard Era 1–3 weapon/subsystem nodes at **2 turns**, Era 4 Apex nodes at **3 turns**, and Era-5 Forbidden Singularity nodes at **3–4 turns** so players unlock exciting variants quickly throughout a campaign.

---

## 3. Deterministic Auto-Match SD Evolution & Live Refit (`A-184`)
- **Strict Auto-Match Resolution:** Resolve a mech's displayed SD sprite deterministically in priority order:
  1. **Exotic Alloy Standalone Override:** Exotic master alloys (`alloy_adamantine_carbide`, `alloy_hyperion_*`, `alloy_lunar_aerogel`, `alloy_reactive_damascus`, `alloy_chobham_reactive`, `alloy_solar_crimson`, `alloy_depleted_actinide`, `alloy_tachyon_superalloy`) can resolve to their dedicated `spr_ms_alloy_*` SD chassis (with a `Factory Paint` / `Subtle Alloy Tint` toggle).
  2. **Chassis Generation (`Mk-I`..`Mk-IV` + `Era-5`):** Determined by unlocked **Chassis Evolution Milestone** + Reactor/Core Era + Forge Level.
  3. **Specialized Weapon Priority:** `Claw Hands` -> `Beam Lance` -> `Shotgun` -> `Artillery Cannon` -> `Sniper/Railgun` -> `Rocket Pods/Rotary` -> `Beam/Volt` -> `Heavy Axe`.
  4. **Standard Rifle/MG Role Branch:** `High Armor` -> `Bastion`, `Flight Pack` -> `Aero`, `High Speed` -> `Striker`, `EW Head` -> `Recon`, `Stealth` -> `Ghost`, `Zero-G Booster` -> `Orbital`, `Ace/Officer` -> `Commander`.
- **Live Refit Updates:** Swapping a built mech's weapon or booster in `[1. MY FLEET & REFIT]` immediately updates its rendered SD variant sprite across Hangar, Trials, and Combat (`sprite_exists()` safe fallback to Aegis/base while `B-030` finishes).
