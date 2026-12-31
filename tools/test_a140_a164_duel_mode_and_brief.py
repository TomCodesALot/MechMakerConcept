import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="latin-1")


def check_ascii_and_balance(rel: str):
    txt = read_text(rel)
    non_ascii = [(i + 1, ord(c)) for i, c in enumerate(txt) if ord(c) > 127]
    assert not non_ascii, f"{rel}: non-ASCII codepoints found: {non_ascii[:5]}"
    in_str = False
    in_line_cmt = False
    in_blk_cmt = False
    esc = False
    braces = 0
    parens = 0
    i = 0
    n = len(txt)
    while i < n:
        ch = txt[i]
        nxt = txt[i + 1] if i + 1 < n else ""
        if in_line_cmt:
            if ch == "\n":
                in_line_cmt = False
        elif in_blk_cmt:
            if ch == "*" and nxt == "/":
                in_blk_cmt = False
                i += 1
        elif in_str:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == '"':
                in_str = False
        else:
            if ch == "/" and nxt == "/":
                in_line_cmt = True
                i += 1
            elif ch == "/" and nxt == "*":
                in_blk_cmt = True
                i += 1
            elif ch == '"':
                in_str = True
            elif ch == "{":
                braces += 1
            elif ch == "}":
                braces -= 1
            elif ch == "(":
                parens += 1
            elif ch == ")":
                parens -= 1
        assert braces >= 0, f"{rel}: negative brace balance at offset {i}"
        assert parens >= 0, f"{rel}: negative paren balance at offset {i}"
        i += 1
    assert braces == 0, f"{rel}: unbalanced braces ({braces})"
    assert parens == 0, f"{rel}: unbalanced parens ({parens})"


def main():
    for rel in (
        "scripts/scr_save_system/scr_save_system.gml",
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Step_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ):
        check_ascii_and_balance(rel)

    save_gml = read_text("scripts/scr_save_system/scr_save_system.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    bm_d64 = read_text("objects/obj_BattleManager/Draw_64.gml")
    gm_c = read_text("objects/obj_GameManager/Create_0.gml")
    hq_d64 = read_text("objects/obj_HQTerminal/Draw_64.gml")
    ms_draw = read_text("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml")
    ms_db = read_text("scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml")

    # --- A-140 Part 1: 3-Mode SRW Duel Toggle ---
    assert 'duel_mode: "ACE_BOSS"' in save_gml
    assert "scr_normalize_duel_mode" in save_gml
    assert "duels_enabled" in save_gml
    assert "should_play_srw_duel = function" in bm_c
    assert "is_featured_duel_unit = function" in bm_c
    assert "get_duel_mode_label = function" in bm_c
    assert 'duel_mode == "ACE_BOSS"' in bm_c
    assert 'duel_mode == "ALL"' in bm_c
    assert 'duel_mode == "OFF"' in bm_c
    assert "if (!should_play_srw_duel(_ai_u, _best_target, false))" in bm_s
    assert "get_duel_mode_label(true)" in bm_d64
    assert "get_duel_mode_label(false)" in bm_d64
    assert "2D DUELS: ACE & BOSS" in hq_d64

    # --- A-140 Part 2: Consolidated 1-Screen Daily Executive Brief ---
    assert "daily_executive_brief = undefined;" in gm_c
    assert "foundry_contracts: _brief_foundry" in gm_c
    assert "sol_war_front: _brief_war" in gm_c
    assert "rival_corp_moves: _brief_rivals" in gm_c
    assert "obj_HQTerminal.show_turn_briefing_modal = true;" in gm_c
    for tok in (
        "DAILY EXECUTIVE BRIEF // TURN",
        "1. FOUNDRY & CONTRACTS",
        "2. SOL WAR FRONT",
        "3. RIVAL CORP MOVES",
        "[ACKNOWLEDGE & CONTINUE]",
    ):
        assert tok in hq_d64, f"A-140: Draw_64 missing {tok}"

    # --- A-164: Colossus Forge SD barrel socket & DB destroyed back fallback ---
    m_col = re.search(
        r'string_pos\("colossus",\s*_sid\)\s*>\s*0\s*\|\|\s*string_pos\("pmc_02",\s*_sid\)\s*>\s*0\)\s*\{\s*([^}]+)\}',
        ms_draw,
    )
    assert m_col is not None, "A-164: colossus socket block missing"
    col_blk = m_col.group(1)
    assert "_mx_off = 39;" in col_blk and "_my_off = -44;" in col_blk
    assert "_ex_off = 38;" in col_blk and "_ey_off = -62;" in col_blk

    m_db_dest = re.search(
        r'if\s*\(_state\s*==\s*"destroyed"\s*\|\|\s*_state\s*==\s*"defeat"\)\s*\{([^}]+)\}',
        ms_db,
    )
    assert m_db_dest is not None, "A-164: DB destroyed block missing"
    assert "_is_back ? _u.sprites.back_idle : _u.sprites.idle" in m_db_dest.group(1)

    print("[PASS] A-140 & A-164 regression checks verified (100% PASS).")


if __name__ == "__main__":
    main()
