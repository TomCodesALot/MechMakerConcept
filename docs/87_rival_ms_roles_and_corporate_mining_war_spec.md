# Document 87: Rival MS Role Variants & Corporate Mining Turf War Spec
**Version:** 1.0.0 (2026-12-31 — User Locked)
**Owners:** `[Machine-B]` (`B-033`: 24 Faction Role Variant SD Sprites) + `[Machine-A]` / `[Machine-A-Temp]` (`A-204`: 3-Phase Corporate AI Pacing, Free-For-All Mining & Mixed-Role Enemy Platoons)
**Backlog Tickets:** `[LANE-B]` **`B-033`** (`P1`, queued right after `B-030`) | `[LANE-A]` **`A-204`** (`P1`)

---

## 1. 3-Phase Corporate Arms-Race Pacing (`A-204`)
Prevent rival corporations from outpacing the player's autofab plant at the start while ramping up real mid-game tension:

1. **Phase 1 — Player Monopoly & Aggressive Price Undercutting (Era 0 -> `6–8` Turns Post-1st-Contract):**
   - `reverse_engineering_progress` remains locked at `0%` until the player signs their **1st Superpower Mobile Suit contract**.
   - Once the 1st MS contract is signed, rival corporations (`corp_vhi`, `corp_aod`, `corp_rust`, `corp_hats`) advance `reverse_engineering_progress` at **`+13% to +15%` per turn** (plus espionage theft boosts), reaching `100%` in **`6–8` turns**.
   - **Phase 1 AI Stance Weights:** Rival corps **cannot** execute `ROLLOUT_MS` yet. Instead, they heavily favor **`UNDERCUT_TENDER`** (dramatically slashing prices on conventional defense contracts & lobbying superpowers to reject player bids) and **`STEAL_TECH`**, with only light `CLAIM_NODE` activity.
2. **Phase 2 — Rival Mobile Suit Breakout (`reverse_engineering_progress >= 100%`):**
   - Upon hitting `100%`, each rival corporation unveils its **standardized Base Mobile Suit + 4 Tactical Role Variants (`Recon`, `Sniper`, `Artillery`, `Heavy Assault`)**, unlocking `ROLLOUT_MS` and entering faction adoption trials as legitimate MS competitors.
   - **Immediate Resource Scramble Trigger:** Once a rival corp unlocks `ROLLOUT_MS`, its **`CLAIM_NODE` / Mining Raid stance weight triples (`+35` bonus)** because mass-producing Mobile Suits demands massive ore throughput.
3. **Phase 3 — Free-For-All Corporate Mining Turf War (Zero Superpower Ownership):**
   - **Superpower factions do NOT own or hold mining nodes** (they are consumed by frontline sector warfare).
   - All 20 Solar Mining Nodes are strictly **free game between the Player PMC and the Rival Corporations** ("whoever can hold it owns its output").
   - Unescorted nodes can be raided and seized; defending a node with an escort/garrison triggers a tactical battle against that rival corporation's mixed **Recon / Sniper / Artillery / Heavy Assault** Mobile Suit platoon.

---

## 2. Rival Faction Mobile Suit Role Variants (`B-033` — 24 SD Sprites)
Every faction's standardized Mobile Suit gets **4 distinct tactical role variants** in the unified **~3.2-head GBA *SRW OG2* / *SD Gundam G Generation* SD** format (`160x160`, `origin=9 (80,145)`, pure RGBA, `#141822` 1px ink, Gate 5 IP-original, 1–2 pose SD standard):

| Faction / Base MS | 1. Recon (EW / Scout) | 2. Sniper (Long-Range) | 3. Artillery (Fire Support) | 4. Heavy Assault (Breacher) |
|---|---|---|---|---|
| **Terran (`Ironclad`)** | `spr_ms_ironclad_recon` | `spr_ms_ironclad_sniper` | `spr_ms_ironclad_artillery` | `spr_ms_ironclad_assault` |
| **Colony (`Aether`)** | `spr_ms_aether_recon` | `spr_ms_aether_sniper` | `spr_ms_aether_artillery` | `spr_ms_aether_assault` |
| **Syndicate (`Hyena`)** | `spr_ms_hyena_recon` | `spr_ms_hyena_sniper` | `spr_ms_hyena_artillery` | `spr_ms_hyena_assault` |
| **Zaibatsu (`Muramasa`)** | `spr_ms_muramasa_recon` | `spr_ms_muramasa_sniper` | `spr_ms_muramasa_artillery` | `spr_ms_muramasa_assault` |
| **Sidereal (`Seraph`)** | `spr_ms_seraph_recon` | `spr_ms_seraph_sniper` | `spr_ms_seraph_artillery` | `spr_ms_seraph_assault` |
| **Red Mars (`Seeker`)** | `spr_ms_martian_recon` | `spr_ms_martian_sniper` | `spr_ms_martian_artillery` | `spr_ms_martian_assault` |

- **Combat Platoon Wiring (`A-204`):** In `obj_BattleManager/Create_0.gml`, Era 1+ enemy squads mix `Base` + `Recon` (high evade/EW ping), `Sniper` (long-range non-`P` railgun), `Artillery` (indirect missile/cannon barrage), and `Heavy Assault` (high armor breacher), falling back cleanly to each faction's base MS sprite until each `B-033` variant sprite exists on disk.
