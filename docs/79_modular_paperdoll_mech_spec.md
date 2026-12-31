# Document 79: GBA *Super Robot Taisen: Original Generation 2* (`srworiggen2`) Solid-Base + Weapon-Arm Spec
**Version:** 3.0.0 (2026-12-30 — SIMPLIFIED TO AUTHENTIC BANPRESTO GBA *SRW OG2* SOLID-BASE + WEAPON-ARM FORMAT)
**Reference Target:** `https://www.spriters-resource.com/game_boy_advance/srworiggen2/`
**Owners:** `[Machine-B]` (GBA *SRW OG2* SD Solid-Base Sprites & Weapon Overlays) + `[Machine-A]` (GML Renderer)
**Backlog Tickets:** `[LANE-B]` **`B-027`** (`[TOP P0]`) | `[LANE-A]` **`A-126`**

> [!CAUTION]
> **MANDATORY ARCHITECTURE & STYLE LOCK (2026-12-30 USER DIRECTIVE — STOP 8-PIECE CHOPPING!):**
> - **DO NOT chop mechs into 8 separate floating head/torso/leg/arm pieces!** That caused floating Rayman heads and wasted hours on seam alignment.
> - **REQUIRED FORMAT (Authentic GBA *Super Robot Taisen OG2*):**
>   1. **Solid Zero-Seam SD Base Body (`1` unified sprite per lineage):** Draw Head + Torso + Legs + Booster + Shield-Arm **together as ONE solid, proportion-locked GBA *SRW OG2* SD (~3.0–3.5 heads tall) sprite** (`160x160`, `origin=9 (80, 145)`, pure RGBA, crisp 1px `#141822` pixel-art outlines, vibrant 16-bit 2-tone cel shading, **rock-solid static idle with ZERO breathing bob**).
>   2. **Swappable Weapon-Arm / Action Poses:** Keep only the **equipped weapon / firing arm** (or snappy 2–4f GBA *SRW OG2* `_fire`, `_melee`, `_guard`, `_evade`, `_attack_ace` poses) separate so weapons swap cleanly without ever breaking body/head anatomy!
>   3. **STRICTLY REJECT** tall 5–6 head realistic *Halo / Front Mission* proportions, murky desaturated grey realism, squishy breathing bobs, or floating limbs/heads.

---

## 1. Design Goal & Scope (`/grill-me` Approved)
1. **Player PMC Mobile Suits ONLY (1:1 Linked to `A-060`):** Modular paper-doll assembly applies strictly to **Player PMC Mobile Suits** (keeping all existing 1980s faction suits and Era-0 vehicles intact). Crafting or researching a Head, Torso, Arm, Leg, Booster, or Weapon in `A-060` unlocks **both** its stats and its visual paper-doll piece (`1:1` linked).
2. **Solve Animation Drift & Baked-Weapon Overlap:** Full-body AI pose strips (`_idle`, `_evade`, `_guard`) drift in proportions and bake a fixed rifle into the hands, preventing equipped weapons (`90mm MG` vs `120mm Battle Rifle` vs `Autocannon` vs `Beam Carbine`) from visually swapping.
3. **Cosmetic Lineage + Alloy Finish:**
   - The player's chosen **Cosmetic Lineage** (`Aegis Visor`, `Colossus Forge`, `Stratos Vector`) sets the starting visual style.
   - All armor layers (`Booster`, `Back Arm`, `Legs`, `Torso`, `Head`, `Front Arm`) take the mech's **Alloy color tint** (`image_blend`), while weapons/visors retain crisp gunmetal & glowing visor accents.

---

## 2. Standard `160x160` Canvas & Socket Coordinate Law (`3/4 FRONT-RIGHT`, `xscale = 1`)
Every isolated part sprite is authored on a **`160x160` pure transparent RGBA canvas** (`origin = 0 (0,0)` or `origin = 9 (80,145)` — **MUST be uniform across all parts**; standard **`origin=9 (80, 145)`** so every part shares the exact same ground-foot reference `(80, 145)` as existing mechs!).

