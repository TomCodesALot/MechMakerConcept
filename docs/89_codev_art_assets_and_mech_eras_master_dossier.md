# Iron Vanguard — Co-Dev Art Assets, Mech Eras & Roadmap Master Dossier

> **Snapshot:** `origin/master` @ `088d114f` (Jan 2, 2027) | **Total Registered Sprites:** `594` (`audit_sprites.py = 0` issues) | **Locked Art Law:** 100% Unified **SNES *SD Gundam G Generation* / GBA *SRW OG2*** (`~3.2`-head SD, `160×160` RGBA, `origin=9 (80, 145)`, `#141822` 1px ink, 16-bit 2-tone cel shading, **100% Gate 5 IP-Original**) + **1979–1985 Yasuhiko/Mikimoto Cel Portraits** (`200×200`) + **Nakamura/Kobayashi Opaque Gouache Backdrops**.

---

## 1. Complete Sprite Inventory (`594` Total Engine-Ready Assets)

| Category | Count | Key Highlights & Engine Status |
|---|---:|---|
| **Player Family SD Variants (`B-030`)** | **96** | `Aegis Visor` (**32/32**), `Colossus Heavy Forge` (**32/32**), `Stratos Vector` (**32/32**) — **100% COMPLETE** |
| **Crucible Alloy-Class SD Chassis (`B-029`)** | **13** | Bespoke solid SD chassis for all **13/13** Crucible Alloys — **100% COMPLETE** |
| **6-Faction SD Role Variants (`B-033`)** | **24** | `4` roles (`recon`, `sniper`, `artillery`, `assault`) × `6` factions — **100% COMPLETE** |
| **Starter PMC Animated Action Strips (`B-027`/`B-028`)** | **36** | Core 5 strips (`idle`, `fire`, `melee`, `guard`, `evade`) upgraded to SD + `Aegis` `4/7` remaining strips done |
| **Faction Mobile Suits & Ace Customs** | **177** | Frontline & Ace MS suites across Terran, Colony, Syndicate, Zaibatsu, Sidereal, Red Mars |
| **Era-0 Vehicles, Mini-Vehicles & Infantry** | **59** | All 12 Era-0 vehicles (`_idle`, `_fire`, `_back_idle`), 4 faction infantry squads, 4 mini-vehicles (`64×64`) |
| **1980s Character Portraits (`200×200`)** | **24** | Core cast, faction leaders, aces, `spr_portrait_hephaestus_os` AI chipset, NASA-suit Salvager Commander |
| **GBA SRW Ace Cut-Ins (`384×128`)** | **17** | All 16 faction/ace cut-ins + Salvager Commander cut-in (`spr_cutin_commander`) |
| **Civ-Style Leader Offices (`B-025`)** | **12** | **6/6** gouache war-room backdrops (`683×384`) + **6/6** half-body leader sprites (`320×320`) |
| **Gouache Backdrops, Duel Stages & Maps (`B-015`)** | **26** | All 5 Arena backdrops, 5 Duel stages, 6 World/Theater maps, 5 Combat Trials assets, location vistas |
| **Emblems, Tokens & Icons (`B-018`/`B-023`)** | **39** | **8/8** Faction & Manufacturer Emblems (`48×48`), 28 tactical map tokens, tech/alloy icons |
| **VFX, Modular Weapons & Parts** | **28** | Frozen 1979 cel `spr_fx_explosion`, sparks, beam/ballistic VFX, paper-doll proof kit |
| **TOTAL** | **594** | **All registered in `MechMakerConcept.yyp` (`0` audit defects)** |

---

## 2. The 5-Era Generational Evolution System (`Mk-I` -> `Era-5 Future`)

Every player mobile suit family evolves visually across **5 distinct technological eras** (`GM I -> GM II -> GM III -> Jesta -> Endgame Super-Prototype` progression, 100% original hard-sci-fi):

