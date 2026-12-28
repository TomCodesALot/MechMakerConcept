# Document 73: Autonomous 3-Machine Polish Backlog & Ticket Queue
**Version:** 1.0.0 (Created 2026-12-27 — Branch: `master` @ `ae4f587`)  
**Purpose:** Shared, conflict-free task board connecting **`[Machine-A]`** (GML/UI/Combat/QA), **`[Machine-B]`** (Visual Art/Sprites/Showcases), and **`[Machine-C]`** (Blind-Tester Audits, Balance Sims, & Living Lore).  
**Protocol Reference:** [`docs/71_multi_machine_agents_and_automations_registry.md`](./71_multi_machine_agents_and_automations_registry.md) (v2.0 — 3-Machine Concurrent Ownership & Rebase Sync).

---

## Ticket Lifecycle Rules (MANDATORY FOR ALL 3 MACHINES)

1. **Pull Before Claiming:** Always run `git fetch origin && git pull --rebase origin master` before reading or editing this file.
2. **Strict Lane Ownership:**
   - **`[LANE-A]` (`[Machine-A]` ONLY):** GML gameplay, UI layout (`Draw_64.gml`), combat logic, save/load, live Proton QA harnesses, and Nightly QA/Zip.
   - **`[LANE-B]` (`[Machine-B]` ONLY):** `sprites/` (`160x160` GBA-SRW strips, `48x48` tokens, `200x200` portraits, backdrops), `docs/art_showcase/`, `docs/67`, and sprite `.yyp` registrations.
   - **`[LANE-C]` (`[Machine-C]` ONLY):** `datafiles/` lore/dialogue/banter, headless balance/economy sims (`tools/sim_*.py`), Blind-Tester UX/code audits, and **filing new `[LANE-A]` / `[LANE-B]` tickets below** (Machine C NEVER edits `.gml` or `sprites/` directly!).
3. **Ticket Status Tokens:**
   - `OPEN` — Ready for the owning machine to pick up.
   - `CLAIMED:[Machine-X]` — Currently being worked on (optional pre-commit claim if a sprint spans >15 min).
   - `DONE:<commit_hash>` — Completed, QA-verified, and pushed to `origin/master`.
4. **Rebase Conflict Rule:** If two machines append or mark tickets concurrently, keep **all** new tickets and preserve every `DONE:<hash>` status, then `git add docs/73_autonomous_polish_backlog.md && git rebase --continue`.

---

## `[LANE-A]` Tickets — GML Gameplay, UI Polish & Proton QA (Owner: `[Machine-A]`)

| Ticket ID | Priority | Status | Target Files | Description & Acceptance Criteria |
|---|---|---|---|---|
| `A-001` | P1 | `OPEN` | `objects/obj_HQTerminal/Draw_64.gml` | Audit Wave 3 & Flagship Siege (`5a89060`/`ae4f587`) HUD overlays, War Map Rollout banners, and Campaign Horizon trackers at `1366x768` for any tight label clipping or overlap; pass `15/15` QA. |
| `A-002` | P1 | `OPEN` | `objects/obj_BattleManager/Draw_64.gml` | Verify SRW Twin Attack `[T] TWIN ATTACK` tooltip & Dual Cut-In banner spacing alongside Map 24 Flagship Siege Hull Defense HUD (`PD Flak` / Wave 1–3 indicator) so zero panels collide. |
| `A-003` | P2 | `OPEN` | `objects/obj_HQTerminal/Draw_64.gml`, `scripts/scr_save_system/scr_save_system.gml` | Enrich Title/Load screen save-slot cards with compact metadata preview (Turn, Era, Credits, Difficulty Preset) read safely via `try/catch` from `pmc_save_slot_*.json`. |
| `A-004` | P2 | `OPEN` | `objects/obj_BattleManager/Step_0.gml`, `objects/obj_HQTerminal/Step_0.gml` | Add Quick-Controls overlay (`[F1]` or `[H]` help card) summarizing HQ tabs, Combat hotkeys (`M`/`A`/`T`/`B`/`O`/`U`/`ESC`), and Flagship Siege commands. |

---

## `[LANE-B]` Tickets — GBA-SRW Visual Art, Sprites & Backdrops (Owner: `[Machine-B]`)