### 2.1 Render Z-Order (Back-to-Front, 6+2 Layers)
1. **`Layer 1 — Booster / Backpack`** (`spr_part_bp_<id>`): Anchored at torso back socket `(-14, -76)` relative to `(80, 145)`.
2. **`Layer 2 — Back Arm (Left Arm)`** (`spr_part_am_back_<id>`): Anchored at far shoulder `(+14, -78)`.
3. **`Layer 3 — Shield (if equipped on Back/Left Arm)`** (`spr_part_sld_<id>`): Anchored at back-arm forearm `(+24, -64)`.
4. **`Layer 4 — Legs & Pelvis`** (`spr_part_lg_<id>`): Grounded at `(80, 145)`, hip joint at `(0, -48)`.
5. **`Layer 5 — Torso / Core`** (`spr_part_tr_<id>`): Sits cleanly on waist `(0, -56)` with neck collar at `(0, -90)`.
6. **`Layer 6 — Head`** (`spr_part_hd_<id>`): Sits cleanly in neck collar `(0, -92)`.
7. **`Layer 7 — Equipped Weapon (Drawn on Attack / Armed Preview Only)`** (`spr_part_wpn_<id>`): **Hidden during `idle`, `boost`, `evade`, `guard`, and `hit`** (authentic GBA *SRW* unarmed-ready stance!). Drawn when attacking (`fire_*` / `melee`) or when `[PREVIEW ARMED]` is toggled in Hangar, held at hand grip `(+16, -54)` with **NO** extra mech arm baked onto the gun.
8. **`Layer 8 — Front Arm (Right Shoulder + Forearm)`** (`spr_part_am_front_<id>`): Anchored at near shoulder `(-16, -78)`, clenched/ready in `idle`, raised to aim/slash when drawing `Layer 7 Weapon` during `fire_*` / `melee`.

### 2.2 Art Rules for `[Machine-B]` (1979-1985 Okawara Cel + Gate 5)
- **Strict Isolation:** Each part PNG contains **ONLY that single part** on pure transparent RGBA (`0` magenta `#FF00FF`, `0` halos, `0` floating debris).
- **Neutral Tintable Armor:** Paint armor plates in **clean light-to-mid neutral grey/olive-neutral cel tones** (`#8A929A` / `#626A72` / `#3E444C`) with `#1C181A` charcoal ink outlines and crisp white specular streaks so `draw_sprite_ext(..., _alloy_tint)` recolors any alloy cleanly!
- **Gate 5 IP Originality:** Zero Gundam V-fins/chest vents, zero Zaku domes/snouts/spiked pauldrons/power hoses.

### 2.3 Anti-"Rayman" Joint Overlap & Assembled Proof-Sheet Gate (MANDATORY)
To guarantee limbs **never** detach or float like Rayman:
1. **6-10px Overlap Tabs:** Every child part (`Head` neck post, `Arms` shoulder ball-joint, `Legs` pelvis/waist ring) **must extend 6-10px inside** its parent socket so `±25 deg` procedural rotations never expose an air gap.
2. **Mechanical Joint Collars (`A-126`):** GML renders `#1C181A`/`#2A3038` hydraulic servo/ball-joint collars under shoulder, neck, and waist pivots.
3. **Assembled Proof-Sheet QA (`B-024`):** Before approving any part kit, `[Machine-B]` must composite a test PNG of the assembled `8-layer` mech in `idle`, `evade`, and `guard` angles and visually inspect it under `art-asset-analyst.md` Gate 3 (**zero floating limbs / Rayman gaps**).

---

## 3. Procedural Pose Animation (`A-126` Socket Kinematics — Unarmed Idle -> Draw-Weapon-on-Attack)
Instead of regenerating full-body pose sheets, GML animates the paper-doll in `scr_draw_modular_paperdoll_mech()` via crisp **keyframe socket offsets & rotations** (mimicking GBA *SRW* where mechs stand unarmed in idle and draw their weapon during attack cuts):
- **`idle`:** Unarmed combat-ready stance (Shield on Back Arm, clenched Front Arm, **primary weapon stowed/hidden**), subtle 2px torso/head breathing bob (`sin(t)`).
- **`boost` / `evade`:** Unarmed aerodynamic lean (`-12 deg` / `+14 deg`), legs tucked, vernier plume behind `Layer 1 Booster`, cyan afterimage ghosts on `evade`.
- **`guard`:** `Layer 2 Back Arm + Layer 3 Shield` swing forward (`x - 18, y - 6, rot +12 deg`) in front of Torso; Front Arm tucks back.
- **`fire_rifle` / `fire_*`:** `Layer 8 Front Arm` raises to aiming angle and **draws `Layer 7 Equipped Weapon`** (`90mm MG`, `120mm Rifle`, `Autocannon`, `Beam Carbine`), recoils (`-6px, +4 deg`), and fires `1979 cel starburst` muzzle flash + spent brass.
- **`melee`:** Forward dash lunge; Front Arm **draws melee weapon** (`Heat Axe` / `Plasma Saber`) and arcs (`+35 deg -> -45 deg`) with slash VFX.
- **`hit_kinetic`:** `4f` white flash + backward stagger (`-10 deg` tilt).

---

