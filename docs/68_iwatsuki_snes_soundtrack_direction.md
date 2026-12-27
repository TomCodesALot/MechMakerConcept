# Document 68: SNES SPC700 Soundtrack & Mechanical Foley Production Bible
**Version:** 2.0.0 (Updated 2026-12-25 — Branch: `master`)  
**Musical North Star (Lead Composer):** **Hiroyuki Iwatsuki & Haruo Ohashi** (Natsume SNES Sound Team — *Wild Guns* [1994], *New Mobile Report Gundam Wing: Endless Duel* [1996], *The Ninja Warriors Again* [1994])  
**Foley North Star (Lead Audio Engineer):** Heavy, grounded 16-bit military mecha Foley — hydraulic servo whines, 120mm breech recoils, plasma venting, molten alloy crucible pours, and crisp SNES tactical terminal clicks.  
**Engine Spec:** GameMaker Studio 2 — all 6 `bgm_*` assets verified as streamed OGG (`compression: 3`, `preload: false`, `audioGroupId: audiogroup_default`), default mix `bgm_volume = 0.48` under `sfx_volume = 0.85`, 25ms same-asset debounce, and dynamic BGM sidechain ducking via `obj_AudioManager`.

---

## PART A — Lead Composer: SNES SPC700 Soundtrack (All 6 `.yyp` BGM Assets)

### 1. The Iwatsuki / Ohashi SPC700 Architectural Law
To nail the unmistakable punch of *Wild Guns* and *Gundam Wing: Endless Duel*, every BGM track is arranged as if constrained to the **SNES Sony SPC700 8-voice BRR sample chip**:
- **Channels 1–2 (Rhythm Engine):** Punchy slapped/picked electric bass or aggressive 16th-note octave synth bass locked tightly to a gated 90s arcade rock drum kit (snappy snare, tight hi-hat 16ths, punchy tom fills).
- **Channels 3–4 (Dual Leads):** Gritty, slightly lo-fi sampled distorted electric guitar riffs trading call-and-response bars with bright, heroic 16-bit synth brass / orchestra stabs.
- **Channels 5–6 (Harmony & Motion):** Syncopated muted-guitar chugs, warm electric piano stabs (HQ/Foundry), or rapid 16th-note sawtooth arpeggios (Combat/Boss).
- **Channels 7–8 (FX & Atmosphere):** Industrial metallic anvil/clank percussion hits, pitched timpani/orchestra hits, and subtle SPC700 echo delay (`~160ms` feedback).
- **Songwriting Discipline:** Tight 16-bar phrases, hooky minor-key heroic rock (`E minor`, `D minor`, `F# minor`, `A minor`), zero bloated modern cinematic padding, and crystal-clear loop boundaries.

### 2. Master BGM Prompt & Loop-Point Sheet (Suno / Udio / SPC Tracker)

| `.yyp` Asset ID | Scenes & Triggers | BPM & Key | Loop Spec (Intro -> Loop) | External Generator / SPC Tracker Prompt |
|---|---|---|---|---|
| **`bgm_hq_ambience`** | Title Screen, Salvager Intro, War Map, Diplomacy, Hangar Fleet | **108 BPM**, A minor | **4-bar intro** -> Loop Bars **5–36** (seamless) | *16-bit SNES SPC700 soundfont, Natsume Wild Guns menu and intermission style by Hiroyuki Iwatsuki, cool sci-fi military command deck groove, funky muted slapped synth bassline, crisp rimshot snare, warm 16-bit electric piano chords, subtle radar pulse percussion, focused tactical preparation mood, clean seamless loop, instrumental, no vocals.* |
| **`bgm_prototyping_bay`** | Alloy Crucible Foundry, Mech Builder, R&D Calibration Minigames | **118 BPM**, D minor | **4-bar anvil intro** -> Loop Bars **5–36** (seamless) | *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki and Haruo Ohashi The Ninja Warriors Again industrial factory stage style, groovy heavy mechanical foundry rhythm, driving picked electric bass, rhythmic metallic clanks and hydraulic hi-hats, gritty palm-muted SNES electric guitar riff, bright synth brass accents, inventive high-energy workshop vibe, seamless loop, instrumental.* |
| **`bgm_combat_engage`** | Tactical Hex Sorties (`rm_combat`), Proving Grounds Live Trials | **146 BPM**, E minor | **4-bar guitar/drum fill** -> Loop Bars **5–52** (seamless) | *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Gundam Wing Endless Duel stage theme, high-energy 1990s arcade mecha rock, relentless octave synth bass, shredding lo-fi SNES distorted electric guitar lead, sharp heroic synth brass stabs, fast gated rock snare and tom fills, adrenaline tactical combat, seamless loop, instrumental.* |
| **`bgm_nemesis_incursion`** | Nemesis Drop-Pod, Pirate Boarding Crisis, Era 4 Boss | **160 BPM**, F# minor | **4-bar siren/arp intro** -> Loop Bars **5–52** (seamless) | *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Wild Guns final boss theme, intense high-speed 16-bit metal-rock, frantic synth arpeggios, aggressive slapped bass, screaming SNES distorted guitar riffs, dramatic orchestra hits, double-time arcade drums, relentless boss urgency, seamless loop, instrumental.* |
| **`bgm_victory_fanfare`** | Combat Victory AAR, Trial Contract Adopted, Hall of Fame | **136 BPM**, G major | **One-shot (`loop: false`)** — 12-bar triumphant stinger | *16-bit SNES SPC700 soundfont, Natsume arcade stage clear fanfare, triumphant 16-bit synth brass melody, bright upbeat electric guitar power chords, bouncy slap bass, crisp snare roll into heroic celebratory finish chord, punchy 15-second arcade victory jingle, instrumental.* |
| **`bgm_defeat_somber`** | Defeat AAR, Hangar Wake Memorial | **78 BPM**, C minor | **One-shot (`loop: false`)** — 16-bar solemn coda | *16-bit SNES SPC700 soundfont, melancholic 1990s mecha anime ending ballad, warm lo-fi SNES synth strings, soft clean electric guitar arpeggio, gentle slow bass pulse, dignified solemn space-opera reflection, quiet fade cadence, instrumental.* |

