# Master Mobile Suit Animation Bible (v1.1 — Synchronized to `docs/67` v2.1.0)

**Status:** Canonical Technical Animation Standard (`[CANONICAL STYLE: docs/67 v2.1]`)  
**Aesthetic & Palette Source of Truth:** [`docs/67_master_visual_godprint_mechs_and_characters.md`](./67_master_visual_godprint_mechs_and_characters.md) v2.1.0 (**1980s Anime + GBA *Super Robot Taisen OG1/OG2*** aesthetic, `#1C181A`/`#141822` hand-inked lines, 2–3 tone `45°` top-left cel shading, white cel specular streaks, 1979 starburst flashes, flat cotton-cloud smoke, strict Gate 5 IP originality, and DO-NOT-TOUCH `spr_fx_explosion`).  
**External Raster Prompts:** [`docs/art_manifests/raster_generation_manifest.md`](./art_manifests/raster_generation_manifest.md)  
**Scope:** All Mobile Suit sprites, modular weapon overlays, Ace signature poses & cut-ins, Proving Lab (`obj_DebugManager`), and Tactical Combat (`obj_BattleManager`).

---

## 1. Universal Technical Specification (GameMaker Studio 2)
- **Frame Dimensions:** Strictly `160x160` px per frame in horizontal strips (`*_stripN.png`).
- **Origin / Foot Anchor:** `(80, 145)` (`origin: 9` custom in `.yy`, centered horizontally, feet planted at `y = 145`).
- **Facing Standard:**
  - `xscale = 1`: **3/4 Front-Right** (Allied Attacker).
  - `xscale = -1`: **3/4 Front-Left** (Hostile Defender).
  - Rear views (`*_back_idle`) use `3/4 Rear-Right` (`xscale = 1`).
- **Chroma-Key & Background Removal:**
  - Generate on solid **`#FF00FF` magenta** (never `#FFFFFF` white).
  - Extract via **edge flood-fill** + 1px magenta fringe cleanup (never global color thresholding, which punches pinholes into armor).
  - Slice multi-frame strips along pure-magenta cut columns so adjacent frames never bleed.
- **Automated QA Gate:** Every sprite must pass `python tools/audit_sprites.py` with:
  - `0` missing root/layer PNGs
  - `0` interior 1px pinholes
  - `0` white background halos
  - `0` frozen/identical multi-frame animations

---

## 2. Mandatory Animation State Contract (5-Keyframe Pose Architecture)
Every Mobile Suit model follows the **1980s Anime + GBA *SRW OG1/OG2* Keyframe Pose Law** (`docs/67` v2.1.0 Sec 5.1) — prioritizing **5 iconic, high-impact keyframe poses** (`Idle`, `Ground-Charge` / `Flight-Entry`, `Fire/Brace`, `Dynamic Melee/Finisher`, `Hit/Guard`) inside engine-compatible horizontal strips rather than jittery rotoscoped loops:
1. **`idle`** (4 frames, 6 FPS): Subtle reactor breathing / weapon-ready stance (`Idle` keyframe).
2. **`fire_rifle` / `fire_primary`** (4 frames, 10 FPS):
   - Frame 0: Weapon raised & braced, initial trigger spark.
   - Frame 1: Peak recoil kickback, muzzle flash cone, brass/energy discharge.
   - Frame 2: Torso absorbs recoil, flash fades into smoke/plasma trail.
   - Frame 3: Barrel cooling wisp, return to ready stance.
   - **Rule:** Shield must be swung clear/sideways so the barrel and muzzle flash are 100% unobstructed.
3. **`attack_melee`** (4–6 frames, 12 FPS): Wind-up -> lunge/slash arc -> impact follow-through -> recovery.
4. **`boost`** (4 frames, 10 FPS): Forward lean + active vernier exhaust flare.
5. **`hit`** (2–4 frames, 10 FPS): Armor stagger/recoil without clipping limbs.
6. **`destroyed`** (2–4 frames, 8 FPS): Critical spark/smoke collapse into wreckage. *(Note: `spr_fx_explosion` `96x96` 4f and already-upgraded `B-012` `_destroyed` strips are frozen DO-NOT-TOUCH assets per `docs/67` Section 2.)*
7. **`back_idle`** (4 frames, 6 FPS): Rear 3/4 view for tactical map & Gantry `[R]` inspection.
8. **`_entry_charge` / `_entry_flight`** (4 frames, 10 FPS — Era/Tech-Progression Entry Choreography, `docs/67` Sec 5.2):
   - **`EARLY_GROUND` (`_entry_charge`):** Era 0–1 / heavy biped & tread units charge in on foot (`+6°` forward lean, heavy stride/tread lunge, cotton-cloud skid dust at `(80, 145)`, boot-plant `screen_shake` + `snd_mech_step`) before aiming.
   - **`ADVANCED_FLIGHT` (`_entry_flight`):** Era 2+ / aero / hover / vernier units glide in airborne (`y_offset -55 -> 0`, twin GBA SRW vernier cones, 3 translucent afterimages, reverse-thruster braking flare + `snd_mech_boost`).
