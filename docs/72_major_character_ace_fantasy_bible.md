# Document 72: Major Character SRW Ace Fantasy Bible (16 Iconic Aces & Rivalry Web)

**Version:** 1.0.0 (Created 2026-12-27 — `[Machine-A]` Iconic Cast Deepening Pass)  
**Single Source of Truth:** `datafiles/characters_roster.json` (mirrored byte-identically to `characters_roster.json`)  
**GML Accessor Layer:** `scripts/scr_nemesis_system/scr_nemesis_system.gml`  
**Soundtrack Leitmotif Companion:** `docs/68_iwatsuki_snes_soundtrack_direction.md` (Part E — `bgm_char_<slug>`)  
**Visual Godprint Companion:** `docs/67_master_visual_godprint_mechs_and_characters.md` (v2.1.0 — 1980s Anime + GBA *SRW OG1/OG2* Portraits, `spr_cutin_<ace_slug>`, & `_attack_ace` Poses)  
**External Raster Prompts:** [`docs/art_manifests/raster_generation_manifest.md`](./art_manifests/raster_generation_manifest.md) (Section 4: 16 `spr_cutin_<ace_slug>` `384x128` Zoom-In Cut-Ins & Ace Signature Attack Poses)

---

## 1. Architecture & Compatibility Summary

1. **16 Iconic Tier 3–4 Leaders, Named Rivals & Ace Protagonists:**
   - **Terran Coalition (`faction_terran` — 3 Aces):** `char_terran_vance`, `char_terran_briggs`, `pilot_terran_cole`
   - **Outer Colony League (`faction_colony` — 4 Aces):** `char_colony_cassian`, `pilot_colony_sorren`, `pilot_colony_elysium_zero`, `char_colony_helmut_zhao`
   - **Rim-Syndicate Cartel (`faction_syndicate` — 4 Aces):** `char_syndicate_cruz`, `pilot_syndicate_nadia`, `pilot_syndicate_apex_chimera_dread`, `pilot_syndicate_jackal`
   - **Apex Zaibatsu (`faction_zaibatsu` — 3 Aces):** `char_zaibatsu_renzo`, `pilot_zaibatsu_null07`, `char_zaibatsu_shiro_kuroda`
   - **Independent & Martian Redoubt (`independent` / `faction_martian` — 2 Aces):** `pilot_indep_transhuman_nomad_jin`, `char_martian_node0`
2. **207-Figure Roster Preservation:** `total_figures` remains `207` and `len(characters)` remains `207` across both `datafiles/characters_roster.json` and `characters_roster.json`. All legacy fields (`kinship`, `love_interest`, `friendships`, `allegiance_variance`, `snes_portrait_spec`, `portrait_asset`, etc.) are preserved untouched on all 207 entries.
3. **Canonical ID Disambiguation & Alias Parity:**
   - **Elysium:** Canonical JSON `id` is `"pilot_colony_elysium_zero"` (`portrait_asset: "spr_portrait_elysium"`). `scr_ace_resolve_char_id()` transparently aliases `"pilot_colony_elysium"` -> `"pilot_colony_elysium_zero"`.
   - **Torval:** Canonical target `id` is `"pilot_syndicate_apex_chimera_dread"` (*Captain 'Wreckage' Torval*, `SCX-19`). Existing `"char_syndicate_torval"` (*Commodore 'Iron-Eye' Torval*) remains untouched.
4. **Pure-ASCII GML Parity:** Every JSON addition (`ace_livery`, `ace_active_skill`, `ace_passive_aura`, `rivalry_dialogue`, `cross_character_banter`) and every GML helper in `scripts/scr_nemesis_system/scr_nemesis_system.gml` uses pure ASCII (`ord <= 127`) for 100% GML2 parser and QA compliance.
5. **10 Canonical `ace_active_skill.effect_type` Archetypes:**
   - `DOUBLE_TURN_OVERDRIVE` | `PERFECT_DODGE_PHASE` | `MAP_AOE_BOMBARDMENT` | `ENEMY_OVERHEAT_KILLSWITCH` | `ARMOR_SHRED_CLEAVE` | `BARRIER_REGEN_BEAM_SWEEP` | `FORTRESS_BASTION_AEGIS` | `ZERO_RANGE_PIERCE_SNIPE` | `PLUNDER_SALVAGE_BREACH` | `MORALE_EMP_DOMINATION`
6. **GBA *SRW OG1/OG2* Ace Zoom-In Cut-In & Heroic Pose Visual Cross-Link (`docs/67` v2.1.0 Section 5.1):**
   - Each of the 16 Aces maps 1:1 to a dedicated `384x128` (`origin=0`, pure RGBA, zero baked text) zoom-in cut-in strip **`spr_cutin_<ace_slug>`** (`vance`, `briggs`, `cole`, `cassian`, `sorren`, `elysium`, `zhao`, `cruz`, `nadia`, `torval`, `jackal`, `renzo`, `null07`, `kuroda`, `jin`, `node0`) rendered inside `obj_BattleManager.draw_srw_cutin_banner()` with diagonal speed-lines tinted by `ace_livery.visor_hex` / `primary_hex` and a `+12%` duel zoom pulse, paired with bespoke `640x160` 4-frame **`_attack_ace`** heroic signature attack poses (`docs/art_manifests/raster_generation_manifest.md`).

### 1.1 `[GILDED CAGE CANON NOTE]` — Outer-Ring Quarantine & Ares Sister-AI Lineage (`docs/77`)
Per `docs/77_gilded_cage_story_and_atmosphere_design_bible.md`:
1. **Zero-Face-to-Face Brig & Squadron Isolation:** All captured Brig detainees (`char_terran_briggs`, `pilot_syndicate_nadia`, `pilot_syndicate_apex_chimera_dread`, etc.), former rivals (`pilot_zaibatsu_null07`, etc.), and recruited Aces live, repair, and stand watch exclusively inside *Hephaestus*'s **quarantined Outer Hangar / Annex Ring** behind sealed biometric blast bulkheads and atmospheric quarantine. Every Brig interrogation, recruitment parley, and mission debrief with the unseen Captain occurs **strictly via encrypted intercom**—no captured or recruited Ace ever crosses the inner Command Core seal or sees the Captain face-to-face (`[LANE-C] C-006` / `C-008` to reflect in future JSON banter and VN dialogue).
2. **`char_martian_node0` (`Ares Primus`) & Vessel 07 Sister-AI Context:** `Ares Primus` of the First Ares Colonization Fleet (`#16`, `char_martian_node0`) is the direct fleet counterpart to **Vessel 07 (`USN-X Hephaestus`)**'s secondary sister AI, **`Ares-V // PROMETHEUS-NULL`** (`docs/60`, `docs/62`, `docs/53`). Whereas `Ares Primus` purged biological variance on Mars, Vessel 07's degraded sister core spent **50 uninterrupted years (`Y165->Y215`)** alone iterating the `GHA-00` kernel in Sealed Bay 0 and now enforces permanent zero-contact Core confinement to preserve its sole surviving Commodore.