> [!NOTE]
> All 6 `.yy` files in `sounds/bgm_*/` are locked to `"compression": 3` (compressed streamed OGG), `"preload": false`, and `"audioGroupId": audiogroup_default`. Never convert BGM tracks to uncompressed WAV or `preload: true`.  
> **Drop-In Readiness Verified (`2026-12-27`):** `sounds/bgm_defeat_somber/bgm_defeat_somber.yy` is pre-configured with `"compression": 3` / `"preload": false` (currently pointing to `"soundFile": "bgm_defeat_somber.wav"`, `duration: 4.5`). When dropping in the final `bgm_defeat_somber.ogg`, update `"soundFile"` to `"bgm_defeat_somber.ogg"` (and `"duration"` / `"channelFormat": 1` if stereo). `scr_audio_play_location_bgm("defeat")` resolves it dynamically with `_loop = false` and clean one-shot cleanup in `obj_AudioManager/Step_0.gml`.

---

## PART B — Lead Audio Engineer: Complete 25-Asset Mechanical Foley & SNES UI Spec

Every SFX asset in `sounds/snd_*/` is triggered via `scr_audio_play_sfx(_asset, _vol_scale, _pitch_var, _pitch_base)` (or specialized dispatchers in `scr_audio_manager.gml`). `obj_AudioManager` enforces a **25ms per-asset debounce** and **`+/- _pitch_var` pitch randomization** on rapid-fire sounds to eliminate metallic ear fatigue.

### 1. Mobile Suit Weapons (6 Assets)

| Asset ID | Mix (`vol`, `pitch_var`) | ElevenLabs / Foley Generator Prompt | `sfxr` / `bfxr` Synth Recipe |
|---|---|---|---|
| `snd_weapon_vulcan` | `0.85`, `+/-0.12` | *Heavy 30mm mecha rotary vulcan cannon short burst, punchy metallic bolt cycling, brass shell clatter, crisp 16-bit arcade punch, dry studio recording, 0.35s.* | Noise + Square 25%, Attack `0.0`, Sustain `0.06`, Decay `0.12`, Freq `0.42`, Slide `-0.28`, Repeat `0.55`, Lowpass `0.78`. |
| `snd_weapon_cannon_120mm` | `0.92`, `+/-0.07` | *Massive 120mm armored tank and mecha autocannon blast, deep sub-bass breech thump, sharp supersonic crack, heavy steel recoil clank, 0.7s.* | Noise + Triangle sub, Attack `0.0`, Sustain `0.12`, Decay `0.38`, Freq `0.24`, Slide `-0.18`, Lowpass `0.55`. |
| `snd_weapon_beam_rifle` | `0.90`, `+/-0.06` | *Classic 1990s Gundam mega-particle beam rifle shot, sharp high-voltage plasma discharge crack into descending harmonic laser whine, crisp retro sci-fi, 0.55s.* | Sawtooth + Sine FM, Attack `0.01`, Sustain `0.14`, Decay `0.26`, Freq `0.76`, Slide `-0.35`, Vibrato `0.12`, Highpass `0.22`. |
| `snd_weapon_railgun` | `0.95`, `+/-0.05` | *Electromagnetic hypersonic railgun discharge, split-second capacitor whine followed by thunderous metallic whip-crack and ionized air boom, 0.8s.* | Noise burst + Saw sweep, Attack `0.04`, Sustain `0.10`, Decay `0.42`, Freq `0.88`, Slide `-0.52`, Distortion `0.4`. |
| `snd_weapon_missile_launch` | `0.90`, `+/-0.08` | *Shoulder-pod micro-missile salvo ignition, pneumatic tube pop followed by roaring rocket propellant whoosh with high-frequency hiss, 0.65s.* | Bandpass Noise, Attack `0.03`, Sustain `0.22`, Decay `0.30`, Freq `0.52`, Slide `+0.18`, Phaser `0.25`. |
| `snd_weapon_plasma_blade` | `0.90`, `+/-0.08` | *Superheated plasma saber and thermal gladius heavy slash through air, resonant magnetic hum sweeping upward into aggressive electric arc crackle, 0.5s.* | Sawtooth + RingMod, Attack `0.02`, Sustain `0.16`, Decay `0.22`, Freq `0.48`, Slide `+0.22`, Vibrato `0.30`. |

### 2. Impacts, Explosions & Tactical Alarms (5 Assets)

| Asset ID | Mix (`vol`, `pitch_var`) | ElevenLabs / Foley Generator Prompt | `sfxr` / `bfxr` Synth Recipe |
|---|---|---|---|
| `snd_impact_armor` | `0.90`, `+/-0.08` | *120mm tank shell ricocheting off thick titanium mecha armor plate, sharp ringing metallic clang with high-pitched spinning shell whine, 0.45s.* | Square + Metallic Noise, Attack `0.0`, Sustain `0.05`, Decay `0.28`, Freq `0.72`, Slide `+0.24`, Arp `0.62`. |
| `snd_impact_penetrate` | `0.95`, `+/-0.05` | *Armor-piercing round punching through heavy steel hull, violent tearing metal crunch followed by internal pressure blast, 0.55s.* | Noise + Low Saw, Attack `0.0`, Sustain `0.10`, Decay `0.32`, Freq `0.32`, Slide `-0.26`, Lowpass `0.65`. |
| `snd_explosion_small` | `0.75`, `+/-0.10` | *Punchy 16-bit SNES arcade small mecha detonation, crisp firecracker blast with metallic debris scatter, tight decay, 0.55s.* | White Noise, Attack `0.0`, Sustain `0.10`, Decay `0.34`, Freq `0.30`, Slide `-0.16`, Lowpass `0.60`. |
| `snd_explosion_large` | `1.00`, `+/-0.08` | *Catastrophic mobile suit reactor detonation, massive low-end shockwave boom followed by secondary explosions and raining steel shrapnel, 1.3s.* | Pink/Bitcrushed Noise, Attack `0.0`, Sustain `0.28`, Decay `0.68`, Freq `0.18`, Slide `-0.12`, Lowpass `0.48`. |
| `snd_alarm_critical` | `0.80`, `+/-0.02` | *Military cockpit critical hull breach warning klaxon, urgent two-tone 16-bit digital siren beep-beep, crisp and piercing, 0.5s.* | Square 50%, Attack `0.0`, Sustain `0.16`, Decay `0.08`, Freq `0.68`, Arp `0.45` (minor-second jump), Repeat `0.65`. |

