# Document 89: Hidden Pilot Traits, Dragon Force Brig Dialogue & Medbay/Trauma Bay Spec
**Status:** USER LOCKED (`2026-12-31`) — **Priority: `P2` (Sandbox Emergent-Story Expansion)**
**Paired Tickets:** `[LANE-A]` `A-230` (P2), `A-232` (P2); `[LANE-C]` `C-020` (P2)

---

## 1. The 30 Hidden Pilot Personality & Legendary Ace Traits
Every captured captive, hired mercenary, and recruited Named Ace rolls **1 hidden trait** (stored on the pilot struct, persisted in `scr_save_system.gml`).
* **Organic Discovery:** Traits start hidden (`???`) and uncover naturally simply by **having the pilot on your team, flying sorties together (3–5 turns/battles), or triggering their signature behavior in combat/Intercom**, firing a toast (`"TRAIT UNCOVERED: Lt. Viktor 'Rustdog' Krell -> [BLOODLUST]!"`).

### Category 1: Loyalty & Morality (6)
1. **`STALWART_COMPANION` (Stalwart Companion):** Unshakable loyalty once recruited; never betrays you regardless of atrocities or faction standing.
2. **`FORLORN_KNIGHT` (Forlorn Knight):** +Loyalty & +Resolve on chivalric deeds (civilian defense, sparing captives, honoring deals); loses Loyalty on extortion/atrocities.
3. **`COLD_PRAGMATIST` (Cold Pragmatist):** Immune to morality swings; gains Loyalty purely from steady pay, victories, and `A`/`S`/`X`-tier gear.
4. **`VENGEFUL_EXILE` (Vengeful Exile):** `+20%` damage vs. former faction; huge Loyalty gains whenever fighting or raiding old masters.
5. **`PEACEKEEPERS_CONSCIENCE` (Peacekeeper's Conscience):** Gains Loyalty on defense/escort sorties and ceasefires; loses Loyalty when invading neutral hubs.
6. **`TRUE_BELIEVER` (True Believer):** Gains Loyalty when backing their homeland faction; refuses to sortie against them unless Bond is maxed.

### Category 2: Combat Temperament (6)
7. **`BLOODLUST` (Bloodlust):** +Loyalty & `+10%` DMG/Crit when deployed in battle; Loyalty decays if benched 3+ turns.
8. **`COOL_UNDER_FIRE` (Cool Under Fire):** Never panics/flees at low HP; `+15%` Evade & `+10%` Accuracy below `40%` Hull.
9. **`DUELISTS_PRIDE` (Duelist's Pride):** `+18%` Crit & Will gain in 1-on-1 clashes vs. Aces/Bosses; dislikes 3-unit gang-up volleys.
10. **`PACK_HUNTER` (Pack Hunter):** `+20%` Wingman Twin Attack & Support Fire damage adjacent to a bonded squadmate.
11. **`ZERO_G_GHOST` (Zero-G Ghost):** `+15%` Evade & `+1` Move in Space/Orbital/Asteroid theaters (`-5%` Evade on Earth gravity).
12. **`SIEGE_HOUND` (Siege Hound):** `+20%` damage vs. fortified structures, heavy armor, and Warships.

### Category 3: Foundry, Gear & Sandbox (6)
13. **`GEARHEAD_TEST_PILOT` (Gearhead / Test Pilot):** `+15%` Trial Showmanship & `+10%` XP in newly forged prototypes/alloys.
14. **`ALLOY_PURIST` (Alloy Purist):** +Loyalty & `+10%` Armor Efficiency in `A`/`S`/`X`-tier custom alloys; grumbles in `C`-tier mass-prod frames.
15. **`SCAVENGERS_EYE` (Scavenger's Eye):** `+25%` salvage/ore/credits loot from enemies they personally destroy.
16. **`FRUGAL_VETERAN` (Frugal Veteran):** `-35%` daily salary upkeep and `-25%` post-battle repair costs on their mech.
17. **`MENTOR_SPIRIT` (Mentor Spirit):** Adjacent rookie/regular wingmen gain `+30%` bonus XP and faster Bond in combat.
18. **`BLACK_MARKET_CONNECTED` (Black-Market Connected):** Periodically tips you off to rare element caches and discounts Black-Market Vault deals.

### Category 4: Wildcards & High-Drama Flaws (6)
19. **`BORN_BACKSTABBER` (Born Backstabber):** Lifetime defector — permanently shifty, higher risk of refusing orders or stealing a prototype if Loyalty dips.
20. **`GLORY_HOUND` (Glory Hound):** `+15%` DMG when healthy, may occasionally ignore defensive orders to chase an Ace kill.
21. **`SHELL_SHOCKED` (Shell-Shocked -> Hardened Survivor):** Starts with higher Fatigue & lower Will, but sticking with them to Bond 4+ evolves it into **`HARDENED_SURVIVOR`** (`+20%` Defense & immune to Panic/Flee).
22. **`GLASS_CANNON` (Glass Cannon):** `+18%` DMG & Crit, takes `+12%` more incoming hull damage.
23. **`RIVAL_MAGNET` (Rival Magnet):** Enemy Aces preferentially target them, granting `+25%` XP and higher Ace capture odds.
24. **`LOOSE_CANNON` (Loose Cannon):** `+25%` Crit, `-8%` base Accuracy; chaotic high-risk banter.

### Category 5: Elite Legendary Ace Traits (6 — Named Aces & Max-Rank Legends Only)
25. **`NEWTYPE_INSTINCT` (Newtype Instinct):** `+18%` Evade & `+15%` Crit at Will `>= 120`; `+2` extra sensor hexes to spot cloaked Space Submarines.
26. **`IRON_RESOLVE` (Iron Resolve):** Once per battle, survives a lethal hit at `1 HP` with an immediate `+20` Will surge.
27. **`TACTICAL_PRODIGY` (Tactical Prodigy):** `+1` Max AP on Turn 1 and `+20%` Formation / Twin Attack aura bonus.
28. **`STALWART_LEGEND` (Stalwart Legend):** Unshakable loyalty + passively grants `+5` Will/turn to all allies within 2 hexes.
29. **`OVERDRIVE_MAESTRO` (Overdrive Maestro):** `-30%` Heat/EN weapon cost & immune to reactor redline penalties (pairs with risky *Zudah*-style engines).
30. **`PHANTOM_ACE` (Phantom Ace):** Once per turn after scoring a kill, gains a free reposition move (`Hit & Away`).

---

## 2. *Dragon Force*-Style Brig Recruitment & Interrogation Dialogue
Whenever the player clicks **`[RECRUIT]`**, **`[FREE]`**, or **`[EXECUTE]`** in the Detention Brig, open a crisp **portrait dialogue modal** (*Dragon Force* style) where the captive speaks directly to the player before the outcome resolves:
* **Recruitment Accepted:** Faction/personality-voiced acceptance of terms (grudging pirate bargain, proud Ace demanding a top machine, or a recaptured defector swearing their `[REFORMED LOYALIST]` oath).
* **Recruitment Refused:** Defiant refusal when persuasion fails (`"Rot in space, mercenary. I'm not flying under your banner."`), keeping them in the Brig for later attempts.
* **Freed / Executed:** Grateful or ominous release line (warning they may return as an emergent Nemesis Rival) or defiant final words before execution.

---

## 3. Medbay & Psychological Trauma Bay Overhaul + Research Tree Upgrades
* **Over-Deployment & Combat Trauma:** Running a pilot on too many consecutive sorties without R&R, surviving near-death ICU ejections, or losing a bonded wingman can trigger debilitating psychological conditions requiring Trauma Bay treatment:
  * **Severe Shellshock**, **Crippling Depression**, **Combat Sleep Deprivation**, **Hyper-Vigilance**, and **Phantom Pain**.
  * Base Lv.1 Trauma Ward recovery takes **14–21 days/turns** (forcing a pilot to deploy untreated imposes heavy Aim/Evade/Will penalties and risks battle panic).
* **Research Tree Upgrades (`MEDBAY` & `TRAUMA BAY` Tracks):**
  * **Medbay Track (`Lv.1 -> Lv.4`):** Cuts physical ICU recovery time by up to `65%` and reduces KIA risk on catastrophic ejections.
  * **Trauma Bay Track (`Lv.1 -> Lv.4`):**
    * `Lv.1` Standard Counseling Ward (`14–21d` recovery)
    * `Lv.2` Sensory Isolation & Stim-Regulators (`10–14d`)
    * `Lv.3` Zaibatsu Neural-Rehab Conditioning (`7–10d`)
    * `Lv.4` **Apex Deep-Synapse Re-Conditioning Suite** (`5–7d` — cures severe crippling depression, sleep deprivation & shellshock in a single week; subtle Gilded Cage dark-sci-fi flavor: *"Some questions about how it works are best left unanswered."*).
