"""Verification suite for A-178 (2D Duel & Tactical Overview Facing Parity) and A-179 (Vertical Dodge Shift & Silhouette-Consistent Evade)."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def check_latin1_and_delimiters(rel_path: str) -> None:
    text = (ROOT / rel_path).read_text(encoding="latin-1")
    for i, ch in enumerate(text):
        assert ord(ch) <= 127, f"{rel_path}: non-ASCII char at offset {i}: U+{ord(ch):04X}"
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    n = len(text)
    i = 0
    in_line_comment = False
    in_block_comment = False
    in_str = False
    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if in_line_comment:
            if ch == "\n":
                in_line_comment = False
            i += 1
            continue
        if in_block_comment:
            if ch == "*" and nxt == "/":
                in_block_comment = False
                i += 2
                continue
            i += 1
            continue
        if in_str:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == '"':
                in_str = False
            i += 1
            continue
        if ch == "/" and nxt == "/":
            in_line_comment = True
            i += 2
            continue
        if ch == "/" and nxt == "*":
            in_block_comment = True
            i += 2
            continue
        if ch == '"':
            in_str = True
            i += 1
            continue
        if ch in "([{":
            stack.append(ch)
        elif ch in ")]}":
            assert stack and stack[-1] == pairs[ch], f"{rel_path}: mismatched {ch} at offset {i}"
            stack.pop()
        i += 1
    assert not stack, f"{rel_path}: unclosed delimiters {stack}"


def extract_fn(src: str, name: str) -> str:
    m = re.search(rf"{re.escape(name)}\s*=\s*function\s*\([^)]*\)\s*\{{(.*?)\n\}};", src, re.S)
    assert m is not None, f"Could not locate {name} = function(...)"
    return m.group(1)


def main() -> None:
    edited = [
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Draw_0.gml",
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml",
    ]
    for rel in edited:
        check_latin1_and_delimiters(rel)

    bm_c = (ROOT / edited[0]).read_text(encoding="latin-1")
    bm_d0 = (ROOT / edited[1]).read_text(encoding="latin-1")
    ms_draw = (ROOT / edited[2]).read_text(encoding="latin-1")
    ms_db = (ROOT / edited[3]).read_text(encoding="latin-1")

    # 1. A-178: Default Player Left (-1) / Enemy Right (+1) & Overview Parity
    m_bc = re.search(r"battle_cinematic\s*=\s*\{(.*?)\n\};", bm_c, re.S)
    assert m_bc is not None, "battle_cinematic struct missing"
    bc_struct = m_bc.group(1)
    assert "atk_side: -1" in bc_struct and "def_side: 1" in bc_struct, "A-178: default battle_cinematic atk_side must be -1"
    for fld in ("left_display_hp:", "right_display_hp:", "atk_evade_y:", "def_evade_y:"):
        assert fld in bc_struct, f"A-178/A-179: missing {fld} on battle_cinematic struct"

    sbc = extract_fn(bm_c, "start_battle_cinematic")
    assert 'var _atk_side = (_atk.team == "ALLIED") ? -1 : 1;' in sbc, (
        "A-178: start_battle_cinematic default must place ALLIED on left (-1)"
    )
    assert "abs(_def_ov_x - _atk_ov_x) >= 8" in sbc and "_atk_side = (_atk_ov_x < _def_ov_x) ? -1 : 1;" in sbc, (
        "A-178: start_battle_cinematic must match overview horizontal screen positions when |dx| >= 8"
    )
    assert "battle_cinematic.left_unit = (_atk_side < 0) ? _atk : _def;" in sbc, (
        "A-178: left_unit must track _atk_side < 0"
    )
    assert "battle_cinematic.right_unit = (_atk_side < 0) ? _def : _atk;" in sbc, (
        "A-178: right_unit must track _atk_side < 0"
    )

    step_bc = extract_fn(bm_c, "step_battle_cinematic_tick")
    assert 'battle_cinematic.attacker.team == "ALLIED") ? -1 : 1' in step_bc, (
        "A-178: step_battle_cinematic_tick fallback must default ALLIED to -1"
    )

    stage_bc = extract_fn(bm_c, "draw_battle_cinematic_stage")
    assert 'is_struct(_atk) && _atk.team == "ALLIED") ? -1 : 1' in stage_bc, (
        "A-178: draw_battle_cinematic_stage fallback must default ALLIED to -1"
    )
    assert "var _l_is_ally =" in stage_bc and "var _r_is_ally =" in stage_bc, (
        "A-178: Left/Right HUD decks must dynamically reflect _left_u / _right_u team"
    )
    assert "left_display_hp" in stage_bc and "right_display_hp" in stage_bc, (
        "A-178: Left/Right HUD decks must read left_display_hp / right_display_hp"
    )

    # Check default unit spawn facings (ALLIED = 0, HOSTILE = 3)
    allied_block = bm_c[bm_c.find("// 1. Alpha-01:"):bm_c.find("// --- HOSTILE SYNDICATE")]
    assert "facing: 1" not in allied_block and "facing: 2" not in allied_block and "facing: 3" not in allied_block, (
        "A-178: all default ALLIED spawns must face right (facing: 0)"
    )
    hostile_block = bm_c[bm_c.find("// --- HOSTILE SYNDICATE"):bm_c.find("// INTERACTIVE PROLOGUE AMBUSH")]
    assert "facing: 0" not in hostile_block and "facing: 1" not in hostile_block and "facing: 2" not in hostile_block, (
        "A-178: all default HOSTILE spawns must face left (facing: 3)"
    )
    boss_fn = extract_fn(bm_c, "setup_apex_crisis_boss")
    assert "facing: 3," in boss_fn, "A-178: Apex Crisis Boss spawn must face left (facing: 3)"
    assert "(_u.facing == 3) ? -1.0 : ((_u.facing == 0) ? 1.0" in bm_d0, (
        "A-178: Draw_0.gml hex token facing must honor unit.facing 0/3"
    )

    # 2. A-179: Vertical Dodge Shift & Ghost at Home Y
    assert "def_evade_y_target = _def_ev_up ? -86.0 : 62.0;" in step_bc, (
        "A-179: defender dodge must shift vertically (-86.0 or 62.0)"
    )
    assert "atk_evade_y_target = _atk_ev_up_pre ? -86.0 : 62.0;" in step_bc, (
        "A-179: counterattack dodge must shift vertically (-86.0 or 62.0)"
    )
    assert "if (_t >= 113 && _t <= 145) _dev_tgt = 0.0;" in step_bc and "if (_t >= 216) _aev_tgt = 0.0;" in step_bc, (
        "A-179: vertical dodge shift must return to 0.0 after projectile passes"
    )
    assert "var _dy_home = _dy;" in stage_bc and "_dy += _def_ev_y;" in stage_bc, (
        "A-179: CUT_DEF must offset _dy by def_evade_y while preserving _dy_home"
    )
    assert "scr_draw_animated_mobile_suit(_def, _def_home_x + _shake_x, _dy_home," in stage_bc, (
        "A-179: CUT_DEF evade ghost must remain at (_def_home_x, _dy_home)"
    )
    assert "var _cdy_home =" in stage_bc and "var _cdy = _cdy_home + _atk_ev_y;" in stage_bc, (
        "A-179: CUT_CTR_DEF must offset _cdy by atk_evade_y while preserving _cdy_home"
    )
    assert "scr_draw_animated_mobile_suit(_atk, _atk_home_x + _shake_x, _cdy_home," in stage_bc, (
        "A-179: CUT_CTR_DEF evade ghost must remain at (_atk_home_x, _cdy_home)"
    )

    # 3. A-179: No _boost / _sprint fallback for evade / dodge
    get_spr_fn = extract_fn(bm_c, "get_unit_sprite")
    assert '_act_cands = ["_evade", "_idle"];' in get_spr_fn, (
        "A-179: _resolve_action_spr evade chain must not include _boost/_sprint"
    )
    assert '(_is_evade_act ? ["_evade", "_idle"]' in get_spr_fn, (
        "A-179: get_unit_sprite evade fallback must not include _boost/_sprint"
    )
    assert ': ["_evade"];' in ms_draw, (
        "A-179: scr_draw_animated_mobile_suit evade chain must not include _boost/_sprint"
    )
    m_db_ev = re.search(r'if \(_state == "evade" \|\| _state == "dodge"\)\s*\{(.*?)\}', ms_db, re.S)
    assert m_db_ev is not None and "_boost" not in m_db_ev.group(1) and "_sprint" not in m_db_ev.group(1), (
        "A-179: scr_ms_db_get_unit_sprite evade branch must not fall back to boost/sprint"
    )

    print("PASS: A-178 duel/overview facing parity & A-179 vertical dodge shift / evade silhouette consistency verified.")


if __name__ == "__main__":
    main()