| Ticket ID | Priority | Status | Target Assets | Description & Acceptance Criteria |
|---|---|---|---|---|
| `B-001` | P1 | `DONE:[Machine-B]` | `sprites/spr_veh_terran_*_back_idle` (3 sprites) | Upgrade Terran Era-0 vehicle `_back_idle` strips (`mammoth`, `skyhammer`, `sabre`) to `160x160` GBA-SRW parity (`origin=(80,145)`, 0 halos, Gate 5 `[APPROVED]`, `audit_sprites.py = 0`). |
| `B-002` | P1 | `DONE:[Machine-B]` | `sprites/spr_veh_colony_*_back_idle` (3 sprites) | Upgrade Colony Era-0 vehicle `_back_idle` strips (`gunship`, `stiletto`, `dart`) to `160x160` GBA-SRW parity (`origin=(80,145)`, Gate 5 `[APPROVED]`, `audit_sprites.py = 0`). |
| `B-003` | P1 | `DONE:[Machine-B]` | `sprites/spr_veh_syndicate_*_back_idle` (3 sprites) | Upgrade Syndicate Era-0 vehicle `_back_idle` strips (`technical`, `chopper`, `bomber`) to `160x160` GBA-SRW parity (`origin=(80,145)`, Gate 5 `[APPROVED]`, `audit_sprites.py = 0`). |
| `B-004` | P1 | `DONE:[Machine-B]` | `sprites/spr_veh_zaibatsu_*_back_idle` (3 sprites) | Upgrade Zaibatsu Era-0 vehicle `_back_idle` strips (`kurogane`, `rotor`, `drone_jet`) to `160x160` GBA-SRW parity (`origin=(80,145)`, Gate 5 `[APPROVED]`, `audit_sprites.py = 0`). |
| `B-005` | P1 | `DONE:[Machine-B]` | `sprites/spr_inf_*_squad_idle` (4 sprites) | Upgrade all 4 faction infantry squad strips (`terran`, `colony`, `syndicate`, `zaibatsu`) to crisp `160x160` GBA-SRW pixel art (`origin=(80,145)`, Gate 5 `[APPROVED]`, `audit_sprites.py = 0`). |
| `B-006` | P2 | `DONE:[Machine-B]` | `sprites/spr_portrait_*`, `docs/art_showcase/` | Audit remaining Tier-3/4 named Ace/Leader portraits against `docs/67` & Gate 5 IP originality; upgraded `spr_portrait_vance`, `spr_portrait_commander_female`, & `spr_portrait_node0` and refreshed full `2x` showcase PNGs/GIFs in `docs/art_showcase/`. |

---

## `[LANE-C]` Tickets — Blind-Tester Audits, Balance Sims & Living Lore (Owner: `[Machine-C]`)

| Ticket ID | Priority | Status | Target Files | Description & Acceptance Criteria |
|---|---|---|---|---|
| `C-001` | P1 | `OPEN` | `docs/73_autonomous_polish_backlog.md`, `docs/69_automation_run_log.md` | Run Blind-Tester static/UX audit (`casual`, `skipper`, `visual`, `combat`) on recent Flagship Siege (`5a89060`/`ae4f587`) and Wave 3 (`add847f`) strings/screens; file any concrete file/line fixes as new `A-xxx` tickets above. |
| `C-002` | P1 | `OPEN` | `tools/sim_difficulty_balance.py`, `docs/69_automation_run_log.md` | Extend headless Turn 1 -> Era 4 -> NG+ balance sim to include Map 24 Flagship Siege 3-wave attrition & SRW Twin Attack DPS across `STORY` / `STANDARD` / `IRONMAN`; file tuning tickets (`A-xxx`) if any preset drifts. |
| `C-003` | P2 | `OPEN` | `datafiles/` | Expand living-world lore: add 4–6 Galactic Intel Wire headlines & Ace Pilot banter lines reacting to Flagship Siege defenses, SRW Twin Attacks, and Counter-Hegemony Blocs (follow `narrative-designer.md`, zero GML math edits). |

---

## Newly Filed Tickets (Appended by `[Machine-C]` Audits)

*(Machine C appends newly discovered GML/UI/balance/art tickets here or directly into the matching `[LANE-A]` / `[LANE-B]` table above with exact file paths and line numbers.)*