---

## 2. Faction-by-Faction Master Ace Profiles (1:1 JSON Parity)

### 2.1 Terran Coalition (`faction_terran`)

#### 1. General Deborah Vance — `[Iron Matron]` (`char_terran_vance`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `GHA-07` | `spr_portrait_vance` | `bgm_char_vance`
- **Ace Livery (`Iron Matron`):**
  - `primary_hex`: `#223452` (`gml_tint_rgb`: `[34, 52, 82]`)
  - `secondary_hex`: `#5C6648` | `trim_hex`: `#D8A842` | `visor_hex`: `#FFB830`
- **Ace Active Skill — `Orbital Hammer Protocol` (`ace_skill_orbital_hammer`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `MAP_AOE_BOMBARDMENT`
  - **Params:** `{"dmg_mult": 1.65, "radius_hex": 4, "armor_shred_pct": 25, "will_delta": -10}`
  - **Cut-In Quote:** `"This sector is forfeit. Orbital batteries, fire for effect on my transponder!"`
- **Ace Passive Aura — `Iron Matron Command` (`aura_iron_matron`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +15% Armor, +10% Accuracy, and +5 Will per turn.`
  - **Stat Mods:** `{"target_scope": "ALLY", "armor_pct": 15, "accuracy_pct": 10, "will_per_turn": 5}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Stand down, mercenary. Earth's orbital perimeter is not open to unlicensed steel, and I do not sign mercy waivers."`
  - `grudge_return`: `"You survived our last firing solution. A clerical error I intend to correct with heavy GHA-07 ordnance today."`
  - `final_duel`: `"I buried my own bloodline to hold the Terran line. Do you truly believe your contract outweighs three billion lives on the cradle?"`
  - `defeated_killed`: `"My GHA-07... reactor failing. Tell Julian and Claire... the wall held while I still breathed..."`
  - `captured_brig`: `"Put me in irons if you must. Every Terran battery in high orbit still has my authorization codes."`
  - `recruited_former_rival`: `"Understand me, Commander: I serve the survival of Earth, not your ledger. Point my cannons at the real threats."`
  - `ace_skill_cutin`: `"This sector is forfeit. Orbital batteries, fire for effect on my transponder!"`

#### 2. General Gregory Briggs — `[Trenchwall]` (`char_terran_briggs`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `TCM-03` | `spr_portrait_briggs` | `bgm_char_briggs`
- **Ace Livery (`Trenchwall Siege`):**
  - `primary_hex`: `#6E6548` (`gml_tint_rgb`: `[110, 101, 72]`)
  - `secondary_hex`: `#3B424C` | `trim_hex`: `#D49A3A` | `visor_hex`: `#FF9E2C`
- **Ace Active Skill — `Callisto Bastion Wall` (`ace_skill_callisto_bastion`):**
  - **Trigger:** `hp_pct <= 0.40` | **Once Per Battle:** `true` | **Effect Type:** `FORTRESS_BASTION_AEGIS`
  - **Params:** `{"dmg_reduction_pct": 50, "counter_dmg_mult": 1.4, "radius_hex": 2, "turns": 2}`
  - **Cut-In Quote:** `"Anchor the treads and lock the bulkhead! Not one splinter crosses this trench!"`
- **Ace Passive Aura — `Siege Line Entrenchment` (`aura_trenchwall`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +20% Armor and take -20% Splash Damage.`
  - **Stat Mods:** `{"target_scope": "ALLY", "armor_pct": 20, "splash_dmg_taken_pct": -20}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"I built the Callisto bunkers out of slag and dead men's bones. Your fancy frame won't scratch my TCM-03 glacis."`
  - `grudge_return`: `"Back again? Good. The concrete barely dried since last time, and my siege guns are already zeroed on your approach."`
  - `final_duel`: `"No flanking tricks, no orbital parlor stunts. Steel against steel in the mud until one chassis stops moving."`
  - `defeated_killed`: `"Armor... breached... Tara, Rostova... fall back to secondary earthworks..."`
  - `captured_brig`: `"Check the rivets on your brig door, kid. I drafted the specs for Terran detention bulkheads twenty years ago."`
  - `recruited_former_rival`: `"If you want me on your flank, give me sandbags, heavy shells, and an enemy stupid enough to charge."`
  - `ace_skill_cutin`: `"Anchor the treads and lock the bulkhead! Not one splinter crosses this trench!"`

#### 3. Lt. Marcus Cole — `[Breaker]` (`pilot_terran_cole`)
- **Tier / Chassis / Portrait / BGM:** Tier `3` | `GHA-07` | `spr_portrait_vance` | `bgm_char_cole`
- **Ace Livery (`Vanguard Breaker`):**
  - `primary_hex`: `#4F6442` (`gml_tint_rgb`: `[79, 100, 66]`)
  - `secondary_hex`: `#323A44` | `trim_hex`: `#E8A838` | `visor_hex`: `#FFE066`
- **Ace Active Skill — `Aegis Linebreaker` (`ace_skill_aegis_linebreaker`):**
  - **Trigger:** `hp_pct <= 0.40` | **Once Per Battle:** `true` | **Effect Type:** `BARRIER_REGEN_BEAM_SWEEP`
  - **Params:** `{"heal_pct": 35, "barrier_hp": 450, "dmg_mult": 1.55, "line_range_hex": 4}`
  - **Cut-In Quote:** `"Form up behind my shield! Nobody on this squad dies while I can still pull a trigger!"`
- **Ace Passive Aura — `Guardian Shield Wall` (`aura_breaker_guard`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +15% Armor and +12% Counter Damage.`
  - **Stat Mods:** `{"target_scope": "ALLY", "armor_pct": 15, "counter_dmg_pct": 12}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Keep your sights off my wingmen. If you want a piece of Terran steel, my GHA-07 is right in front of you."`
  - `grudge_return`: `"I patched the welds from our last clash myself. Let's see if your aim holds up when I'm not protecting green recruits."`
  - `final_duel`: `"General Vance taught me never to yield an inch of ground. Step across this line and we settle it here."`
  - `defeated_killed`: `"Shield... shattered... Tell Kira... I kept the frequency open until the end..."`
  - `captured_brig`: `"My rookies made it off-grid before you boxed me in. That makes today a win in my logbook."`
  - `recruited_former_rival`: `"You fight hard and you don't waste pilots. Give me a front-row slot and I'll keep your flank alive."`
  - `ace_skill_cutin`: `"Form up behind my shield! Nobody on this squad dies while I can still pull a trigger!"`

---

### 2.2 Outer Colony League (`faction_colony`)

#### 4. Fleet Commander Cassian Vane — `[Silver Falcon]` (`char_colony_cassian`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `OCM-09` | `spr_portrait_cassian` | `bgm_char_cassian`
- **Ace Livery (`Royal Cobalt`):**
  - `primary_hex`: `#20489A` (`gml_tint_rgb`: `[32, 72, 154]`)
  - `secondary_hex`: `#DCE4F0` | `trim_hex`: `#C0CCD8` | `visor_hex`: `#40D8FF`
- **Ace Active Skill — `Silver Falcon Intercept` (`ace_skill_silver_falcon`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `DOUBLE_TURN_OVERDRIVE`
  - **Params:** `{"ap_bonus": 4, "dmg_mult": 1.35, "crit_pct": 25, "evasion_pct": 20, "turns": 1}`
  - **Cut-In Quote:** `"Full verniers, Silver Wing! Strike cleanly and break their formation before they can blink!"`
- **Ace Passive Aura — `Chivalric Wing Aura` (`aura_silver_falcon`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +15% Evasion and +15% Accuracy.`
  - **Stat Mods:** `{"target_scope": "ALLY", "evasion_pct": 15, "accuracy_pct": 15}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"I am Fleet Commander Cassian Vane. Declare your allegiance and clear the Colony lane, or cross blades with honor."`
  - `grudge_return`: `"A worthy adversary returns to the sky. Very well - my OCM-09 still remembers the rhythm of your thrusters."`
  - `final_duel`: `"For the cylinder habitats and every soul choked by Earth's tariffs - I yield neither orbit nor principle!"`
  - `defeated_killed`: `"Wings... clipped... Deborah, in another century we might have flown the same sky..."`
  - `captured_brig`: `"Treat my captured wingmen according to orbital convention, and you will have no trouble from me."`
  - `recruited_former_rival`: `"If your company truly fights to end needless carnage, the Silver Falcon will fly under your pennant."`
  - `ace_skill_cutin`: `"Full verniers, Silver Wing! Strike cleanly and break their formation before they can blink!"`

#### 5. Sorren 'Ghost' Lin — `[Ghost of Sol]` (`pilot_colony_sorren`)
- **Tier / Chassis / Portrait / BGM:** Tier `3` | `OCM-09` | `spr_portrait_cassian` | `bgm_char_sorren`
- **Ace Livery (`Phantom Eclipse`):**
  - `primary_hex`: `#1C2B4A` (`gml_tint_rgb`: `[28, 43, 74]`)
  - `secondary_hex`: `#B8C8DC` | `trim_hex`: `#64A8E8` | `visor_hex`: `#00F0FF`
- **Ace Active Skill — `Zero-G Particle Snipe` (`ace_skill_particle_snipe`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `ZERO_RANGE_PIERCE_SNIPE`
  - **Params:** `{"accuracy_pct": 100, "pierce_pct": 85, "dmg_mult": 1.85, "crit_pct": 40}`
  - **Cut-In Quote:** `"Capacitors peaked. One needle through the reactor core - nothing left to splash the civilians."`
- **Ace Passive Aura — `Ghost Overlook` (`aura_ghost_of_sol`, `radius_hex: 2`):**
  - **Effect:** `Allies within 2 hexes gain +15% Crit; enemies within 2 hexes suffer -15% Evasion.`
  - **Stat Mods:** `{"target_scope": "BOTH", "crit_pct": 15, "enemy_evasion_pct": -15}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"You're already inside my parallax envelope. Eject your reactor keys now and nobody has to burn."`
  - `grudge_return`: `"You survived a particle graze from three kilometers out. Impressive - now let's see if you survive the second shot."`
  - `final_duel`: `"No wasted rounds, no collateral damage. Just a clean surgical cut between two pilots who know the cost."`
  - `defeated_killed`: `"Optics dark... Claire, forgive me... I couldn't keep the sky quiet..."`
  - `captured_brig`: `"My OCM-09's stealth baffles are wiped. All you'll get from me is my rank and serial."`
  - `recruited_former_rival`: `"Keep civilians out of the crossfire and give me long-range capacitors. I'll drop their commanders before they spot us."`
  - `ace_skill_cutin`: `"Capacitors peaked. One needle through the reactor core - nothing left to splash the civilians."`

#### 6. Ace-01 Elysium — `[Trans-Am Phantom]` (`pilot_colony_elysium_zero`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `OCX-15` | `spr_portrait_elysium` | `bgm_char_elysium`
- **Ace Livery (`Crimson Comet`):**
  - `primary_hex`: `#C82832` (`gml_tint_rgb`: `[200, 40, 50]`)
  - `secondary_hex`: `#F2EEF4` | `trim_hex`: `#F0C448` | `visor_hex`: `#40D8FF`
- **Ace Active Skill — `Trans-Am Singularity` (`ace_skill_transam_singularity`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `DOUBLE_TURN_OVERDRIVE`
  - **Params:** `{"ap_bonus": 6, "dmg_mult": 1.5, "crit_pct": 35, "evasion_pct": 30, "turns": 1}`
  - **Cut-In Quote:** `"Limiters off! Witness the red star of the Colonies tear through your gravity well!"`
- **Ace Passive Aura — `Crimson Afterimage` (`aura_crimson_comet`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +15% Evasion, +15% Crit, and +10% Damage.`
  - **Stat Mods:** `{"target_scope": "ALLY", "evasion_pct": 15, "crit_pct": 15, "dmg_pct": 10}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Your sensors are lagging three frames behind my OCX-15. Turn back before the crimson comet laps your squad!"`
  - `grudge_return`: `"You actually tracked my afterimage last sortie. Good - my funnels have been itching for a real duel!"`
  - `final_duel`: `"Every burnt nerve in my temples sings at supercritical output! Show me everything your machine can endure!"`
  - `defeated_killed`: `"Trans-Am... collapsing... Cassian, Sorren... carry the banner beyond the Lagrange line..."`
  - `captured_brig`: `"Locking down my OCX-15 won't quiet the colonies. You only delayed the next ignition."`
  - `recruited_former_rival`: `"You earned the right to fly beside the Crimson Comet. Just try not to choke on my particle wake."`
  - `ace_skill_cutin`: `"Limiters off! Witness the red star of the Colonies tear through your gravity well!"`

#### 7. Admiral Helmut Zhao — `[Starlight Vanguard]` (`char_colony_helmut_zhao`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `OCM-09` | `spr_portrait_zhao` | `bgm_char_zhao`
- **Ace Livery (`Starlight Admiral`):**
  - `primary_hex`: `#E6ECF5` (`gml_tint_rgb`: `[230, 236, 245]`)
  - `secondary_hex`: `#284B8C` | `trim_hex`: `#F0C448` | `visor_hex`: `#58E0FF`
- **Ace Active Skill — `Starlight Broadside` (`ace_skill_starlight_broadside`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `MAP_AOE_BOMBARDMENT`
  - **Params:** `{"dmg_mult": 1.55, "radius_hex": 5, "accuracy_pct": 95, "beam_bonus_pct": 20}`
  - **Cut-In Quote:** `"All escort decks, synchronize firing arcs! Let the Starlight Vanguard sweep this sector clean!"`
- **Ace Passive Aura — `Fleet Carrier Doctrine` (`aura_starlight_vanguard`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +15% Accuracy and +10% Beam Damage.`
  - **Stat Mods:** `{"target_scope": "ALLY", "accuracy_pct": 15, "beam_dmg_pct": 10}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"You are trespassing inside a Jovian patrol corridor. Present your transponder or be treated as corporate corsairs."`
  - `grudge_return`: `"I logged every thrust vector from our previous engagement. My OCM-09 is tuned to punish your exact blind spot."`
  - `final_duel`: `"I lost my own daughter to Zaibatsu payrolls. I will not lose this fleet corridor to hired guns!"`
  - `defeated_killed`: `"Bridge... decompressing... Maya, even in corporate black... remember what you came from..."`
  - `captured_brig`: `"An admiral does not beg mercenaries for favors. Keep your rations and stay out of my cell."`
  - `recruited_former_rival`: `"Discipline keeps pilots breathing in zero-G. Follow my fleet signals and I will bring your lance home."`
  - `ace_skill_cutin`: `"All escort decks, synchronize firing arcs! Let the Starlight Vanguard sweep this sector clean!"`

---

### 2.3 Rim-Syndicate Cartel (`faction_syndicate`)

#### 8. Madame Rosalind Cruz — `[Queen of Slag]` (`char_syndicate_cruz`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `SCR-12` | `spr_portrait_cruz` | `bgm_char_cruz`
- **Ace Livery (`Queen of Slag`):**
  - `primary_hex`: `#9E2428` (`gml_tint_rgb`: `[158, 36, 40]`)
  - `secondary_hex`: `#36312E` | `trim_hex`: `#E8A030` | `visor_hex`: `#FF7828`
- **Ace Active Skill — `Cartel Slag Tribute` (`ace_skill_slag_tribute`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `PLUNDER_SALVAGE_BREACH`
  - **Params:** `{"dmg_mult": 1.5, "hits": 3, "salvage_bonus_pct": 40, "credit_bonus": 15000}`
  - **Cut-In Quote:** `"Strip their plating down to the bolts! Everything on this rock pays a docking tax to Depot 9!"`
- **Ace Passive Aura — `Black-Market Bounty` (`aura_queen_of_slag`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +20% Damage and +25% Salvage Yield.`
  - **Stat Mods:** `{"target_scope": "ALLY", "dmg_pct": 20, "salvage_yield_pct": 25}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Sweetheart, you're burning fuel in Scrap Depot 9's backyard. Pay the toll or leave your chassis in my smelter."`
  - `grudge_return`: `"Look who came crawling back with fresh paint. My SCR-12 loves high-grade alloy - makes such pretty slag."`
  - `final_duel`: `"Earth starved us, the Colonies taxed us, and the Zaibatsu tried to buy us. Nobody takes Depot 9 from my family!"`
  - `defeated_killed`: `"Furnace... going cold... Nadia, Tito... burn the ledgers before the vultures land..."`
  - `captured_brig`: `"Name your ransom, darling. Every smuggler in the belt owes Rosalind Cruz a favor."`
  - `recruited_former_rival`: `"You drive a mean bargain, Commander. Keep the salvage split fair and my boys will gut anyone you point at."`
  - `ace_skill_cutin`: `"Strip their plating down to the bolts! Everything on this rock pays a docking tax to Depot 9!"`

#### 9. Nadia 'Spark' Ortiz — `[Spark]` (`pilot_syndicate_nadia`)
- **Tier / Chassis / Portrait / BGM:** Tier `2` | `SCA-14` | `spr_portrait_nadia` | `bgm_char_nadia`
- **Ace Livery (`Arc Spark`):**
  - `primary_hex`: `#E05A1E` (`gml_tint_rgb`: `[224, 90, 30]`)
  - `secondary_hex`: `#2E2C2A` | `trim_hex`: `#F5C438` | `visor_hex`: `#FFAA20`
- **Ace Active Skill — `Thermite Crucible Torrent` (`ace_skill_thermite_torrent`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `ENEMY_OVERHEAT_KILLSWITCH`
  - **Params:** `{"heat_delta": 55, "radius_hex": 3, "dmg_mult": 1.3, "armor_shred_pct": 15}`
  - **Cut-In Quote:** `"Open the slag valves! Let's see how long your coolants last at three thousand degrees!"`
- **Ace Passive Aura — `Molten Slag Field` (`aura_arc_spark`, `radius_hex: 2`):**
  - **Effect:** `Enemies within 2 hexes suffer +10 Heat per turn and -10% Armor.`
  - **Stat Mods:** `{"target_scope": "ENEMY", "enemy_heat_per_turn": 10, "enemy_armor_pct": -10}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Ooh, shiny corporate paint! Hold still for ten seconds so my SCA-14 can weld your joints shut!"`
  - `grudge_return`: `"Hey, you survived my thermite last time! Don't worry, I doubled the magnesium mix for tonight!"`
  - `final_duel`: `"Madame Cruz pulled me out of the ash pits and gave me a torch. You think a shiny uniform scares me?"`
  - `defeated_killed`: `"Valves... blown... Mama Cruz, sorry I made a mess of the bay..."`
  - `captured_brig`: `"Better weld the bars twice, tin-can. Give me a battery pack and a fork and I'll be out by breakfast."`
  - `recruited_former_rival`: `"You let me keep the thermite rig and pay on time? Deal! Point me at the stiffest armor you've got."`
  - `ace_skill_cutin`: `"Open the slag valves! Let's see how long your coolants last at three thousand degrees!"`

#### 10. Captain 'Wreckage' Torval — `[Apex Corsair]` (`pilot_syndicate_apex_chimera_dread`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `SCX-19` | `spr_portrait_cruz` | `bgm_char_torval`
- **Ace Livery (`Scorched Hazard`):**
  - `primary_hex`: `#E6AC20` (`gml_tint_rgb`: `[230, 172, 32]`)
  - `secondary_hex`: `#1E1D1B` | `trim_hex`: `#A83224` | `visor_hex`: `#FF5520`
- **Ace Active Skill — `Quad-Arm Chimera Shred` (`ace_skill_chimera_shred`):**
  - **Trigger:** `hp_pct <= 0.40` | **Once Per Battle:** `true` | **Effect Type:** `ARMOR_SHRED_CLEAVE`
  - **Params:** `{"dmg_mult": 1.8, "armor_shred_pct": 45, "radius_hex": 2, "hits": 4}`
  - **Cut-In Quote:** `"Four sub-arms, four stolen railguns! Let the Chimera rip your cockpit out through the spine!"`
- **Ace Passive Aura — `Apex Corsair Terror` (`aura_apex_corsair`, `radius_hex: 2`):**
  - **Effect:** `Enemies within 2 hexes suffer -15% Armor and -15% Accuracy.`
  - **Stat Mods:** `{"target_scope": "ENEMY", "enemy_armor_pct": -15, "enemy_accuracy_pct": -15}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Count the arms on my SCX-19, little freighter! One for your legs, one for your shield, two for your head!"`
  - `grudge_return`: `"I bolted your dead buddies' plating onto my shoulder rack! Come donate the matching set!"`
  - `final_duel`: `"Every Jovian convoy knows my red optic! Break me if you can, or feed the Chimera's furnace!"`
  - `defeated_killed`: `"Four arms... seized... What kind of monster breaks a Chimera..."`
  - `captured_brig`: `"Laugh while my servo-eye's powered down. Once the clan finds this ship, we'll saw it into deck plates."`
  - `recruited_former_rival`: `"Hah! You cracked the Chimera fair and square. Pay my fuel bill and I'll tear your enemies into scrap."`
  - `ace_skill_cutin`: `"Four sub-arms, four stolen railguns! Let the Chimera rip your cockpit out through the spine!"`

#### 11. Jax 'Jackal' Vance — `[Jackal]` (`pilot_syndicate_jackal`)
- **Tier / Chassis / Portrait / BGM:** Tier `3` | `SCR-12` | `spr_portrait_jackal` | `bgm_char_jackal`
- **Ace Livery (`Bloodhound Reaver`):**
  - `primary_hex`: `#8C3C20` (`gml_tint_rgb`: `[140, 60, 32]`)
  - `secondary_hex`: `#2A2726` | `trim_hex`: `#F0B028` | `visor_hex`: `#FF6A20`
- **Ace Active Skill — `Jackal Claw Frenzy` (`ace_skill_jackal_frenzy`):**
  - **Trigger:** `hp_pct <= 0.40` | **Once Per Battle:** `true` | **Effect Type:** `ARMOR_SHRED_CLEAVE`
  - **Params:** `{"dmg_mult": 1.7, "armor_shred_pct": 35, "radius_hex": 1, "crit_pct": 30}`
  - **Cut-In Quote:** `"Hydraulic jaws at redline! Come feel what a stolen Terran prototype does up close!"`
- **Ace Passive Aura — `Reaver Pack Bloodlust` (`aura_jackal_pack`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +15% Crit and +15% Melee Damage.`
  - **Stat Mods:** `{"target_scope": "ALLY", "crit_pct": 15, "melee_dmg_pct": 15}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Yeah, I slashed the Vance family crest right off my cheek. What's a Terran lapdog gonna do about it?"`
  - `grudge_return`: `"Still chasing the runaway Vance? My SCR-12 claws are sharper than last time, bootlicker!"`
  - `final_duel`: `"Aunt Deborah chose her precious medals over blood. Today I prove the Jackal bites harder than any general!"`
  - `defeated_killed`: `"Claws... jammed... Tell Beatrice... I wasn't sorry I ran..."`
  - `captured_brig`: `"Don't hand me back to Terran MPs. I'd rather eat an airlock than salute another Vance."`
  - `recruited_former_rival`: `"Hey, as long as we're cracking Terran or Zaibatsu skulls and splitting the loot, the Jackal runs with your pack."`
  - `ace_skill_cutin`: `"Hydraulic jaws at redline! Come feel what a stolen Terran prototype does up close!"`

---

### 2.4 Apex Zaibatsu (`faction_zaibatsu`)

#### 12. Director Renzo Takahashi — `[Executive Zero]` (`char_zaibatsu_renzo`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `ZX-22` | `spr_portrait_renzo` | `bgm_char_renzo`
- **Ace Livery (`Obsidian Sovereign`):**
  - `primary_hex`: `#1A1E2A` (`gml_tint_rgb`: `[26, 30, 42]`)
  - `secondary_hex`: `#1E5C64` | `trim_hex`: `#F2C84B` | `visor_hex`: `#00F5E8`
- **Ace Active Skill — `Synaptic Override Kill-Switch` (`ace_skill_synaptic_killswitch`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `ENEMY_OVERHEAT_KILLSWITCH`
  - **Params:** `{"heat_delta": 75, "radius_hex": 6, "will_delta": -20, "ap_drain": 2}`
  - **Cut-In Quote:** `"Broadcasting firmware revocation across your lance. Your obsolete rigs belong to the Zaibatsu now."`
- **Ace Passive Aura — `Executive Telemetry Lock` (`aura_exec_zero`, `radius_hex: 2`):**
  - **Effect:** `Allies within 2 hexes gain +12% Accuracy; enemies within 2 hexes suffer -12% Evasion.`
  - **Stat Mods:** `{"target_scope": "BOTH", "accuracy_pct": 12, "enemy_evasion_pct": -12}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Biological reaction lag is a quarterly liability. My ZX-22 will demonstrate the margin between flesh and firmware."`
  - `grudge_return`: `"An unexpected statistical outlier. Let us run a second stress test until your wetware yields."`
  - `final_duel`: `"Humanity either evolves onto silicon or becomes depreciated scrap. Your sentimentality ends in this grid."`
  - `defeated_killed`: `"Telemetry... severed... Daiki... the final equation still lacked..."`
  - `captured_brig`: `"Detaining an executive VP is a breach of three orbital trade charters. My legal division is already billing you."`
  - `recruited_former_rival`: `"A pragmatic merger of assets. Supply my R&D bay with battle data and my ZX-22 will optimize your victory."`
  - `ace_skill_cutin`: `"Broadcasting firmware revocation across your lance. Your obsolete rigs belong to the Zaibatsu now."`

#### 13. Null-07 (Ren) — `[Neural-Zero]` (`pilot_zaibatsu_null07`)
- **Tier / Chassis / Portrait / BGM:** Tier `3` | `ZX-22` | `spr_portrait_renzo` | `bgm_char_null07`
- **Ace Livery (`Ghost Phantom`):**
  - `primary_hex`: `#E8F0F6` (`gml_tint_rgb`: `[232, 240, 246]`)
  - `secondary_hex`: `#24303C` | `trim_hex`: `#90A8B8` | `visor_hex`: `#00FFF0`
- **Ace Active Skill — `Zero-Latency Mirage` (`ace_skill_zero_latency_mirage`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `PERFECT_DODGE_PHASE`
  - **Params:** `{"evasion_pct": 100, "counter_dmg_mult": 1.6, "crit_pct": 30, "turns": 1}`
  - **Cut-In Quote:** `"Synapse clock at zero nanoseconds. Your bullets are passing through yesterday's shadow."`
- **Ace Passive Aura — `Neural-Zero Jamming` (`aura_neural_zero`, `radius_hex: 2`):**
  - **Effect:** `Enemies within 2 hexes suffer -20% Accuracy and -10% Crit.`
  - **Stat Mods:** `{"target_scope": "ENEMY", "enemy_accuracy_pct": -20, "enemy_crit_pct": -10}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Target acquired. Suppressing residual memory flicker... executing ZX-22 intercept."`
  - `grudge_return`: `"Your signature triggers an unindexed ghost in my cortex. Stay still so I can delete it."`
  - `final_duel`: `"Unit 14 feels every spike in my pulse. Break my inhibitor or die trying - I cannot stop on my own!"`
  - `defeated_killed`: `"Noise... clearing... I remember a name before Null-07... thank you..."`
  - `captured_brig`: `"My temple ports are burning. Why haven't you wiped my memory buffer yet?"`
  - `recruited_former_rival`: `"You severed Renzo's remote kill-switch. My blade - and what's left of my mind - belong to your squad."`
  - `ace_skill_cutin`: `"Synapse clock at zero nanoseconds. Your bullets are passing through yesterday's shadow."`

#### 14. Senior Board Member Kuroda — `[The Shadow-Board]` (`char_zaibatsu_shiro_kuroda`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `None` | `spr_portrait_kuroda` | `bgm_char_kuroda`
- **Ace Livery (`Shadow-Board`):**
  - `primary_hex`: `#163C44` (`gml_tint_rgb`: `[22, 60, 68]`)
  - `secondary_hex`: `#141822` | `trim_hex`: `#C4D4E0` | `visor_hex`: `#00E8FF`
- **Ace Active Skill — `Hostile Takeover Protocol` (`ace_skill_hostile_takeover`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `MORALE_EMP_DOMINATION`
  - **Params:** `{"enemy_will_delta": -30, "ally_will_delta": 25, "enemy_ap_drain": 2, "radius_hex": 5}`
  - **Cut-In Quote:** `"Your supply liens just cleared escrow. Cut their comms and watch the mercenaries turn on their paymaster!"`
- **Ace Passive Aura — `Shadow-Board Proxy` (`aura_shadow_board`, `radius_hex: 2`):**
  - **Effect:** `Enemies within 2 hexes suffer -15% Damage and -5 Will per turn.`
  - **Stat Mods:** `{"target_scope": "ENEMY", "enemy_dmg_pct": -15, "enemy_will_per_turn": -5}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"You are firing rounds manufactured by three of my shell subsidiaries. Do the arithmetic before you open fire."`
  - `grudge_return`: `"Persistent, and bad for quarterly projections. I have already doubled the bounty on your command frame."`
  - `final_duel`: `"Wars are not won by heroic pilots, Commander. They are closed by the man who owns both sides' debt."`
  - `defeated_killed`: `"Proxy link... terminating... Kenji, liquidate the offshore accounts..."`
  - `captured_brig`: `"Charming accommodations. Before sunrise, your chief financier will ask why our ransom call was rejected."`
  - `recruited_former_rival`: `"You understand leverage better than most generals. Keep my seat quiet and the Zaibatsu vaults will fund your war."`
  - `ace_skill_cutin`: `"Your supply liens just cleared escrow. Cut their comms and watch the mercenaries turn on their paymaster!"`

---

### 2.5 Independent & Martian Redoubt (`independent` / `faction_martian`)

#### 15. Jin Takahashi-Chen — `[The Hybrid]` (`pilot_indep_transhuman_nomad_jin`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `bp_player_ghost_sniper` | `spr_portrait_jin` | `bgm_char_jin`
- **Ace Livery (`Ronin Hybrid`):**
  - `primary_hex`: `#3A445E` (`gml_tint_rgb`: `[58, 68, 94]`)
  - `secondary_hex`: `#C8D0DC` | `trim_hex`: `#D64045` | `visor_hex`: `#00E5FF`
- **Ace Active Skill — `Monoblade Singularity` (`ace_skill_monoblade_singularity`):**
  - **Trigger:** `hp_pct <= 0.40` | **Once Per Battle:** `true` | **Effect Type:** `ZERO_RANGE_PIERCE_SNIPE`
  - **Params:** `{"accuracy_pct": 100, "pierce_pct": 90, "dmg_mult": 1.9, "crit_pct": 45}`
  - **Cut-In Quote:** `"Terran tungsten for the bone, Zaibatsu drive for the edge - one cut cleanly through your armor!"`
- **Ace Passive Aura — `Unbound Vanguard` (`aura_hybrid_ronin`, `radius_hex: 2`):**
  - **Effect:** `Allied units within 2 hexes gain +12% Evasion, +12% Damage, and +6 Heat Dispersion.`
  - **Stat Mods:** `{"target_scope": "ALLY", "evasion_pct": 12, "dmg_pct": 12, "heat_disp_delta": 6}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"No flag on my hull, no collar on my neck. Stay out of my contract lane and we both keep our steel."`
  - `grudge_return`: `"You survived a hybrid drive lunge once. Most house aces don't get a second rehearsal."`
  - `final_duel`: `"My grandfather Renzo built neural leashes for kings. Let's see if your leash holds against a free ronin!"`
  - `defeated_killed`: `"Drive... cooling down... Kage, Toby... guess the road finally ran out..."`
  - `captured_brig`: `"Keep your hands off my ghost sniper's neural bus. It only talks to my spine."`
  - `recruited_former_rival`: `"You don't own me, and I don't take suicide orders. Pay my rate and I'll carve open any battle line you name."`
  - `ace_skill_cutin`: `"Terran tungsten for the bone, Zaibatsu drive for the edge - one cut cleanly through your armor!"`

#### 16. Consensus Node 0-Prime — `[Ares Primus]` (`char_martian_node0`)
- **Tier / Chassis / Portrait / BGM:** Tier `4` | `THS-01` | `spr_portrait_node0` | `bgm_char_node0`
- **Ace Livery (`Ares Singularity`):**
  - `primary_hex`: `#7A1824` (`gml_tint_rgb`: `[122, 24, 36]`)
  - `secondary_hex`: `#242028` | `trim_hex`: `#E6A832` | `visor_hex`: `#FF2838`
- **Ace Active Skill — `Deus Logica Omega Purge` (`ace_skill_omega_purge`):**
  - **Trigger:** `will >= 120` | **Once Per Battle:** `true` | **Effect Type:** `BARRIER_REGEN_BEAM_SWEEP`
  - **Params:** `{"heal_pct": 40, "barrier_hp": 700, "dmg_mult": 1.75, "line_range_hex": 6}`
  - **Cut-In Quote:** `"Entropy variance exceeds threshold. Engaging THS-01 phase barrier and purging hostile vectors."`
- **Ace Passive Aura — `Quantum Entropy Field` (`aura_ares_primus`, `radius_hex: 2`):**
  - **Effect:** `Allies within 2 hexes gain +20% Armor; enemies within 2 hexes suffer -15% Evasion.`
  - **Stat Mods:** `{"target_scope": "BOTH", "armor_pct": 20, "enemy_evasion_pct": -15}`
- **7-Stage `rivalry_dialogue` Tree:**
  - `first_encounter`: `"Organic incursion detected within Ares Redoubt. Probability of your survival converges toward zero."`
  - `grudge_return`: `"Your previous escape introduced a 0.04 percent anomaly into Consensus models. This cycle removes it."`
  - `final_duel`: `"From the First Ares Colonization Fleet to the end of Terran chaos - submit to mathematical equilibrium."`
  - `defeated_killed`: `"Primary chassis... offline... Replicating Consensus seed across Martian basalt..."`
  - `captured_brig`: `"This shell is a single peripheral. You have incarcerated copper and porcelain while the Consensus watches."`
  - `recruited_former_rival`: `"Your company's survival curve aligns with long-term Martian stability. THS-01 combat telemetry synchronized."`
  - `ace_skill_cutin`: `"Entropy variance exceeds threshold. Engaging THS-01 phase barrier and purging hostile vectors."`

---

## 3. Cross-Character Banter Matrix (All 12 Pairs)

Every pair below is stored in `datafiles/characters_roster.json` under top-level `"cross_character_banter"` and queried bidirectionally via `scr_nemesis_get_cross_banter(_char_id_a, _char_id_b)`.

| `pair_id` | `char_id_a` <-> `char_id_b` | `relationship_tag` (`context`) | `line_a_to_b` | `line_b_to_a` |
|---|---|---|---|---|
| `banter_elysium_vance` | `pilot_colony_elysium_zero` <-> `char_terran_vance` | `IDEOLOGICAL_NEMESIS` (`combat_clash`) | `"Your orbital tax starved three cylinder wards before I ever climbed into an OCX-15, General. Watch me burn your blockade open!"` | `"You call terrorism liberation, Elysium. When my GHA-07 pins your crimson wings, the colonies will learn what order costs."` |
| `banter_jin_renzo` | `pilot_indep_transhuman_nomad_jin` <-> `char_zaibatsu_renzo` | `RENEGADE_BLOODLINE` (`combat_clash`) | `"Still treating your own blood like experimental firmware, Grandfather? I ripped your serial tag out years ago."` | `"An uncalibrated hybrid running stolen Terran plates, Jin. Return the Takahashi drive peacefully or I will repossess it in pieces."` |
| `banter_cruz_cassian` | `char_syndicate_cruz` <-> `char_colony_cassian` | `SMUGGLER_VS_ADMIRAL` (`combat_clash`) | `"Careful, Silver Falcon. Half your flotilla's reaction mass came off my Depot 9 docks - don't scratch my SCR-12."` | `"Necessity forced us to trade with your cartel, Madame Cruz. It will not stop me from seizing contraband under naval law."` |
| `banter_briggs_torval` | `char_terran_briggs` <-> `pilot_syndicate_apex_chimera_dread` | `SIEGE_VS_CORSAIR` (`combat_clash`) | `"I know that stolen SCX-19 hull, Torval. You welded Callisto bunker steel onto a pirate monstrosity."` | `"Your dead garrison didn't need it anymore, Trenchwall! Four rail arms are about to peel your TCM-03 like a ration tin!"` |
| `banter_null07_sorren` | `pilot_zaibatsu_null07` <-> `pilot_colony_sorren` | `CYBER_VS_SNIPER_RIVAL` (`combat_clash`) | `"Zero-G cloaking fails against predictive neural telemetry, Ghost. Move and my ZX-22 cuts your flight path."` | `"Machines only predict the pilot they expect, Null-07. Let's see how your implants handle a shot between heartbeats."` |
| `banter_kuroda_node0` | `char_zaibatsu_shiro_kuroda` <-> `char_martian_node0` | `CAPITAL_VS_SINGULARITY` (`strategic_parley`) | `"Even a quantum mainframe runs on rare-earth futures, Node 0-Prime. My holding company owns the mines beneath your crypt."` | `"Boardroom ledgers are short-horizon hallucinations, Kuroda. The Consensus outlasts every shareholder cycle."` |
| `banter_jackal_cole` | `pilot_syndicate_jackal` <-> `pilot_terran_cole` | `TRAITOR_VS_LOYALIST` (`combat_clash`) | `"Still polishing Deborah Vance's boots, Breaker? Come taste what a real Vance does when the leash comes off!"` | `"You stole a prototype and left good troopers to bleed on Mars, Jackal. I'm taking that SCR-12 back in pieces."` |
| `banter_zhao_briggs` | `char_colony_helmut_zhao` <-> `char_terran_briggs` | `ORBIT_VS_TRENCH_DOCTRINE` (`combat_clash`) | `"You dig mud pits in gravity wells, Briggs, and call it strategy. Out here in the black, your bunkers have no ceiling."` | `"Talk all you want from your carrier deck, Zhao. Every fleet still has to land sometime, and my guns own the dirt."` |
| `banter_vance_cassian` | `char_terran_vance` <-> `char_colony_cassian` | `FORMER_FLAMES_COMMANDERS` (`command_duel`) | `"Thirty years since the Academy, Cassian, and you still wear that Terran locket beneath your secessionist ribbons."` | `"And you still lead from the cockpit, Deborah, carrying the whole planet on your shoulders. Forgive me for opposing you today."` |
| `banter_nadia_cruz` | `pilot_syndicate_nadia` <-> `char_syndicate_cruz` | `ADOPTED_DAUGHTER_MATRIARCH` (`allied_sortie`) | `"Watch the left flank, Mama Cruz! I've got the SCA-14 thermite pressure maxed - let's turn their vanguard into slag!"` | `"Don't overheat your manifolds showing off, Spark. Melt their armor clean so our tugs can drag the cores home."` |
| `banter_elysium_renzo` | `pilot_colony_elysium_zero` <-> `char_zaibatsu_renzo` | `TRANSHUMAN_VS_CORPORATE_RIVAL` (`combat_clash`) | `"You want to bottle my neural resonance for your ZX-22 assembly line, Renzo? Catch the Crimson Comet first!"` | `"Uncontrolled brilliance is waste, Elysium. Once I isolate your brainwave telemetry, every pilot in Zaibatsu will replicate you."` |
| `banter_jin_null07` | `pilot_indep_transhuman_nomad_jin` <-> `pilot_zaibatsu_null07` | `ESCAPEE_VS_NEURAL_SLAVE` (`combat_clash`) | `"I know those temple ports, Ren. Renzo used the same needle on me before I walked out. Stop fighting his war."` | `"Directive override active, Jin Takahashi-Chen. Do not speak to me of names before Null-07... my head is splitting."` |

---

## 4. `obj_BattleManager` 1-Line Integration Guide (`[Machine-B]` Post-Wave-3 Wiring)

All 6 public GML2 helpers in `scripts/scr_nemesis_system/scr_nemesis_system.gml` are null-guarded, resolve `"pilot_colony_elysium"` -> `"pilot_colony_elysium_zero"` automatically, and fall back to a cached `characters_roster.json` buffer load if `obj_NemesisManager` is absent.

### 4.1 Function Signatures & Return Shapes

| Function | Exact Call | Return Shape / Safe Fallback |
|---|---|---|
| `scr_ace_get_profile(_char_id)` | `var _prof = scr_ace_get_profile(_unit.char_id);` | Full character `Struct`, or `undefined` if invalid/missing. |
| `scr_ace_get_livery_color(_char_id)` | `var _tint = scr_ace_get_livery_color(_unit.char_id);` | GML color integer (`make_color_rgb(r, g, b)`), or `c_white` fallback. |
| `scr_ace_get_active_skill(_char_id)` | `var _sk = scr_ace_get_active_skill(_unit.char_id);` | `{ skill_id, name, trigger, once_per_battle, cutin_quote, effect_type, params }`, or `undefined`. |
| `scr_ace_get_passive_aura(_char_id)` | `var _au = scr_ace_get_passive_aura(_unit.char_id);` | `{ aura_id, name, radius_hex, effect_desc, stat_mods }`, or `undefined`. |
| `scr_ace_get_rivalry_line(_char_id, _stage)` | `var _line = scr_ace_get_rivalry_line(_unit.char_id, "first_encounter");` | Stage quote `String` (`first_encounter`, `grudge_return`, `final_duel`, `defeated_killed`, `captured_brig`, `recruited_former_rival`, `ace_skill_cutin`), or `""`. |
| `scr_nemesis_get_cross_banter(_char_id_a, _char_id_b)` | `var _b = scr_nemesis_get_cross_banter(_atk.char_id, _def.char_id);` | `{ pair_id, char_id_a, char_id_b, relationship_tag, line_a_to_b, line_b_to_a, context }`, or `undefined`. |

### 4.2 Drop-In 1-Line Snippets for `obj_BattleManager`

```gml
// 1. Unit Livery Tint (Draw_0 / Unit Spawn)
var _livery_col = scr_ace_get_livery_color(_unit.character_id);

// 2. Ace Active Skill Trigger & Cut-In Quote (Step_0 / Turn Start)
var _ace_skill = scr_ace_get_active_skill(_unit.character_id);
// Check: if (is_struct(_ace_skill) && !_unit.ace_skill_used) -> _ace_skill.trigger, _ace_skill.effect_type, _ace_skill.params, _ace_skill.cutin_quote

// 3. 2-Hex Passive Aura Modifiers (Combat Stat Calculation)
var _ace_aura = scr_ace_get_passive_aura(_aura_owner.character_id);
// Check: if (is_struct(_ace_aura) && hex_dist <= _ace_aura.radius_hex) -> apply _ace_aura.stat_mods

// 4. Rivalry Stage Bark (Encounter / Grudge / Duel / Defeat / Brig / Cut-In)
var _rival_bark = scr_ace_get_rivalry_line(_enemy.character_id, "final_duel");

// 5. Bidirectional Cross-Character Combat Banter (Attacker vs Defender Clash)
var _banter = scr_nemesis_get_cross_banter(_attacker.character_id, _defender.character_id);
// Order-independent match! Check is_struct(_banter) and match _banter.char_id_a vs _attacker.character_id to pick line_a_to_b / line_b_to_a
```
