# Document 80: Civ-Style Faction Leader Offices, 6 Faction Themes & Pilot Intercom Spec
**Version:** 1.0.0 (2026-12-30 — `/grill-me` Locked by User)
**Owners:** `[Machine-A]` / `[Machine-A-Temp]` (`[LANE-A]` GML/UI/Audio Wiring) + `[Machine-B]` (`[LANE-B]` Gouache Office Backdrops & Half-Body Leader Sprites) + `[Machine-C]` (`[LANE-C]` Leader Agendas, Reactive Lore & Silent-Protagonist Comms Audit)
**Backlog Tickets:** `[LANE-A]` **`A-053`**, **`A-139`** | `[LANE-B]` **`B-025`** | `[LANE-C]` **`C-016`**

---

## 1. Full-Screen Civilization-Style Faction Leader Offices (All 6 Factions)

### 1.1 Stage & Presentation (`[LANE-A]` `A-139` + `[LANE-B]` `B-025`)
Replace the current plain gradient modal (`obj_HQTerminal/Draw_64.gml:17000-17333`) with a **full-screen Civilization-inspired Diplomatic Office**:
1. **Full-Bleed Painted Office Backdrop (`spr_bg_office_*`):**
   - `6` bespoke `683x384` 1980s opaque gouache / poster-color backdrops (`origin=0`, dark luminance budget `mean RGB <= 55.0` per `test_background_upgrades.py` so UI text stays 100% legible without heavy black boxes):
     - `spr_bg_office_terran` — Granite Deep Command War Room (brutalist bunker concrete, illuminated Earth strategic holo-table, tungsten map lamps).
     - `spr_bg_office_colony` — Zero-G Orbital Bridge // Lagrange-4 (curved observation windows looking out on O'Neill cylinder & Earth crescent, amber CRT telemetry).
     - `spr_bg_office_syndicate` — Asteroid Scrapyard Cantina // Bay 9 (welded bulkhead girders, salvage trophies, warm sodium floodlights, gantry silhouettes).
     - `spr_bg_office_zaibatsu` — Shinsei Arcology Penthouse // Neo-Tokyo (rain-streaked megacity skyline, minimalist lacquer desk, subtle warm paper-lantern glow).
     - `spr_bg_office_sidereal` — High-Orbit Archon Citadel // Lagrange-5 (vaulted astronomical brass-and-slate chamber, deep Prussian-blue starfield canopy).
     - `spr_bg_office_mars` — Olympus Caldera Dome Citadel // Mars (rust-ochre caldera rim outside pressurized viewport, industrial red-lit server monoliths).
2. **Prominent Half-Body Leader Sprite (`spr_leader_office_*`):**
   - `6` dedicated `320x320` pure transparent RGBA half-body (waist/chest-up) 1979–1985 Yasuhiko/Mikimoto cel-anime leader sprites standing or seated at their desk (`origin=9 (160, 320)`):
     - `spr_leader_office_briggs` (Gen. Gregory Briggs)
     - `spr_leader_office_zhao` (Adm. Helmut Zhao)
     - `spr_leader_office_jackal` (Warlord Jax "Jackal" Vex)
     - `spr_leader_office_kuroda` (Director Kuroda)
     - `spr_leader_office_sorren` (Archon Soren Kaelen)
     - `spr_leader_office_node0` (Consensus Node 0-Prime)
   - **Graceful Fallback (`A-139`):** Until each `spr_leader_office_*` asset exists (`sprite_exists()`), GML renders the existing `200x200` `spr_portrait_*` cleanly framed in the leader stage slot.
3. **Mood Badge, Leader Agenda & Transparent Relationship Breakdown (In-Office Only):**
   - **No unprompted turn-start leader pop-ins** (preserves fast turn pacing).
   - Inside the office, display:
     - **Mood Badge:** `ALLIED` (>= 75), `FRIENDLY` (40..74), `GUARDED` (0..39), `HOSTILE` (-40..-1), `EMBARGOED / DENOUNCED` (embargo active or < -40).
     - **Primary Leader Agenda:** Concise 1-line agenda summary explaining what this leader values and resents (e.g., *Briggs — "Iron Bastion": Respects heavy armor & Terran contracts; resents arming the Outer Colonies*).
     - **Relationship Breakdown List:** Explicit +/- factors derived from campaign state (e.g., `+15 Supplied A-Tier Mobile Suit`, `+10 War Bond Investor`, `-20 Armed Rival Faction`, `-15 Embargo Breach`).
