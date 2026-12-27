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

