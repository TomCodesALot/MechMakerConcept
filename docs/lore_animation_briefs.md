# Lore-Locked Concept & Frame-by-Frame Animation Briefs

> **[VISUAL STANDARD POINTER — See `docs/67` v2.1.0 & `docs/art_manifests/raster_generation_manifest.md`]**  
> All visual styling, proportions, `#1C181A` ink, GBA *SRW OG1/OG2* shading, and full per-sprite raster prompts are governed by [`docs/67_master_visual_godprint_mechs_and_characters.md`](./67_master_visual_godprint_mechs_and_characters.md) (v2.1.0) and [`docs/art_manifests/raster_generation_manifest.md`](./art_manifests/raster_generation_manifest.md).

> **Pipeline Gate (Lead Narrative Designer + Concept Artist + Art Asset Analyst):**  
> No mobile suit sprite or 4-frame animation strip may be generated until its silhouette, metallurgy, and weapon suite are locked directly against `docs/10_factions_and_mecha_lineage.md`, `docs/61_mobile_suit_tripartite_armament_and_msv_evolutionary_architecture.md`, and `scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml`.

---

## Q0. `SCR-05 Marauder` / `RS-M02 Marauder Brawler` (`faction_syndicate`)
* **Canonical Role:** Close-quarters pirate boarding raider & shipping-corridor ambush brawler built from hijacked industrial machinery.
* **Armor & Silhouette:** Asymmetric bolted scrap-steel mantlets, **spiked cast-iron shoulder rams**, welded roll-cage around torso/cockpit, weathered rust-orange/gunmetal/caution-yellow industrial plating.
* **Tripartite Armament:**
  - **Main:** `90mm Shrapnel Gun` / Dual 8-Gauge Boarding Shotgun (chunky industrial breech, flush box/drum feed)
  - **Off-Hand / Melee:** Hydraulic Demolition Pincer / Shearing Jaw (clearly visible, swung clear during ranged fire)
  - **Torso Mount:** Molten Slag Lobber Mortar / Wrist 3-Tube Rocket Rack

### 1. `spr_ms_marauder_idle` (1–4 Frames @ 6–10 FPS, 3/4 Front-Right)
* **Pose:** Heavy, hunched industrial brawler stance. Left shoulder carries the welded roll-cage & spiked cast-iron ram; right arm holds the `90mm Shrapnel Gun` low-ready across the hip; left forearm shows the **Hydraulic Demolition Pincer** relaxed at the side.

### 2. `spr_ms_marauder_fire` (4 Frames @ 10 FPS, 3/4 Front-Right)
* **Frame 1 (Raise & Aim):** Marauder plants its heavy scrap-armored boots, swings its **Hydraulic Demolition Pincer** back/low out of the line of fire, and levels the `90mm Shrapnel Gun` straight horizontally at chest height.
* **Frame 2 (Peak Fire):** Heavy orange-white shrapnel blast erupts from the wide shotgun/shrapnel muzzle; torso twists slightly into the recoil; spiked shoulder ram shudders; hot brass hull ejects from the breech.
* **Frame 3 (Recoil & Vent):** Gun kicks back into the shoulder brace; grey propellant smoke and slag sparks vent from the barrel shrouds; pincer stabilizes balance.
* **Frame 4 (Recovery):** Snaps back to low-ready boarding stance with pincer poised.

### 3. `spr_ms_marauder_hit_kinetic` (4 Frames @ 10 FPS, 3/4 Front-Right)
* **Frame 1 (Impact):** Ballistic sparks burst off the bolted scrap-steel chest mantlet and spiked shoulder ram.
* **Frame 2 (Peak Stagger):** Heavy torso rocks backward; welded roll-cage rattles; hydraulic pincer flies wide for balance while keeping the shrapnel gun gripped.
* **Frame 3 (Brace):** Boots dig into the deck plating; slag/smoke wisps rise from damaged weld seams.
* **Frame 4 (Recovery):** Pulls back forward into menacing brawler guard.