4. **Slide-Out Deal Panel (Minimal — Focused Core Actions):**
   - Clean right-side slide-out / docked panel containing ONLY:
     - **Sovereign War Bonds**
     - **Collapse Shorts**
     - **Supply Corridors / Smuggling Charters**
     - **Lift Embargo** (when embargoed)
5. **Live Civ-Style Subtitle Reaction Bar (Bottom):**
   - Spans the bottom of the screen with speaker nameplate and faction-voiced dialogue.
   - Updates **immediately** whenever the player enters the office (standing-tier greeting) or clicks any deal button (accept, reject, insufficient funds/standing, or embargo block).
   - Any player response/action buttons use **short silent-protagonist action brackets** (e.g. `[Sign Bond Charter]`, `[Request Embargo Lift]`, `[Leave Audience]`).

---

## 2. Six Unique Per-Faction Music Themes (`bgm_faction_*`)

### 2.1 Audio Wiring (`[LANE-A]` `A-139`)
- Split `faction_e` (`audience_faction_sidereal` -> `bgm_faction_sidereal`) from `faction_f` (`audience_faction_mars` -> `bgm_faction_mars`) in `scripts/scr_audio_manager/scr_audio_manager.gml` so all **6** factions have distinct BGM keys.
- Trigger the faction's theme in **both**:
  1. Entering that faction's **Civ-Style Leader Office** (`audience_faction_*`), AND
  2. Launching that faction's **Military Adoption Trial** (`start_military_trial_showcase`).
- Restore `bgm_hq_ambience` cleanly on closing the office/trial. Keep `asset_get_index()` + `audio_exists()` fallbacks until `.ogg` files are imported.

### 2.2 Ready-to-Paste SNES SPC700 Suno Prompt Sheet (Iwatsuki / Ohashi Style)
Import all `.ogg` files into GameMaker as **Streamed (`compression: 3`, `preload: false`)** under `sounds/`:

1. **`bgm_faction_terran.ogg`** — *Terran Coalition (Granite Deep Command)*
   - **Style / Prompt:** `1994 SNES SPC700 mecha strategy soundtrack, Hiroyuki Iwatsuki and Haruo Ohashi style, 108 BPM, D minor, heavy marching snare and gated rock drums, deep brass horn fanfares, gritty palm-muted sampled electric guitar, stoic slap bassline, imposing Earth military bastion war-room atmosphere, seamless loop, no vocals`
2. **`bgm_faction_colony.ogg`** — *Outer Colony League (Zero-G Orbital Bridge)*
   - **Style / Prompt:** `1994 SNES SPC700 sci-fi anime soundtrack, Hiroyuki Iwatsuki style, 116 BPM, E minor, soaring synth brass and bright FM lead melody, punchy fretless slap bass, crisp snare groove, hopeful yet tense space-colony resistance anthem, zero-gravity orbital vistas, seamless loop, no vocals`
3. **`bgm_faction_syndicate.ogg`** — *Iron Syndicate (Asteroid Scrapyard Cantina)*
   - **Style / Prompt:** `1994 SNES SPC700 arcade action soundtrack, Wild Guns and Natsume style, 124 BPM, A minor blues-rock, dirty twangy sampled electric guitar riff, swaggering slap bass, stomping industrial percussion, outlaw asteroid mercenary cantina groove, seamless loop, no vocals`
4. **`bgm_faction_zaibatsu.ogg`** — *Apex Zaibatsu (Shinsei Arcology Penthouse)*
   - **Style / Prompt:** `1994 SNES SPC700 cyberpunk mecha soundtrack, Haruo Ohashi style, 112 BPM, F# minor pentatonic, crisp shamisen-like plucked synth, sleek jazz-fusion slap bass, glossy corporate brass stabs, tight hi-hat breakbeat, high-stakes Neo-Tokyo boardroom intrigue, seamless loop, no vocals`