## 4. Rollout Plan (Fastest Path to In-Game Proof of Concept)
- **Milestone 1 (`B-024` Wave 1 -> `A-126`):**
  - `[Machine-B]` reviews this spec (recording technical feedback/feasibility in `docs/69_automation_run_log.md`) and generates **1 complete starter kit** for **Aegis Visor** (`hd_vanguard_01`, `tr_aegis_03`, `lg_vanguard_01`, `am_vanguard_front`, `am_vanguard_back`, `bp_std_01`) + **3 swappable weapons/shield** (`wp_starter_mg_90`, `wp_kinetic_rifle` 120mm, `sld_ballistic_buckler`).
  - `[Machine-A]` wires `scr_draw_modular_paperdoll_mech()` behind a clean check (`has_modular_paperdoll_parts()`), falling back to legacy full-body sprites for any frame not yet converted.
- **Milestone 2 (`B-024` Wave 2+):**
  - Expand to **Colossus Forge**, **Stratos Vector**, and researched/fabricated cosmetic Head, Torso, Arm, Leg, Booster, and Weapon variants!

---

## 5. Long-Term GBA *SRW OG1/OG2/R* Visual Flair & Model Close-Up Standard
Modeled directly on GBA *Super Robot Wars Original Generation / OG2 / R* sprite sheets (`https://www.spriters-resource.com/game_boy_advance/superrobotwarsoriginalgeneration/asset/47864/`, `https://www.spriters-resource.com/game_boy_advance/srworiggen2/asset/14049/`):
1. **Modular Limb-Piece Sheets:** Rather than redrawing full-body poses from scratch, author one crisp **base body** plus **separate moving limb/thruster/weapon pieces** (arms, legs, boosters, shields, rifles/blades) so animations stay 100% proportion-locked.
2. **Dramatic Model Close-Ups (`Cut 1` / `Cut 3` Finishers):** Long-term, high-tier Signature / Ace / X-Tier attacks should pair the modular paper-doll with **dedicated upper-body / torso-and-head close-up sprites** (dynamic 3/4 chest/shoulder/visor framing, speed-lines, energy charge glow, and dramatic recoil) — replicating the iconic GBA *SRW* close-up flair before cutting to the projectile pan and target impact.
3. **Canvas Size vs. GBA Discipline (`160x160` Locked):** Keep the `160x160` sprite canvas (do NOT shrink down to `64x64`, which crushes AI-generated `#1C181A` linework and 6-10px joint overlap tabs on downsample); achieve the crisp GBA *SRW OG2* look through **16-24 color vintage cel palettes**, **2-tone flat shading**, and **snappy 2-4 frame timing (`8-12 FPS`)**.

---

## 6. Cohesive Alloy-to-Paper-Doll Visual Mapping (Lineage + Grade + Alloy Archetype)
To make every alloy visibly shape the final Mobile Suit without visual clutter:
1. **Torso & Head (`Layer 5 + Layer 6`) = Cosmetic Lineage x Alloy Grade (`C` vs `B` vs `A/S/X`):**
   - **Lineage** (`Aegis Visor`, `Colossus Forge`, `Stratos Vector`) sets the family design language.
   - **Alloy Grade** upgrades the **chassis tier** (and Forge grading should make `B/A/S` harder to earn so `C` is the common grounded baseline):
     - **`C-Tier` (Industrial):** Grounded, stripped-down workhorse hull (flat riveted plates, basic visor, zero fins).
     - **`B-Tier` (Mil-Spec):** Reinforced ERA armor blocks, cleaner bevels, compact comms antenna.
     - **`A / S / X-Tier` (Hero / Apex):** Distinct special-unit silhouette (layered angular chest cowlings, high-output shoulder thruster fins, swept command crest — 100% Gate 5 IP-original).
2. **Arms & Legs (`Layer 2, 4, 8`) = Alloy Archetype (`HEAVY` / `LIGHT` / `ENERGY` / `STANDARD`):**
   - **Heavy / High-Density Alloys** (`Adamantine`, `Chobham`, `Actinide`) -> **Heavy Slab Arms & Stomper Legs**.
   - **Lightweight / Vacuum Alloys** (`Aerosteel`, `Aerogel`, `Nanoweave`) -> **Slim Vernier Arms & Thruster-Vented Legs**.
   - **Superconductor / Energy Alloys** (`Hyperion`, `Tachyon`, `Sol-Flux`) -> **Conduit-Ribbed Arms & Cooling-Fin Legs**.
   - **Standard Alloys** (`Vanguard`, `Scrapper`) -> **Balanced Mil-Spec Arms & Legs**.
3. **Color Finish & Weapon (`Layer 7`):** The alloy's synthesized color tints all armor layers, while researched/equipped weapons (`90mm MG`, `120mm Rifle`, `Autocannon`, `Beam Carbine`, `Heat Axe`) swap cleanly in `Layer 7` during attack cuts.