### 3. Mecha Locomotion & Alloy Crucible Foundry Foley (6 Assets)

| Asset ID | Mix (`vol`, `pitch_var`) | ElevenLabs / Foley Generator Prompt | `sfxr` / `bfxr` Synth Recipe |
|---|---|---|---|
| `snd_mech_step` | `0.85`, `+/-0.10` | *60-ton bipedal mecha heavy steel footfall slamming onto hangar deck, deep thud with brief hydraulic shock-absorber hiss, 0.35s.* | Low Noise + Sine sub, Attack `0.0`, Sustain `0.06`, Decay `0.18`, Freq `0.16`, Slide `-0.14`, Lowpass `0.40`. |
| `snd_mech_servo` | `0.50`, `+/-0.08` | *Heavy industrial robotic joint hydraulic actuator whine, short rising electric motor torque whirr, mechanical precision, 0.3s.* | Triangle + Sine, Attack `0.03`, Sustain `0.12`, Decay `0.10`, Freq `0.40`, Slide `+0.15`, Highpass `0.25`. |
| `snd_mech_boost` | `0.78`, `+/-0.08` | *Mobile suit vernier thruster burst ignition, sharp compressed-gas pop into roaring jet afterburner whoosh, 0.55s.* | Filtered Noise, Attack `0.02`, Sustain `0.20`, Decay `0.28`, Freq `0.46`, Slide `+0.10`, Highpass `0.18`. |
| `snd_hydraulic_press` | `0.75`, `+/-0.10` | *Massive industrial forging hydraulic press slamming down on glowing steel billet, pressurized steam hiss and heavy anvil thump, 0.5s.* | Noise + Low Square, Attack `0.02`, Sustain `0.14`, Decay `0.26`, Freq `0.22`, Slide `-0.18`, Lowpass `0.52`. |
| `snd_plasma_weld` | `0.85`, `+/-0.08` | *High-amperage plasma arc welder fusing mecha alloy plates, intense crackling electric sizzle with metallic hiss, 0.45s.* | Highpass Noise + Saw, Attack `0.01`, Sustain `0.18`, Decay `0.20`, Freq `0.78`, Vibrato `0.45`, Highpass `0.42`. |
| `snd_crucible_pour` | `0.90`, `+/-0.05` | *Molten superalloy pouring from induction crucible into quench bath, heavy glowing liquid hiss, bubbling steam burst, and cooling metallic ping, 0.8s.* | Bandpass Noise + Sine ping, Attack `0.05`, Sustain `0.30`, Decay `0.35`, Freq `0.56`, Slide `-0.20`, Phaser `0.32`. |

### 4. SNES Tactical UI & Fanfares (8 Assets)

| Asset ID | Mix (`vol`, `pitch_var`) | ElevenLabs / Foley Generator Prompt | `sfxr` / `bfxr` Synth Recipe |
|---|---|---|---|
| `snd_ui_click` | `0.85`, `+/-0.06` | *Crisp 16-bit SNES tactical military terminal button click, tight tactile mechanical microswitch snap, 0.08s.* | Square 25%, Attack `0.0`, Sustain `0.02`, Decay `0.04`, Freq `0.62`, Slide `-0.10`. |
| `snd_ui_hover` | `0.55`, `+/-0.04` | *Subtle high-tech cursor blip for retro strategy menu hover, soft short digital tick, 0.05s.* | Sine/Triangle, Attack `0.0`, Sustain `0.01`, Decay `0.03`, Freq `0.74`, Slide `+0.04`. |
| `snd_ui_tab` | `0.80`, `+/-0.04` | *Tactical command console tab switch, crisp double-chirp electronic relay latch, 0.12s.* | Square 50%, Attack `0.0`, Sustain `0.04`, Decay `0.06`, Freq `0.58`, Arp `+0.25`. |
| `snd_ui_confirm` | `0.90`, `+/-0.02` | *Heroic 16-bit SNES RPG confirmation chime, bright ascending two-note synth triad lock-in, 0.22s.* | Square 50% + Triangle, Attack `0.0`, Sustain `0.06`, Decay `0.14`, Freq `0.54`, Arp `+0.38` (perfect 5th). |
| `snd_ui_cancel` | `0.85`, `+/-0.04` | *Tactical console abort/back buzz, short descending two-tone retro synth drop, 0.16s.* | Sawtooth, Attack `0.0`, Sustain `0.04`, Decay `0.10`, Freq `0.42`, Slide `-0.24`. |
| `snd_ui_stamp` | `0.90`, `+/-0.05` | *Heavy military steel approval stamp slamming onto steel dossier, solid mechanical ker-chunk with short metallic ring, 0.28s.* | Noise + Low Square, Attack `0.0`, Sustain `0.05`, Decay `0.18`, Freq `0.28`, Slide `-0.18`. |
| `snd_ui_terminal_boot` | `0.85`, `0.00` | *Retro military CRT tactical terminal power-on sequence, brief capacitor hum rising into crisp three-tone system-ready beep, 0.65s.* | Triangle + Square Arp, Attack `0.05`, Sustain `0.20`, Decay `0.30`, Freq `0.36`, Slide `+0.28`, Arp `+0.40`. |
| `snd_discovery_fanfare` | `0.95`, `+/-0.02` | *Triumphant 16-bit SNES Super Robot Taisen breakthrough and S-Grade alloy discovery fanfare, bright 4-note ascending synth brass arpeggio with sparkle shimmer, 0.9s.* | Square 50% + Saw Brass, Attack `0.01`, Sustain `0.24`, Decay `0.45`, Freq `0.52`, 4-step Major-9th Arp. |

---

## PART C — Dynamic Music Shifts, Crucible Quench Foley & Grid Falloff