5. **`bgm_faction_sidereal.ogg`** — *Sidereal Sovereign League (High-Orbit Archon Citadel)*
   - **Style / Prompt:** `1994 SNES SPC700 grand space-opera soundtrack, Super Robot Wars and Natsume style, 102 BPM, C minor, regal synth strings and harpsichord arpeggios, resonant cathedral-like SPC brass chords, pulsing deep bass, aristocratic orbital empire gravitas, seamless loop, no vocals`
6. **`bgm_faction_mars.ogg`** — *Red Mars / Tharsis (Olympus Caldera Dome)*
   - **Style / Prompt:** `1994 SNES SPC700 industrial mecha soundtrack, Hiroyuki Iwatsuki style, 128 BPM, C# Phrygian, relentless chugging distortion guitar, pounding metallic tom drums, eerie analog synth pulse, hostile Martian fortress tension, seamless loop, no vocals`
7. **`bgm_defeat_somber.ogg`** — *Mission Defeat / Flagship Lost*
   - **Style / Prompt:** `1994 SNES SPC700 melancholic retro mecha game over theme, 76 BPM, A minor, lonely clean electric piano, slow mournful synth strings, distant muted brass swell, solemn aftermath of defeat, 45 second clean ending, no vocals`

---

## 3. Pilot Intercom `[OPEN COMMS]` (`A-053` + `C-014` + `C-016`)

### 3.1 Gameplay Pacing & Bond 1–5 Ladder (`[LANE-A]` `A-053`)
- **Per-Turn Limit:** Strictly **1 bond-gaining intercom conversation per pilot per turn** (tracked via `last_comms_turn` on each pilot struct, persisted in `scr_save_system.gml`) to prevent Turn-1 Bond-5 farming. Additional opens on the same turn display a brief standby line without adding Bond/Morale.
- **Grounded Bond 1–5 Perks:**
  - **Bond Rank 1:** Baseline (no combat modifier).
  - **Bond Rank 2:** Unlocks **SRW Twin Attack** synergy with adjacent wingmen.
  - **Bond Rank 3:** **`+5%` Accuracy & `+5%` Evade** in tactical combat.
  - **Bond Rank 4:** **`+10` Starting SP** and **faster post-sortie fatigue/morale recovery**.
  - **Bond Rank 5:** **`+10%` Twin Attack Damage** and **`[ACE BOND]`** badge on Hangar & Battle HUDs.
- **Silent Protagonist Rule (Global Consistency):**
  - All player choices in `pilot_comms_vn.json` (`C-014`) and Leader Offices use **short action/intent brackets** (e.g., `[Review Sortie Telemetry]`, `[Grant Shore Leave]`, `[Inspect Alloy Plating]`, `[Nod Silently]`)—never wordy voiced player speeches.

---

## 4. Machine Lane Split
- **`[LANE-A]` (`A-053`, `A-139`):** Wire `[OPEN COMMS]` + `last_comms_turn` + Bond 1–5 perks + `pilot_comms_vn.json` `.yyp` registration; upgrade `audience_faction_id` to full-screen Civ office + Agenda/Relationship breakdown + live subtitle reactions + 6-faction `bgm_faction_*` Audience & Trial audio hooks.
- **`[LANE-B]` (`B-025`):** Paint 6 `683x384` gouache office backdrops (`spr_bg_office_*`, `mean RGB <= 55`) and 6 `320x320` half-body leader sprites (`spr_leader_office_*`) under 1979–1985 Yasuhiko/Mikimoto/Kobayashi Visual Law.
- **`[LANE-C]` (`C-016`):** Audit `datafiles/pilot_comms_vn.json` choices into short silent-protagonist action brackets; add 6 Leader Agendas, relationship-factor copy, Standing-tier greetings, and live deal accept/reject/embargo reactions to `datafiles/factions_lore.json`.