9. **`_attack_ace` & `_cutin` (`spr_cutin_<ace_slug>`)** (GBA *SRW OG1/OG2* Ace Climax Contract, `docs/67` Sec 5.1):
   - **`_attack_ace`** (`640x160` 4f @ 12 FPS, `origin=9 (80, 145)`): Heroic signature attack pose (low-angle railgun shoulder lock, dual-saber cross-draw dash, or reactor overdrive vent flare).
   - **`_cutin` (`spr_cutin_<ace_slug>`)** (`384x128` 1f, `origin=0 (0, 0)`, pure RGBA, zero baked text): Horizontal diagonal slash-framed Ace zoom-in portrait with `ace_livery` speed-lines and dramatic rim light.

---

## 3. Barrel Bore, Ejection Port & Firearm Anatomy Standard
- Every Mobile Suit + weapon combination defines `{ muzzle_x, muzzle_y, eject_x, eject_y }` relative to `(80, 145)`.
- Projectiles, tracers, muzzle flashes, and spent brass casings **must** spawn at the exact barrel bore coordinates (calibrated via `SOCKET QA [U]` in the Foundry).
- Rotary/Chain guns must visibly rotate barrels across frames and end with a barrel spin-down & cooling smoke phase.
- **Firearm Anatomy & Magazine Seating:** Rifles must maintain consistent receiver, handguard, stock, and magwell geometry across all frames. Box magazines must be proportionally large, box-shaped (with 3D depth planes), seated **flush inside the receiver magwell** forward of the trigger guard, and aligned perpendicular to the barrel axis.

---

## 4. Two-Phase Combat Clash & Retaliation Choreography
1. **Phase 1 — Attacker Strike:**
   - Attacker raises weapon -> fires projectile(s) from barrel bore (or boosts into melee range).
   - Defender triggers **Hitstop (3 frames) + Hit-Flash + Camera Shake + `hit` / `guard` / `evade` reaction** + floating damage popup.
2. **Phase 2 — Defender Retaliation (`has_counter`):**
   - If the Defender survives, is within weapon range, and is neither `braced` nor `suppressed`:
   - Defender immediately retaliates using **its own equipped weapon's attack method** (ranged barrel fire from its own muzzle socket, or melee dash counter).
3. **Destruction Climax:**
   - At `0 HP`, play internal reactor sparks -> smoke plume -> `destroyed` wreckage frame before clearing the unit.

---

## 5. Production Rollout & Batch Progress
- **Batch 1 (Complete):** Animation Bible v1.0, `tools/audit_sprites.py`, `spr_ms_ironclad_fire_rifle` clean regeneration, `scr_get_mech_barrel_socket` + modular weapon-raise fallback in `scr_draw_animated_mobile_suit.gml`, and 2-phase barrel-socket retaliation in `obj_DebugManager` / `obj_BattleManager`.
- **Batch 2 (Complete):** Bespoke `fire_rifle` (4 frames @ 10 FPS) & `attack_melee` (4 frames @ 12 FPS) imported, QA-approved, and registered in `MechMakerConcept.yyp` for all 3 Player PMC Foundry Lineages (`spr_ms_pmc_aegis_visor_*`, `spr_ms_pmc_colossus_forge_*`, `spr_ms_pmc_stratos_vector_*`) with 0 audit issues.
- **Ironclad Remaster (Complete):** Approved clean FN FAL–inspired Master Base Reference (`exports/ironclad_gifs/gha07_ironclad_master_reference.jpg`, zero white halo, flush 3D box magazine) and imported all 6 core Ironclad states (`idle`, `fire_rifle` with aim-raise anticipation, `attack_melee`, `boost`, `hit_kinetic`, `destroyed`) with `0` audit issues.
- **Batch 3 (Next — Queued for Image Quota Reset):**
  1. Add `boost`, `hit`, and `destroyed` states for the 3 PMC Foundry Lineages (`pmc_aegis_visor`, `pmc_colossus_forge`, `pmc_stratos_vector`).
  2. Resolve remaining legacy `[PINHOLES]` / `[WHITE HALO]` audit findings and run in-engine `SOCKET QA [U]` in `obj_DebugManager` (`F7`).


