# Document 88: Faction Warships, Admiral Panel & USN-X Hephaestus Upgrades Specification
**Status:** `/grill-me` LOCKED (`2026-12-31`) — **Priority: `P2` (Lower Priority Milestone; strictly queued AFTER current `P0`/`P1` gameplay backlog and all SD Mobile Suit waves `B-029`, `B-030`, `B-033`)**
**Paired Tickets:** `[LANE-A]` `A-215` (P2), `[LANE-B]` `B-034` (P2), `[LANE-C]` `C-018` (P2)

---

## 1. Core Pillar & Ownership Rules
* **Every Major Faction (`faction_a..f`) Fields Space & Atmospheric Warships:** Terran Coalition, Outer Colony League, Reaver Syndicate, Apex Zaibatsu, Sidereal Directorate, and Red Mars / Tharsis each maintain a living fleet of **5 Warship Classes**:
  1. **Cruiser**
  2. **Carrier**
  3. **Space Submarine**
  4. **Battleship**
  5. **Colossal Capital Ship** (Faction Flagship)
* **No Ship Capture — One Player Ship Only:** The player **never captures or operates enemy warships**. The player always commands their single starting foundry-carrier, **`USN-X Hephaestus`**, which can be upgraded in R&D/Hangar (Hull Plating, Orbital Artillery/Broadside Guns, Armor, and Point-Defense CIWS) to keep pace with enemy fleets.

---

## 2. The 5 Warship Classes (GBA *SRW OG2* Oversized Tactical Units)
All warships deploy directly onto the `rm_combat` tactical hex grid as **oversized GBA *SRW OG2* boss-scale sprites** (larger than `160x160` SD mobile suits — e.g. `240x160` for Cruisers/Subs/Carriers/Battleships and `320x200` boss-scale presence for Colossal Capital Ships, 3/4 FRONT-RIGHT `xscale = 1`, `#141822` 1px ink, 16-bit 2-tone cel shading, pure transparent RGBA, Gate 5 IP-original).

| Warship Class | Era Unlock | Valid Theaters | Tactical Combat Role & Mechanics |
| :--- | :--- | :--- | :--- |
| **Cruiser** | Era 0–1+ | **Space + Earth Atmosphere** | Fast anti-MS flak escort. High AA accuracy (`+20%` vs high-evasion/flight MS), screens Carriers/Battleships, moderate hull HP. |
| **Carrier** | Era 0–1+ | **Space + Earth Atmosphere** | Mobile Suit tender. Periodically **launches MS reinforcements** onto adjacent hexes (up to wave cap) until destroyed; high priority target. |
| **Space Submarine** | Era 2+ | **Space / Orbit Only** | Stealth ambush hunter. **Starts cloaked** (untargetable at long range); **auto-reveals within 2 hexes** (or **4 hexes** for Recon/Stratos/Radar-alloy units) and stays revealed for **1 turn after firing a heavy torpedo ambush**. |
| **Battleship** | Era 2+ | **Space / Orbit Only** | Heavy line-of-battle juggernaut. High armor, long-range naval broadsides, and telegraphed **MAP Beam** line attacks. |
| **Colossal Capital Ship** | Era 3+ | **Space / Orbit Only** | Massive faction flagship commanded by a named **Fleet Admiral**. Boss-tier encounter with massive HP, heavy multi-weapon broadsides/MAP cannon, and MS escort wing. |

---

## 3. Sinking a Colossal Capital Ship (Devastating Strategic Event)
Destroying an enemy faction's **Colossal Capital Ship** in battle is a campaign-defining shockwave:
1. **Fleet Morale & War Exhaustion Shock (`10+ turns`):** The faction suffers **`-25%` Combat Power** and **`-30%` Fleet/Production Output** for 10+ turns alongside a sharp War Exhaustion spike.
2. **Breaking News & Admiral Fate:** Fires a full Galactic Intel Wire **Breaking News** banner and marks the commanding Fleet Admiral **KIA** or **Captured** (surfaced in the `[ADMIRALS & FLEETS]` panel and Brig if captured).
3. **Massive Salvage & Bounty Haul:** Drops a huge Credits bounty plus high-tier alloy/rare-metal salvage.
4. **Slow & Costly Rebuild:** Rebuilding a destroyed Colossal Capital Ship requires **`15–20` turns** AND a massive treasury investment — if the faction's treasury is broke/collapsed, the flagship is **permanently lost** for the rest of the war.

---

## 4. Dedicated `[ADMIRALS & FLEETS]` Panel & `USN-X Hephaestus` Upgrades
* **`[ADMIRALS & FLEETS]` Panel (Mirrors the Ace Dossier):**
  * Displays each faction's **2 named Fleet Admirals** (`12` total across `faction_a..f`) with their `200x200` Yasuhiko/Mikimoto cel-anime portrait, fleet doctrine, status (`ACTIVE`, `KIA`, `CAPTURED`), and assigned Flagship.
  * Shows each faction's **Colossal Capital Ship** name/HP/status, active Warship count by class (`Cruisers`, `Carriers`, `Space Subs`, `Battleships`), current War Map patrol theater, and overall **Fleet Strength** meter.
* **`USN-X Hephaestus` Upgrades (R&D / Hangar):**
  * Dedicated upgrade tracks for the player's sole ship: **Hull Plating** (Flagship Siege durability), **Orbital Batteries** (stronger/more Orbital Support strikes), **Point-Defense CIWS** (expanded missile/torpedo intercept), and **Launch/Fab Bay synergy** — strictly 1 player ship, zero ship capture.

---

## 5. Art Asset Queue (`[LANE-B]` `B-034`, Strictly `P2` Behind All SD MS Waves)
* **Priority Gate:** `[Machine-B]` MUST NOT start `B-034` until `B-029` (Alloy SD), `B-030` (Colossus & Stratos 32/32), and `B-033` (24 Rival 4-Role SD MS) are complete.
* **Deliverables (`42` total assets):**
  * **30 Bespoke Faction Warship Sprites (`5 classes x 6 factions`):** `spr_ship_<faction>_{cruiser,carrier,sub,battleship,capital}` in GBA *SRW OG2* oversized pixel-art cel style (`240x160` for Cruiser/Carrier/Sub/Battleship; `320x200` for Colossal Capital Ships; 3/4 FRONT-RIGHT `xscale = 1`, pure transparent RGBA, `#141822` 1px ink, Gate 5 IP-original).
  * **12 Named Fleet Admiral Portraits (`2 per faction`):** `spr_portrait_admiral_<slug>` (`200x200`, `origin=0`, 1979–1985 Yasuhiko/Mikimoto cel-anime style, honoring `B-032` Spacenoid & Martian visual traits).