1. **Era 1 (`Mk-I` / Forge Lv.0–1):** Riveted, boxy, utilitarian field-built industrial prototypes (`12` stat/role archetypes per family).
2. **Era 2 (`Mk-II` / Forge Lv.2):** Cleaner beveled composite plates, reinforced chin/collar armor, standardized optics & hardpoints.
3. **Era 3 (`Mk-III` / Forge Lv.3 — *GM III* Leap):** Sharper angular plates, integrated shoulder micro-missile/mortar pods, flared hip/knee thruster skirts, high-output twin-nozzle backpacks.
4. **Era 4 (`Mk-IV Apex` / Forge Lv.4 — *Jesta* Spec-Ops Leap):** Menacing faceted dark composite armor, glowing multi-sensor optics, 4-vane orbital wing-binders, twin rail-plasma mega-cannons & masterwork heraldry.
5. **Era 5 (`Forbidden Future` — PLAYER-ONLY):** Deep late-game Hephaestus-AI power-fantasy tier (gated by Forge Lv.4 + Hephaestus AI milestone + rare Singularity alloys) featuring floating funnel bit drones, twin singularity mega-cannons, hard-light phase wings, orbital gravity halos & plasma crusher-claws.

### Locked Mech Builder Architecture (`A-184` & `A-187`)
- **Strict Deterministic Auto-Match:** `Head`, `Core/Reactor`, `Arms`, `Legs`, `Booster` + `Primary Weapon` + `Forge/Reactor Era` deterministically select the exact baked SD sprite (zero floating weapon stickers).
- **Priority Order:** **Era (`Mk-I`..`Era-5`)** -> **Specialized Weapon wins first** (`Claw Hands`, `Beam Lance`, `Shotgun`, `Artillery`, `Sniper/Railgun`, `Rockets/Rotary`, `Beam/Volt`, `Heavy Axe`) -> **Standard Rifle/MG branches by Parts/Booster** (`Bastion`, `Striker`, `Aero`, `Recon`, `Ghost`, `Orbital`, `Commander`).
- **Live Refit Parity:** Swapping weapons/boosters in `[1. MY FLEET & REFIT]` updates the SD sprite live.
- **Alloys:** Subtle alloy tint/finish (with `Factory Paint` toggle) + all 13 Crucible Alloys unlock standalone bespoke SD chassis (`spr_ms_alloy_*`).

---

## 3. Visual Contact Sheets (`docs/art_showcase/codev_master/`)

- **Aegis Visor (`32/32`):** ![Aegis Visor 32/32](art_showcase/codev_master/codev_aegis_32.png)
- **Colossus Heavy Forge (`32/32`):** ![Colossus Heavy Forge 32/32](art_showcase/codev_master/codev_colossus_32.png)
- **Stratos Vector (`32/32`):** ![Stratos Vector 32/32](art_showcase/codev_master/codev_stratos_32.png)
- **Crucible Alloy-Class (`13/13`):** ![Alloy-Class 13/13](art_showcase/codev_master/codev_alloy_13.png)
- **6-Faction SD Role Variants (`24/24`):** ![Faction Role Variants 24/24](art_showcase/codev_master/codev_faction_roles_24.png)

---

## 4. Upcoming Roadmap

### `[LANE-B]` Art (`28/38` DONE, `10` Open — `[Machine-B]` `:20 ET`)
- **`P1` Next Up:** `B-028` (remaining starter PMC SD action strips), `B-038` (Chimera Squad & Tri-Lotus Sisters portraits + *Famicom Wars* expressions + air wreckage), `B-017` (unify remaining legacy faction MS & 12 Era-0 vehicles to SD).
- **`P2` Expansion:** `B-034` (**30 Faction Warship Sprites `5×6` + 12 Fleet Admiral Portraits**, `docs/88`), `B-035` (10 Mercenary + Black-Market Broker + 6 Diplomatic portraits), `B-036` (4 Rival Corp CEO portraits + *Armored Core*-style emblems), `B-037` (Rare/Periodic forge material icons), `B-031` (duplicate blast cleanup), `B-032` (Spacenoid/Martian portrait distinction).

### `[LANE-A]` Engineering (`174/248` DONE — `[Machine-A]` `:00 ET`)
- **`A-184` & `A-187`:** Strict Auto-Match chassis evolution across all `133` new SD suits + Full Tech Research Tree Overhaul (Claw Hands, Beam Lance, Shotgun, Artillery, Rockets/Rotary, Railgun, Beam, Stealth/EW, Zero-G, Player-Only Era-5 Future).
- **`A-183` & `A-185`:** Tactical Mining overhaul (`3/day`, sphere gate, escort lockout, drone miners) & `[BUILD +1 COPY]` in Fleet & Refit.
- **`A-178` & `A-179` (DONE @ `8f94ec88`):** Combat/overview facing parity & vertical dodge shift above/below projectiles.