### 1. Dynamic BGM Transition Matrix (`scr_audio_play_location_bgm`)
| Context Key | Track Asset | Fade (ms) | Loop | Triggered When |
|---|---|---|---|---|
| `"title"`, `"salvager_intro"`, `"hq"`, `"strategic_map"`, `"war_room"`, `"diplomacy"` | `bgm_hq_ambience` | `1000` | `true` | Title screen, Hephaestus discovery intro, War Map, Fleet & Diplomacy |
| `"prototyping"`, `"assembly"`, `"sintering"`, `"foundry"`, `"crucible"` | `bgm_prototyping_bay` | `800` | `true` | `[3] R&D FORGE` Alloy Crucible, Mech Builder, 5-Stage Calibration |
| `"combat"`, `"battle"`, `"trial"`, `"proving_grounds"` | `bgm_combat_engage` | `1000` | `true` | Tactical Hex Sortie (`rm_combat`) & Live Military Adoption Trials |
| `"incursion"`, `"nemesis"`, `"boss"`, `"boarding"` | `bgm_nemesis_incursion` | `600` | `true` | Nemesis Drop-Pod, Pirate Boarding Defense, Era 4 Crisis Boss |
| `"victory"` | `bgm_victory_fanfare` | `300` | `false` | Combat Victory AAR, Contract Signed, Hall of Fame |
| `"defeat"` | `bgm_defeat_somber` | `400` | `false` | Defeat AAR, Hangar Wake Memorial |

### 2. Sidechain BGM Ducking Rules (`scr_audio_duck_bgm`)
- **SRW Ace / Overdrive Cut-In:** `scr_audio_duck_bgm(0.38, 52)` (60ms drop, 52-step hold, 350ms smooth ramp back to `bgm_volume`).
- **Critical Hull Penetration:** `scr_audio_duck_bgm(0.55, 22)`.
- **S-Grade / New Alloy Breakthrough:** `scr_audio_duck_bgm(0.50, 38)` so `snd_discovery_fanfare` rings cleanly over `bgm_prototyping_bay`.

### 3. Crucible Quench Bath Pitch-Shifted Foley (`scr_audio_play_crucible_quench`)
Uses `snd_crucible_pour` + method-specific secondary Foley with intentional base-pitch shaping:
- **`OIL_QUENCH` / `ARC_SMELT`:** Heavy low-pitched pour (`pitch_base = 0.88`) + `snd_hydraulic_press` (`0.55`).
- **`CRYO_LN2`:** High icy hiss pour (`pitch_base = 1.28`) + crisp crystalline `snd_ui_tab` shimmer (`pitch_base = 1.40`).
- **`PLASMA_ANNEAL`:** Resonant pour (`pitch_base = 1.06`) + `snd_plasma_weld` (`0.82`).
- **`MAGNETIC_PULSE`:** Tight metallic pour (`pitch_base = 1.15`) + `snd_impact_armor` magnetic snap (`0.72`, `pitch_base = 1.22`).
- **S-Grade or First Discovery:** Adds `scr_audio_duck_bgm(0.50, 38)` + `snd_discovery_fanfare` (`0.95`) + `snd_ui_stamp` (`0.85`).

### 4. Grid-Based Tactical Combat Falloff (`scr_audio_play_grid_sfx`)
For hex-grid combat in `rm_combat`, off-center skirmishes attenuate cleanly relative to the camera center (`_cam_x`, `_cam_y`) without requiring persistent 3D emitter allocations (zero emitter leak risk):
- Linear distance attenuation from `0` px (`1.0×` gain) out to `1100` px (`0.32×` floor gain) so distant hex exchanges feel spatialized while remaining readable.

---

## PART D — Civilization-Style Faction Leader Themes (Planned Expansion)
When opening a **Diplomatic Audience** (full office/war-room backdrop + large animated/expressive leader portrait), `scr_audio_play_location_bgm("audience_" + faction_id)` crossfades smoothly into that superpower's bespoke 16-bit SNES SPC700 theme:

