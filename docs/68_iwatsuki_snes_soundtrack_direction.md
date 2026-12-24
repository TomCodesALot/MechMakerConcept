# Document 68: Lead Composer Direction — Natsume SNES SPC700 Soundtrack
**Version:** 1.0.0 (Locked 2026-12-23 — Branch: `master`)  
**Musical North Star:** **Hiroyuki Iwatsuki & Haruo Ohashi** (Natsume SNES Sound Team — *Wild Guns* [1994], *New Mobile Report Gundam Wing: Endless Duel* [1996], *The Ninja Warriors Again* [1994])  
**Engine Spec:** GameMaker Studio 2 streamed OGG (`compression: 3`, `preload: false`), default BGM gain `0.48` under SFX `0.85`, with dynamic sidechain ducking (`0.38×` on SRW Cut-Ins, `0.55×` on critical hits, 350ms ramp recovery via `obj_AudioManager`).

---

## 1. The Iwatsuki / Ohashi SNES Signature Sound
To capture the unmistakable energy of *Wild Guns* and *Gundam Wing: Endless Duel*, every track must adhere to the **SNES SPC700 8-channel sample architecture**:
- **Bass:** Punchy, funky slapped/picked electric bass or aggressive octave synth-bass driving the groove.
- **Lead:** Gritty, slightly lo-fi sampled distorted electric guitar riffs trading bars with bright, heroic 16-bit synth brass / orchestra hits.
- **Percussion:** Crisp, gated 90s arcade rock snare, snappy tom fills, tight hi-hat 16ths, and occasional metallic industrial clanks.
- **Harmony & Pace:** High-momentum minor-key heroic rock (`E minor`, `D minor`, `F# minor`) with tight 16-bar phrasing, catchy hooky choruses, and zero bloated orchestral padding.

---

## 2. Production Prompts for All 6 Streamed BGM Tracks (Suno / Udio / SPC Tracker)

| Asset ID | Scene / Trigger | BPM & Key | External Generator / Tracker Prompt |
|---|---|---|---|
| `bgm_title_theme` | Title Screen & Intro | 132 BPM, D minor | *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki style, Gundam Wing Endless Duel meets Wild Guns, heroic sci-fi mecha anime opening, punchy slap bass, gritty SNES electric guitar lead, bright 16-bit brass fanfare hits, driving rock drums, energetic arcade momentum, loopable, instrumental.* |
| `bgm_hq_ambience` | HQ Terminal, Hangar & War Map | 108 BPM, A minor | *16-bit SNES SPC700 soundfont, Natsume Wild Guns menu/intermission style, cool industrial mecha hangar groove, funky muted synth bassline, crisp snare rimshots, warm electric piano chords, subtle metallic rhythm, focused tactical preparation mood, clean seamless loop, instrumental.* |
| `bgm_combat_engage` | Tactical Hex Sortie (`rm_combat`) | 146 BPM, E minor | *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Gundam Wing Endless Duel stage theme, high-energy arcade mecha rock, relentless octave bass, shredding lo-fi SNES distorted guitar solo, sharp synth brass stabs, fast double-time snare and tom fills, adrenaline tactical combat, seamless loop, instrumental.* |
| `bgm_boss_nemesis` | Nemesis Drop-Pod & Era 4 Crisis Boss | 160 BPM, F# minor | *16-bit SNES SPC700 soundfont, Hiroyuki Iwatsuki Wild Guns final boss theme, intense high-speed 16-bit metal-rock, frantic synth arpeggios, aggressive slapped bass, screaming SNES guitar riffs, dramatic orchestra hits, relentless arcade boss energy, seamless loop, instrumental.* |
| `bgm_victory_fanfare` | Combat Victory AAR & Hall of Fame | 136 BPM, G major | *16-bit SNES SPC700 soundfont, Natsume arcade stage clear theme, triumphant synth brass melody, bright upbeat electric guitar chords, bouncy slap bass, crisp snare roll into heroic celebratory fanfare, short loopable victory groove, instrumental.* |
| `bgm_defeat_somber` | Defeat AAR & Hangar Wake Memorial | 78 BPM, C minor | *16-bit SNES SPC700 soundfont, melancholic 90s mecha anime ending ballad, warm lo-fi SNES synth strings, soft clean electric guitar arpeggio, gentle slow bass pulse, dignified solemn space-opera reflection, instrumental.* |

---

## 3. GameMaker Audio Group & Dynamic Transition Rules
- **Streaming:** All 6 `bgm_*` assets remain `compression: 3`, `preload: false` so zero RAM is wasted on uncompressed music buffers.
- **Sidechain Ducking:** `scr_audio_duck_bgm(0.38, 52)` fires automatically on SRW Ace/Overdrive Cut-Ins and `scr_audio_duck_bgm(0.55, 22)` on critical hits, letting Iwatsuki-style guitar/brass tracks breathe cleanly underneath combat impacts.
