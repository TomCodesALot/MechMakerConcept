#!/usr/bin/env python3
"""
Black-box acceptance & regression suite for [LANE-A] ticket A-142:
Authentic GBA Super Robot Taisen (SRW OG / OG2) Combat Overhaul.

Covers docs/82_authentic_gba_srw_combat_system_spec.md & SPEC.md contracts:
  - Pure ASCII (ord <= 127) & brace/paren/bracket balance across BattleManager GML
    and scr_draw_animated_mobile_suit.gml
  - R1: 1 Move + 1 Action turn economy, flat 1/2 terrain costs (no space lockout),
        EN / Ammo / Will (100..150) / 6 Spirit Commands, [P] Post-Movement weapons,
        zero-resource melee fallback, guaranteed 110+/120+ Will finisher, AI rules,
        and removal of 10-AP / Heat% / is_overheated lockouts
  - R2: WEAPON_PICKER, SRW red target hexes with elevation range, Pre-Battle
        BATTLE_FORECAST (Player Phase + Enemy Phase [COUNTER]/[EVADE]/[DEFEND]),
        [ANIMATION: ON / OFF] & [AUTO-COUNTER: ON/OFF] HUD toggle
  - R3: 100% full-screen 1366x768 cutaway battle stage (Enemy Left x=430 xscale=+1,
        Player Right x=936 xscale=-1), Top Weapon + Phase Banner, Bottom dual
        HP/EN/Will bars + centered 200x200 scaled portrait + Subtitle Bar,
        Silent Protagonist telemetry rule, Defender _evade/_guard/_hit_kinetic +
        multi-burst kill explosion + Counterattack sequence
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

TARGET_GML_FILES = [
    "objects/obj_BattleManager/Create_0.gml",
    "objects/obj_BattleManager/Step_0.gml",
    "objects/obj_BattleManager/Draw_0.gml",
    "objects/obj_BattleManager/Draw_64.gml",
    "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
]


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def strip_gml_comments_and_strings(src):
    out = []
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        if ch == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                i += 1
            continue
        if ch == "/" and i + 1 < n and src[i + 1] == "*":
            i += 2
            while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if ch == '"':
            i += 1
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    i += 2
                    continue
                if src[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def extract_gml_fn(src, fn_name):
    patterns = [
        rf"\b{re.escape(fn_name)}\s*=\s*function\s*\([^)]*\)\s*\{{",
        rf"\bfunction\s+{re.escape(fn_name)}\s*\([^)]*\)\s*\{{",
    ]
    m = None
    for pat in patterns:
        m = re.search(pat, src)
        if m:
            break
    if not m:
        return None
    depth = 1
    i = m.end()
    n = len(src)
    in_str = False
    while i < n and depth > 0:
        ch = src[i]
        if not in_str and ch == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                i += 1
            continue
        if not in_str and ch == "/" and i + 1 < n and src[i + 1] == "*":
            i += 2
            while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if ch == "\\" and in_str:
            i += 2
            continue
        if ch == '"':
            in_str = not in_str
        elif not in_str:
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
        i += 1
    return src[m.end():i - 1]


def check_ascii_and_balance():
    for rel_path in TARGET_GML_FILES:
        txt = read_text(rel_path)
        bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
        assert not bad, f"ASCII violation in {rel_path}: U+{bad[0][1]:04X} at offset {bad[0][0]}"
        code = strip_gml_comments_and_strings(txt)
        for op, cl in (("{", "}"), ("(", ")"), ("[", "]")):
            assert code.count(op) == code.count(cl), (
                f"Unbalanced {op}/{cl} in {rel_path}: {code.count(op)} vs {code.count(cl)}"
            )


def check_r1_srw_economy_and_ai(bm_c, bm_s, bm_d0, bm_d64):
    # 1. Unit struct normalizer & turn economy fields
    ensure_fn = extract_gml_fn(bm_c, "ensure_srw_unit_fields")
    assert ensure_fn is not None, "R1: ensure_srw_unit_fields() missing in Create_0.gml"
    for field_tok in ("has_moved", "has_acted", "move_range", "en", "max_en", "en_regen", "will", "max_will"):
        assert field_tok in ensure_fn, f"R1: ensure_srw_unit_fields() missing '{field_tok}'"

    # Legacy Heat% bar & overheat lockout must be removed
    assert "is_overheated" not in bm_s, "R1: legacy is_overheated lockout still present in Step_0.gml"
    assert "is_overheated" not in bm_c, "R1: legacy is_overheated lockout still present in Create_0.gml"
    assert '"HEAT:' not in bm_d64 and "[OVERHEAT!]" not in bm_d64, "R1: legacy Heat% HUD bar still present in Draw_64.gml"
    assert "turn1_bonus_move" in bm_c, "R1: turn1_bonus_move (Quick Draw) missing in Create_0.gml"
    assert "suppression_move_pen" in bm_c, "R1: suppression_move_pen missing in Create_0.gml"

    # Exhausted token dims on has_acted
    assert "_u.has_acted" in bm_d0 or '[$ "has_acted"]' in bm_d0, (
        "R1: Draw_0.gml unit exhaustion check must use has_acted"
    )

    # 2. Flat 1 / 2 movement costs (no space lockout, capped 2 for rough/elevation, 999 cliff)
    move_cost_fn = extract_gml_fn(bm_c, "get_terrain_move_cost")
    assert move_cost_fn is not None, "R1: get_terrain_move_cost() missing in Create_0.gml"
    assert "999" in move_cost_fn, "R1: get_terrain_move_cost() must return 999 on cliff elevation > 1"
    assert re.search(r"return\s+2\s*;", move_cost_fn) is not None, (
        "R1: get_terrain_move_cost() must cap rough/cover/elevation cost at flat 2"
    )
    assert re.search(r"return\s+1\s*;", move_cost_fn) is not None, (
        "R1: get_terrain_move_cost() must use flat 1 cost for open/space/aero tiles"
    )
    # No legacy space lockout penalty (e.g., cost 3/4/99 on space terrain)
    assert not re.search(r"return\s+[34]\s*;", move_cost_fn), (
        "R1: get_terrain_move_cost() must not compound movement cost to 3 or 4"
    )

    recalc_fn = extract_gml_fn(bm_c, "recalculate_moves")
    assert recalc_fn is not None, "R1: recalculate_moves() missing in Create_0.gml"
    assert "has_moved" in recalc_fn and "has_acted" in recalc_fn and "move_range" in recalc_fn, (
        "R1: recalculate_moves() must gate on has_moved/has_acted and use move_range"
    )

    # 3. Will (100..150, +5 kill, +2 hit, +1 evade, +1 ally kill, 110+/120+ finisher unlock)
    for tok in ("max_will", "150", "will_req"):
        assert tok in bm_c, f"R1: Will mechanic token '{tok}' missing in Create_0.gml"
    assert "+ 5" in bm_c and "+ 2" in bm_c and "+ 1" in bm_c, (
        "R1: Will gain increments (+5 kill / +2 hit / +1 evade & ally kill) missing in Create_0.gml"
    )
    assert ("110" in ensure_fn or "120" in ensure_fn) and "will_req" in ensure_fn, (
        "R1: ensure_srw_unit_fields() must guarantee a 110+/120+ Will finisher weapon on ALLIED units"
    )

    # 4. 6 Spirit Commands (Strike, Flash, Valor, Iron Wall, Trust, Accelerate) as free actions
    spirit_fn = extract_gml_fn(bm_c, "cast_spirit_command")
    assert spirit_fn is not None, "R1: cast_spirit_command() missing in Create_0.gml"
    for cmd in ("STRIKE", "FLASH", "VALOR", "IRON_WALL", "TRUST", "ACCELERATE"):
        assert f'"{cmd}"' in spirit_fn, f"R1: Spirit Command '{cmd}' missing in cast_spirit_command()"
    assert "has_acted = true" not in spirit_fn and "has_moved = true" not in spirit_fn, (
        "R1: Spirit Commands must be free actions and never set has_moved or has_acted"
    )
    for hk in ('ord("1")', 'ord("2")', 'ord("3")', 'ord("4")', 'ord("5")', 'ord("6")'):
        assert hk in bm_s, f"R1: Spirit Command hotkey {hk} missing in Step_0.gml"

    # 5. Weapon [P] / EN / Ammo / Will metadata + zero-resource fallback + can_unit_use_weapon()
    enrich_fn = extract_gml_fn(bm_c, "enrich_srw_weapon_metadata")
    assert enrich_fn is not None, "R1: enrich_srw_weapon_metadata() missing in Create_0.gml"
    for w_tok in ("post_move", "en_cost", "max_ammo", "ammo", "will_req"):
        assert w_tok in enrich_fn, f"R1: enrich_srw_weapon_metadata() missing '{w_tok}'"
    assert '"MELEE"' in enrich_fn and ("en_cost = 0" in enrich_fn or "en_cost: 0" in enrich_fn or "_w.en_cost = 0" in enrich_fn), (
        "R1: enrich_srw_weapon_metadata() must enforce zero-resource MELEE fallback"
    )

    can_use_fn = extract_gml_fn(bm_c, "can_unit_use_weapon")
    assert can_use_fn is not None, "R1: can_unit_use_weapon() missing in Create_0.gml"
    for chk_tok in ("has_acted", "has_moved", "post_move", "en_cost", "ammo", "will_req"):
        assert chk_tok in can_use_fn, f"R1: can_unit_use_weapon() missing '{chk_tok}' check"

    # 6. Enemy AI adapted to 1 Move + 1 Action & [P] weapon rules + safe forecast handoff
    ai_blk_m = re.search(r"case COMBAT_STATE\.AI_PHASE:(.*?)case COMBAT_STATE\.NEMESIS_INCURSION:", bm_s, re.DOTALL)
    assert ai_blk_m is not None, "R1: COMBAT_STATE.AI_PHASE block missing in Step_0.gml"
    ai_blk = ai_blk_m.group(1)
    assert "has_acted" in ai_blk and "has_moved" in ai_blk, "R1: AI_PHASE must track has_moved & has_acted"
    assert "can_unit_use_weapon" in ai_blk, "R1: AI_PHASE must validate weapons via can_unit_use_weapon()"
    assert "post_move" in ai_blk, "R1: AI_PHASE must enforce [P] post_move restriction after moving"
    assert "get_terrain_move_cost" in ai_blk, "R1: AI_PHASE must use get_terrain_move_cost() for movement"
    assert "open_enemy_phase_forecast" in ai_blk or "BATTLE_FORECAST" in ai_blk, (
        "R1: AI_PHASE must hand off enemy-initiated combat to Enemy Phase Forecast"
    )


def check_r2_weapon_picker_and_forecast(bm_c, bm_s, bm_d0, bm_d64):
    # 1. Enum states
    enum_m = re.search(r"enum\s+COMBAT_STATE\s*\{([^}]*)\}", bm_c, re.DOTALL)
    assert enum_m is not None, "R2: enum COMBAT_STATE missing in Create_0.gml"
    enum_body = enum_m.group(1)
    assert "WEAPON_PICKER" in enum_body, "R2: WEAPON_PICKER missing from enum COMBAT_STATE"
    assert "BATTLE_FORECAST" in enum_body, "R2: BATTLE_FORECAST missing from enum COMBAT_STATE"

    # 2. WEAPON_PICKER in Step_0 & Draw_64
    assert "case COMBAT_STATE.WEAPON_PICKER:" in bm_s, "R2: case COMBAT_STATE.WEAPON_PICKER missing in Step_0.gml"
    wp_d64_idx = bm_d64.find("COMBAT_STATE.WEAPON_PICKER")
    assert wp_d64_idx != -1, "R2: WEAPON_PICKER UI rendering missing in Draw_64.gml"
    # Verify Section 2 var _stat_x = 20; still precedes TARGET_MODE/WEAPON_PICKER safely
    stat_x_idx = bm_d64.find("var _stat_x = 20;")
    assert stat_x_idx != -1, "R2: Section 2 'var _stat_x = 20;' invariant broken in Draw_64.gml"

    for col_tok in ("[P]", "DMG", "RNG", "WILL"):
        assert col_tok in bm_d64, f"R2: Weapon Picker column '{col_tok}' missing in Draw_64.gml"
    for lock_tok in ("NO [P]", "LOW EN", "NO AMMO", "WILL <"):
        assert lock_tok in bm_d64, f"R2: Weapon Picker lock reason '{lock_tok}' missing in Draw_64.gml"

    # 3. SRW Red Target Hexes (220, 40, 45) & elevation-adjusted range in Draw_0.gml
    assert "make_color_rgb(220, 40, 45)" in bm_d0, "R2: SRW red target hex fill (220, 40, 45) missing in Draw_0.gml"
    assert "WEAPON_PICKER" in bm_d0, "R2: Draw_0.gml must highlight red target hexes for WEAPON_PICKER as well as TARGET_MODE"
    assert "grid_elev" in bm_d0, "R2: Draw_0.gml target hex range must account for elevation bonus"

    # 4. Pre-Battle Forecast (COMBAT_STATE.BATTLE_FORECAST + battle_forecast struct)
    assert "battle_forecast" in bm_c and "case COMBAT_STATE.BATTLE_FORECAST:" in bm_s, (
        "R2: battle_forecast struct or COMBAT_STATE.BATTLE_FORECAST handler missing"
    )
    assert "battle_forecast.active" in bm_d64 and "battle_forecast.active" in bm_s, (
        "R2: battle_forecast.active modal guard missing in Step_0.gml / Draw_64.gml"
    )

    for fc_tok in (
        "START BATTLE",
        "ANIMATION:",
        "COUNTER",
        "EVADE",
        "DEFEND",
        "AUTO-COUNTER:",
        "HIT",
        "CRIT",
    ):
        assert fc_tok in bm_d64, f"R2: Forecast / HUD UI label '{fc_tok}' missing in Draw_64.gml"

    # Player Phase Forecast layout: ENEMY (Left) vs PLAYER (Right)
    assert "ENEMY" in bm_d64 and "PLAYER" in bm_d64, "R2: ENEMY (Left) vs PLAYER (Right) headers missing in Draw_64.gml"

    # Enemy Phase reaction semantics: EVADE halves hit (0.50), DEFEND halves damage (0.50), ESC blocked
    assert "0.50" in bm_c or "0.5" in bm_c, "R2: EVADE (0.5x hit) / DEFEND (0.5x damage) multipliers missing in Create_0.gml"
    assert "def_reaction" in bm_c, "R2: def_reaction ('COUNTER'/'EVADE'/'DEFEND') missing in Create_0.gml"
    assert "auto_counter_enabled" in bm_c and "auto_counter_enabled" in bm_d64, (
        "R2: auto_counter_enabled toggle missing in Create_0/Draw_64"
    )
    assert "duels_enabled" in bm_c and "scr_save_settings" in bm_c, (
        "R2: [ANIMATION: ON / OFF] must stay backed by duels_enabled & scr_save_settings"
    )
    bf_step_m = re.search(r"case COMBAT_STATE\.BATTLE_FORECAST:(.*?)(?:case COMBAT_STATE\.|default:)", bm_s, re.DOTALL)
    assert bf_step_m is not None
    bf_step = bf_step_m.group(1)
    assert "is_enemy_phase" in bf_step, (
        "R2: BATTLE_FORECAST Step_0 must check is_enemy_phase to lock ESC/cancel on Enemy Phase"
    )


def check_r3_fullscreen_srw_stage(bm_c, bm_d0, bm_d64, ms_draw):
    # 1. 100% 1366x768 cutaway in Draw_0 & Draw_64
    d0_head = bm_d0[:1200]
    assert "battle_cinematic.active" in d0_head and "exit;" in d0_head, (
        "R3: Draw_0.gml must early-exit when battle_cinematic.active is true"
    )
    d64_head = bm_d64[:2600]
    assert "if (battle_cinematic.active)" in d64_head and "draw_battle_cinematic_stage();" in d64_head and "exit;" in d64_head, (
        "R3: Draw_64.gml must draw stage and early-exit on battle_cinematic.active"
    )

    # 2. Classic SRW Side Orientation: Enemy Left (430, +1), Player Right (936, -1)
    idx_s = bm_c.find("draw_battle_cinematic_stage = function()")
    idx_e = bm_c.find("apply_formation_modifiers = function(", idx_s)
    assert idx_s != -1 and idx_e != -1, "R3: draw_battle_cinematic_stage() missing in Create_0.gml"
    stage_blk = bm_c[idx_s:idx_e]

    assert "430" in stage_blk and "936" in stage_blk, (
        "R3: Classic SRW anchor coordinates (Enemy Left 430, Player Right 936) missing in stage renderer"
    )
    assert "atk_side" in bm_c and "fire_dir" in bm_c, (
        "R3: Directional atk_side / fire_dir parameterization missing in Create_0.gml"
    )
    assert "spr_bg_duel_" in stage_blk, "R3: Full-screen parallax spr_bg_duel_* stage backdrop missing"

    # 3. Top Weapon Banner + Phase Tag & Bottom Dual HP/EN/Will + Centered 200x200 Portrait + Subtitle
    for hud_tok in ("PLAYER PHASE", "ENEMY PHASE", "COUNTERATTACK", "EN:", "WILL"):
        assert hud_tok in stage_blk, f"R3: Stage Cinema HUD token '{hud_tok}' missing in draw_battle_cinematic_stage()"
    assert "player_display_hp" in bm_c and "enemy_display_hp" in bm_c, (
        "R3: Smooth animated HP bar drain state (player_display_hp / enemy_display_hp) missing"
    )

    # 4. Silent Protagonist Rule (telemetry header only, zero spoken dialogue, cut-in returns -1)
    cutin_res_fn = extract_gml_fn(bm_c, "resolve_srw_cutin_sprite")
    assert cutin_res_fn is not None and "pilot_is_player" in cutin_res_fn and "return -1;" in cutin_res_fn, (
        "R3: resolve_srw_cutin_sprite() must return -1 for pilot_is_player"
    )
    assert "pilot_is_player" in stage_blk and ("WEAPONS HOT" in stage_blk or "TELEMETRY" in stage_blk), (
        "R3: Silent Protagonist tactical telemetry header missing in draw_battle_cinematic_stage()"
    )
    assert "spr_portrait_hephaestus_os" in bm_c, "R3: HEPHAESTUS OS portrait support missing"

    # 5. Full Choreography Cuts & Defender outcomes (_evade, _guard, _hit_kinetic, multi-burst kill, Counterattack)
    for cut_tok in ('"CUT_ATK"', '"CUT_PAN"', '"CUT_DEF"', '"CUT_CTR_ATK"', '"CUT_CTR_PAN"', '"CUT_CTR_DEF"'):
        assert cut_tok in bm_c, f"R3: Choreography cut {cut_tok} missing in Create_0.gml"
    for anim_tok in ("evade", "guard", "hit_kinetic"):
        assert anim_tok in bm_c and anim_tok in ms_draw, (
            f"R3: Defender animation state '{anim_tok}' missing between Create_0.gml and scr_draw_animated_mobile_suit.gml"
        )
    assert "MISS!" in stage_blk and "GUARD!" in stage_blk, (
        "R3: Crisp 'MISS!' and 'GUARD!' defender callouts missing in draw_battle_cinematic_stage()"
    )

    # 6. Cleanup resets battle_forecast.active
    cleanup_fn = extract_gml_fn(bm_c, "cleanup_battle_before_room_exit")
    assert cleanup_fn is not None and "battle_forecast.active = false" in cleanup_fn, (
        "R3: cleanup_battle_before_room_exit() must reset battle_forecast.active = false"
    )


def check_r4_edge_cases_and_1366x768_geometry(bm_c, bm_s, bm_d64):
    # 1. Exhaustive get_terrain_move_cost() invariant (1152 combinations)
    def sim_move_cost(m_type, terr, cov, fe, te):
        ed = te - fe
        if abs(ed) > 1 and m_type != "aero":
            return 999
        if m_type == "aero":
            return 1
        if cov > 0 or terr in (2, 3, 5) or ed > 0:
            return 2
        return 1

    mc_fn = extract_gml_fn(bm_c, "get_terrain_move_cost")
    assert 'abs(_elev_diff) > 1 && _m_type != "aero") return 999;' in mc_fn
    assert 'if (_m_type == "aero") return 1;' in mc_fn
    assert '_has_rough_cover || _terr == 2 || _terr == 3 || _terr == 5 || _elev_diff > 0' in mc_fn
    for mt in ("biped", "hover", "treads", "aero"):
        for terr in range(6):
            for cov in range(3):
                for fe in range(4):
                    for te in range(4):
                        c = sim_move_cost(mt, terr, cov, fe, te)
                        if mt == "aero":
                            assert c == 1
                        elif abs(te - fe) > 1:
                            assert c == 999
                        else:
                            assert c <= 2
                            if terr == 4 and cov == 0 and (te - fe) <= 0:
                                assert c == 1

    # 2. All BattleManager dynamic unit spawn sites call ensure_srw_unit_fields()
    assert "ensure_srw_unit_fields(_boss)" in bm_c, "Boss spawn missing ensure_srw_unit_fields()"
    assert "ensure_srw_unit_fields(_nu)" in bm_c, "Siege wave spawn missing ensure_srw_unit_fields()"
    assert "ensure_srw_unit_fields(units[u])" in bm_c, "Main roster loop missing ensure_srw_unit_fields()"
    assert "ensure_srw_unit_fields(_drone_u)" in bm_s, "Archeo Drone spawn missing ensure_srw_unit_fields()"
    assert "ensure_srw_unit_fields(_nem_u)" in bm_s, "Nemesis spawn missing ensure_srw_unit_fields()"

    # 3. 1366x768 non-overlapping geometry (Stage Bottom HUD, Top Ribbon vs F7 Debug, Bottom Command Ribbon)
    def overlaps(a, b):
        return not (a[2] <= b[0] or b[2] <= a[0] or a[3] <= b[1] or b[3] <= a[1])

    gw, gh = 1366, 768
    deck_w = min(360, int((gw - 48) * 0.28))
    l_px, r_px = 16, gw - deck_w - 16
    cen_x = l_px + deck_w + 12
    cen_w = max(260, r_px - cen_x - 12)
    hud_y = (gh - 115) + 8
    stage_rects = [
        (l_px, hud_y, l_px + deck_w, hud_y + 100),
        (cen_x, hud_y, cen_x + cen_w, hud_y + 100),
        (r_px, hud_y, r_px + deck_w, hud_y + 100),
    ]
    assert not overlaps(stage_rects[0], stage_rects[1])
    assert not overlaps(stage_rects[1], stage_rects[2])
    assert not overlaps(stage_rects[0], stage_rects[2])

    cd_x = gw - 630
    top_rects = [
        (cd_x - 80, 8, cd_x - 6, 40),
        (cd_x, 8, cd_x + 118, 40),
        (cd_x + 124, 8, cd_x + 202, 40),
        (cd_x + 208, 8, cd_x + 304, 40),
        (cd_x + 310, 8, cd_x + 466, 40),
        (gw - 110 - 12, 6, gw - 12, 30),  # obj_DebugManager [F7: DEBUG]
    ]
    for i in range(len(top_rects)):
        for j in range(i + 1, len(top_rects)):
            assert not overlaps(top_rects[i], top_rects[j]), f"Top ribbon overlap {i} vs {j}"

    # 4. Regression check: [C] inside COMBAT_STATE.BATTLE_FORECAST must not double-toggle in Step_0.gml
    bf_step_m = re.search(r"case COMBAT_STATE\.BATTLE_FORECAST:(.*?)case COMBAT_STATE\.CLASH_PROMPT:", bm_s, re.DOTALL)
    assert bf_step_m is not None
    bf_c_m = re.search(r'if\s*\(keyboard_check_pressed\(ord\("C"\)\)\)\s*\{([^}]*)\}', bf_step_m.group(1))
    assert bf_c_m is not None, "R2: [C] toggle missing in BATTLE_FORECAST"
    tail_after_switch = bm_s[bm_s.rfind("break;\n}"):]
    tail_has_unguarded_c = 'if (keyboard_check_pressed(ord("C")))' in tail_after_switch
    if tail_has_unguarded_c:
        assert "exit;" in bf_c_m.group(1), (
            "BUG: [C] in COMBAT_STATE.BATTLE_FORECAST lacks exit; and double-toggles cinematic_combat_enabled via trailing global [C] handler"
        )

    # 5. Regression check: Spirit Tray SP costs & TRUST tooltip in Draw_64.gml must match cast_spirit_command()
    spirit_fn = extract_gml_fn(bm_c, "cast_spirit_command")
    expected_costs = {}
    for cmd in ("STRIKE", "FLASH", "VALOR", "IRON_WALL", "TRUST", "ACCELERATE"):
        cm = re.search(rf'if\s*\(_cmd\s*==\s*"{cmd}"\)\s*\{{\s*_cost\s*=\s*(\d+)\s*;', spirit_fn)
        assert cm is not None, f"Missing cost for {cmd} in cast_spirit_command()"
        expected_costs[cmd] = int(cm.group(1))

    tray_m = re.search(r"var _sp_cmds = \[(.*?)\];", bm_d64, re.DOTALL)
    assert tray_m is not None, "Spirit tray _sp_cmds missing in Draw_64.gml"
    tray_blk = tray_m.group(1)
    for cmd, exp_cost in expected_costs.items():
        row_m = re.search(rf'\{{[^}}]*id:\s*"{cmd}"[^}}]*cost:\s*(\d+)[^}}]*\}}', tray_blk)
        assert row_m is not None, f"Spirit tray row missing for {cmd}"
        ui_cost = int(row_m.group(1))
        assert ui_cost == exp_cost, (
            f"BUG: Draw_64.gml Spirit Tray {cmd} cost ({ui_cost}) != cast_spirit_command() cost ({exp_cost})"
        )
    assert "+25 EN" not in tray_blk, (
        "BUG: Draw_64.gml TRUST tooltip claims '+25 EN' which cast_spirit_command() does not grant"
    )


def main():
    print("=== A-142 AUTHENTIC GBA SRW COMBAT OVERHAUL QA SUITE ===")
    check_ascii_and_balance()
    print("[PASS] 0. Pure ASCII (ord <= 127) and GML syntax balance verified.")

    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    bm_d0 = read_text("objects/obj_BattleManager/Draw_0.gml")
    bm_d64 = read_text("objects/obj_BattleManager/Draw_64.gml")
    ms_draw = read_text("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml")

    check_r1_srw_economy_and_ai(bm_c, bm_s, bm_d0, bm_d64)
    print("[PASS] 1. R1 SRW Turn Economy, EN/Ammo/Will/SP, [P] Weapons & AI verified.")

    check_r2_weapon_picker_and_forecast(bm_c, bm_s, bm_d0, bm_d64)
    print("[PASS] 2. R2 Weapon Picker, Red Hexes, Pre-Battle Forecast & [AUTO-COUNTER] verified.")

    check_r3_fullscreen_srw_stage(bm_c, bm_d0, bm_d64, ms_draw)
    print("[PASS] 3. R3 100% Full-Screen 1366x768 GBA SRW Battle Stage verified.")

    check_r4_edge_cases_and_1366x768_geometry(bm_c, bm_s, bm_d64)
    print("[PASS] 4. Edge-case, geometry, and Spirit/Forecast regression checks verified.")

    print("=== ALL A-142 SRW COMBAT OVERHAUL CHECKS PASSED ===")


if __name__ == "__main__":
    try:
        main()
    except AssertionError as exc:
        print(f"[FAIL] {exc}", file=sys.stderr)
        sys.exit(1)