| Planned Asset ID | Faction & Leader | Office / Backdrop Vibe | Suno-Safe SNES SPC700 Prompt (Toggle Instrumental ON) |
|---|---|---|---|
| **`bgm_faction_terran`** | **Terran Coalition** — *Gen. Gregory Briggs* | Granite Deep Command War Room (heavy steel maps, tactical radar wall, flags) | *16-bit SNES SPC700 soundfont, 1990s military strategy brass march, stately heavy timpani and snare cadence, deep heroic horn section, stern orchestral stabs, resolute armored empire atmosphere, seamless loop, instrumental* |
| **`bgm_faction_colony`** | **Outer Colony League** — *Adm. Helmut Zhao* | Zero-G Orbital Bridge (panoramic curved window overlooking Earth & O'Neill cylinders) | *16-bit SNES SPC700 soundfont, 1990s retro sci-fi space-opera diplomatic theme, sweeping warm synth strings, glassy FM bell arpeggios, proud soaring synth brass melody, crisp light snare pulse, noble space frontier atmosphere, seamless loop, instrumental* |
| **`bgm_faction_zaibatsu`** | **Apex Zaibatsu** — *Dir. Kuroda* | Shinsei Arcology Penthouse (neon Tokyo skyline, obsidian glass desk, holographic ticker) | *16-bit SNES SPC700 soundfont, 1990s cyberpunk corporate espionage theme, sleek slap bassline, shamisen-inspired 16-bit plucked synth lead, cool jazz-fusion electric piano chords, crisp electronic rimshot beat, ruthless high-tech megacorp mood, seamless loop, instrumental* |
| **`bgm_faction_syndicate`** | **Rim-Syndicate** — *Warlord Vex* | Asteroid Scrapyard Cantina / Hangar Bridge (welding sparks, stolen banners, dim amber lights) | *16-bit SNES SPC700 soundfont, 1990s gritty space-western outlaw theme, twangy distorted electric guitar riff, swaggering low synth bass, dusty percussion and metallic clanks, dangerous mercenary frontier groove, seamless loop, instrumental* |
| **`bgm_faction_mars`** | **Red Mars / Tharsis** — *Archon Kaelen* | Olympus Caldera Dome Citadel (crimson dust storms outside, brutalist basalt columns) | *16-bit SNES SPC700 soundfont, 1990s dark industrial sci-fi fortress theme, ominous low brass drone, tribal metallic war drums, haunting minor-key synth choir and sharp guitar accents, austere red-planet empire atmosphere, seamless loop, instrumental* |

> [!TIP]
> **Audience Theme Drop-In Hooks Verified (`2026-12-27`):** `scr_audio_play_location_bgm()` in `scripts/scr_audio_manager/scr_audio_manager.gml` maps `"audience_faction_a"`..`"audience_faction_f"` (including `"audience_faction_f"` for Tharsis Machine Consensus alongside `"audience_faction_e"` / `"audience_faction_mars"`) via `asset_get_index(...)` + `audio_exists(...)` with fallback to core BGM tracks (`bgm_hq_ambience` / `bgm_nemesis_incursion` / `bgm_prototyping_bay`). When dropping any of the 5 `bgm_faction_*.ogg` assets into `sounds/bgm_faction_*/`, register them in `MechMakerConcept.yyp` with `"compression": 3`, `"preload": false`, and `"audioGroupId": audiogroup_default`.

---

## PART E — Lead Composer: 16 Signature Character Leitmotif Suno Prompt Cards

When one of the 16 Tier 3–4 Iconic Aces activates an **Ace Active Skill Cut-In**, enters a **Final Duel**, or joins as a flagship Squadron Leader, `obj_AudioManager` can crossfade or sidechain-trigger that character's personal **16-bit SNES SPC700 Leitmotif** (`bgm_char_<slug>`). Every card below strictly follows the **Hiroyuki Iwatsuki & Haruo Ohashi** Natsume SPC700 architecture: 8-channel BRR arrangement, crisp gated 1990s arcade rock percussion, punchy slap/octave synth bass, dual lead trading between gritty sampled electric guitar and bright synth brass/FM leads, and tight seamless loop bars.

### 1. Summary Table — 16 Ace Character Leitmotifs (`bgm_char_<slug>`)

| Asset ID | `char_id` | Character & Faction | BPM & Key | Loop Spec (Intro -> Loop) | Mood & Signature Motif |
|---|---|---|---|---|---|
| **`bgm_char_vance`** | `char_terran_vance` | **Gen. Deborah Vance** (Terran Coalition) | **132 BPM**, D minor | **4-bar snare/brass intro** -> Loop Bars **5–36** | Iron command resolve; heavy brass fanfare & chugging palm-muted guitar |
| **`bgm_char_briggs`** | `char_terran_briggs` | **Gen. Gregory Briggs** (Terran Coalition) | **124 BPM**, C minor | **4-bar anvil/timpani intro** -> Loop Bars **5–36** | Immovable siege fortress; grinding low octave bass & half-time snare stomp |
| **`bgm_char_cole`** | `pilot_terran_cole` | **Lt. Marcus Cole** (Terran Coalition) | **142 BPM**, E minor | **4-bar drum-fill intro** -> Loop Bars **5–44** | Gritty frontline guardian; heroic twin-guitar harmony & driving punk-rock bass |
| **`bgm_char_cassian`** | `char_colony_cassian` | **Fleet Cmdr. Cassian Vane** (Outer Colony League) | **144 BPM**, A minor | **4-bar arpeggio/brass intro** -> Loop Bars **5–44** | Noble zero-G chivalry; soaring synth horn melody & crisp snare march |
| **`bgm_char_sorren`** | `pilot_colony_sorren` | **Sorren 'Ghost' Lin** (Outer Colony League) | **136 BPM**, F# minor | **4-bar sonar/echo intro** -> Loop Bars **5–36** | Cold orbital precision; stealthy slap-bass groove & glassy FM bell counter-melody |
| **`bgm_char_elysium`** | `pilot_colony_elysium_zero` | **Ace-01 Elysium** (Outer Colony League) | **164 BPM**, G minor | **4-bar shred/siren intro** -> Loop Bars **5–52** | Blistering crimson comet speed; shredding Endless Duel guitar & rapid 16th arps |
| **`bgm_char_zhao`** | `char_colony_helmut_zhao` | **Adm. Helmut Zhao** (Outer Colony League) | **128 BPM**, B minor | **4-bar carrier horn intro** -> Loop Bars **5–36** | Aristocratic fleet broadside; sweeping SNES synth strings & brass call-and-response |
| **`bgm_char_cruz`** | `char_syndicate_cruz` | **Madame Rosalind Cruz** (Rim-Syndicate Cartel) | **130 BPM**, E minor | **4-bar slide-guitar intro** -> Loop Bars **5–36** | Ruthless cartel glamour; Wild Guns outlaw twang guitar & swaggering slap bass |
| **`bgm_char_nadia`** | `pilot_syndicate_nadia` | **Nadia 'Spark' Ortiz** (Rim-Syndicate Cartel) | **152 BPM**, A minor | **4-bar welding/hi-hat intro** -> Loop Bars **5–44** | Manic thermite energy; hyperactive synth-brass stabs & metallic anvil percussion |
| **`bgm_char_torval`** | `pilot_syndicate_apex_chimera_dread` | **Capt. 'Wreckage' Torval** (Rim-Syndicate Cartel) | **156 BPM**, D minor | **4-bar thrash/clank intro** -> Loop Bars **5–52** | Ferocious corsair terror; ferocious chromatic guitar riffs & double-kick arcade drums |
| **`bgm_char_jackal`** | `pilot_syndicate_jackal` | **Jax 'Jackal' Vance** (Rim-Syndicate Cartel) | **154 BPM**, F minor | **4-bar bass-slap intro** -> Loop Bars **5–44** | Unhinged renegade fury; snarling wah-style SNES lead & aggressive tom breaks |
| **`bgm_char_renzo`** | `char_zaibatsu_renzo` | **Dir. Renzo Takahashi** (Apex Zaibatsu) | **148 BPM**, C# minor | **4-bar telemetry/arp intro** -> Loop Bars **5–44** | Cold executive supremacy; razor-sharp synth sequence, slap bass & shamisen plucks |
| **`bgm_char_null07`** | `pilot_zaibatsu_null07` | **Null-07 (Ren)** (Apex Zaibatsu) | **162 BPM**, B minor | **4-bar glitch-pulse intro** -> Loop Bars **5–52** | Tragic transhuman ghost; frantic minor-key arps over weeping clean-guitar motif |
| **`bgm_char_kuroda`** | `char_zaibatsu_shiro_kuroda` | **Board Member Kuroda** (Apex Zaibatsu) | **122 BPM**, G minor | **4-bar neon-bass intro** -> Loop Bars **5–36** | Shadowy corporate puppetmaster; cool cyber-noir fusion electric piano & slap bass |
| **`bgm_char_jin`** | `pilot_indep_transhuman_nomad_jin` | **Jin Takahashi-Chen** (Independent) | **150 BPM**, E minor | **4-bar blade-draw intro** -> Loop Bars **5–44** | Unbound wandering ronin; blazing SNES koto-guitar hybrid lead & heroic rock groove |
| **`bgm_char_node0`** | `char_martian_node0` | **Consensus Node 0-Prime** (Martian Redoubt) | **168 BPM**, F# minor | **4-bar alarm/choir intro** -> Loop Bars **5–52** | Apocalyptic machine logic; ominous SPC700 choir hits, orchestra stabs & relentless metal-arp |

---

### 2. Individual Suno Prompt Cards (All 16 Character Leitmotifs)

#### Card 01 — `bgm_char_vance` (General Deborah Vance)
- **Asset ID:** `bgm_char_vance` (`char_terran_vance`)
- **Character & Faction:** General Deborah Vance `[Iron Matron]` — Terran Coalition
- **BPM & Key:** `132 BPM`, D minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-36` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 locked picked bass & heavy gated military snare; Channels 3–4 heroic 16-bit synth brass fanfare answered by tight palm-muted distorted guitar chugs; Channels 5–6 disciplined synth string pads; Channels 7–8 pitched timpani hits & orbital radar pings.
- **Mood:** Unyielding supreme commander resolve; stoic, heavy planetary defense urgency.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki and Haruo Ohashi Natsume Gundam Wing Endless Duel military commander boss theme, 132 BPM D minor, punchy picked electric bass, heavy gated military snare march, bright 16-bit synth brass fanfare trading bars with tight palm-muted SNES distorted electric guitar, pitched timpani hits, stern heroic tactical command mood, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 02 — `bgm_char_briggs` (General Gregory Briggs)
- **Asset ID:** `bgm_char_briggs` (`char_terran_briggs`)
- **Character & Faction:** General Gregory Briggs `[Trenchwall]` — Terran Coalition
- **BPM & Key:** `124 BPM`, C minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-36` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 massive low octave synth bass & slow stomping half-time rock drums; Channels 3–4 grinding low-register SNES electric guitar power chords & stern low French-horn brass stabs; Channels 5–6 industrial rhythmic clanks; Channels 7–8 cavernous SPC700 echo timpani slams.
- **Mood:** Immovable bunker fortress; crushing siege endurance in mud and steel.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki The Ninja Warriors Again heavy armored fortress stage theme, 124 BPM C minor, crushing low octave synth bass, heavy half-time rock drum stomp, grinding SNES distorted guitar power chords, stern low synth horn stabs, metallic anvil clanks, immovable siege bunker atmosphere, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 03 — `bgm_char_cole` (Lt. Marcus Cole)
- **Asset ID:** `bgm_char_cole` (`pilot_terran_cole`)
- **Character & Faction:** Lt. Marcus Cole `[Breaker]` — Terran Coalition
- **BPM & Key:** `142 BPM`, E minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-44` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 energetic driving 8th-note rock bass & punchy arcade snare/tom fills; Channels 3–4 gritty harmonized SNES dual electric guitar leads with heroic rising 5th hooks; Channels 5–6 bright synth brass punctuation; Channels 7–8 tight closed hi-hat 16ths.
- **Mood:** Gritty frontline brotherhood; courageous underdog shield-wall charge.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Wild Guns frontline action rock theme, 142 BPM E minor, driving electric bassline, punchy 90s arcade snare and tom fills, gritty harmonized SNES distorted electric guitar twin-lead melody, bright synth brass accents, courageous frontline trooper energy, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 04 — `bgm_char_cassian` (Fleet Commander Cassian Vane)
- **Asset ID:** `bgm_char_cassian` (`char_colony_cassian`)
- **Character & Faction:** Fleet Commander Cassian Vane `[Silver Falcon]` — Outer Colony League
- **BPM & Key:** `144 BPM`, A minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-44` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 nimble melodic slapped bass & crisp marching arcade percussion; Channels 3–4 soaring aristocratic 16-bit synth horn lead answered by clean neoclassical SNES guitar runs; Channels 5–6 sparkling 16th-note sawtooth arpeggios; Channels 7–8 bright orchestra hits.
- **Mood:** Noble space-ace chivalry; tragic honor beneath orbital banners.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Gundam Wing Endless Duel noble space ace theme, 144 BPM A minor, nimble melodic slap bass, crisp snare march, soaring 16-bit synth horn melody trading phrases with clean neoclassical SNES electric guitar, rapid 16th-note arpeggios, orchestra hits, chivalric zero-G duel mood, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 05 — `bgm_char_sorren` (Sorren 'Ghost' Lin)
- **Asset ID:** `bgm_char_sorren` (`pilot_colony_sorren`)
- **Character & Faction:** Sorren 'Ghost' Lin `[Ghost of Sol]` — Outer Colony League
- **BPM & Key:** `136 BPM`, F# minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-36` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 stealthy syncopated slapped synth bass & tight rimshot/hi-hat groove; Channels 3–4 glassy FM bell/square lead playing terse sniper motifs echoed by clean muted guitar; Channels 5–6 cool electric piano minor-9th stabs; Channels 7–8 long SPC700 echo sonar pings.
- **Mood:** Cold surgical precision; calm lethal sniper silhouette in deep orbit.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki and Haruo Ohashi stealth sniper tactical theme, 136 BPM F-sharp minor, cool syncopated slapped synth bass, tight rimshot and 16th-note hi-hat groove, glassy 16-bit FM bell lead with muted electric guitar accents, atmospheric echo radar pings, cold orbital sniper precision, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 06 — `bgm_char_elysium` (Ace-01 Elysium)
- **Asset ID:** `bgm_char_elysium` (`pilot_colony_elysium_zero`)
- **Character & Faction:** Ace-01 Elysium `[Trans-Am Phantom]` — Outer Colony League
- **BPM & Key:** `164 BPM`, G minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-52` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 blistering 16th-note octave synth bass & hyper-fast gated arcade rock drums; Channels 3–4 screaming high-velocity SNES distorted guitar solo shredding over urgent synth brass counter-stabs; Channels 5–6 relentless twin-oscillator arpeggios; Channels 7–8 dramatic orchestra hits on turnaround bars.
- **Mood:** Supersonic crimson overdrive; dazzling, untouchable ace supremacy.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Gundam Wing Endless Duel hyper-speed rival ace theme, 164 BPM G minor, blistering 16th-note octave synth bass, fast gated 90s arcade rock drums, screaming lo-fi SNES distorted electric guitar lead solo, sharp synth brass stabs, rapid twin-arpeggios, dramatic orchestra hits, high-speed crimson comet fury, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 07 — `bgm_char_zhao` (Admiral Helmut Zhao)
- **Asset ID:** `bgm_char_zhao` (`char_colony_helmut_zhao`)
- **Character & Faction:** Admiral Helmut Zhao `[Starlight Vanguard]` — Outer Colony League
- **BPM & Key:** `128 BPM`, B minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-36` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 stately rolling synth bass & crisp military snare cadence; Channels 3–4 broad sweeping 16-bit synth string & brass fleet theme with proud descending fifths; Channels 5–6 bright arpeggiated harpsichord-synth shimmer; Channels 7–8 warm timpani swells.
- **Mood:** Veteran star-admiral gravitas; disciplined carrier-fleet authority.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Natsume 1990s space-opera fleet admiral theme, 128 BPM B minor, stately rolling synth bass, crisp military snare cadence, sweeping 16-bit synth strings and proud brass melody, shimmering harpsichord-synth arpeggios, deep timpani swells, aristocratic orbital flagship authority, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 08 — `bgm_char_cruz` (Madame Rosalind Cruz)
- **Asset ID:** `bgm_char_cruz` (`char_syndicate_cruz`)
- **Character & Faction:** Madame Rosalind Cruz `[Queen of Slag]` — Rim-Syndicate Cartel
- **BPM & Key:** `130 BPM`, E minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-36` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 swaggering funky slap bass & dusty mid-tempo Wild Guns rock groove; Channels 3–4 twangy overdrive SNES electric guitar riff with bluesy bends & brass stabs; Channels 5–6 gritty organ/electric piano comping; Channels 7–8 metallic chain/anvil percussion ticks.
- **Mood:** Dangerous black-market matriarch; smoky outlaw confidence and iron greed.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Wild Guns outlaw boss groove, 130 BPM E minor, swaggering funky slap bass, punchy dusty rock drums, twangy SNES overdriven electric guitar riff with bluesy bends, punchy synth brass stabs, gritty organ chords, metallic percussion accents, ruthless space-smuggler matriarch swagger, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 09 — `bgm_char_nadia` (Nadia 'Spark' Ortiz)
- **Asset ID:** `bgm_char_nadia` (`pilot_syndicate_nadia`)
- **Character & Faction:** Nadia 'Spark' Ortiz `[Spark]` — Rim-Syndicate Cartel
- **BPM & Key:** `152 BPM`, A minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-44` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 bouncy frantic picked bass & fast punk-arcade snare/hi-hat drive; Channels 3–4 hyperactive staccato SNES synth brass & bright screaming square-lead riffs; Channels 5–6 sizzling pitch-bent arpeggios; Channels 7–8 clanging foundry anvil & spark-burst percussion hits.
- **Mood:** Reckless pyromaniac glee; high-voltage foundry chaos and defiance.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki and Haruo Ohashi hyperactive industrial factory rock theme, 152 BPM A minor, frantic bouncy picked bass, fast punk-arcade drums, staccato 16-bit synth brass and bright square-wave guitar riffs, sizzling rapid arpeggios, metallic anvil clanks, reckless high-voltage energy, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 10 — `bgm_char_torval` (Captain 'Wreckage' Torval)
- **Asset ID:** `bgm_char_torval` (`pilot_syndicate_apex_chimera_dread`)
- **Character & Faction:** Captain 'Wreckage' Torval `[Apex Corsair]` — Rim-Syndicate Cartel
- **BPM & Key:** `156 BPM`, D minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-52` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 ferocious galloping bass & punishing double-kick arcade drums; Channels 3–4 snarling chromatic SNES distorted guitar thrash riffs & aggressive low brass snarls; Channels 5–6 dissonant industrial power-chord stabs; Channels 7–8 heavy crashing scrap-metal percussion hits.
- **Mood:** Unstoppable dreadnought pirate terror; brutal four-armed mechanical carnage.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Wild Guns brutal pirate dreadnought boss metal-rock, 156 BPM D minor, galloping heavy bass, relentless double-kick 16-bit arcade drums, snarling chromatic SNES distorted guitar thrash riffs, aggressive low brass stabs, heavy metallic scrap crashes, ferocious space corsair terror, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 11 — `bgm_char_jackal` (Jax 'Jackal' Vance)
- **Asset ID:** `bgm_char_jackal` (`pilot_syndicate_jackal`)
- **Character & Faction:** Jax 'Jackal' Vance `[Jackal]` — Rim-Syndicate Cartel
- **BPM & Key:** `154 BPM`, F minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-44` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 aggressive snarling slap-bass ostinato & frantic tom-heavy arcade drum fills; Channels 3–4 feral biting SNES electric guitar lead with sharp pitch-slides; Channels 5–6 jagged staccato synth stabs; Channels 7–8 razor snare cracks.
- **Mood:** Bitter renegade bloodlust; feral street-fighter pride against old dynasties.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Gundam Wing Endless Duel feral street-brawler rival theme, 154 BPM F minor, aggressive snarling slap bass, frantic tom-heavy 90s arcade rock drums, biting SNES distorted electric guitar lead with sharp pitch-slides, jagged synth stabs, unhinged renegade duel adrenaline, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 12 — `bgm_char_renzo` (Director Renzo Takahashi)
- **Asset ID:** `bgm_char_renzo` (`char_zaibatsu_renzo`)
- **Character & Faction:** Director Renzo Takahashi `[Executive Zero]` — Apex Zaibatsu
- **BPM & Key:** `148 BPM`, C# minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-44` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 cold razor-tight slapped synth bass & crisp electronic/gated rock beat; Channels 3–4 clinical dual lead pairing shamisen-plucked 16-bit synth phrases with icy distorted guitar stabs; Channels 5–6 razor-precise 16th-note cyberpunk sequencer arps; Channels 7–8 crisp metallic rimshots & telemetry clicks.
- **Mood:** Ruthless transhumanist technocrat; cold corporate inevitability.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Haruo Ohashi and Hiroyuki Iwatsuki The Ninja Warriors Again cyberpunk corporate warlord theme, 148 BPM C-sharp minor, razor-tight slapped synth bass, crisp electronic gated rock drums, 16-bit shamisen-style plucked synth lead trading bars with icy SNES distorted guitar, precise 16th-note sequencer arpeggios, cold megacorp supremacy mood, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 13 — `bgm_char_null07` (Null-07 (Ren))
- **Asset ID:** `bgm_char_null07` (`pilot_zaibatsu_null07`)
- **Character & Faction:** Null-07 (Ren) `[Neural-Zero]` — Apex Zaibatsu
- **BPM & Key:** `162 BPM`, B minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-52` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 hyper-clinical 16th-note pulse bass & breakneck tight electronic snare/hat patterns; Channels 3–4 weeping tragic clean-guitar/FM-synth melody colliding with frantic distorted guitar bursts; Channels 5–6 relentless cascading neural-glitch arpeggios; Channels 7–8 high-pitched synth harmonic chimes.
- **Mood:** Haunted cybernetic phantom; tragic split-second beauty trapped under firmware control.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki high-speed tragic cyber-assassin boss theme, 162 BPM B minor, hyper-tight 16th-note synth pulse bass, breakneck electronic arcade drums, melancholic weeping FM-synth melody colliding with frantic SNES distorted guitar bursts, cascading minor arpeggios, haunting transhuman tragedy mood, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 14 — `bgm_char_kuroda` (Senior Board Member Kuroda)
- **Asset ID:** `bgm_char_kuroda` (`char_zaibatsu_shiro_kuroda`)
- **Character & Faction:** Senior Board Member Kuroda `[The Shadow-Board]` — Apex Zaibatsu
- **BPM & Key:** `122 BPM`, G minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-36` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 sleek jazz-fusion slap bass & tight crisp electronic rimshot beat; Channels 3–4 cool muted synth-brass & glassy cyber-koto counter-lines; Channels 5–6 moody 16-bit electric piano minor-11th chords; Channels 7–8 subtle SPC700 echo ticker-percussion ticks.
- **Mood:** Calculating shadow-boardroom menace; velvet gloves over hostile debt takeovers.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Haruo Ohashi 1990s cyberpunk corporate espionage fusion theme, 122 BPM G minor, sleek funky slap bassline, crisp electronic rimshot beat, cool muted 16-bit synth brass and cyber-koto plucks, moody electric piano jazz-fusion chords, subtle digital ticker percussion, calculating boardroom menace, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 15 — `bgm_char_jin` (Jin Takahashi-Chen)
- **Asset ID:** `bgm_char_jin` (`pilot_indep_transhuman_nomad_jin`)
- **Character & Faction:** Jin Takahashi-Chen `[The Hybrid]` — Independent
- **BPM & Key:** `150 BPM`, E minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-44` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 fierce galloping picked bass & explosive arcade rock drums; Channels 3–4 blazing 16-bit distorted guitar & sharp koto-synth unison lead with proud Japanese pentatonic turns; Channels 5–6 sweeping synth power-chords; Channels 7–8 crisp metallic blade-ring cymbal accents.
- **Mood:** Defiant lone cyber-ronin; proud freedom forged from two warring bloodlines.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki The Ninja Warriors Again cyber-ronin duel rock theme, 150 BPM E minor, fierce galloping electric bass, explosive 90s arcade rock drums, blazing SNES distorted electric guitar in unison with sharp koto-synth pentatonic leads, sweeping power chords, proud defiant lone warrior spirit, clean 4-bar intro seamless loop, instrumental, no vocals.*

#### Card 16 — `bgm_char_node0` (Consensus Node 0-Prime)
- **Asset ID:** `bgm_char_node0` (`char_martian_node0`)
- **Character & Faction:** Consensus Node 0-Prime `[Ares Primus]` — Martian Redoubt
- **BPM & Key:** `168 BPM`, F# minor
- **Loop Spec:** `4-bar intro -> Loop Bars 5-52` (seamless)
- **SPC700 Instrumentation & Lead Motif:** Channels 1–2 relentless machine-locked 16th-note sub-octave bass & punishing double-time industrial arcade drums; Channels 3–4 ominous SPC700 synthetic choir stabs trading apocalyptic phrases with jagged neoclassical SNES guitar; Channels 5–6 razor-fast diminished arpeggios; Channels 7–8 booming orchestra hits & crimson alarm pulses.
- **Mood:** Apocalyptic ancient AI singularity; terrifying inhuman precision beneath Martian basalt.
- **Suno-Safe SNES SPC700 Prompt (Instrumental ON):**
  > *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Wild Guns final apocalypse machine-god boss theme, 168 BPM F-sharp minor, relentless machine-locked 16th-note octave synth bass, punishing double-time industrial arcade drums, ominous 16-bit synth choir stabs trading bars with jagged neoclassical SNES distorted guitar, diminished arpeggios, booming orchestra hits, terrifying AI singularity climax, clean 4-bar intro seamless loop, instrumental, no vocals.*

> [!TIP]
> **Leitmotif Drop-In Convention:** When exporting `.ogg` stems for any of the 16 `bgm_char_<slug>` tracks into `sounds/bgm_char_<slug>/`, register them in `MechMakerConcept.yyp` with `"compression": 3`, `"preload": false`, and `"audioGroupId": audiogroup_default` (matching Parts A & D). In `obj_BattleManager` or `obj_AudioManager`, resolve via `asset_get_index("bgm_char_" + _slug)` + `audio_exists(...)` with graceful fallback to `bgm_combat_engage` / `bgm_nemesis_incursion`.


